--!strict
-- Stoneheart, the island guardian. It wakes every fifteen minutes, and everyone
-- on the server fights it together. It shows where each attack will land first,
-- so every hit can be dodged. src/client/Guardian.luau draws it.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Zones = require(Shared:WaitForChild("Zones"))
local Combat = require(script.Parent.Combat)
local Sessions = require(script.Parent.Sessions)

local ARENA = "Guardian"
local GOLD, STONE = Color3.fromRGB(255, 215, 70), Color3.fromRGB(255, 190, 120)
local WAVE_THICK = 2.4
local JUMP_HEIGHT = 4.6 -- your middle has to be this high to clear the shockwave

local zone = Workspace:WaitForChild("Map"):WaitForChild("Zones"):WaitForChild(ARENA) :: BasePart
local center = Vector3.new(zone.Position.X, 0, zone.Position.Z)
local ENTRANCE = CFrame.lookAt(center + Vector3.new(34, 4, 0), center + Vector3.new(0, 4, 0))

local fxRemote = Sessions.remote("GuardianFx") -- the attack, the places it lands, seconds until then, size
local visitRemote = Sessions.remote("VisitGuardian")

local Guardian = {}
local boss: Combat.Fighter? = nil
local hurry = false
local joined: { [Player]: boolean } = {}

local function playerDown(fighter: Combat.Fighter)
	Combat.remove(fighter)
	local player = fighter.player
	if player and player.Character then
		player.Character:PivotTo(ENTRANCE)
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

local function reward(down: Combat.Fighter)
	for player in down.helpers do
		local session = Sessions.all[player]
		if session then
			session.data.guardians += 1
			Sessions.addStrength(session, Config.GuardianReward)
			Sessions.addStamina(session, Config.GuardianReward)
			Sessions.addAura(session, Config.GuardianReward)
			local cash = Sessions.winCash(player, Config.GuardianCash)
			Sessions.notify(player, `STONEHEART IS BEATEN! +{cash} Ryo and lots of training`, GOLD)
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

local function wave(from: Combat.Fighter, seconds: number)
	fxRemote:FireAllClients("Wave", { center }, seconds, Config.GuardianWaveSpeed)
	task.delay(seconds, function()
		local hit: { [string]: boolean } = {}
		local started = os.clock()
		local radius = 0
		while boss == from and radius < 46 do
			radius = (os.clock() - started) * Config.GuardianWaveSpeed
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

local function attack(from: Combat.Fighter, number: number)
	local targets = fightersHere()
	if #targets == 0 then
		return
	end
	local angry = from.health < from.maxHealth / 2
	local slow = if angry then 0.75 else 1
	local target = targets[math.random(#targets)].position
	local kind = number % 3
	if kind == 1 then
		slam(from, { Vector3.new(target.X, 0, target.Z) }, 1.5 * slow, 11)
	elseif kind == 2 then
		wave(from, 1.3 * slow)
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
	local time = Workspace:GetServerTimeNow()
	Workspace:SetAttribute("GuardianUntil", time + Config.GuardianSeconds)
	table.clear(joined)
	local beaten = false
	local guardian = Combat.addBot({
		arena = ARENA,
		team = 2,
		name = "STONEHEART",
		home = center + Vector3.new(0, 11, 0),
		minimum = center,
		maximum = center,
		health = Config.GuardianHealth,
		damage = 10,
		skill = 0,
		kind = "Guardian",
	}, function(down)
		beaten = true
		reward(down)
	end)
	boss = guardian
	for player in Sessions.all do
		Sessions.notify(player, "STONEHEART IS AWAKE! Press BATTLE to join the fight", STONE)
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
					Combat.toughen(guardian, new.damage * Config.GuardianHits)
				end
			elseif fighter and fighter.arena == ARENA and not inside then
				Combat.remove(fighter)
			end
		end
		if not beaten and os.clock() >= nextAttack then
			number += 1
			attack(guardian, number)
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
				Sessions.notify(player, "Stoneheart went back to sleep. Get it next time!", STONE)
			end
		end
	end
end

-- The button in the Battle menu takes you there while it's awake.
visitRemote.OnServerEvent:Connect(function(player: Player)
	local session = Sessions.all[player]
	if boss and session and not session.station and not Combat.fighterOf(player) and Sessions.rootOf(player) then
		(player.Character :: Model):PivotTo(ENTRANCE)
	end
end)

-- Skips the wait, for testing. Returns false if it's already awake.
function Guardian.wakeNow(): boolean
	hurry = boss == nil
	return hurry
end

function Guardian.start()
	task.spawn(function()
		local wait = Config.GuardianFirst
		while true do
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
			wait = Config.GuardianEvery
		end
	end)
end

return Guardian
