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
local Fight = require(script.Fight)
local Guide = require(script.Guide)
local Hud = require(script.Hud)
local Meditation = require(script.Meditation)
local Menus = require(script.Menus)
local Popup = require(script.Popup)
local Powers = require(script.Powers)
local Robots = require(script.Robots)

local player = Players.LocalPlayer
local remotes = ReplicatedStorage:WaitForChild("Remotes")
local repRemote = remotes:WaitForChild("Rep") :: RemoteEvent
local sprintRemote = remotes:WaitForChild("Sprint") :: RemoteEvent
local comboRemote = remotes:WaitForChild("Combo") :: RemoteEvent
local rebirthRemote = remotes:WaitForChild("Rebirth") :: RemoteEvent
local noticeRemote = remotes:WaitForChild("Notice") :: RemoteEvent

local map = Workspace:WaitForChild("Map")
local zoneFolder = map:WaitForChild("Zones")
local bagFolder = map:WaitForChild("Bags")

local GOLD = Color3.fromRGB(255, 215, 70)

local hud = Hud.build(player:WaitForChild("PlayerGui"))
hud.playerName.Text = player.DisplayName

local function stat(name: string): number
	return player:GetAttribute(name) :: number? or 0
end

local function root(): BasePart?
	local character = player.Character
	local found = character and character:FindFirstChild("HumanoidRootPart")
	return if found and found:IsA("BasePart") then found else nil
end

-- Rebirth needs two taps, because it resets strength and stamina.
local confirmUntil = 0

local function nextUnlockText(rebirths: number): string
	local parts = {}
	for _, perk in Config.Perks do
		if perk.rebirths == rebirths + 1 then
			table.insert(parts, perk.name)
		end
	end
	for _, arena in Config.Arenas do
		if arena.rebirths == rebirths + 1 then
			table.insert(parts, `{arena.name} ({arena.bonus}x aura)`)
		end
	end
	if #parts == 0 then
		return "Next: 1.5x faster training"
	end
	return "Next: 1.5x training, " .. table.concat(parts, ", ")
end

local function refresh()
	if not player:GetAttribute("Loaded") then
		hud.level.Text = "Loading your progress..."
		return
	end
	local strength, stamina, aura, rebirths = stat("Strength"), stat("Stamina"), stat("Aura"), stat("Rebirths")
	local need = Stats.rebirthNeed(rebirths)

	hud.aura.Text = `{(Stats.auraTier(aura)).name} • {Stats.format(aura)} Aura`
	hud.aura.TextColor3 = Stats.auraColor(aura, player:GetAttribute("Style") :: string? or "")
	hud.level.Text = `Level {stat("Level")}`
	hud.cash.Text = `${Stats.format(stat("Cash"))}`

	hud.strengthText.Text = `Strength  {Stats.format(strength)}`
	hud.strengthFill.Size = UDim2.fromScale(math.clamp(strength / need, 0, 1), 1)
	hud.staminaText.Text =
		`Stamina  {Stats.format(stamina)}   •   Energy {math.floor(stat("Energy"))} / {math.floor(stat("MaxEnergy"))}`
	hud.staminaFill.Size = UDim2.fromScale(math.clamp(stat("Energy") / math.max(1, stat("MaxEnergy")), 0, 1), 1)

	hud.rebirthInfo.Text = `Rebirths: {rebirths}  ({string.format("%.2f", Stats.multiplier(rebirths))}x)\n`
		.. `Strength {Stats.format(math.min(strength, need))} / {Stats.format(need)}\n`
		.. `Stamina {Stats.format(math.min(stamina, need))} / {Stats.format(need)}`
	hud.nextUnlock.Text = nextUnlockText(rebirths)
	local ready = Stats.canRebirth(strength, stamina, rebirths)
	hud.rebirthButton.BackgroundTransparency = if ready then 0 else 0.6
	hud.rebirthButton.Text = if not ready
		then "REBIRTH"
		elseif os.clock() < confirmUntil then "TAP AGAIN"
		else "REBIRTH!"

	hud.healthFill.Size = UDim2.fromScale(math.clamp(stat("Health") / math.max(1, stat("MaxHealth")), 0, 1), 1)
	hud.healthText.Text = `Health {math.ceil(stat("Health"))} / {math.floor(stat("MaxHealth"))}`
	local queue = player:GetAttribute("Queue")
	hud.battle.Text = if queue then `FINDING {queue}...` else "BATTLE"
	hud.battle.TextSize = if queue then 15 else 20
