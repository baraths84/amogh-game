--!strict
-- Reads the player's input and keeps the on-screen display up to date.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Bosses = require(Shared:WaitForChild("Bosses"))
local Days = require(Shared:WaitForChild("Days"))
local Items = require(Shared:WaitForChild("Items"))
local Skills = require(Shared:WaitForChild("Skills"))
local Stats = require(Shared:WaitForChild("Stats"))
local Track = require(Shared:WaitForChild("Track"))
local Zones = require(Shared:WaitForChild("Zones"))
local Arts = require(script.Arts)
local Bots = require(script.Bots)
local Duels = require(script.Duels)
local Fight = require(script.Fight)
local Flight = require(script.Flight)
local Forms = require(script.Forms)
local Calamity = require(script.Calamity)
local Guardian = require(script.Guardian)
local Guide = require(script.Guide)
local Hud = require(script.Hud)
local Menus = require(script.Menus)
local Panels = require(script.Panels)
local Sale = require(script.Sale)
local Treats = require(script.Treats)
local Crates = require(script.Crates)
local Index = require(script.Index)
local Finds = require(script.Finds)
local Festival = require(script.Festival)
local Kairo = require(script.Kairo)
local Reminders = require(script.Reminders)
local Music = require(script.Music)
local Lite = require(script.Lite)
local Lessons = require(script.Lessons)
local Meadow = require(script.Meadow)
local Meditation = require(script.Meditation)
local Pets = require(script.Pets)
local Popup = require(script.Popup)
local Powers = require(script.Powers)
local Rise = require(script.Rise)
local Speech = require(script.Speech)
local Builds = require(script.Builds)
local Islets = require(script.Islets)
local Trials = require(script.Trials)
local Terrors = require(script.Terrors)
local Under = require(script.Under)
local Nature = require(script.Nature)
local Reborn = require(script.Reborn)
local Story = require(script.Story)
local Signs = require(script.Signs)
local Sunset = require(script.Sunset)
local Spirits = require(script.Spirits)
local Tower = require(script.Tower)
local Ui = require(script.Ui)
local Voice = require(script.Voice)
local Waypoint = require(script.Waypoint)
local Aims = require(script.Aims)

local target: Waypoint.Goal? = nil -- where the arrow points
local Workout = require(script.Workout)

local player = Players.LocalPlayer
Lite.start() -- first, so everything below is made light enough for a phone
local remotes = ReplicatedStorage:WaitForChild("Remotes")
local sprintRemote = remotes:WaitForChild("Sprint") :: RemoteEvent
local buyRemote = remotes:WaitForChild("Buy") :: RemoteEvent
local comboRemote = remotes:WaitForChild("Combo") :: RemoteEvent
local noticeRemote = remotes:WaitForChild("Notice") :: RemoteEvent

local map = Workspace:WaitForChild("Map")
local zoneFolder = map:WaitForChild("Zones")

local NUMBER_SECONDS = 4
local GOLD = Color3.fromRGB(255, 215, 70)

local hud = Hud.build(player:WaitForChild("PlayerGui"))

local function stat(name: string): number
	return player:GetAttribute(name) :: number? or 0
end

local function root(): BasePart?
	local character = player.Character
	local found = character and character:FindFirstChild("HumanoidRootPart")
	return if found and found:IsA("BasePart") then found else nil
end

