--!strict
-- Reads the player's input and keeps the on-screen display up to date.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Missions = require(Shared:WaitForChild("Missions"))
local Stats = require(Shared:WaitForChild("Stats"))
local Zones = require(Shared:WaitForChild("Zones"))
local Fight = require(script.Fight)
local Flight = require(script.Flight)
local Forms = require(script.Forms)
local Guardian = require(script.Guardian)
local Guide = require(script.Guide)
local Hud = require(script.Hud)
local Meditation = require(script.Meditation)
local Menus = require(script.Menus)
local Music = require(script.Music)
local Meadow = require(script.Meadow)
local Pets = require(script.Pets)
local Popup = require(script.Popup)
local Powers = require(script.Powers)
local Bots = require(script.Bots)
local Rise = require(script.Rise)
local Speech = require(script.Speech)
local Spirits = require(script.Spirits)
local Ui = require(script.Ui)
local Voice = require(script.Voice)
local Workout = require(script.Workout)

local player = Players.LocalPlayer
local remotes = ReplicatedStorage:WaitForChild("Remotes")
local sprintRemote = remotes:WaitForChild("Sprint") :: RemoteEvent
local comboRemote = remotes:WaitForChild("Combo") :: RemoteEvent
local noticeRemote = remotes:WaitForChild("Notice") :: RemoteEvent

local map = Workspace:WaitForChild("Map")
local zoneFolder = map:WaitForChild("Zones")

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

local function refresh()
	if not player:GetAttribute("Loaded") then
		hud.setLevel("LOADING")
		return
	end
	local strength, stamina, aura, rebirths = stat("Strength"), stat("Stamina"), stat("Aura"), stat("Rebirths")
	local need = Stats.rebirthNeed(rebirths)

	hud.setAura(`{Stats.format(aura)} AURA`)
	hud.auraRim.Color = Stats.auraColor(aura, player:GetAttribute("Style") :: string? or "")
	hud.setLevel(`LEVEL {stat("Level")}`)
	hud.levelFill.Size = UDim2.fromScale(Stats.levelProgress(strength, stamina), 1)
	hud.cash.Text = `{Stats.format(stat("Cash"))} Ryo`

	hud.strengthText.Text = `STRENGTH  {Stats.format(strength)} / {Stats.format(need)}`
	hud.strengthFill.Size = UDim2.fromScale(math.clamp(strength / need, 0, 1), 1)
	hud.staminaText.Text = `STAMINA  {Stats.format(stamina)} / {Stats.format(need)}`
	hud.staminaFill.Size = UDim2.fromScale(math.clamp(stamina / need, 0, 1), 1)
	local energy = math.clamp(stat("Energy") / math.max(1, stat("MaxEnergy")), 0, 1)
	hud.energyFill.Size = UDim2.new(energy, -10 * energy, 0, 4)
	local ready = Stats.canRebirth(strength, stamina, rebirths)
	hud.rebirth.BackgroundColor3 = if ready then Ui.Gold else Ui.Panel
	hud.rebirth.TextColor3 = if ready then Ui.Panel else Ui.White

	hud.healthFill.Size = UDim2.fromScale(math.clamp(stat("Health") / math.max(1, stat("MaxHealth")), 0, 1), 1)
	hud.healthText.Text = `HEALTH  {math.ceil(stat("Health"))} / {math.ceil(stat("MaxHealth"))}`
	local queue = player:GetAttribute("Queue")
	hud.queue.Text = if queue then `FINDING {queue}...` else ""
end

player.AttributeChanged:Connect(refresh)
refresh()
Menus.build(hud.gui, Guide.tour)
Fight.start()
Bots.start()
Meditation.start()
Forms.start()
Rise.start(hud.top)
Pets.start()
Meadow.start()
Guardian.start()
Spirits.start()
Powers.start()
Flight.start()
Speech.start(hud.gui)
Music.start()
Workout.start(hud.gui, hud.menus)
Guide.start(hud.left, function()
	Menus.open("Missions")
end)

hud.battle.Activated:Connect(function()
	Menus.toggle("Battle")
end)
hud.shop.Activated:Connect(function()
	Menus.toggle("Shop")
end)
hud.rebirth.Activated:Connect(function()
	Menus.toggle("Rebirth")
end)
hud.music.Activated:Connect(function()
	hud.music.TextTransparency = if Music.toggle() then 0 else 0.7
end)

hud.voice.Activated:Connect(function()
	hud.voice.TextTransparency = if Voice.toggle() then 0 else 0.7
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

-- Roblox disconnects anyone idle for 20 minutes. Progress saves when you leave.
player.Idled:Connect(function(seconds: number)
	if seconds >= Config.IdleWarning then
		notify("Roblox ends idle visits soon. Your progress is saved, and you keep earning while away", GOLD)
	end
end)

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
		notify("AURA UP! Your aura just got stronger", tier.color)
	end
	if before < Config.FormAura and aura >= Config.FormAura then
		notify(`NEW POWER: {Forms.name()} FORM! {if UserInputService.TouchEnabled then "Tap FORM" else "Press T"} to power up`, Ui.Gold)
	end
	if before < Config.DoubleJumpAura and aura >= Config.DoubleJumpAura then
		notify("DOUBLE JUMP! Jump again while you're in the air", Ui.Gold)
	end
	if before < Config.FlyAura and aura >= Config.FlyAura then
		notify(if UserInputService.TouchEnabled then "YOU CAN FLY! Tap the FLY button" else "YOU CAN FLY! Press R to take off", Ui.Gold)
	end
	local head = player.Character and player.Character:FindFirstChild("Head")
	if math.floor(aura) > math.floor(before) and head and head:IsA("BasePart") then
		Popup.over(head, `+{Stats.format(math.floor(aura) - math.floor(before))} AURA`, tier.color)
	end
end)

