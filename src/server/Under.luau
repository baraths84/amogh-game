--!strict
-- The Under. Its story, and who you meet, is in src/shared/Deep.luau. Four stone lanterns stand out on the water. Light them all and the
-- Hollow wakes under the roots of the Spirit Tree, for everyone who's down there
-- to fight together. Nothing here is mentioned to anyone below five rebirths.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Climb = require(Shared:WaitForChild("Climb"))
local Config = require(Shared:WaitForChild("Config"))
local Deep = require(Shared:WaitForChild("Deep"))
local Pets = require(Shared:WaitForChild("Pets"))
local Worlds = require(Shared:WaitForChild("Worlds"))
local Combat = require(script.Parent.Combat)
local Flight = require(script.Parent.Flight)
local Live = require(script.Parent.Live)
local Rewards = require(script.Parent.Rewards)
local Sessions = require(script.Parent.Sessions)
local Strikes = require(script.Parent.Strikes)
local Trials = require(script.Parent.Trials)
local Wilds = require(script.Parent.Wilds)

local ARENA = "Under"
local TEAL = Color3.fromRGB(126, 236, 214)
local HOLLOW = Color3.fromRGB(226, 74, 52)
local STAND = 3.3
local LIGHT_REACH, LIGHT_SECONDS = 7.5, 1.2
local CHEST_REACH = 5
local HITS_EACH = 42 -- how many of your own blasts you add to the Hollow's health
local POWER = 0.075 -- the share of your health each of its blasts takes
local STRIKE_EVERY = 5

local worldRemote = Sessions.remote("World")
local holder = Workspace:WaitForChild("Map"):WaitForChild("Zones")

type Visit = { pad: Vector3, near: number, since: number, told: number }
local visits: { [Player]: Visit } = {}
local lit: { [number]: number } = {} -- until when each lantern burns
local restUntil = 0
local boss: Combat.Fighter? = nil
local bossUntil = 0
local joined: { [Player]: boolean } = {}
local loaded = false
local Under = {}

local function load()
	if loaded then
		return
	end
	loaded = true
	local worlds = ServerStorage:FindFirstChild("Worlds")
	local pattern = worlds and worlds:FindFirstChild("Under")
	if pattern then
		local copy = pattern:Clone()
		copy.Name = "Under"
		copy.Parent = Workspace:WaitForChild("Map") -- so flying and slams know the ground
		local sheet = copy:FindFirstChild("Water")
		local terrain = Workspace:FindFirstChildOfClass("Terrain")
		if sheet and terrain then -- real water, with waves, in place of the flat sheet
			local ok = pcall(function()
				terrain.WaterColor, terrain.WaterTransparency, terrain.WaterReflectance = Color3.fromRGB(38, 14, 16), 0.12, 0.35
				terrain.WaterWaveSize, terrain.WaterWaveSpeed = 0.22, 9
				terrain:FillCylinder(CFrame.new(Worlds.Heart.X, -6, 0), 8, 380, Enum.Material.Water)
			end)
			if ok then
				sheet:Destroy()
			end
		end
	end
	for i, echo in Deep.Echoes do -- first, so they count before the big one round them all
		local land = Instance.new("Part")
		land.Name = "Deep" .. i
		land.Anchored, land.CanCollide, land.CanQuery, land.CanTouch = true, false, false, false
		land.Transparency = 1
		land.Size, land.Position = echo.size, echo.center
		land.Parent = holder
	end
	local zone = Instance.new("Part") -- so standing still here counts as an aura place
	zone.Name = "Under"
	zone.Anchored, zone.CanCollide, zone.CanQuery, zone.CanTouch = true, false, false, false
	zone.Transparency = 1
	zone.Size = Vector3.new(480, 130, 480)
	zone.Position = Worlds.Heart + Vector3.new(0, 55, 0)
	zone.Parent = holder
end

