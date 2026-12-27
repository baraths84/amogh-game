--!strict
-- Stamina and aura training, combos, and sprinting. Strength is in Gym.luau.
-- The server decides every gain, so players can't cheat their numbers.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Stats = require(Shared:WaitForChild("Stats"))
local Track = require(Shared:WaitForChild("Track"))
local Zones = require(Shared:WaitForChild("Zones"))
local Combat = require(script.Parent.Combat)
local Missions = require(script.Parent.Missions)
local Season = require(script.Parent.Season)
local Story = require(script.Parent.Story)
local Sessions = require(script.Parent.Sessions)

type Session = Sessions.Session

local map = Workspace:WaitForChild("Map")
local zoneFolder = map:WaitForChild("Zones")
local sprintRemote = Sessions.remote("Sprint")
local comboRemote = Sessions.remote("Combo") -- tells the player "Dodge" or "Hit"

sprintRemote.OnServerEvent:Connect(function(player: Player, wants: unknown)
	local session = Sessions.all[player]
	if session then
		session.wantsSprint = wants == true
	end
end)

-- Standing still on the AFK island earns a little of everything, even before
-- your aura is awake.
local function rest(session: Session, elapsed: number)
	local data = session.data
	local strength, stamina, aura = data.strength, data.stamina, data.aura
	Sessions.addStrength(session, Config.AfkPerSecond * elapsed)
	Sessions.addStamina(session, Config.AfkPerSecond * elapsed)
	Sessions.addAura(session, Config.AuraPerSecond * elapsed)
	local total = session.afk or { seconds = 0, strength = 0, stamina = 0, aura = 0 }
	total.seconds += elapsed
	total.strength += data.strength - strength
	total.stamina += data.stamina - stamina
	total.aura += data.aura - aura
	session.afk = total
end

local function crownOf(): BasePart?
	local tree = map:FindFirstChild("SpiritTree")
	local crown = tree and tree:FindFirstChild("TreeCrown")
	return if crown and crown:IsA("BasePart") then crown else nil
end

local function train(player: Player, session: Session, elapsed: number)
	session.data.timePlayed += elapsed
	Missions.update(player, session)
	Story.update(player, session)
	Season.update(player, session)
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
		and not session.station
		and session.flyUntil == 0
		and not Combat.fighterOf(player)
	player:SetAttribute("Meditating", meditating)

	if now - session.strengthComboAt > Config.StrengthComboSeconds then
		session.strengthCombo = 0
	end
	local zone = Zones.at(zoneFolder, position)
	if zone ~= "Stamina" or now - session.staminaComboAt > Config.StaminaComboSeconds then
		session.staminaCombo = 0
	end

	-- Your first visit to an aura place wakes your aura up. It's saved, so this happens once.
	if session.data.awake == 0 and Stats.givesAura(zone, session.data.rebirths) then
		session.data.awake = 1
		Sessions.notify(player, "YOUR AURA IS AWAKE! Now you can meditate anywhere", Color3.fromRGB(120, 230, 220))
	elseif session.data.awake == 0 and meditating and zone ~= "Afk" and not session.toldAsleep and session.data.tutorial == 1 then
		session.toldAsleep = true
		Sessions.notify(player, "Visit the Aura Plaza to wake up your aura", Color3.fromRGB(120, 230, 220))
	end

	-- Reaching the lookout in the Spirit Tree doubles everything you earn for a few seconds.
	-- Come back down before you can do it again.
	local crown = crownOf()
	if crown then
		local away = position - crown.Position
		local up = away.Y > 0 and away.Y < 8 and Vector3.new(away.X, 0, away.Z).Magnitude < 8
		if up and not session.onTree and session.flyUntil == 0 and now >= session.treeReady then
			session.onTree = true
			session.treeUntil = now + Config.TreeSeconds
			session.treeReady = now + Config.TreeCooldown
			player:SetAttribute("TreeUntil", Workspace:GetServerTimeNow() + Config.TreeSeconds)
			Sessions.notify(player, `TOP OF THE TREE! 2x everything for {Config.TreeSeconds} seconds`, Color3.fromRGB(255, 214, 120))
		elseif away.Y < -12 then
			session.onTree = false
		end
	end

	if zone ~= "Afk" then
		session.afk = nil
	end
	session.data.afk = if session.afk then 1 else 0

	if zone == "Stamina" and session.flyUntil == 0 and session.speed > Config.WalkSpeed * 0.5 then
		local sprinting = session.speed > (Config.WalkSpeed + Config.SprintSpeed) / 2
		local rate = if sprinting then Config.StaminaSprinting else Config.StaminaWalking
		Sessions.addStamina(session, rate * elapsed * Stats.training(session.staminaCombo))
	elseif zone == "Afk" and meditating then
		rest(session, elapsed)
	elseif meditating and session.data.awake == 1 then
		Sessions.addAura(session, Config.AuraPerSecond * elapsed * Stats.arenaBonus(zone, session.data.rebirths))
	end
	Sessions.publish(player)
end

-- Did anyone dodge a lap runner, or run into one?
local function checkRunners(player: Player, session: Session)
	local root = Sessions.rootOf(player)
	if not root or session.flyUntil > 0 or Zones.at(zoneFolder, root.Position) ~= "Stamina" then
		table.clear(session.runnersNear)
		return
	end
	local now, time = os.clock(), Workspace:GetServerTimeNow()
	local here = root.Position
	for i = 1, Config.Track.runners do
		local x, z = Track.runner(i, time)
		local distance = math.sqrt((x - here.X) ^ 2 + (z - here.Z) ^ 2)
		if distance < Config.RunnerHitRadius and here.Y < 6.5 and now > session.safeUntil then
			session.staminaCombo = 0
			session.safeUntil = now + 1.5
			session.slowUntil = now + 0.8
			table.clear(session.runnersNear)
			comboRemote:FireClient(player, "Hit")
			player:SetAttribute("StaminaCombo", 0)
		elseif distance < Config.RunnerNearRadius then
			if now > session.safeUntil then
				session.runnersNear[i] = true
			end
		elseif session.runnersNear[i] then
			session.runnersNear[i] = nil
			if session.speed > Config.WalkSpeed * 0.5 then
				session.staminaCombo += 1
				session.data.dodges += 1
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
		elseif os.clock() < session.cloneUntil then Config.CloneSpeed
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
				checkRunners(player, session)
				updateSprint(player, session, elapsed)
			end
		end
	end)
end

return Training