end

player.AttributeChanged:Connect(refresh)
refresh()
Menus.build(hud.gui)
Fight.start()
Robots.start()
Meditation.start()
Powers.start()

hud.battle.Activated:Connect(function()
	Menus.toggle("Battle")
end)
hud.shop.Activated:Connect(function()
	Menus.toggle("Shop")
end)
hud.rewards.Activated:Connect(function()
	Menus.toggle("Rewards")
end)
hud.invite.Activated:Connect(Menus.invite)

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
	if math.floor(aura) > math.floor(before) and head and head:IsA("BasePart") then
		Popup.over(head, `+{Stats.format(math.floor(aura) - math.floor(before))} AURA`, tier.color)
	end
end)

local COMBO_TEXT: { [string]: { text: string, color: Color3 } } = {
	Perfect = { text = "PERFECT!", color = GOLD },
	Miss = { text = "OFF BEAT", color = Color3.fromRGB(190, 195, 210) },
	Dodge = { text = "DODGE!", color = Color3.fromRGB(90, 255, 160) },
	Hit = { text = "OUCH!", color = Color3.fromRGB(255, 90, 80) },
}
comboRemote.OnClientEvent:Connect(function(kind: string)
	local info = COMBO_TEXT[kind]
	local here = root()
	if info and here then
		Popup.over(here, info.text, info.color)
	end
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

-- Punching bags swing on your own screen only.
local swinging: { [BasePart]: boolean } = {}
local function swingNearestBag()
	local here = root()
	if not here then
		return
	end
	local nearest: BasePart? = nil
	local best = 14
	for _, bag in bagFolder:GetChildren() do
		if bag:IsA("BasePart") then
			local distance = (bag.Position - here.Position).Magnitude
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
	local away = Vector3.new(bag.Position.X - here.Position.X, 0, bag.Position.Z - here.Position.Z)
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

-- The main action: blast when fighting, hit the bags in the gym
local zone: string? = nil
local holding = false
local lastRep = 0
local function act(tapped: boolean)
	if Fight.active() then
		Fight.blast()
	elseif zone == "Strength" and (tapped or os.clock() - lastRep >= Config.RepInterval * 0.9) then
		lastRep = os.clock()
		repRemote:FireServer(if tapped then Workspace:GetServerTimeNow() else nil)
		swingNearestBag()
	end
end
local function setHolding(value: boolean)
	holding = value
	if value then
		act(true)
	end
end

local function isPress(input: InputObject): boolean
	return input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch
end

hud.action.InputBegan:Connect(function(input)
	if isPress(input) then
		setHolding(true)
	end
end)
hud.burst.Activated:Connect(Fight.burst)
hud.shield.Activated:Connect(Fight.shield)
hud.dash.Activated:Connect(Powers.dash)

local touchSprint = false
hud.sprint.Activated:Connect(function()
	touchSprint = not touchSprint
	hud.sprint.Text = if touchSprint then "WALK" else "SPRINT"
	sprintRemote:FireServer(touchSprint)
end)

UserInputService.InputBegan:Connect(function(input, handledByUi)
	if handledByUi then
		return
	end
	local key = input.KeyCode
	if input.UserInputType == Enum.UserInputType.MouseButton1 or key == Enum.KeyCode.ButtonR2 then
		setHolding(true)
	elseif key == Enum.KeyCode.LeftShift or key == Enum.KeyCode.ButtonL3 then
		sprintRemote:FireServer(true)
	elseif key == Enum.KeyCode.Q or key == Enum.KeyCode.ButtonB then
		Powers.dash()
	elseif key == Enum.KeyCode.E or key == Enum.KeyCode.ButtonY then
		Fight.burst()
	elseif key == Enum.KeyCode.F or key == Enum.KeyCode.ButtonX then
		Fight.shield()
	end
end)
UserInputService.InputEnded:Connect(function(input)
	if isPress(input) or input.KeyCode == Enum.KeyCode.ButtonR2 then
		setHolding(false)
	elseif input.KeyCode == Enum.KeyCode.LeftShift or input.KeyCode == Enum.KeyCode.ButtonL3 then
		sprintRemote:FireServer(false)
	end
end)
UserInputService.WindowFocusReleased:Connect(function()
	setHolding(false)
	if not touchSprint then
		sprintRemote:FireServer(false)
	end
end)

local function hintFor(place: string?): string
	if place == "Strength" then
		return "Tap when the gold outline meets the button. A full combo pays 3x"
	elseif place == "Stamina" then
		return "Dodge the robots. A full combo pays 3x"
	elseif place == "Brawl" then
		return "Beat robots to train all 3 stats at once"
	end
	for _, arena in Config.Arenas do
		if arena.zone == place then
			return `{arena.name}: stand still to meditate for {arena.bonus}x aura`
		end
	end
	return ""
end

-- Bonuses that are running right now, in one line
local function statusText(): string
	local parts = {}
	local storm = (Workspace:GetAttribute("StormUntil") :: number? or 0) - Workspace:GetServerTimeNow()
	if storm > 0 then
		table.insert(parts, `AURA STORM 2x aura {math.ceil(storm)}s`)
	end
	local boost = stat("BoostUntil") - os.time()
	if boost > 0 then
		table.insert(parts, `2x BOOST {boost // 60}:{string.format("%02d", boost % 60)}`)
	end
	if stat("Friends") > 0 then
		table.insert(parts, `FRIENDS +{math.floor(math.min(Config.MaxFriendBonus, stat("Friends") * Config.FriendBonus) * 100 + 0.5)}%`)
	end
	return table.concat(parts, "   •   ")
end

local nextSlow = 0
while true do
	local here = root()
	zone = if here then Zones.at(zoneFolder, here.Position) else nil
	local fighting = Fight.active()
	local gym = zone == "Strength" and not fighting

	hud.action.Visible = gym or fighting
	hud.action.Text = if fighting then "BLAST" else "HIT"
	hud.beat.Visible = gym
	if gym then
		-- 0 exactly on the beat, counting up to 1 just before the next one
		local phase = Workspace:GetServerTimeNow() / Config.BeatSeconds % 1
		local grow = 1 + (1 - phase) * 0.7
		hud.beat.Size = UDim2.fromOffset(190 * grow, 60 * grow)
	end

	hud.health.Visible = fighting
	hud.burst.Visible = fighting
	hud.shield.Visible = fighting
	if fighting then
		local charge = math.floor(stat("Charge"))
		hud.burst.Text = if charge >= 100 then "BURST! (E)" else `BURST {charge}%`
		hud.burst.BackgroundTransparency = if charge >= 100 then 0 else 0.5
		local wait = Fight.shieldWait()
		hud.shield.Text = if wait > 0 then `SHIELD {math.ceil(wait)}s` else "SHIELD (F)"
		hud.shield.BackgroundTransparency = if wait > 0 then 0.5 else 0
	end

	local combo = if gym then stat("StrengthCombo") elseif zone == "Stamina" then stat("StaminaCombo") else 0
	local training = gym or zone == "Stamina"
	hud.combo.Text = if not training
		then ""
		elseif combo > 0 then `COMBO {combo}  •  {string.format("%.1f", Stats.training(combo))}x`
		else `{Config.TrainingBonus}x`

	Fight.updateShields()
	if holding or (gym and player:GetAttribute("AutoTrain") == true) then
		act(false)
	end

	if os.clock() >= nextSlow then
		nextSlow = os.clock() + 0.25
		local guide = Guide.update()
		hud.hint.Text = if fighting then "" else hintFor(zone)
		hud.status.Text = guide or statusText()
		hud.status.TextColor3 = if guide then GOLD else Color3.new(1, 1, 1)
		hud.sprint.Visible = UserInputService.TouchEnabled
		hud.dash.Visible = UserInputService.TouchEnabled and Powers.canDash()
		hud.rewards.Text = if Menus.giftReady() then "OPEN GIFT!" else "REWARDS"
		Menus.refresh()
	end
	task.wait(0.03)
end
