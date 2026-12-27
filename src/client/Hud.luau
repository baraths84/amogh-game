--!strict
-- Builds the main on-screen display. init.client.luau fills in the numbers.
local Chrome = require(script.Parent.Chrome)
local Icons = require(script.Parent.Icons)
local Lanterns = require(script.Parent.Lanterns)
local Ui = require(script.Parent.Ui)

local Hud = {}

function Hud.build(parent: Instance)
	local gui = Instance.new("ScreenGui")
	gui.Name = "Hud"
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling -- so menus cover what is behind them
	gui.ResetOnSpawn = false
	local scale = Instance.new("UIScale")
	scale.Parent = gui

	-- The middle of the screen stays empty. Everything is small and at an edge,
	-- and buttons are only bigger where a finger has to hit them.
	local touch = game:GetService("UserInputService").TouchEnabled

	-- Top: your nametag and aura
	local top = Ui.frame("Top", UDim2.new(0.5, 0, 0, 4), UDim2.fromOffset(200, 42), Vector2.new(0.5, 0), gui)
	top.BackgroundTransparency = 0.45
	local auraRim = Ui.outline(top, Ui.Rim) -- takes on your aura's color
	auraRim.Thickness = 1.5
	local playerName = Ui.label("PlayerName", UDim2.fromOffset(0, 3), UDim2.new(1, 0, 0, 14), 13, top)
	local setAura, aura = Chrome.line("Aura", UDim2.fromOffset(0, 15), UDim2.new(1, 0, 0, 25), 21, top)

	-- Bottom: your level, then strength and stamina, as thin bars
	local bottom = Ui.frame("Bottom", UDim2.new(0.5, 0, 1, -8), UDim2.fromOffset(400, 40), Vector2.new(0.5, 1), gui)
	bottom.BackgroundTransparency = 1
	local levelFill, levelText = Chrome.bar("Level", UDim2.fromOffset(0, 0), UDim2.fromOffset(400, 17), Ui.Orange, Color3.fromRGB(214, 74, 14), bottom)
	local strengthFill, strengthText =
		Chrome.bar("Strength", UDim2.fromOffset(0, 22), UDim2.fromOffset(197, 17), Ui.Red, Color3.fromRGB(170, 30, 36), bottom)
	local staminaFill, staminaText =
		Chrome.bar("Stamina", UDim2.fromOffset(203, 22), UDim2.fromOffset(197, 17), Ui.Blue, Color3.fromRGB(20, 84, 190), bottom)
	local energyFill = Ui.frame("Energy", UDim2.new(0, 3, 1, -5), UDim2.new(1, -6, 0, 3), Vector2.zero, bottom:FindFirstChild("Stamina") :: Frame)
	energyFill.BackgroundColor3 = Ui.Green
	energyFill.BackgroundTransparency = 0
	energyFill.ZIndex = 3

	-- Above the bars: what to do here, your combo, and the fighting buttons
	local hint = Ui.label("Hint", UDim2.new(0.5, -300, 1, if touch then -160 else -112), UDim2.fromOffset(600, 22), 16, gui)
	hint.TextStrokeTransparency = 0.4
	local combo = Ui.label("Combo", UDim2.new(0.5, -300, 1, if touch then -196 else -146), UDim2.fromOffset(600, 34), 26, gui)
	combo.TextStrokeTransparency = 0.2
	combo.TextColor3 = Ui.Gold
	local tall, wide = if touch then 80 else 40, if touch then 140 else 112
	local row = UDim2.new(0.5, 0, 1, -58)
	local action = Ui.button("Action", row, UDim2.fromOffset(wide, tall), Vector2.new(0.5, 1), Ui.Red, gui)
	action.Visible = false
	local stop = Ui.button("Stop", row, UDim2.fromOffset(wide, tall), Vector2.new(0.5, 1), Ui.Panel, gui)
	stop.Text = "STOP"
	stop.TextSize = 17
	stop.Visible = false
	local healthFill, healthText =
		Chrome.bar("Health", UDim2.new(0.5, -170, 1, -84 - tall), UDim2.fromOffset(340, 18), Ui.Green, Color3.fromRGB(24, 130, 66), gui)
	local health = gui:FindFirstChild("Health") :: Frame
	health.Visible = false
	local burst = Ui.button("Burst", UDim2.new(0.5, wide / 2 + 8, 1, -58), UDim2.fromOffset(wide, tall), Vector2.new(0, 1), Ui.Purple, gui)
	local shield = Ui.button("Shield", UDim2.new(0.5, -wide / 2 - 8, 1, -58), UDim2.fromOffset(wide, tall), Vector2.new(1, 1), Ui.Blue, gui)
	for _, button in { action, burst, shield } do
		button.TextSize = 16
		button.Visible = false
	end

	-- Top left: five lanterns on a cord
	local size = if touch then 86 else 56
	local step = size + 9
	local left = Ui.frame("Left", UDim2.fromOffset(14, 6), UDim2.fromOffset(step * 5 + 44, size + 60), Vector2.zero, gui)
	left.BackgroundTransparency = 1
	local cord = Ui.frame("Cord", UDim2.fromOffset(0, 0), UDim2.fromOffset(step * 5 - 9, 3), Vector2.zero, left)
	cord.BackgroundColor3 = Color3.fromRGB(74, 40, 34)
	cord.BackgroundTransparency = 0
	local lanterns: { [string]: Lanterns.Lantern } = {}
	local words: { [string]: TextLabel } = {}
	local colors = {
		{ name = "Battle", color = Color3.fromRGB(236, 72, 64) },
		{ name = "Shop", color = Color3.fromRGB(58, 176, 112) },
		{ name = "Spirits", color = Color3.fromRGB(64, 140, 214) },
		{ name = "Rebirth", color = Color3.fromRGB(150, 92, 214) },
		{ name = "Rewards", color = Color3.fromRGB(244, 142, 42) },
	}
	for i, info in colors do
		local lantern = Lanterns.new(info.name, UDim2.fromOffset((i - 1) * step, 9), size, info.color, left)
		local word = Ui.label("Word", UDim2.fromScale(-0.1, 0.68), UDim2.fromScale(1.2, 0.24), if touch then 17 else 12, lantern.button)
		word.Text = string.upper(info.name)
		word.ZIndex = 5
		local ink = Instance.new("UIStroke")
		ink.Thickness = 2
		ink.Color = Color3.fromRGB(34, 18, 28)
		ink.Parent = word
		lanterns[info.name], words[info.name] = lantern, word
	end
	Lanterns.Pictures.Battle(lanterns.Battle.body)
	Lanterns.Pictures.Shop(lanterns.Shop.body)
	Lanterns.Pictures.Spirits(lanterns.Spirits.body)
	Lanterns.Pictures.Rewards(lanterns.Rewards.body)
	local growTree = Lanterns.Pictures.Rebirth(lanterns.Rebirth.body)

	-- Under them: your Ryo, keys and friends, in one line
	local under = 9 + math.floor(size * 1.16) + 8
	Ui.coin(UDim2.fromOffset(9, under + 12), 21, left)
	local function count(name: string, x: number, width: number, color: Color3): TextLabel
		local new = Ui.label(name, UDim2.fromOffset(x, under), UDim2.fromOffset(width, 24), if touch then 21 else 16, left)
		new.TextColor3 = color
		new.TextStrokeTransparency = 0.3
		new.TextXAlignment = Enum.TextXAlignment.Left
		return new
	end
	local cash = count("Cash", 22, 92, Ui.Gold)
	local keys = count("Keys", 142, 40, Ui.White)
	local keyIcon = Icons.draw("Key", UDim2.fromOffset(128, under + 12), 21, left)
	local friends = Ui.button("Friends", UDim2.fromOffset(178, under - 1), UDim2.fromOffset(if touch then 130 else 92, if touch then 40 else 24), Vector2.zero, Ui.Panel, left)
	friends.TextSize = if touch then 18 else 13
	friends.BackgroundTransparency = 0.35
	friends.TextXAlignment = Enum.TextXAlignment.Right
	local space = Instance.new("UIPadding")
	space.PaddingRight = UDim.new(0, 8)
	space.Parent = friends
	Icons.draw("Friends", UDim2.new(0, if touch then 20 else 14, 0.5, 0), if touch then 28 else 18, friends)
	local queue = Ui.label("Queue", UDim2.fromOffset(2, under + (if touch then 44 else 28)), UDim2.fromOffset(260, 20), 14, left)
	queue.TextColor3 = Ui.Gold
	queue.TextStrokeTransparency = 0.2
	queue.TextXAlignment = Enum.TextXAlignment.Left
	queue.Text = ""
	-- Sound, voices, the guide and everything else you rarely need
	local small = if touch then 60 else 32
	local settings = Ui.button("Settings", UDim2.fromOffset(step * 5, 12), UDim2.fromOffset(small, small), Vector2.zero, Ui.Panel, left)
	settings.Text = ""
	Icons.draw("Gear", UDim2.fromScale(0.5, 0.5), math.floor(small * 0.68), settings)
	settings.BackgroundTransparency = 0.35
	Ui.outline(settings, Ui.Rim).Thickness = 1.5
	-- Only in Roblox Studio
	local test = Ui.button("Test", UDim2.fromOffset(step * 5, 18 + small), UDim2.fromOffset(42, 22), Vector2.zero, Ui.Panel, left)
	test.Text = "TEST"
	test.TextSize = 12
	test.Visible = false
	Ui.outline(test, Ui.Green).Thickness = 1.5

	-- Right side: the one thing for sale on the main screen, gone once you own it
	local offer = Lanterns.new("Offer", UDim2.new(1, -(if touch then 84 else 58) - 14, 0.5, -90), if touch then 84 else 58, Color3.fromRGB(255, 176, 48), gui)
	local offerBig = Ui.label("Big", UDim2.fromScale(0, 0.1), UDim2.fromScale(1, 0.4), if touch then 30 else 21, offer.body)
	offerBig.Text = "2x"
	local offerWord = Ui.label("Word", UDim2.fromScale(0, 0.46), UDim2.fromScale(1, 0.22), if touch then 16 else 11, offer.body)
	offerWord.Text = "AURA"
	local offerTag = Ui.label("Price", UDim2.fromScale(0.08, 0.68), UDim2.fromScale(0.84, 0.24), if touch then 16 else 11, offer.body)
	offerTag.BackgroundTransparency = 0
	offerTag.BackgroundColor3 = Color3.fromRGB(28, 140, 84)
	Ui.round(offerTag, 8)
	for _, text in { offerBig, offerWord } do
		text.TextStrokeTransparency = 0.2
	end
	offer.button.Visible = false

	-- Powers, shown once you unlock them: one slim row in the corner. On a phone
	-- it sits left of the jump button.
	local powerSize = if touch then 80 else 42
	local order: { TextButton } = {}
	local function power(name: string, icon: string, key: string?, color: Color3): (TextButton, (Chrome.PowerState) -> ())
		local button, show = Chrome.power(name, icon, if touch then nil else key, color, UDim2.new(1, 0, 1, 0), powerSize, gui)
		button.Visible = false
		table.insert(order, button)
		return button, show
	end
	local sprint, showSprint = power("Sprint", "Shoe", nil, Ui.Green)
	showSprint({ word = "SPRINT" })
	local dash, showDash = power("Dash", "Wind", nil, Ui.Purple)
	showDash({ word = "DASH" })
	local form, showForm = power("Form", "Flame", "T", Ui.Orange)
	local fly, showFly = power("Fly", "Wing", "R", Ui.Blue)
	local warp, showWarp = power("Warp", "Warp", "G", Ui.Purple)
	local slam, showSlam = power("Slam", "Slam", "C", Ui.Red)
	local clone, showClone = power("Clone", "Twins", "X", Ui.Green)
	local function arrange()
		local count = 0
		for _, button in order do
			if button.Visible then
				button.Position = if touch
					then UDim2.new(1, -196 - count % 4 * 86, 1, -12 - count // 4 * 86)
					else UDim2.new(1, -14 - count * 52, 1, -12)
				count += 1
			end
		end
	end

	-- The boss's health, while you fight it
	local bossFill, bossText =
		Chrome.bar("Boss", UDim2.new(0.5, -190, 0, 100), UDim2.fromOffset(380, 20), Ui.Orange, Color3.fromRGB(170, 40, 30), gui)
	local boss = gui:FindFirstChild("Boss") :: Frame
	boss.Visible = false

	local notice = Ui.label("Notice", UDim2.new(0.5, -350, 0, 50), UDim2.fromOffset(700, 26), 20, gui)
	notice.TextStrokeTransparency = 0.3
	notice.Text = ""
	local status = Ui.label("Status", UDim2.new(0.5, -350, 0, 76), UDim2.fromOffset(700, 20), 15, gui)
	status.TextStrokeTransparency = 0.4
	status.Text = ""

	gui.Parent = parent
	return {
		gui = gui,
		menus = { left, notice, aura } :: { GuiObject },
		scale = scale,
		playerName = playerName,
		setAura = setAura,
		auraRim = auraRim,
		levelFill = levelFill,
		levelText = levelText,
		strengthFill = strengthFill,
		strengthText = strengthText,
		staminaFill = staminaFill,
		staminaText = staminaText,
		energyFill = energyFill,
		hint = hint,
		combo = combo,
		action = action,
		stop = stop,
		health = health,
		healthFill = healthFill,
		healthText = healthText,
		burst = burst,
		shield = shield,
		left = left,
		cash = cash,
		keys = keys,
		keyIcon = keyIcon,
		lanterns = lanterns,
		growTree = growTree,
		rebirthWord = words.Rebirth,
		queue = queue,
		offer = offer,
		offerBig = offerBig,
		offerTag = offerTag,
		powers = order,
		settings = settings,
		sprint = sprint,
		showSprint = showSprint,
		dash = dash,
		fly = fly,
		showFly = showFly,
		form = form,
		showForm = showForm,
		warp = warp,
		showWarp = showWarp,
		slam = slam,
		showSlam = showSlam,
		clone = clone,
		showClone = showClone,
		arrange = arrange,
		test = test,
		friends = friends,
		top = top,
		boss = boss,
		bossFill = bossFill,
		bossText = bossText,
		notice = notice,
		status = status,
	}
end

return Hud