local function put(player: Player, at: Vector3)
	pcall(function()
		player:RequestStreamAroundAsync(at, 4)
	end)
	local character, root = player.Character, Sessions.rootOf(player)
	if character and root then
		root.AssemblyLinearVelocity = Vector3.zero
		character:PivotTo(CFrame.lookAt(at, Vector3.new(at.X, at.Y, 0)))
	end
end

local function showLanterns()
	local now, on = os.clock(), {}
	for number in Worlds.Lanterns do
		if (lit[number] or 0) > now then
			table.insert(on, tostring(number))
		end
	end
	local text = table.concat(on, ",")
	if Workspace:GetAttribute("UnderLit") ~= text then
		Workspace:SetAttribute("UnderLit", text)
	end
	return #on
end

-- Where the water throws you, and where you wake up after the hunters get you
local function washedUp(player: Player)
	put(player, Worlds.Under.start)
	Sessions.notify(player, "It drags you under... and the water spits you out by the gate. Run for a light next time!", HOLLOW)
end

local function hunters()
	Wilds.start({
		players = function()
			local here = {}
			for player in visits do
				table.insert(here, player)
			end
			return here
		end,
		lit = function(number)
			return (lit[number] or 0) > os.clock()
		end,
		down = washedUp,
	})
end

local function enter(player: Player, session: Sessions.Session, root: BasePart)
	if
		not Worlds.knows(session.data.top)
		or visits[player]
		or (root.Position - Worlds.Rift).Magnitude > Worlds.RiftReach + 4
		or session.station
		or Combat.fighterOf(player)
	then
		return
	end
	load()
	if session.flyUntil > 0 then
		Flight.land(player, session)
	end
	local first = session.data.underSeen == 0
	Live.count(player, "GoUnder")
	session.data.underSeen += 1
	visits[player] = { pad = Worlds.Under.start, near = 0, since = 0, told = 0 }
	player:SetAttribute("World", "Under")
	Sessions.publish(player)
	put(player, Worlds.Under.start)
	Sessions.notify(player, "You can't fly in the Under. Press MAIN WORLD to go back up any time", TEAL)
	hunters()
	if first then
		Rewards.give(player, session, { keys = 3 }, true)
	end
end

local function leave(player: Player, carry: boolean)
	visits[player] = nil
	joined[player] = nil
	player:SetAttribute("World", nil)
	Trials.stop(player)
	Wilds.forget(player)
	local fighter = Combat.fighterOf(player)
	if fighter and fighter.arena == ARENA then
		Combat.remove(fighter)
	end
	if carry then
		put(player, Flight.Start.Position)
	end
end

worldRemote.OnServerEvent:Connect(function(player: Player, what: unknown)
	local session, root = Sessions.all[player], Sessions.rootOf(player)
	if not session or not root then
		return
	elseif what == "Enter" then
		enter(player, session, root)
	elseif what == "Leave" and visits[player] and (root.Position - Worlds.WayBack).Magnitude < 18 then
		leave(player, true)
	elseif what == "Home" and visits[player] then -- the button on screen, which works anywhere
		if session.station == nil then
			leave(player, true)
		end
	elseif visits[player] and (what == "home" or what == "light") then
		Under.choose(player, session, root, what)
	end
end)

-- The story ------------------------------------------------------------------

local function chapterDone(player: Player, session: Sessions.Session, number: number)
	session.data.deep = number
	local cash, keys = Sessions.earnCash(player, Deep.Chapters[number].cash), Sessions.earnKeys(player, 2)
	Sessions.notify(player, `{Deep.Chapters[number].title}: done! +{cash} Ryo and {keys} keys`, TEAL)
	Sessions.publish(player)
end

local function story(player: Player, session: Sessions.Session)
	local data = session.data
	if Deep.done(data.deep + 1, Deep.count(data.echoes), Deep.count(data.letters)) then
		chapterDone(player, session, data.deep + 1)
	end
end