local lastStrength, lastStamina, numbersUntil = 0, 0, 0
local queuedAt = 0
local function refresh()
	if not player:GetAttribute("Loaded") then
		hud.levelText.Text = "LOADING"
		return
	end
	local strength, stamina, rebirths = stat("Strength"), stat("Stamina"), stat("Rebirths")
	local need = Stats.rebirthNeed(rebirths, stat("Ultimates"))

	local progress = Stats.levelProgress(strength, stamina)
	hud.levelText.Text = `LEVEL {stat("Level")}   {math.floor(progress * 100)}%`
	hud.levelFill.Size = UDim2.fromScale(progress, 1)
	hud.cash.Text = `{Stats.format(stat("Cash"))} Ryo`
	hud.keys.Text = if stat("Keys") > 0 then tostring(stat("Keys")) else ""
	hud.keyIcon.Visible = stat("Keys") > 0

	-- The numbers show while they're changing, and the names the rest of the time.
	if strength ~= lastStrength or stamina ~= lastStamina then
		lastStrength, lastStamina = strength, stamina
		numbersUntil = os.clock() + NUMBER_SECONDS
	end
	local numbers = os.clock() < numbersUntil
	hud.strengthText.Text = if numbers then `{Stats.format(strength)} / {Stats.format(need)}` else "STRENGTH"
	hud.strengthFill.Size = UDim2.fromScale(math.clamp(strength / need, 0, 1), 1)
	hud.staminaText.Text = if numbers then `{Stats.format(stamina)} / {Stats.format(need)}` else "STAMINA"
	hud.staminaFill.Size = UDim2.fromScale(math.clamp(stamina / need, 0, 1), 1)
	local energy = math.clamp(stat("Energy") / math.max(1, stat("MaxEnergy")), 0, 1)
	hud.energyFill.Size = UDim2.new(energy, -6 * energy, 0, 3)
	local grown = (math.min(strength, need) + math.min(stamina, need)) / (need * 2)
	hud.growTree(rebirths + math.min(grown, 0.99))
	hud.rebirthWord.Text = `{if stat("Ultimates") > 0 then `★{stat("Ultimates")}  ` else ""}REBIRTH {rebirths}  •  {Reborn.words(Stats.multiplier(rebirths, stat("Ultimates")))}`
	hud.rebirthFill.Size = UDim2.new(grown, -12 * grown, 0, 4)

	hud.healthFill.Size = UDim2.fromScale(math.clamp(stat("Health") / math.max(1, stat("MaxHealth")), 0, 1), 1)
	hud.healthText.Text = `{math.ceil(stat("Health"))} / {math.ceil(stat("MaxHealth"))}`
	hud.showSecond(stat("Level") >= 4 or stat("Top") > 0) -- when Kairo talks about them
	hud.showTrade(stat("Top") >= Config.TradeRebirths)
	local queue = player:GetAttribute("Queue")
	if queue and not hud.queue.Visible then
		queuedAt = os.clock()
	end
	hud.queue.Visible = queue ~= nil
	if queue then
		local waited = math.floor(os.clock() - queuedAt)
		hud.queueWord(`FINDING {queue}{string.rep(".", waited % 3 + 1)}`)
		hud.queueTime.Text = string.format("%d:%02d  •  you can keep training", waited // 60, waited % 60)
	end
end

player.AttributeChanged:Connect(refresh)
refresh()
Menus.build(hud.gui, Guide.tour, Music.toggle, Voice.toggle)
Fight.start()
Bots.start()
Meditation.start()
Rise.start()
Finds.start()
Reminders.start()
Festival.start()
Calamity.start(hud.gui)
Pets.start()
Meadow.start()
Guardian.start()
Islets.start()
Trials.build(hud.gui)
Under.start(hud.gui)
Terrors.start(hud.gui)
task.spawn(Builds.start)
Signs.start()
Sunset.start()
Nature.start()
Reborn.start(hud.gui)
Story.start(hud.gui)
Aims.start(hud.gui)
Spirits.start()
Powers.start()
Speech.start(hud.gui)
Music.start()
Workout.start(hud.gui, hud.menus)
Guide.start(hud.left, function()
	Panels.open("Missions")
end)

for name, lantern in hud.lanterns do
	lantern.button.Activated:Connect(function()
		Menus.toggle(name)
	end)
end
for _, offer in hud.offers do
	offer.button.Activated:Connect(function()
		local step = Items.next(offer.line, Panels.pass)
		if step then
			buyRemote:FireServer(step.key)
		end
	end)
end
hud.leaveQueue.Activated:Connect(function()
	(remotes:WaitForChild("Queue") :: RemoteEvent):FireServer("")
end)
hud.settings.Activated:Connect(function()
	Menus.toggle("Settings")
end)

hud.test.Activated:Connect(function()
	Menus.toggle("Tests")
end);
(remotes:WaitForChild("Test") :: RemoteEvent).OnClientEvent:Connect(Guide.replay)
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
hud.friends.Activated:Connect(function()
	if not Menus.invite() then
		notify("Roblox can't send an invite from here. Tell a friend to join you!")
	end
end)
noticeRemote.OnClientEvent:Connect(notify)
local function tell(message: string)
	notify(message)
end
Forms.start(tell)
Flight.start(tell)
Arts.start(tell, function()
	Menus.toggle("Warp")
end)
Lessons.start()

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
	if tier ~= Stats.auraTier(before) and Skills.next(aura) == Skills.next(before) then -- a new power has Kairo's lesson instead
		notify("AURA UP! Your aura just got stronger", tier.color)
	end
	local head = player.Character and player.Character:FindFirstChild("Head")
	if math.floor(aura) > math.floor(before) and head and head:IsA("BasePart") then
		Popup.over(head, `+{Stats.format(math.floor(aura) - math.floor(before))}`, tier.color)
	end
end)

