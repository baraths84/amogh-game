--!strict
-- The Endless Tower. Each floor brings more fighters, and stronger ones, for as
-- long as you can keep going. Beat a floor and the way up opens. Every fifth floor
-- has a boss, and past it is a checkpoint. src/shared/Climb.luau says who is where.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Climb = require(Shared:WaitForChild("Climb"))
local Config = require(Shared:WaitForChild("Config"))
local BotBrain = require(script.Parent.BotBrain)
local Combat = require(script.Parent.Combat)
local Matches = require(script.Parent.Matches)
local Sessions = require(script.Parent.Sessions)
local Story = require(script.Parent.Story)

local GOLD, BLUE, PINK = Color3.fromRGB(255, 215, 70), Color3.fromRGB(150, 190, 255), Color3.fromRGB(255, 176, 214)
local HUSH_HITS = 45 -- how many of your blasts the Hush can take
local HUSH_POWER = 0.09 -- the share of your health each of its blasts takes
local STAND = 3.3
local WALK_SECONDS = 20 -- to take the stairs before you're carried up
local STRIKE_SECONDS, STRIKE_RADIUS = 1.4, 7 -- a boss's red circles
local TRICK_SECONDS = 5 -- between healing, or vanishing

local towerRemote = Sessions.remote("Tower") -- true to climb, false to stop
local strikeRemote = Sessions.remote("TowerStrike") -- places, radius, seconds until they land
local climbing: { [Player]: boolean } = {}
local busy: { [number]: boolean } = {}
local lower: { [Player]: number } = {} -- checkpoints to go back, after losing straight away

for room = 1, Climb.Rooms do
	for storey = 1, Climb.Storeys do
		for _, at in Climb.covers(room, storey) do
			Combat.addCover(at + Vector3.new(0, STAND, 0), 5)
		end
	end
end

-- The map holds one set of floors. More are only made while someone needs them.
local map = Workspace:WaitForChild("Map"):FindFirstChild("Tower")
local spiral = map and map:FindFirstChild("Spiral") :: Model?
local pattern: Model? = nil
if spiral then
	local copy = spiral:Clone()
	copy.Parent = ServerStorage
	pattern = copy
end

local function buildRoom(room: number): Model?
	local from = pattern
	if room == 1 or not from then
		return spiral
	end
	local new = from:Clone()
	local middle = CFrame.new(Climb.Center)
	new.Name = "Spiral" .. room
	new:PivotTo(middle * CFrame.Angles(0, math.rad((room - 1) * 90), 0) * middle:Inverse() * new:GetPivot())
	new.Parent = map
	return new
end

-- Opens or shuts the way between a floor and the next
local function gate(built: Model?, storey: number, open: boolean)
	if not built then
		return
	end
	for _, name in { "Gate" .. storey, "Back" .. storey + 1 } do
		local part = built:FindFirstChild(name)
		if part and part:IsA("BasePart") then
			part.CanCollide = not open
			part.Transparency = if open or name ~= "Gate" .. storey then 1 else 0.55
		end
	end
	local lights = built:FindFirstChild("Glow" .. storey)
	if lights and lights:IsA("BasePart") then
		lights.Transparency = if open then 0.35 else 1
	end
end

local Tower = {}

-- Red circles that land where you're standing. Shields and quick feet beat them.
local function strike(player: Player, me: Combat.Fighter, by: Combat.Fighter, storeyAt: Vector3, count: number)
	local root = Sessions.rootOf(player)
	if not root then
		return
	end
	local places = {}
	for i = 1, count do
		local off = if i == 1 then Vector3.zero else Vector3.new(math.random(-14, 14), 0, math.random(-14, 14))
		local half = Climb.Half - 3
		table.insert(places, Vector3.new(
			math.clamp(root.Position.X + off.X, storeyAt.X - half, storeyAt.X + half),
			storeyAt.Y + 0.6,
			math.clamp(root.Position.Z + off.Z, storeyAt.Z - half, storeyAt.Z + half)
		))
	end
	strikeRemote:FireClient(player, places, STRIKE_RADIUS, STRIKE_SECONDS)
	task.delay(STRIKE_SECONDS, function()
		local now = Sessions.rootOf(player)
		if not now or Combat.fighterOf(player) ~= me or by.health <= 0 then
			return
		end
		for _, place in places do
			local gap = now.Position - place
			if Vector3.new(gap.X, 0, gap.Z).Magnitude < STRIKE_RADIUS and gap.Y < 8 then
				Combat.hurt(me, by, by.damage * 1.6)
				return -- one hit, however many circles you're in
			end
		end
	end)
end