-- Reaching a game's goal the first time sets its echo free.
Trials.onGoal = function(player: Player, session: Sessions.Session, trial: string)
	for _, echo in Deep.Echoes do
		if echo.trial == trial and not session.data.echoes[echo.id] then
			session.data.echoes[echo.id] = 1
			Live.count(player, "FreeEcho")
			Sessions.notify(player, `{echo.name} remembers! All your training is {math.floor(Deep.Lesson * 100 + 0.5)}% faster, forever`, echo.color)
			Rewards.give(player, session, { pet = "of_" .. echo.id })
			Sessions.publish(player)
		end
	end
end

local function read(player: Player, session: Sessions.Session, root: BasePart)
	for number, letter in Deep.Memories do
		local key = tostring(number)
		if not session.data.letters[key] and (root.Position - letter.at).Magnitude < Deep.MemoryReach + 2 then
			session.data.letters[key] = 1
			worldRemote:FireClient(player, "Letter", number)
			local found = Deep.count(session.data.letters)
			Rewards.give(player, session, { cash = Deep.MemoryCash }, true)
			if found == #Deep.Memories then
				Rewards.give(player, session, { pet = "inkling" })
			end
			Sessions.publish(player)
		end
	end
end

-- Where Suri goes. Asked once, and either is a happy ending.
local function choose(player: Player, session: Sessions.Session, root: BasePart, ending: unknown)
	local data = session.data
	local pick = type(ending) == "string" and Deep.Endings[ending]
	if not pick or data.deep ~= #Deep.Chapters - 1 or (root.Position - Deep.SuriAt).Magnitude > 24 then
		return
	end
	data.deepEnd = ending :: string
	data.owned[pick.style] = true
	data.style = pick.style
	Rewards.give(player, session, { pet = "vow" })
	chapterDone(player, session, #Deep.Chapters)
end

-- The Hollow ------------------------------------------------------------------

local function endFight(won: boolean)
	local old = boss
	boss = nil
	restUntil = os.clock() + Config.UnderRest
	table.clear(lit)
	showLanterns()
	Workspace:SetAttribute("HollowUntil", nil)
	Workspace:SetAttribute("UnderRestUntil", Workspace:GetServerTimeNow() + Config.UnderRest)
	for player in visits do
		if not won then
			Sessions.notify(player, "The Hollow sinks back into the water. The lanterns go out", HOLLOW)
		end
	end
	for _, fighter in Combat.inArena(ARENA) do
		Combat.remove(fighter)
	end
	if old then
		Combat.remove(old)
	end
	table.clear(joined)
end

local function reward(helpers: { [Player]: boolean })
	for player in helpers do
		local session = Sessions.all[player]
		if session then
			local data = session.data
			data.hollows += 1
			data.kos += 1
			if data.deep == #Deep.Chapters - 2 then
				chapterDone(player, session, data.deep + 1)
			elseif data.deep == #Deep.Chapters and data.hollows % 10 == 0 then
				for _, ending in Deep.Endings do -- come back often enough, and you get the other one too
					data.owned[ending.style] = true
				end
			end
			Sessions.addStrength(session, Config.HollowTraining)
			Sessions.addStamina(session, Config.HollowTraining)
			Sessions.addAura(session, Config.HollowTraining)
			Rewards.give(player, session, { cash = Config.HollowCash }, true)
			Rewards.give(player, session, { keys = 2 }, true)
			-- One in three, and certain by the third time without one
			data.meters.Under = (data.meters.Under or 0) + 1
			if math.random() < 1 / 3 or data.meters.Under >= 3 then
				data.meters.Under = 0
				Rewards.give(player, session, { pet = Under.pick(session) })
			end
		end
	end
end

-- Rarer spirits come up less often, and ones you haven't met come up more.
function Under.pick(session: Sessions.Session): string
	local total, weights = 0, {}
	local list = Pets.of("Under")
	for i, pet in list do
		local weight = if pet.rarity == "Mythic" then 1 elseif pet.rarity == "Epic" then 3 else 6
		weights[i] = weight * (if session.data.found[pet.id] then 1 else 2)
		total += weights[i]
	end
	local roll = math.random() * total
	for i, pet in list do
		roll -= weights[i]
		if roll <= 0 then
			return pet.id
		end
	end
	return list[1].id
end

local function shades(by: Combat.Fighter, strength: number)
	for side = -1, 1, 2 do
		Combat.addBot({
			arena = ARENA,
			team = 2,
			name = "SHADE",
			trait = Climb.Traits[4],
			home = Worlds.Heart + Vector3.new(side * 18, STAND, 0),
			minimum = Worlds.Heart + Vector3.new(-23, STAND, -23),
			maximum = Worlds.Heart + Vector3.new(23, STAND, 23),
			health = strength * 7,
			damage = by.damage * 0.6,
			skill = 0.4,
		}, function(down)
			Combat.remove(down)
		end)
	end
end

local function wake()
	bossUntil = os.clock() + Config.HollowSeconds
	Workspace:SetAttribute("HollowPhase", 1)
	for number in Worlds.Lanterns do
		lit[number] = bossUntil
	end
	Workspace:SetAttribute("HollowUntil", Workspace:GetServerTimeNow() + Config.HollowSeconds)
	local new: Combat.Fighter
	new = Combat.addBot({
		arena = ARENA,
		team = 2,
		name = "THE HOLLOW",
		boss = HOLLOW,
		big = true,
		home = Worlds.Heart + Vector3.new(0, STAND, 0),
		minimum = Worlds.Heart + Vector3.new(-22, STAND, -22),
		maximum = Worlds.Heart + Vector3.new(22, STAND, 22),
		health = 60,
		damage = 6,
		skill = 0.5,
		sight = 60,
	}, function(down)
		reward(table.clone(down.helpers))
		endFight(true)
	end)
	boss = new
	task.spawn(function()
		local phase = 1
		while boss == new do
			task.wait(STRIKE_EVERY - phase * 0.8)
			if boss ~= new then
				return
			end
			local left = new.health / new.maxHealth
			local now = if left < 1 / 3 then 3 elseif left < 2 / 3 then 2 else 1
			local changed = now > phase
			if changed then
				phase = now
				Workspace:SetAttribute("HollowPhase", phase)
				Combat.blink(new, Worlds.Heart + Vector3.new(0, STAND, -14))
			end
			local shape = if phase == 2 and math.random() < 0.5 then "ring" elseif phase == 3 and math.random() < 0.6 then "cross" else nil
			local strongest = 0
			for player in joined do
				local me = Combat.fighterOf(player)
				if me and me.arena == ARENA then
					strongest = math.max(strongest, me.damage)
					Strikes.at(player, me, new, Worlds.Heart, 24, if shape == "ring" then 7 elseif shape == "cross" then 8 else 1 + phase, shape)
				end
			end
			if changed and strongest > 0 then
				shades(new, strongest)
			end
		end
	end)
end

local function playerDown(fighter: Combat.Fighter)
	local player = fighter.player
	Combat.remove(fighter)
	if player then
		put(player, Worlds.Under.start)
		Sessions.notify(player, "The Hollow has you beaten, for now. Go back in, it's still hurt!", HOLLOW)
	end
end

local function fight(player: Player, root: BasePart)
	local gap = root.Position - Worlds.Heart
	local far = Vector3.new(gap.X, 0, gap.Z).Magnitude
	local me = Combat.fighterOf(player)
	local now = boss
	if now and not me and far < Worlds.HeartReach - 4 and gap.Y < 12 and not Sessions.flying(player) then
		local new = Combat.join(player, ARENA, 1, false, playerDown)
		if new and not joined[player] then -- it grows with everyone who takes it on
			joined[player] = true
			Combat.toughen(now, new.damage * HITS_EACH)
			local count, health = 0, 0
			for other in joined do
				local fighter = Combat.fighterOf(other)
				if fighter then
					count += 1
					health += fighter.maxHealth
				end
			end
			now.damage = health / math.max(1, count) * POWER
		end
	elseif me and me.arena == ARENA and far > Worlds.HeartReach + 6 then
		Combat.remove(me)
	end
end

-- Lanterns, chests and the water ----------------------------------------------

local function light(player: Player, session: Sessions.Session, visit: Visit, root: BasePart)
	local now, close = os.clock(), 0
	for number, place in Worlds.Lanterns do
		local gap = root.Position - place
		if Vector3.new(gap.X, 0, gap.Z).Magnitude < LIGHT_REACH and gap.Y < 12 then
			close = number
		end
	end
	if close ~= visit.near then
		visit.near, visit.since = close, now
	end
	if close == 0 or boss or (lit[close] or 0) > now then
		return
	elseif now < restUntil then
		if now > visit.told then
			visit.told = now + 12
			Sessions.notify(player, `The oil is still wet. Try again in {math.ceil(restUntil - now)} seconds`, TEAL)
		end
		return
	elseif now - visit.since < LIGHT_SECONDS then
		return
	end
	lit[close] = now + Config.LanternSeconds
	Sessions.addAura(session, Config.LanternAura)
	Sessions.publish(player)
	local count = showLanterns()
	for other in visits do
		Sessions.notify(other, if count == #Worlds.Lanterns then "Something is moving under the roots..." else `{player.DisplayName} lit a lantern. {count} of {#Worlds.Lanterns}`, TEAL)
	end
	if count == #Worlds.Lanterns then
		wake()
	end
end

local function open(player: Player, session: Sessions.Session, root: BasePart)
	local data, now = session.data, os.time()
	for number, place in Worlds.Chests do
		local gap = root.Position - place
		local key = tostring(number)
		if Vector3.new(gap.X, 0, gap.Z).Magnitude < CHEST_REACH and gap.Y < 8 and now >= (data.underChests[key] or 0) + Config.UnderChestSeconds then
			data.underChests[key] = now
			local roll = math.random()
			if roll < 0.12 then
				Rewards.give(player, session, { pet = Under.pick(session) })
			elseif roll < 0.4 then
				Rewards.give(player, session, { keys = 1 }, true)
			else
				Rewards.give(player, session, { cash = math.random(3, 7) * 100 }, true)
			end
			Sessions.publish(player)
		end
	end
end

local function look(player: Player, visit: Visit)
	local session, root = Sessions.all[player], Sessions.rootOf(player)
	if not session then
		visits[player], joined[player] = nil, nil
		return
	elseif not root then
		return
	elseif not Worlds.isUnder(root.Position) then -- they teleported, or started over
		leave(player, false)
		return
	end
	if root.Position.Y < Worlds.Under.waterline then
		put(player, visit.pad + Vector3.new(0, 1, 0))
		Sessions.notify(player, "The water spits you back out", TEAL)
		return
	end
	local humanoid = (player.Character :: Model):FindFirstChildOfClass("Humanoid")
	if humanoid and humanoid.FloorMaterial ~= Enum.Material.Air and root.Position.Y > 3 then
		visit.pad = root.Position
	end
	light(player, session, visit, root)
	read(player, session, root)
	story(player, session)
	open(player, session, root)
	fight(player, root)
end

Under.choose = choose

function Under.forget(player: Player)
	visits[player], joined[player] = nil, nil
	Wilds.forget(player)
end

function Under.start()
	task.spawn(function()
		while true do
			task.wait(0.15)
			for player, visit in table.clone(visits) do
				look(player, visit)
			end
			if boss and (os.clock() > bossUntil or next(visits) == nil) then
				endFight(false)
			end
			if loaded then
				showLanterns()
			end
		end
	end)
end

return Under
