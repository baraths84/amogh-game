--!strict
-- The Endless Tower. Each floor brings more fighters, and stronger ones, for as
-- long as you can keep going. There is no last floor, only your best one.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local BotBrain = require(script.Parent.BotBrain)
local Combat = require(script.Parent.Combat)
local Matches = require(script.Parent.Matches)
local Sessions = require(script.Parent.Sessions)
local Story = require(script.Parent.Story)

local GOLD, BLUE = Color3.fromRGB(255, 215, 70), Color3.fromRGB(150, 190, 255)
local HUSH_HITS = 45 -- how many of your blasts the Hush can take
local HUSH_POWER = 0.09 -- the share of your health each of its blasts takes
local PLACES = { { -9, -16 }, { 9, -16 }, { -18, -8 }, { 18, -8 }, { 0, -20 } }

local towerRemote = Sessions.remote("Tower") -- true to climb, false to stop
local climbing: { [Player]: boolean } = {}
local busy: { [number]: boolean } = {}

local Tower = {}

-- You start at the last checkpoint, a little below your best.
function Tower.firstFloor(best: number): number
	return math.max(1, (best // 5 - 1) * 5 + 1)
end

-- Fighters on a floor, and how strong each one is
function Tower.floor(number: number): (number, number, number, number)
	local count = math.min(#PLACES, 1 + (number - 1) // 3)
	local growth = 1.03 ^ number
	return count, (40 + 12 * number) * growth, (4 + 0.7 * number) * growth, math.min(0.92, 0.15 + number * 0.025)
end

local function climb(player: Player, room: number)
	local session = Sessions.all[player]
	local root = Sessions.rootOf(player)
	if not session or not root then
		return
	end
	local where = Config.Tower.rooms[room]
	local arena = "Tower" .. room
	local home = CFrame.new(root.Position)
	local out = false
	local brawling = Combat.fighterOf(player)
	if brawling then
		Combat.remove(brawling)
	end
	(player.Character :: Model):PivotTo(CFrame.new(where.x, 4, where.z + 16))
	local me = Combat.join(player, arena, 1, true, function(fighter)
		out = true
		Combat.remove(fighter)
	end)
	if not me then
		return
	end

	local first = Tower.firstFloor(session.data.towerBest)
	local chapter = session.data.chapter
	local number, won, cash, keys = first, 0, 0, 0
	-- Still here, still up, and hasn't pressed STOP
	local function going(): boolean
		return climbing[player] and not out and Sessions.all[player] == session and Combat.fighterOf(player) == me
	end
	while going() do
		player:SetAttribute("TowerFloor", number)
		me.frozen = true
		local count, health, damage, skill = Tower.floor(number)
		local hush = Story.hushWaits(session) -- it stands in the way of every other floor
		local boss = hush or number % 5 == 0
		if hush then
			count, health, damage, skill = 1, me.damage * HUSH_HITS / 1.3, me.maxHealth * HUSH_POWER / 1.4, 0.6
		end
		player:SetAttribute("FacingHush", if hush then true else nil)
		local left = 0
		for i = 1, if boss then 1 else count do
			left += 1
			local place = PLACES[if boss then #PLACES else i]
			local half = Config.Tower.half - 4
			Combat.addBot({
				arena = arena,
				team = 2,
				name = if hush then "THE HUSH" else BotBrain.name(),
				hush = if hush then true else nil,
				home = Vector3.new(where.x + place[1], 3.3, where.z + place[2]),
				minimum = Vector3.new(where.x - half, 0, where.z - half),
				maximum = Vector3.new(where.x + half, 0, where.z + half),
				health = health * (if boss then count * 1.3 else 1),
				damage = damage * (if boss then 1.4 else 1),
				skill = skill,
				big = boss,
				frozen = true,
			}, function(down)
				Combat.remove(down)
				left -= 1
				session.data.kos += 1
			end)
		end
		Sessions.notify(player, if hush then "It's so quiet... THE HUSH is here" elseif boss then `FLOOR {number}: a strong one!` else `FLOOR {number}`, BLUE)
		task.wait(2)
		for _, fighter in Combat.inArena(arena) do
			fighter.frozen = false
		end
		local ends = os.clock() + Config.TowerSeconds
		while going() and left > 0 and os.clock() < ends do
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
		session.data.floors += 1
		cash += Sessions.winCash(player, math.min(Config.TowerMostCash, Config.TowerCash + number - 1))
		if number > session.data.towerBest then
			session.data.towerBest = number
			if number % Config.TowerKeyEvery == 0 then
				keys += Sessions.earnKeys(player, 1)
			end
		end
		Combat.heal(me, me.maxHealth * Config.TowerHeal)
		Sessions.publish(player)
		number += 1
	end

	for _, fighter in Combat.inArena(arena) do
		Combat.remove(fighter)
	end
	player:SetAttribute("TowerFloor", nil)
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
		Sessions.notify(player, if lost then "The Hush is still too strong. Train up, and we'll face it again" elseif won == 0 then "So close! Train up and try again" else `You won {won} {if won == 1 then "floor" else "floors"}! +{cash} Ryo{extra}. Best floor: {session.data.towerBest}`, GOLD)
	end
end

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
	for room in Config.Tower.rooms do
		if not busy[room] then
			busy[room] = true
			climbing[player] = true
			Matches.leaveQueue(player)
			task.spawn(function()
				local ok, err = pcall(climb, player, room)
				if not ok then
					warn("Tower stopped:", err)
					player:SetAttribute("TowerFloor", nil)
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