local COMBO_TEXT: { [string]: { text: string, color: Color3 } } = {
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

-- The main action: blast when fighting, and pop a bubble in the gym with a
-- controller. A mouse or finger has to hit the bubble itself.
local zone: string? = nil
local holding = false
local function setHolding(value: boolean)
	holding = value
	if value and Fight.active() then
		Fight.blast()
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
hud.fly.Activated:Connect(Flight.toggle)
hud.form.Activated:Connect(Forms.use)
hud.stop.Activated:Connect(Workout.leave)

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
		if key == Enum.KeyCode.ButtonR2 then
			Workout.popOldest()
		end
		setHolding(true)
	elseif key == Enum.KeyCode.LeftShift or key == Enum.KeyCode.ButtonL3 then
		sprintRemote:FireServer(true)
	elseif key == Enum.KeyCode.Q or key == Enum.KeyCode.ButtonB then
		Powers.dash()
	elseif key == Enum.KeyCode.R or key == Enum.KeyCode.DPadUp then
		Flight.toggle()
	elseif key == Enum.KeyCode.T or key == Enum.KeyCode.DPadDown then
		Forms.use()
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
		return "Stand on a mat to work out. A full combo pays 3x"
	elseif place == "Stamina" then
		return "Dodge the runners. A full combo pays 3x"
	elseif place == "Brawl" then
		return "Beat fighters to train all 3 stats at once"
	elseif place == "Guardian" then
		return "Stoneheart is asleep. Press BATTLE to see when it wakes"
	elseif place == "Afk" then
		if not player:GetAttribute("AfkSeconds") then
			return "Stand still to earn while you're away"
		end
		return `+{Stats.format(stat("AfkStrength"))} strength   +{Stats.format(stat("AfkStamina"))} stamina   +{Stats.format(stat("AfkAura"))} aura`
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
	local guardian = (Workspace:GetAttribute("GuardianUntil") :: number? or 0) - Workspace:GetServerTimeNow()
	if guardian > 0 then
		table.insert(parts, `STONEHEART AWAKE {math.floor(guardian / 60)}:{string.format("%02d", math.floor(guardian % 60))}`)
	end
	local boost = stat("BoostUntil") - os.time()
	if boost > 0 then
		table.insert(parts, `2x BOOST {boost // 60}:{string.format("%02d", boost % 60)}`)
	end
	if stat("Friends") > 0 then
		table.insert(parts, `FRIENDS +{math.floor(math.min(Config.MaxFriendBonus, stat("Friends") * Config.FriendBonus) * 100 + 0.5)}%`)
	end
	if player:GetAttribute("MissionsDone") and stat("MissionsDone") < Missions.Count then
		table.insert(parts, `MISSIONS {stat("MissionsDone")}/{Missions.Count}`)
	end
	return table.concat(parts, "   •   ")
end

local nextSlow = 0
local toldReady, wasFighting = false, false
while true do
	local here = root()
	zone = if here then Zones.at(zoneFolder, here.Position) else nil
	local fighting = Fight.active()
	local gym = Workout.active() and not fighting

	hud.action.Visible = fighting
	hud.action.Text = "BLAST"
	hud.stop.Visible = gym
	hud.health.Visible = fighting
	hud.left.Visible = not fighting and not gym
	hud.rebirth.Visible = not fighting and not gym
	if fighting and not wasFighting then
		Menus.close()
	end
	wasFighting = fighting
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

	-- The workout screen shows its own combo
	local combo = stat("StaminaCombo")
	local away = math.floor(stat("AfkSeconds"))
	hud.combo.Text = if away > 0
		then string.format("AFK  %d:%02d", away // 60, away % 60)
		elseif zone ~= "Stamina"
		then ""
		elseif combo > 0 then `COMBO {combo}  •  {string.format("%.1f", Stats.training(combo))}x`
		else `{Config.TrainingBonus}x`

	Speech.update()
	Fight.updateShields()
	Workout.update()
	if holding and fighting then
		Fight.blast()
	end

	if os.clock() >= nextSlow then
		nextSlow = os.clock() + 0.25
		local guide = Guide.update(hud.scale.Scale)
		local bossHealth = if player:GetAttribute("Arena") == "Guardian" then Guardian.health() else nil
		hud.boss.Visible = bossHealth ~= nil
		hud.bossFill.Size = UDim2.fromScale(bossHealth or 1, 1)
		hud.hint.Text = if bossHealth
			then "Get out of the red circles, and jump over the shockwave"
			elseif fighting or gym then ""
			else hintFor(zone)
		hud.status.Text = if gym then "" else guide or statusText()
		hud.status.TextColor3 = if guide then GOLD else Color3.new(1, 1, 1)
		hud.sprint.Visible = UserInputService.TouchEnabled
		hud.dash.Visible = UserInputService.TouchEnabled and Powers.canDash()
		hud.fly.Visible = Flight.unlocked() and not fighting and not gym
		local flyText, canPress = Flight.label()
		hud.fly.Text = flyText
		hud.fly.BackgroundTransparency = if canPress then 0 else 0.5
		hud.form.Visible = Forms.unlocked() and not gym
		local formText, canForm = Forms.label()
		hud.form.Text = formText
		hud.form.BackgroundTransparency = if canForm then 0 else 0.5
		hud.badge.Visible = Menus.giftReady()
		local ready = Stats.canRebirth(stat("Strength"), stat("Stamina"), stat("Rebirths"))
		if ready and not toldReady and not fighting and not gym then
			toldReady = true
			notify("You can REBIRTH! Press the gold button by your level", Ui.Gold)
		elseif not ready then
			toldReady = false
		end
		Menus.refresh()
	end
	task.wait(0.03)
end
