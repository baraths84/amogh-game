--!strict
-- Reads the player's input and keeps the on-screen display up to date.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Stats = require(Shared:WaitForChild("Stats"))
local Zones = require(Shared:WaitForChild("Zones"))
local Hud = require(script.Hud)
local Meditation = require(script.Meditation)

local player = Players.LocalPlayer
local remotes = ReplicatedStorage:WaitForChild("Remotes")
local repRemote = remotes:WaitForChild("Rep") :: RemoteEvent
local sprintRemote = remotes:WaitForChild("Sprint") :: RemoteEvent
local rebirthRemote = remotes:WaitForChild("Rebirth") :: RemoteEvent
local noticeRemote = remotes:WaitForChild("Notice") :: RemoteEvent

local map = Workspace:WaitForChild("Map")
local zoneFolder = map:WaitForChild("Zones")
local bagFolder = map:WaitForChild("Bags")

local hud = Hud.build(player:WaitForChild("PlayerGui"))
hud.playerName.Text = player.DisplayName

local HINTS: { [string]: string } = {
	Strength = "Hold click or TRAIN to build strength",
	Stamina = "Keep running to build stamina",
	Aura = "Stand still to meditate for 2x aura",
}

local function stat(name: string): number
	return player:GetAttribute(name) :: number? or 0
end

-- Rebirth needs two taps, because it resets strength and stamina.
local confirmUntil = 0

local function refresh()
	if not player:GetAttribute("Loaded") then
		hud.level.Text = "Loading your progress..."
		return
	end
	local strength, stamina, aura, rebirths = stat("Strength"), stat("Stamina"), stat("Aura"), stat("Rebirths")
	local need = Stats.rebirthNeed(rebirths)
	local tier = Stats.auraTier(aura)

	hud.aura.Text = `{tier.name} • {Stats.format(aura)} Aura`
	hud.aura.TextColor3 = tier.color
	hud.level.Text = `Level {stat("Level")}`

	hud.strengthText.Text = `Strength  {Stats.format(strength)}`
	hud.strengthFill.Size = UDim2.fromScale(math.clamp(strength / need, 0, 1), 1)
	hud.staminaText.Text = `Stamina  {Stats.format(stamina)}   •   Energy {math.floor(stat("Energy"))} / {math.floor(stat("MaxEnergy"))}`
	hud.staminaFill.Size = UDim2.fromScale(math.clamp(stat("Energy") / math.max(1, stat("MaxEnergy")), 0, 1), 1)

	hud.rebirthInfo.Text = `Rebirths: {rebirths}  ({string.format("%.2f", Stats.multiplier(rebirths))}x)\n`
		.. `Strength {Stats.format(math.min(strength, need))} / {Stats.format(need)}\n`
		.. `Stamina {Stats.format(math.min(stamina, need))} / {Stats.format(need)}`
	local ready = Stats.canRebirth(strength, stamina, rebirths)
	hud.rebirthButton.BackgroundTransparency = if ready then 0 else 0.6
	hud.rebirthButton.Text = if not ready
		then "REBIRTH"
		elseif os.clock() < confirmUntil then "TAP AGAIN"
		else "REBIRTH!"
end

player.AttributeChanged:Connect(refresh)
refresh()
Meditation.start()

hud.rebirthButton.Activated:Connect(function()
	if not Stats.canRebirth(stat("Strength"), stat("Stamina"), stat("Rebirths")) then
		return
	end
	if os.clock() < confirmUntil then
		confirmUntil = 0
		rebirthRemote:FireServer()
	else
		confirmUntil = os.clock() + 3
		task.delay(3.1, refresh)
	end
	refresh()
end)

local noticeId = 0
local function notify(message: string, color: Color3?)
	noticeId += 1
	local id = noticeId
	hud.notice.Text = message
	hud.notice.TextColor3 = color or Color3.new(1, 1, 1)
	task.delay(5, function()
		if id == noticeId then
			hud.notice.Text = ""
		end
	end)
end
noticeRemote.OnClientEvent:Connect(notify)