local function stand(player: Player, place: Vector3, ahead: Vector3)
	local at = place + Vector3.new(0, STAND + 0.6, 0)
	pcall(function()
		player:RequestStreamAroundAsync(at, 3)
	end)
	if player.Character then
		(player.Character :: Model):PivotTo(CFrame.lookAt(at, at + ahead))
	end
end

local function climb(player: Player, room: number)
	local session = Sessions.all[player]
	local root = Sessions.rootOf(player)
	if not session or not root then
		return
	end
	local arena = "Tower" .. room
	local home = CFrame.new(root.Position)
	local out = false
	local brawling = Combat.fighterOf(player)
	if brawling then
		Combat.remove(brawling)
	end
	local built = buildRoom(room)
	local number = math.max(1, Climb.checkpoint(session.data.towerBest) - (lower[player] or 0) * Climb.BossEvery)
	for storey = 1, Climb.Storeys do
		gate(built, storey, false)
	end
	local storey = Climb.storey(number)
	stand(player, Climb.entry(room, storey))
	local me = Combat.join(player, arena, 1, true, function(fighter)
		out = true
		Combat.remove(fighter)
	end)
	if not me then
		return
	end

	local chapter = session.data.chapter
	local won, cash, keys = 0, 0, 0
	-- Still here, still up, and hasn't pressed LEAVE
	local function going(): boolean
		return climbing[player] and not out and Sessions.all[player] == session and Combat.fighterOf(player) == me
	end
	while going() do
		storey = Climb.storey(number)
		local middle = Climb.at(room, storey)
		player:SetAttribute("TowerFloor", number)
		me.frozen = true
		local count, health, damage, skill = Climb.floor(number)
		local hush = Story.hushWaits(session) -- it stands in the way of every other floor
		local boss = hush or Climb.isBoss(number)
		if hush then
			count, health, damage, skill = 1, me.damage * HUSH_HITS / 1.3, me.maxHealth * HUSH_POWER / 1.4, 0.6
		end
		player:SetAttribute("FacingHush", if hush then true else nil)
		local foes: { { fighter: Combat.Fighter, trait: Climb.Trait? } } = {}
		local left = 0
		local tell: string? = nil
		for i = 1, if boss then 1 else count do
			left += 1
			local trait = if boss then nil else Climb.trait(number, i)
			if trait and trait.from == number then
				tell = trait.tell
			end
			local half = Climb.Half - 4
			local spot = Climb.spot(room, storey, i) + Vector3.new(0, STAND, 0)
			local fighter = Combat.addBot({
				arena = arena,
				team = 2,
				name = if hush then "THE HUSH" elseif boss then Climb.boss(number).name else BotBrain.name(),
				hush = if hush then true else nil,
				boss = if boss and not hush then Climb.boss(number).color else nil,
				trait = trait,
				home = spot,
				minimum = middle - Vector3.new(half, 0, half),
				maximum = middle + Vector3.new(half, 0, half),
				health = health * (if boss then count * 1.3 elseif trait then trait.health else 1),
				damage = damage * (if boss then 1.4 elseif trait then trait.damage else 1),
				skill = skill,
				big = boss,
				frozen = true,
			}, function(down)
				Combat.remove(down)
				left -= 1
				session.data.kos += 1
			end)
			table.insert(foes, { fighter = fighter, trait = trait })
		end
		Sessions.notify(player, if hush then "It's so quiet... THE HUSH is here" elseif boss then `{Climb.boss(number).name} guards this floor. Stay out of the red circles!` else tell or `FLOOR {number}`, if tell then PINK else BLUE)
		local begins = os.clock() + 2
		while going() and os.clock() < begins do -- so LEAVE works straight away
			task.wait(0.1)
		end
		for _, fighter in Combat.inArena(arena) do
			fighter.frozen = false
		end
		local ends = os.clock() + Config.TowerSeconds * (if boss then 1.5 else 1)
		local nextStrike, nextTrick = os.clock() + 3, os.clock() + TRICK_SECONDS
		while going() and left > 0 and os.clock() < ends do
			local now = os.clock()
			if boss and now >= nextStrike then
				nextStrike = now + math.max(2.6, 5.2 - number * 0.06)
				strike(player, me, foes[1].fighter, middle, math.min(4, 1 + number // 10))
			end
			if now >= nextTrick then
				nextTrick = now + TRICK_SECONDS
				for _, foe in foes do
					local id = foe.trait and foe.trait.id
					if foe.fighter.health > 0 and id == "Shade" then
						Combat.blink(foe.fighter, middle + Vector3.new(math.random(-18, 18), 0, math.random(-18, 18)))
					elseif foe.fighter.health > 0 and id == "Healer" then
						local hurt: Combat.Fighter? = nil
						for _, other in foes do
							local one = other.fighter
							if one.health > 0 and one.health < one.maxHealth and (not hurt or one.health / one.maxHealth < hurt.health / hurt.maxHealth) then
								hurt = one
							end
						end
						if hurt then
							Combat.heal(hurt, hurt.maxHealth * 0.18)
							Combat.glow(arena, foe.fighter.position, hurt.position, PINK)
						end
					end
				end
			end
			local body = Sessions.rootOf(player)
			if body and body.Position.Y < middle.Y - 12 then -- slipped off somehow
				stand(player, Climb.entry(room, storey))
			end
			task.wait(0.1)
		end
		if not going() or left > 0 then
			break
		end
		if hush then
			player:SetAttribute("FacingHush", nil)
			Story.beatHush(player, session)
			break -- let Kairo have his moment
		end
		won += 1
		lower[player] = nil
		session.data.floors += 1
		cash += Sessions.winCash(player, Climb.cash(number))
		if number > session.data.towerBest then
			session.data.towerBest = number
			if boss then
				local more = Sessions.earnKeys(player, 1 + number // 20)
				keys += more
				Sessions.notify(player, `CHECKPOINT! Next time you start on floor {number + 1}. +{more} {if more == 1 then "key" else "keys"}`, GOLD)
			end
		end
		Combat.heal(me, me.maxHealth * Config.TowerHeal)
		Sessions.publish(player)
		number += 1

		-- Up the stairs, or into the light at the very top
		local above = Climb.storey(number)
		if above > storey then
			gate(built, storey, true)
			player:SetAttribute("TowerUp", true)
			local entry = Climb.entry(room, above)
			local walkUntil = os.clock() + WALK_SECONDS
			local there = false
			while going() and not there and os.clock() < walkUntil do
				local body = Sessions.rootOf(player)
				there = body ~= nil and math.abs(body.Position.X - Climb.at(room, above).X) < Climb.Half - 2 and math.abs(body.Position.Z - Climb.at(room, above).Z) < Climb.Half - 2 and body.Position.Y > entry.Y
				task.wait(0.1)
			end
			player:SetAttribute("TowerUp", nil)
			if going() and not there then
				stand(player, Climb.entry(room, above))
			end
			gate(built, storey, false)
		elseif going() then
			Sessions.notify(player, `You reached the top! The sky changes, and the climb goes on: {Climb.sky(number).name}`, GOLD)
			task.wait(1.5)
			if going() then
				stand(player, Climb.entry(room, above))
			end
		end
	end

	for _, fighter in Combat.inArena(arena) do
		Combat.remove(fighter)
	end
	player:SetAttribute("TowerFloor", nil)
	player:SetAttribute("TowerUp", nil)
	if built and built ~= spiral then
		built:Destroy()
	end
	local lost = player:GetAttribute("FacingHush") == true
	player:SetAttribute("FacingHush", nil)
	if Sessions.all[player] == session then
		if Sessions.rootOf(player) then
			(player.Character :: Model):PivotTo(home)
		end
		local extra = if keys == 1 then " and a key" elseif keys > 1 then ` and {keys} keys` else ""
		if won == 0 and session.data.chapter > chapter then
			return -- the story has more to say about it
		end
		local easier = won == 0 and not lost and out and number > 1
		if easier then
			lower[player] = (lower[player] or 0) + 1
		end
		Sessions.notify(player, if lost then "The Hush is still too strong. Train up, and we'll face it again" elseif easier then "So close! Next time you'll start a little lower, to warm up" elseif won == 0 then "So close! Train up and try again" else `You won {won} {if won == 1 then "floor" else "floors"}! +{cash} Ryo{extra}. Best floor: {session.data.towerBest}`, GOLD)
	end
end

Players.PlayerRemoving:Connect(function(player)
	lower[player] = nil
end)

towerRemote.OnServerEvent:Connect(function(player: Player, wants: unknown)
	if wants ~= true then
		if climbing[player] then
			climbing[player] = false
		end
		return
	end
	local session = Sessions.all[player]
	local fighter = Combat.fighterOf(player)
	if not session or climbing[player] ~= nil or session.station or (fighter and fighter.arena ~= "Brawl") then
		return
	end
	for room = 1, Climb.Rooms do
		if not busy[room] then
			busy[room] = true
			climbing[player] = true
			Matches.leaveQueue(player)
			task.spawn(function()
				local ok, err = pcall(climb, player, room)
				if not ok then
					warn("Tower stopped:", err)
					player:SetAttribute("TowerFloor", nil)
					player:SetAttribute("TowerUp", nil)
					for _, left in Combat.inArena("Tower" .. room) do
						Combat.remove(left)
					end
				end
				climbing[player] = nil
				busy[room] = nil
			end)
			return
		end
	end
	Sessions.notify(player, "The tower is full right now. Try again in a minute")
end)

return Tower
