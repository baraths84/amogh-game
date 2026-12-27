--!strict
-- Runs the training map: stats, training, sprinting, rebirths and saving.
-- The server decides every gain, so players can't cheat their numbers.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Stats = require(Shared:WaitForChild("Stats"))
local Zones = require(Shared:WaitForChild("Zones"))
local Overhead = require(script.Overhead)
local Saves = require(script.Saves)

local zoneFolder = Workspace:WaitForChild("Map"):WaitForChild("Zones")

local remotes = Instance.new("Folder")
remotes.Name = "Remotes"
local function remote(name: string): RemoteEvent
	local event = Instance.new("RemoteEvent")
	event.Name = name
	event.Parent = remotes
	return event
end
local repRemote = remote("Rep")
local sprintRemote = remote("Sprint")
local rebirthRemote = remote("Rebirth")
local noticeRemote = remote("Notice")
remotes.Parent = ReplicatedStorage

type Session = {
	data: Stats.Data,
	canSave: boolean,
	energy: number,
	wantsSprint: boolean,
	exhausted: boolean,
	repTokens: number,
	lastRep: number,
	lastPosition: Vector3?,
	stillFor: number,
}

local sessions: { [Player]: Session } = {}
local savesInProgress = 0

local function publish(player: Player, session: Session)
	local data = session.data
	player:SetAttribute("Strength", data.strength)
	player:SetAttribute("Stamina", data.stamina)
	player:SetAttribute("Aura", data.aura)
	player:SetAttribute("Rebirths", data.rebirths)
	player:SetAttribute("Level", Stats.level(data.strength, data.stamina))
	player:SetAttribute("MaxEnergy", Stats.maxEnergy(data.stamina))
	player:SetAttribute("Energy", session.energy)
end

local function rootOf(player: Player): BasePart?
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not character or not humanoid or humanoid.Health <= 0 then
		return nil
	end
	return character:FindFirstChild("HumanoidRootPart") :: BasePart?
end

local function onCharacter(player: Player, character: Model)
	local session = sessions[player]
	if session then
		session.lastPosition = nil
		session.stillFor = 0
		session.energy = Stats.maxEnergy(session.data.stamina)
	end
	Overhead.attach(player, character)
end

local function onPlayer(player: Player)
	player.CharacterAdded:Connect(function(character)
		onCharacter(player, character)
	end)
	if player.Character then
		task.spawn(onCharacter, player, player.Character)
	end

	local data, canSave = Saves.load(player.UserId)
	if player.Parent ~= Players then
		-- They left while we were loading, so hand the save back.
		if canSave then
			Saves.save(player.UserId, data, true)
		end
		return
	end

	local session: Session = {
		data = data,
		canSave = canSave,
		energy = Stats.maxEnergy(data.stamina),
		wantsSprint = false,
		exhausted = false,
		repTokens = Config.MaxRepsPerSecond,
		lastRep = os.clock(),
		lastPosition = nil,
		stillFor = 0,
	}
	sessions[player] = session
	publish(player, session)
	player:SetAttribute("Loaded", true)
	if player.Character then
		Overhead.refresh(player.Character, data.aura)
	end
	if not canSave then
		noticeRemote:FireClient(player, "Progress won't be saved this time")
	end
end

local function closeSession(player: Player)
	local session = sessions[player]
	if not session then
		return
	end
	sessions[player] = nil -- so this only ever runs once per player
	if session.canSave then
		savesInProgress += 1
		Saves.save(player.UserId, session.data, true)
		savesInProgress -= 1
	end
end

Players.PlayerAdded:Connect(onPlayer)
for _, player in Players:GetPlayers() do
	task.spawn(onPlayer, player)
end
Players.PlayerRemoving:Connect(closeSession)

game:BindToClose(function()
	for _, player in Players:GetPlayers() do
		task.spawn(closeSession, player)
	end
	local deadline = os.clock() + 25
	while savesInProgress > 0 and os.clock() < deadline do
		task.wait(0.1)
	end
end)

repRemote.OnServerEvent:Connect(function(player: Player)
	local session = sessions[player]
	local root = rootOf(player)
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
	session.data.strength += Config.StrengthPerRep * Stats.multiplier(session.data.rebirths)
	publish(player, session)
end)

sprintRemote.OnServerEvent:Connect(function(player: Player, wants: unknown)
	local session = sessions[player]
	if session then
		session.wantsSprint = wants == true
	end
end)

rebirthRemote.OnServerEvent:Connect(function(player: Player)
	local session = sessions[player]
	if session and Stats.rebirth(session.data) then
		session.energy = Stats.maxEnergy(0)
		publish(player, session)
		noticeRemote:FireClient(
			player,
			`Rebirth {session.data.rebirths}! You now train {string.format("%.2f", Stats.multiplier(session.data.rebirths))}x faster`
		)
	end
end)

-- Stamina and aura training
local TRAIN_STEP = 0.5
local function train(player: Player, session: Session, elapsed: number)
	session.data.timePlayed += elapsed
	local root = rootOf(player)
	if not root then
		session.lastPosition = nil
		session.stillFor = 0
		player:SetAttribute("Meditating", false)
		return
	end
	local position = root.Position
	local last = session.lastPosition
	session.lastPosition = position
	if not last then
		return
	end

	local speed = Vector3.new(position.X - last.X, 0, position.Z - last.Z).Magnitude / elapsed
	local still = (position - last).Magnitude / elapsed < 1
	session.stillFor = if still then session.stillFor + elapsed else 0
	local meditating = session.stillFor >= Config.MeditateAfter
		and os.clock() - session.lastRep >= Config.MeditateAfterRep
	player:SetAttribute("Meditating", meditating)

	local zone = Zones.at(zoneFolder, position)
	local gain = Stats.multiplier(session.data.rebirths) * elapsed
	if zone == "Stamina" and speed > Config.WalkSpeed * 0.5 then
		local sprinting = speed > (Config.WalkSpeed + Config.SprintSpeed) / 2
		local rate = if sprinting then Config.StaminaSprinting else Config.StaminaWalking
		session.data.stamina += rate * gain
		publish(player, session)
	elseif meditating then
		local bonus = if zone == "Aura" then Config.AuraPlazaBonus else 1
		session.data.aura += Config.AuraPerSecond * bonus * gain
		publish(player, session)
		if player.Character then
			Overhead.refresh(player.Character, session.data.aura)
		end
	end
end

task.spawn(function()
	while true do
		local elapsed = task.wait(TRAIN_STEP)
		for player, session in sessions do
			train(player, session, elapsed)
		end
	end
end)

-- Sprinting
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
	humanoid.WalkSpeed = if sprinting then Config.SprintSpeed else Config.WalkSpeed
	player:SetAttribute("Energy", session.energy)
end

task.spawn(function()
	while true do
		local elapsed = task.wait(0.1)
		for player, session in sessions do
			updateSprint(player, session, elapsed)
		end
	end
end)

-- Autosave
task.spawn(function()
	while true do
		task.wait(Config.AutosaveSeconds)
		for player, session in sessions do
			if session.canSave then
				task.spawn(Saves.save, player.UserId, session.data, false)
			end
		end
	end
end)