local COMBO_TEXT: { [string]: { text: string, color: Color3 } } = {
	Dodge = { text = "DODGE!", color = Color3.fromRGB(90, 255, 160) },
	Sidestep = { text = "SIDESTEP! x2", color = Color3.fromRGB(255, 214, 110) },
	Hit = { text = "OUCH!", color = Color3.fromRGB(255, 90, 80) },
}
local lungeRemote = remotes:WaitForChild("Lunge") :: RemoteEvent
lungeRemote.OnClientEvent:Connect(Track.lunge)
comboRemote.OnClientEvent:Connect(function(kind: string, from: Vector3?)
	local info = COMBO_TEXT[kind]
	local here = root()
	if info and here then
		Popup.over(here, info.text, info.color)
	end
	if from and here then -- a light shove away from them
		local away = Vector3.new(here.Position.X - from.X, 0, here.Position.Z - from.Z)
		here.AssemblyLinearVelocity += (if away.Magnitude > 0.1 then away.Unit else Vector3.new(0, 0, 1)) * 34 + Vector3.new(0, 16, 0)
	end
end)

-- Fit phones and big monitors
local function resize()
	local camera = Workspace.CurrentCamera
	if camera then
		local view = camera.ViewportSize
		hud.scale.Scale = math.clamp(math.min(view.X / 1280, view.Y / 720), 0.5, 1.3)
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
hud.warp.Activated:Connect(Arts.warp)
hud.slam.Activated:Connect(Arts.slam)
hud.clone.Activated:Connect(Arts.clone)
hud.stop.Activated:Connect(Workout.leave)

-- Using any power brings the row back to full brightness for a while.
local awakeUntil = 0
for _, name in { "FlyReadyAt", "FormUntil", "WarpReadyAt", "Slamming", "CloneReadyAt" } do
	player:GetAttributeChangedSignal(name):Connect(function()
		awakeUntil = os.clock() + 6
	end)
end