-- "+2 AURA" floats up over your head as you earn it
local lastAura: number? = nil
player:GetAttributeChangedSignal("Aura"):Connect(function()
	local aura = stat("Aura")
	local before = lastAura
	lastAura = aura
	if not before or aura <= before then
		return
	end
	local tier = Stats.auraTier(aura)
	if tier ~= Stats.auraTier(before) then
		notify(`AURA UP! You reached {string.upper(tier.name)}`, tier.color)
	end

	local head = player.Character and player.Character:FindFirstChild("Head")
	if math.floor(aura) == math.floor(before) or not head or not head:IsA("BasePart") then
		return
	end
	local popup, text = Hud.popup(`+{Stats.format(math.max(1, math.floor(aura) - math.floor(before)))} AURA`, tier.color)
	popup.StudsOffset = Vector3.new((math.random() - 0.5) * 5, 1, 0)
	popup.Adornee = head
	popup.Parent = hud.gui.Parent
	local rise = TweenInfo.new(1.1, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	TweenService:Create(popup, rise, { StudsOffset = popup.StudsOffset + Vector3.new(0, 4, 0) }):Play()
	TweenService:Create(text, rise, { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
	task.delay(1.2, function()
		popup:Destroy()
	end)
end)

-- Fit phones and big monitors
local function resize()
	local camera = Workspace.CurrentCamera
	if camera then
		local view = camera.ViewportSize
		hud.scale.Scale = math.clamp(math.min(view.X / 1280, view.Y / 720), 0.55, 1.3)
	end
end
if Workspace.CurrentCamera then
	Workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(resize)
end
resize()

-- Which area am I in?
local zone: Zones.Kind? = nil
local function position(): Vector3?
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	return if root and root:IsA("BasePart") then root.Position else nil
end

-- Punching bags swing on your own screen only.
local swinging: { [BasePart]: boolean } = {}
local function swingNearestBag()
	local here = position()
	if not here then
		return
	end
	local nearest: BasePart? = nil
	local best = 14
	for _, bag in bagFolder:GetChildren() do
		if bag:IsA("BasePart") then
			local distance = (bag.Position - here).Magnitude
			if distance < best then
				nearest, best = bag, distance
			end
		end
	end
	if not nearest or swinging[nearest] then
		return
	end
	local bag = nearest
	swinging[bag] = true
	local away = Vector3.new(bag.Position.X - here.X, 0, bag.Position.Z - here.Z)
	local push = if away.Magnitude > 0.1 then away.Unit * 0.8 else Vector3.zero
	local swing = TweenService:Create(
		bag,
		TweenInfo.new(0.09, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, 0, true),
		{ Position = bag.Position + push }
	)
	swing.Completed:Once(function()
		swinging[bag] = nil
	end)
	swing:Play()
end

-- Training strength
local holding = false
local lastRep = 0
local function tryRep()
	if zone == "Strength" and os.clock() - lastRep >= Config.RepInterval * 0.9 then
		lastRep = os.clock()
		repRemote:FireServer()
		swingNearestBag()
	end
end
local function setHolding(value: boolean)
	holding = value
	if value then
		tryRep()
	end
end

local function isPress(input: InputObject): boolean
	return input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch
end

hud.trainButton.InputBegan:Connect(function(input)
	if isPress(input) then
		setHolding(true)
	end
end)

local function setSprint(value: boolean)
	sprintRemote:FireServer(value)
end

local touchSprint = false
hud.sprintButton.Activated:Connect(function()
	touchSprint = not touchSprint
	hud.sprintButton.Text = if touchSprint then "WALK" else "SPRINT"
	setSprint(touchSprint)
end)
hud.sprintButton.Visible = UserInputService.TouchEnabled

UserInputService.InputBegan:Connect(function(input, handledByUi)
	if handledByUi then
		return
	end
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.KeyCode == Enum.KeyCode.ButtonR2 then
		setHolding(true)
	elseif input.KeyCode == Enum.KeyCode.LeftShift or input.KeyCode == Enum.KeyCode.ButtonL3 then
		setSprint(true)
	end
end)
UserInputService.InputEnded:Connect(function(input)
	if isPress(input) or input.KeyCode == Enum.KeyCode.ButtonR2 then
		setHolding(false)
	elseif input.KeyCode == Enum.KeyCode.LeftShift or input.KeyCode == Enum.KeyCode.ButtonL3 then
		setSprint(false)
	end
end)
UserInputService.WindowFocusReleased:Connect(function()
	setHolding(false)
	if not touchSprint then
		setSprint(false)
	end
end)

while true do
	local here = position()
	zone = if here then Zones.at(zoneFolder, here) else nil
	hud.hint.Text = if zone then HINTS[zone] else ""
	hud.trainButton.Visible = zone == "Strength"
	if holding then
		tryRep()
	end
	task.wait(0.05)
end
