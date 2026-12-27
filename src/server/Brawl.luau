--!strict
-- Bot Battle: walk in and fight. Every bot you help beat trains strength,
-- stamina and aura together, at the normal rate instead of 2x.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Zones = require(Shared:WaitForChild("Zones"))
local BotBrain = require(script.Parent.BotBrain)
local Combat = require(script.Parent.Combat)
local Sessions = require(script.Parent.Sessions)

local ARENA = "Brawl"
local zoneFolder = Workspace:WaitForChild("Map"):WaitForChild("Zones")
local zone = zoneFolder:WaitForChild(ARENA) :: BasePart
local center, size = zone.Position, zone.Size
local minimum = Vector3.new(center.X - size.X / 2 + 6, 0, center.Z - size.Z / 2 + 6)
local maximum = Vector3.new(center.X + size.X / 2 - 6, 0, center.Z + size.Z / 2 - 20)
local ENTRANCE = Vector3.new(center.X, 4, center.Z + size.Z / 2 + 8)

local spawnBot: (slot: number) -> ()

local function botDown(bot: Combat.Fighter)
	local reward = Config.BrawlReward * (if bot.maxHealth >= 200 then 4 else 1)
	for player in bot.helpers do
		local session = Sessions.all[player]
		if session then
			session.data.kos += 1
			Sessions.addStrength(session, reward)
			Sessions.addStamina(session, reward)
			Sessions.addAura(session, reward)
			Sessions.publish(player)
		end
	end
end

function spawnBot(slot: number)
	local big = slot % 4 == 0
	local home = Vector3.new(
		minimum.X + math.random() * (maximum.X - minimum.X),
		3.3,
		minimum.Z + math.random() * (maximum.Z - minimum.Z)
	)
	Combat.addBot({
		arena = ARENA,
		team = 2,
		name = if big then "Brute " .. BotBrain.name() else BotBrain.name(),
		home = home,
		minimum = minimum,
		maximum = maximum,
		health = if big then 220 else 60,
		damage = if big then 10 else 5,
		skill = if big then 0.45 else 0.1 + math.random() * 0.25,
		sight = 42, -- so the whole yard doesn't come at you at once
		big = big,
	}, function(bot)
		botDown(bot)
		Combat.remove(bot)
		task.delay(3, function()
			spawnBot(slot)
		end)
	end)
end

local function playerDown(fighter: Combat.Fighter)
	Combat.remove(fighter)
	local player = fighter.player
	if player and player.Character then
		player.Character:PivotTo(CFrame.new(ENTRANCE))
		Sessions.notify(player, "Knocked out! Walk back in to try again")
	end
end

local Brawl = {}

function Brawl.start()
	for slot = 1, Config.BrawlBots do
		spawnBot(slot)
	end
	task.spawn(function()
		while true do
			task.wait(0.25)
			for player in Sessions.all do
				local root = Sessions.rootOf(player)
				local inside = root ~= nil and Zones.contains(center, size, root.Position)
				local fighter = Combat.fighterOf(player)
				if inside and not fighter then
					Combat.join(player, ARENA, 1, false, playerDown)
				elseif fighter and fighter.arena == ARENA and not inside then
					Combat.remove(fighter)
				end
			end
		end
	end)
end

return Brawl
