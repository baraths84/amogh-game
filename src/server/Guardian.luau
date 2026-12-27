--!strict
-- The island bosses. They take turns waking, each on its own island, and everyone on the
-- server fights each one together. An element's boss drops that element's pets. It shows where each attack will land first,
-- so every hit can be dodged. src/client/Guardian.luau draws it.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Bosses = require(Shared:WaitForChild("Bosses"))
local Config = require(Shared:WaitForChild("Config"))
local Zones = require(Shared:WaitForChild("Zones"))
local Combat = require(script.Parent.Combat)
local Rewards = require(script.Parent.Rewards)
local Sessions = require(script.Parent.Sessions)

local ARENA = "Guardian"
local GOLD = Color3.fromRGB(255, 215, 70)
local WAVE_THICK = 2.4
local JUMP_HEIGHT = 4.6 -- your middle has to be this high to clear the shockwave

local zones = Workspace:WaitForChild("Map"):WaitForChild("Zones")
-- Where the boss that's awake, or next to wake, lives
local zone: BasePart, center: Vector3, entrance: CFrame

local function moveTo(who: Bosses.Boss)
	zone = zones:WaitForChild(Bosses.zone(who)) :: BasePart
	center = Vector3.new(zone.Position.X, 0, zone.Position.Z)
	entrance = CFrame.lookAt(center + Vector3.new(30, 4, 0), center + Vector3.new(0, 4, 0))
end
moveTo(Bosses.List[1])

local fxRemote = Sessions.remote("GuardianFx") -- the attack, the places it lands, seconds until then, size
local visitRemote = Sessions.remote("VisitGuardian")

local Guardian = {}
local boss: Combat.Fighter? = nil
local hurry = false
local turn = 1 -- whose turn it is in Bosses.List
local joined: { [Player]: boolean } = {}

local function playerDown(fighter: Combat.Fighter)
	Combat.remove(fighter)
	local player = fighter.player
	if player and player.Character then
		player.Character:PivotTo(entrance)
		Sessions.notify(player, "Knocked out! Jump back in and keep fighting")
	end
end

local function fightersHere(): { Combat.Fighter }
	local list = {}
	for _, fighter in Combat.inArena(ARENA) do
		if fighter.player then
			table.insert(list, fighter)
		end
	end
	return list
end

local function reward(down: Combat.Fighter, who: Bosses.Boss)
	for player in down.helpers do
		local session = Sessions.all[player]
		if session then
			session.data.guardians += 1
			Sessions.addStrength(session, Config.GuardianReward)
			Sessions.addStamina(session, Config.GuardianReward)
			Sessions.addAura(session, Config.GuardianReward)
			local cash = Sessions.winCash(player, Config.GuardianCash)
			local keys = Sessions.earnKeys(player, Config.GuardianKeys)
			Sessions.notify(player, `{who.name} IS BEATEN! +{cash} Ryo, {if keys == 1 then "a key" else `{keys} keys`} and lots of training`, GOLD)
			if who.element then
				Rewards.drop(player, session, who.element :: string)
			end
			Sessions.publish(player)
		end
	end
end

-- Hurts everyone in a circle, the same share of anyone's health
local function strike(from: Combat.Fighter, at: Vector3, radius: number)
	for _, fighter in fightersHere() do
		local flat = Vector3.new(fighter.position.X - at.X, 0, fighter.position.Z - at.Z)
		if flat.Magnitude <= radius then
			Combat.hurt(fighter, from, fighter.maxHealth * Config.GuardianDamage)
		end
	end
end

local function slam(from: Combat.Fighter, places: { Vector3 }, seconds: number, radius: number)
	fxRemote:FireAllClients("Slam", places, seconds, radius)
	task.delay(seconds, function()
		if boss == from then
			for _, place in places do
				strike(from, place, radius)
			end
		end
	end)
end

local function wave(from: Combat.Fighter, seconds: number, speed: number)
	fxRemote:FireAllClients("Wave", { center }, seconds, speed)
	task.delay(seconds, function()
		local hit: { [string]: boolean } = {}
		local started = os.clock()
		local radius = 0
		while boss == from and radius < 46 do
			radius = (os.clock() - started) * speed
			for _, fighter in fightersHere() do
				local flat = Vector3.new(fighter.position.X - center.X, 0, fighter.position.Z - center.Z)
				if not hit[fighter.key] and math.abs(flat.Magnitude - radius) < WAVE_THICK and fighter.position.Y < JUMP_HEIGHT then
					hit[fighter.key] = true
					Combat.hurt(fighter, from, fighter.maxHealth * Config.GuardianDamage)
				end
			end
			task.wait(0.05)
		end
	end)
end

