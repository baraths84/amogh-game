--!strict
-- Strength, stamina and aura training, combos, and sprinting.
-- The server decides every gain, so players can't cheat their numbers.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Stats = require(Shared:WaitForChild("Stats"))
local Track = require(Shared:WaitForChild("Track"))
local Zones = require(Shared:WaitForChild("Zones"))
local Combat = require(script.Parent.Combat)
local Sessions = require(script.Parent.Sessions)

type Session = Sessions.Session

local zoneFolder = Workspace:WaitForChild("Map"):WaitForChild("Zones")
local repRemote = Sessions.remote("Rep")
local sprintRemote = Sessions.remote("Sprint")
local comboRemote = Sessions.remote("Combo") -- tells the player "Perfect", "Miss", "Dodge" or "Hit"

-- pressedAt is when the player tapped, or nil while they are just holding.
-- It comes from the player's own clock, so lag doesn't ruin their timing.
repRemote.OnServerEvent:Connect(function(player: Player, pressedAt: unknown)
	local session = Sessions.all[player]
	local root = Sessions.rootOf(player)
	if not session or not root or Zones.at(zoneFolder, root.Position) ~= "Strength" then
		return
	end
	local now = os.clock()
	local limit = Config.MaxRepsPerSecond
	session.repTokens = math.min(limit, session.repTokens + (now - session.lastRep) * limit)
	session.lastRep = now
	if session.repTokens < 1 then
		return
	end
	session.repTokens -= 1
	session.stillFor = 0
	player:SetAttribute("Meditating", false)

	local reps = 1
	if type(pressedAt) == "number" and math.abs(pressedAt - Workspace:GetServerTimeNow()) < 0.6 then
		local beat, off = Stats.beat(pressedAt)
		if off <= Config.BeatWindow and beat > session.lastBeat then
			session.lastBeat = beat
			session.strengthCombo += 1
			session.strengthComboAt = now
			reps += Config.PerfectReps
			comboRemote:FireClient(player, "Perfect")
		elseif session.strengthCombo > 0 then
			session.strengthCombo = session.strengthCombo // 2
			comboRemote:FireClient(player, "Miss")
		end
	end
	Sessions.addStrength(session, Config.StrengthPerRep * reps * Stats.training(session.strengthCombo))
	Sessions.publish(player)
end)

sprintRemote.OnServerEvent:Connect(function(player: Player, wants: unknown)
	local session = Sessions.all[player]
	if session then
		session.wantsSprint = wants == true
	end
end)

local function train(player: Player, session: Session, elapsed: number)
	session.data.timePlayed += elapsed
	local root = Sessions.rootOf(player)
	if not root then
		session.lastPosition = nil
		session.stillFor = 0
		session.speed = 0
		player:SetAttribute("Meditating", false)
		return
	end
	local position = root.Position
	local last = session.lastPosition
	session.lastPosition = position
	if not last then
		return
	end

	local now = os.clock()
	session.speed = Vector3.new(position.X - last.X, 0, position.Z - last.Z).Magnitude / elapsed
	local still = (position - last).Magnitude / elapsed < 1
	session.stillFor = if still then session.stillFor + elapsed else 0
	local meditating = session.stillFor >= Config.MeditateAfter
		and now - session.lastRep >= Config.MeditateAfterRep
		and not Combat.fighterOf(player)
	player:SetAttribute("Meditating", meditating)

	if now - session.strengthComboAt > Config.StrengthComboSeconds then
		session.strengthCombo = 0
	end
	local zone = Zones.at(zoneFolder, position)
	if zone ~= "Stamina" or now - session.staminaComboAt > Config.StaminaComboSeconds then
		session.staminaCombo = 0
	end

	if zone == "Stamina" and session.speed > Config.WalkSpeed * 0.5 then
		local sprinting = session.speed > (Config.WalkSpeed + Config.SprintSpeed) / 2
		local rate = if sprinting then Config.StaminaSprinting else Config.StaminaWalking
		Sessions.addStamina(session, rate * elapsed * Stats.training(session.staminaCombo))
	elseif meditating then
		Sessions.addAura(session, Config.AuraPerSecond * elapsed * Stats.arenaBonus(zone, session.data.rebirths))
	end
	Sessions.publish(player)
end

-- Did anyone dodge a lap robot, or run into one?
local function checkRobots(player: Player, session: Session)
	local root = Sessions.rootOf(player)
	if not root or Zones.at(zoneFolder, root.Position) ~= "Stamina" then
		table.clear(session.robotsNear)
		return
	end
	local now, time = os.clock(), Workspace:GetServerTimeNow()
	local here = root.Position
	for i = 1, Config.Track.robots do
		local x, z = Track.robot(i, time)
		local distance = math.sqrt((x - here.X) ^ 2 + (z - here.Z) ^ 2)
		if distance < Config.RobotHitRadius and here.Y < 6.5 and now > session.safeUntil then
			session.staminaCombo = 0
			session.safeUntil = now + 1.5
			session.slowUntil = now + 0.8
			table.clear(session.robotsNear)
			comboRemote:FireClient(player, "Hit")
			player:SetAttribute("StaminaCombo", 0)
		elseif distance < Config.RobotNearRadius then
			if now > session.safeUntil then
				session.robotsNear[i] = true
			end
		elseif session.robotsNear[i] then
			session.robotsNear[i] = nil
			if session.speed > Config.WalkSpeed * 0.5 then
				session.staminaCombo += 1
				session.staminaComboAt = now
				comboRemote:FireClient(player, "Dodge")
				player:SetAttribute("StaminaCombo", session.staminaCombo)
			end
		end
	end
end

local function updateSprint(player: Player, session: Session, elapsed: number)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not humanoid then
		return
	end
	local maxEnergy = Stats.maxEnergy(session.data.stamina)
	local moving = humanoid.MoveDirection.Magnitude > 0.1
	local sprinting = session.wantsSprint and moving and not session.exhausted
	if sprinting then
		session.energy = math.max(0, session.energy - Config.EnergyDrain * elapsed)
		session.exhausted = session.energy <= 0
	else
		session.energy = math.min(maxEnergy, session.energy + Config.EnergyRegen * elapsed)
		if session.energy >= maxEnergy * 0.25 then
			session.exhausted = false
		end
	end
	local fighter = Combat.fighterOf(player)
	humanoid.WalkSpeed = if fighter and fighter.frozen
		then 0
		elseif os.clock() < session.slowUntil then Config.WalkSpeed * 0.4
		elseif sprinting then Config.SprintSpeed
		else Config.WalkSpeed
	player:SetAttribute("Energy", session.energy)
end

local Training = {}

function Training.start()
	task.spawn(function()
		while true do
			local elapsed = task.wait(0.5)
			for player, session in Sessions.all do
				train(player, session, elapsed)
			end
		end
	end)
	task.spawn(function()
		while true do
			local elapsed = task.wait(0.1)
			for player, session in Sessions.all do
				checkRobots(player, session)
				updateSprint(player, session, elapsed)
			end
		end
	end)
end

return Training