local touchSprint = false
hud.sprint.Activated:Connect(function()
	touchSprint = not touchSprint
	hud.showSprint({ word = if touchSprint then "WALK" else "SPRINT", active = touchSprint })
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
	elseif key == Enum.KeyCode.G then
		Arts.warp()
	elseif key == Enum.KeyCode.C then
		Arts.slam()
	elseif key == Enum.KeyCode.X then
		Arts.clone()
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
	elseif place and string.sub(place, 1, 8) == "Guardian" then
		return `{Bosses.find(Workspace:GetAttribute("Boss") :: string?).name} is asleep. Press BATTLE to see when it wakes`
	elseif place == "Afk" then
		if not player:GetAttribute("AfkSeconds") then
			return "Stand still to earn while you're away"
		end
		return `+{Stats.format(stat("AfkStrength"))} strength   +{Stats.format(stat("AfkStamina"))} stamina   +{Stats.format(stat("AfkAura"))} aura`
	end
	if place == "Under" then
		return `Stand still to meditate for {Config.UnderBonus}x aura`
	end
	for _, arena in Config.Arenas do
		if arena.zone == place then
			return if player:GetAttribute("Trial") then "" else `{arena.name}: stand still to meditate for {arena.bonus}x aura`
		end
	end
	return ""
end

-- Bonuses that are running right now, one to a line
local function statusText(): string
	local parts = {}
	local storm = (Workspace:GetAttribute("StormUntil") :: number? or 0) - Workspace:GetServerTimeNow()
	if storm > 0 then
		table.insert(parts, `AURA STORM 2x aura {math.ceil(storm)}s`)
	end
	local tree = stat("TreeUntil") - Workspace:GetServerTimeNow()
	if tree > 0 then
		table.insert(parts, 1, `TREETOP 2x {math.ceil(tree)}s`)
	end
	local guardian = (Workspace:GetAttribute("GuardianUntil") :: number? or 0) - Workspace:GetServerTimeNow()
	if guardian > 0 then
		table.insert(parts, `{Bosses.find(Workspace:GetAttribute("Boss") :: string?).name} AWAKE {math.floor(guardian / 60)}:{string.format("%02d", math.floor(guardian % 60))}`)
	end
	local boost = stat("BoostUntil") - os.time()
	if boost > 0 then
		table.insert(parts, `2x BOOST {boost // 60}:{string.format("%02d", boost % 60)}`)
	end
	local now = Workspace:GetServerTimeNow()
	local brave = stat("BraveUntil") - now
	if brave > 0 then
		table.insert(parts, 1, `SURVIVOR {player:GetAttribute("BraveTimes")}x {math.floor(brave / 60)}:{string.format("%02d", math.floor(brave % 60))}`)
	end
	if player:GetAttribute("World") == "Under" then
		local comes, stays = (Workspace:GetAttribute("UnwriterAt") :: number? or 0) - now, (Workspace:GetAttribute("UnwriterUntil") :: number? or 0) - now
		if stays > 0 then
			table.insert(parts, 1, `THE UNWRITER IS HERE {math.ceil(stays)}s`)
		elseif comes > 0 then
			table.insert(parts, 1, `THE UNWRITER COMES IN {math.ceil(comes)}s`)
		end
	end
	local day = Days.find(Workspace:GetAttribute("Event") :: string?)
	if day and stat("Top") >= 1 then
		table.insert(parts, `{day.title} {day.short}`)
	end
	return table.concat(parts, "\n")
end

-- The next step of each upgrade, for the side of the screen. Aura comes first.
local function forSale(): { [string]: Items.Pass }
	local steps = {}
	for _, offer in hud.offers do
		local step = Items.next(offer.line, Panels.pass)
		if step and Sale.open(step.key) and (step.id ~= 0 or RunService:IsStudio()) and Items.offered(offer.line, Panels.pass, player:GetAttribute("MayBuyRandom") == true) then
			steps[offer.line] = step
		end
	end
	return steps
end

Tower.start(hud.gui)
Sale.start()
Treats.start(function()
	return not Fight.active() and not Workout.active() and not Guide.touring()
end)

local nextSlow = 0
local toldReady, wasFighting = false, false
while true do
	local here = root()
	zone = if here then Zones.at(zoneFolder, here.Position) else nil
	local fighting = Fight.active()
	local gym = Workout.active() and not fighting

	hud.action.Visible = fighting
	hud.action.Text = "BLAST"
	local floor = player:GetAttribute("TowerFloor")
	hud.stop.Visible = gym -- the tower has its own way out, up at the top
	hud.hint.Position = if fighting then hud.hintFight else hud.hintRest
	hud.health.Visible = fighting
	hud.left.Visible = not fighting and not gym and not Guide.touring() -- one thing at a time
	if fighting and not wasFighting then
		Panels.close()
	end
	wasFighting = fighting
	hud.burst.Visible = fighting
	hud.shield.Visible = fighting
	if fighting then
		local charge = math.floor(stat("Charge"))
		hud.burst.Text = if charge >= 100 then (if UserInputService.TouchEnabled then "BURST!" else "BURST! (E)") else `BURST {charge}%`
		hud.burst.BackgroundTransparency = if charge >= 100 then 0 else 0.5
		local wait = Fight.shieldWait()
		hud.shield.Text = if wait > 0 then `SHIELD {math.ceil(wait)}s` elseif UserInputService.TouchEnabled then "SHIELD" else "SHIELD (F)"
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
	if Workout.active() then
		Panels.close() -- the workout gets the whole screen
	end
	local menu = Panels.isOpen()
	hud.notice.Position = UDim2.new(0.5, -350, 0, if menu then 4 elseif floor then 8 + Tower.Height else 8)
	hud.status.Position = UDim2.new(0.5, 0, 0, if floor then 36 + Tower.Height else 36)
	hud.left.Visible = hud.left.Visible and not menu
	hud.queue.Visible = hud.queue.Visible and not menu and not gym
	Fight.updateShields()
	Workout.update()
	Waypoint.update(target)
	if holding and fighting then
		Fight.blast()
	end

	if os.clock() >= nextSlow then
		nextSlow = os.clock() + 0.25
		local guide = Guide.update(hud.scale.Scale)
		local bossHealth = if player:GetAttribute("Arena") == "Guardian" then Guardian.health() else nil
		hud.boss.Visible = bossHealth ~= nil
		hud.bossFill.Size = UDim2.fromScale(bossHealth or 1, 1)
		hud.bossText.Text = Bosses.find(Workspace:GetAttribute("Boss") :: string?).name
		hud.hint.Text = if bossHealth
			then "Get out of the red circles, and jump over the shockwave"
			elseif floor then Tower.hint()
			elseif player:GetAttribute("Arena") == "Under" then "Stay out of the red circles. The more of you there are, the better"
			elseif player:GetAttribute("Arena") == "Wilds" then "It pays nothing. Fight it off, or run for a light"
			elseif fighting or gym then ""
			else hintFor(zone)
		local goal = guide or Lessons.status() or Story.status() or (if fighting and player:GetAttribute("Arena") ~= "Brawl" then nil else Aims.text())
		local round = Islets.status() -- a round has a clock, so it goes first
		local words = if gym then "" else round or Under.status() or goal or ""
		hud.setStatus(words)
		hud.setProgress(if words ~= "" and words == Aims.text() then Aims.progress() else nil)
		hud.news.Text = if gym then "" else statusText()
		hud.status.TextColor3 = if goal or round then GOLD else Color3.new(1, 1, 1)
		hud.sprint.Visible = UserInputService.TouchEnabled
		hud.dash.Visible = UserInputService.TouchEnabled and Powers.canDash()
		hud.test.Visible = Workspace:GetAttribute("TestMenu") == true
		hud.fly.Visible = Flight.unlocked() and not fighting and not gym and player:GetAttribute("World") ~= "Under"
		hud.showFly(Flight.button())
		hud.form.Visible = Forms.unlocked() and not gym
		hud.showForm(Forms.button())
		hud.warp.Visible = stat("Aura") >= Config.WarpAura and not fighting and not gym
		hud.showWarp(Arts.warpButton())
		hud.slam.Visible = stat("Aura") >= Config.SlamAura and not gym
		hud.showSlam(Arts.slamButton())
		hud.clone.Visible = stat("Aura") >= Config.CloneAura and not gym
		hud.showClone(Arts.cloneButton())
		hud.arrange()
		-- Powers you aren't using fade back.
		for _, button in hud.powers do
			local busy = fighting or player:GetAttribute("Flying") ~= nil or os.clock() < awakeUntil
			button.BackgroundTransparency = if busy then 0.1 else 0.6
		end
		refresh()
		local friends = stat("Friends")
		local bonus = math.floor(math.min(Config.MaxFriendBonus, math.max(1, friends) * Config.FriendBonus) * 100 + 0.5)
		hud.friends.Visible = friends > 0
		hud.friends.Text = `+{bonus}%`
		hud.friends.TextColor3 = Ui.Green
		local free = not fighting and not gym and not Guide.touring() and not Speech.busy() and player:GetAttribute("Queue") == nil
		local playing = Trials.update(zone, free) or Under.update(free)
		Duels.update(free and not playing)
		Treats.notice()
		if free then
			Treats.greet()
		end
		Reminders.update(free and not Panels.isOpen() and Lessons.status() == nil, function(message)
			Kairo.say(message)
		end)
		local spot = root()
		target = nil
		if free and spot then
			target = Under.where(spot.Position)
			if not target and player:GetAttribute("World") == nil and spot.Position.Y < 14 then
				target = if Story.status() then Story.where() else Aims.where(zone)
			end
		end
		Aims.update(free and not Panels.isOpen())
		if not target then
			Reminders.trail(if free and spot then spot.Position else nil)
		end
		local spirits = Index.prizeReady()
		hud.lanterns.Battle.alert(if Workspace:GetAttribute("GuardianUntil") or Aims.button() == "Battle" then "!" else nil)
		hud.lanterns.Shop.alert(if Aims.button() == "Shop" or Menus.giftReady() or Crates.canOpenFree() then "!" else nil)
		hud.lanterns.Spirits.alert(if spirits then "!" else nil)
		hud.lanterns.Rewards.alert(if Treats.waiting() > 0 then tostring(Treats.waiting()) else nil)
		hud.showOffers(if fighting or gym or Panels.isOpen() or Guide.touring() then {} else forSale())
		local ready = Stats.canRebirth(stat("Strength"), stat("Stamina"), stat("Rebirths"), stat("Ultimates"))
		hud.lanterns.Rebirth.alert(if ready then "!" else nil)
		if ready and not toldReady and not fighting and not gym then
			toldReady = true
			notify("You can REBIRTH! Tap the REBIRTH tree", Ui.Gold)
		elseif not ready then
			toldReady = false
		end
		Panels.refresh()
	end
	task.wait(0.03)
end