local function attack(from: Combat.Fighter, number: number, who: Bosses.Boss)
	local targets = fightersHere()
	if #targets == 0 then
		return
	end
	local angry = from.health < from.maxHealth / 2
	local slow = who.quick * (if angry then 0.75 else 1)
	local target = targets[math.random(#targets)].position
	local kind = who.attacks[(number - 1) % #who.attacks + 1]
	if kind == "Slam" then
		slam(from, { Vector3.new(target.X, 0, target.Z) }, 1.5 * slow, 11)
	elseif kind == "Wave" then
		wave(from, 1.3 * slow, Config.GuardianWaveSpeed * who.wave)
	else -- boulders: one on each player, and a few more to run between
		local places = {}
		for i, fighter in targets do
			if i <= 6 then
				table.insert(places, Vector3.new(fighter.position.X, 0, fighter.position.Z))
			end
		end
		for _ = 1, if angry then 7 else 4 do
			local angle, out = math.random() * math.pi * 2, 10 + math.random() * 24
			table.insert(places, center + Vector3.new(math.cos(angle) * out, 0, math.sin(angle) * out))
		end
		slam(from, places, 1.8 * slow, 5.5)
	end
end

local function wake()
	local who = Bosses.List[turn]
	moveTo(who)
	local time = Workspace:GetServerTimeNow()
	Workspace:SetAttribute("GuardianUntil", time + Config.GuardianSeconds)
	table.clear(joined)
	local beaten = false
	local guardian = Combat.addBot({
		arena = ARENA,
		team = 2,
		name = who.name,
		home = center + Vector3.new(0, 11, 0),
		minimum = center,
		maximum = center,
		health = Config.GuardianHealth * who.health,
		damage = 10,
		skill = 0,
		kind = "Guardian",
	}, function(down)
		beaten = true
		reward(down, who)
	end)
	boss = guardian
	for player in Sessions.all do
		Sessions.notify(player, `{who.name} IS AWAKE! Press BATTLE to join the fight`, who.color)
	end

	local ends = os.clock() + Config.GuardianSeconds
	local nextAttack, number = os.clock() + 5, 0
	while not beaten and os.clock() < ends do
		task.wait(0.2)
		for player in Sessions.all do
			local root = Sessions.rootOf(player)
			local inside = root ~= nil and Zones.contains(zone.Position, zone.Size, root.Position)
			local fighter = Combat.fighterOf(player)
			if inside and not fighter and not Sessions.flying(player) then
				local new = Combat.join(player, ARENA, 1, false, playerDown)
				if new and not joined[player] then
					-- More fighters, and stronger ones, make a tougher guardian.
					joined[player] = true
					Combat.toughen(guardian, new.damage * Config.GuardianHits * who.health)
				end
			elseif fighter and fighter.arena == ARENA and not inside then
				Combat.remove(fighter)
			end
		end
		if not beaten and os.clock() >= nextAttack then
			number += 1
			attack(guardian, number, who)
			nextAttack = os.clock() + (if guardian.health < guardian.maxHealth / 2 then 2.6 else 3.6)
		end
	end
	boss = nil
	Workspace:SetAttribute("GuardianUntil", nil)
	fxRemote:FireAllClients(if beaten then "Fall" else "Sleep", { center }, 0, 0)
	for _, fighter in Combat.inArena(ARENA) do
		Combat.remove(fighter)
	end
	if not beaten then
		for player in joined do
			if player.Parent == Players then
				Sessions.notify(player, `{who.name} went back to sleep. Get it next time!`, who.color)
			end
		end
	end
end

-- The button in the Battle menu takes you there while it's awake.
visitRemote.OnServerEvent:Connect(function(player: Player)
	local session = Sessions.all[player]
	if boss and session and not session.station and not Combat.fighterOf(player) and Sessions.rootOf(player) then
		(player.Character :: Model):PivotTo(entrance)
	end
end)

-- Skips the wait, for testing: wakes this boss, or whoever is next. Returns
-- false if one is already awake.
function Guardian.wakeNow(id: string?): boolean
	if boss then
		return false
	end
	for i, who in Bosses.List do
		if who.id == id then
			turn = i
			Workspace:SetAttribute("Boss", who.id)
		end
	end
	hurry = true
	return true
end

function Guardian.start()
	task.spawn(function()
		local wait = Config.GuardianFirst
		while true do
			Workspace:SetAttribute("Boss", Bosses.List[turn].id) -- the one asleep in the lair, up next
			Workspace:SetAttribute("GuardianAt", Workspace:GetServerTimeNow() + wait)
			local due = os.clock() + wait
			hurry = false
			while os.clock() < due and not hurry do
				task.wait(0.5)
			end
			local ok, err = pcall(wake)
			if not ok then
				warn("Guardian stopped:", err)
				boss = nil
				Workspace:SetAttribute("GuardianUntil", nil)
				for _, fighter in Combat.inArena(ARENA) do
					Combat.remove(fighter)
				end
			end
			task.wait(6) -- it lies there for a moment before the next one moves in
			turn = turn % #Bosses.List + 1
			wait = if Sessions.event == "Boss" then Config.GuardianEvery / 2 else Config.GuardianEvery
		end
	end)
end

return Guardian
