--!strict
-- Builds the main on-screen display. init.client.luau fills in the numbers.
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Items = require(Shared:WaitForChild("Items"))
local Pets = require(Shared:WaitForChild("Pets"))
local Chrome = require(script.Parent.Chrome)
local Icons = require(script.Parent.Icons)
local Lanterns = require(script.Parent.Lanterns)
local Panels = require(script.Parent.Panels)
local Sale = require(script.Parent.Sale)
local Ui = require(script.Parent.Ui)

type Offer = { line: Items.Line, button: TextButton, big: TextLabel, price: TextLabel }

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

	-- Middle left: your spirit tree on the roof of a shrine frame with four
	-- lanterns, and what you own on a ribbon below
	local size = if touch then 100 else 80
	local gap = 10
	local wide2 = size * 2 + gap * 3
	local treeSize, ribbonTall = if touch then 74 else 92, if touch then 34 else 28
	local tall2 = math.floor(size * 1.16)
	local tagTall = if touch then 32 else 30
	local roofAt = treeSize + tagTall + 4
	local ribbonAt = roofAt + tall2 * 2 + gap * 2 + 30
	local left = Ui.frame("Left", if touch then UDim2.fromOffset(14, 0) else UDim2.new(0, 14, 0.5, -20), UDim2.fromOffset(wide2, ribbonAt + ribbonTall), Vector2.new(0, if touch then 0 else 0.5), gui)
	left.BackgroundTransparency = 1
	local wood, darkWood = Color3.fromRGB(122, 66, 46), Color3.fromRGB(58, 30, 30)
	local function plank(name: string, position: UDim2, area: UDim2, color: Color3, parentTo: Instance): Frame
		local new = Ui.frame(name, position, area, Vector2.zero, parentTo)
		new.BackgroundColor3 = color
		new.BackgroundTransparency = 0
		return new
	end
	local function ink(text: TextLabel)
		local edge = Instance.new("UIStroke")
		edge.Thickness = 2
		edge.Color = Color3.fromRGB(34, 18, 28)
		edge.Parent = text
	end

	-- The tree grows as you get near a rebirth. The tag counts the ones you've had.
	local rebirth = Instance.new("TextButton")
	rebirth.Name = "Rebirth"
	rebirth.Text = ""
	rebirth.BackgroundTransparency = 1
	rebirth.Position = UDim2.fromOffset(0, 0)
	rebirth.Size = UDim2.fromOffset(wide2, treeSize + tagTall - 4)
	rebirth.Parent = left
	local tag = plank("Tag", UDim2.fromOffset(6, treeSize - 6), UDim2.fromOffset(wide2 - 12, tagTall), wood, rebirth)
	Ui.round(tag, 8)
	Ui.outline(tag, darkWood)
	local rebirthWord = Ui.label("Word", UDim2.new(0, 4, 0, 0), UDim2.new(1, -8, 1, -6), if touch then 19 else 16, tag)
	rebirthWord.ZIndex = 3
	ink(rebirthWord)
	local rebirthFill = plank("Grown", UDim2.new(0, 6, 1, -7), UDim2.new(0, 0, 0, 4), Color3.fromRGB(255, 150, 190), tag)
	rebirthFill.ZIndex = 3
	local treeSpot = Ui.frame("Tree", UDim2.fromOffset((wide2 - treeSize) // 2 - 4, -2), UDim2.fromOffset(treeSize + 8, treeSize + 8), Vector2.zero, rebirth)
	treeSpot.BackgroundTransparency = 1
	local growTree = Lanterns.Pictures.Rebirth(treeSpot)
	local rebirthMark = Ui.label("Alert", UDim2.new(0.5, treeSize // 2 - 4, 0, 6), UDim2.fromOffset(26, 22), 16, rebirth)
	rebirthMark.BackgroundTransparency = 0
	rebirthMark.BackgroundColor3 = Ui.Red
	rebirthMark.ZIndex = 6
	rebirthMark.Visible = false
	Ui.round(rebirthMark, 20)

	-- A cloth ribbon with your Ryo and keys
	local ribbon = plank("Ribbon", UDim2.fromOffset(4, ribbonAt), UDim2.fromOffset(wide2 - 8, ribbonTall), Color3.fromRGB(38, 28, 66), left)
	ribbon.BackgroundTransparency = 0.15
	for _, x in { 0, wide2 - 11 } do -- gold hems
		plank("Hem", UDim2.fromOffset(x, 0), UDim2.new(0, 3, 1, 0), Ui.Gold, ribbon)
	end
	local middle = ribbonAt + ribbonTall // 2
	Ui.coin(UDim2.fromOffset(20, middle), ribbonTall - 6, left).ZIndex = 3
	local function count(name: string, x: number, width: number, color: Color3): TextLabel
		local new = Ui.label(name, UDim2.fromOffset(x, ribbonAt), UDim2.fromOffset(width, ribbonTall), if touch then 20 else 16, left)
		new.TextColor3 = color
		new.TextStrokeTransparency = 0.3
		new.TextXAlignment = Enum.TextXAlignment.Left
		new.ZIndex = 3
		return new
	end
	local cash = count("Cash", 34, wide2 - 108, Ui.Gold)
	local keys = count("Keys", wide2 - 42, 34, Ui.White)
	local keyIcon = Icons.draw("Key", UDim2.fromOffset(wide2 - 56, middle), ribbonTall - 6, left)
	keyIcon.ZIndex = 3

	-- The shrine frame: a roof with raised tips, and lanterns hanging under it
	local frame = plank("Shrine", UDim2.fromOffset(2, roofAt + 8), UDim2.fromOffset(wide2 - 4, tall2 * 2 + gap * 2 + 14), Color3.fromRGB(34, 24, 52), left)
	frame.BackgroundTransparency = 0.4
	Ui.round(frame, 10)
	Ui.outline(frame, wood)
	plank("Roof", UDim2.fromOffset(-4, roofAt), UDim2.fromOffset(wide2 + 8, 9), Color3.fromRGB(196, 52, 46), left).ZIndex = 3
	local ridge = plank("Ridge", UDim2.fromOffset(-8, roofAt - 5), UDim2.fromOffset(wide2 + 16, 6), Color3.fromRGB(44, 34, 74), left)
	ridge.ZIndex = 4
	Ui.round(ridge, 3)
	for side = 0, 1 do
		local tip = plank("Tip", UDim2.fromOffset(if side == 0 then -13 else wide2 - 3, roofAt - 9), UDim2.fromOffset(16, 6), Color3.fromRGB(44, 34, 74), left)
		tip.Rotation = if side == 0 then 28 else -28
		tip.ZIndex = 4
		Ui.round(tip, 3)
	end
	local lanterns: { [string]: Lanterns.Lantern } = {}
	local colors = {
		{ name = "Battle", color = Color3.fromRGB(214, 66, 58) },
		{ name = "Shop", color = Color3.fromRGB(36, 150, 96) },
		{ name = "Spirits", color = Color3.fromRGB(48, 112, 208) },
		{ name = "Rewards", color = Color3.fromRGB(238, 138, 40) },
	}
	for i, info in colors do
		local x = gap + (i - 1) % 2 * (size + gap)
		local y = roofAt + 17 + (i - 1) // 2 * (tall2 + gap)
		local lantern = Lanterns.new(info.name, UDim2.fromOffset(x, y), size, info.color, left)
		lantern.button.ZIndex = 5
		local word = Ui.label("Word", UDim2.fromScale(-0.05, 0.69), UDim2.fromScale(1.1, 0.24), if touch then 21 else 16, lantern.button)
		word.Text = string.upper(info.name)
		word.ZIndex = 5
		ink(word)
		if info.name == "Spirits" then -- one of the spirits themselves
			local spot = Ui.frame("Picture", UDim2.new(0.5, 0, 0.42, 0), UDim2.fromOffset(size + 12, size + 12), Vector2.new(0.5, 0.5), lantern.button)
			spot.BackgroundTransparency = 1
			spot.ZIndex = 4
			Panels.petView(spot)(Pets.List[1], 1)
		else -- a little bigger than the lantern, so it stands out from the paper
			Icons.draw(info.name, UDim2.fromScale(0.5, 0.4), math.floor(size * 0.92), lantern.button).ZIndex = 4
		end
		lanterns[info.name] = lantern
	end
	-- The fifth is long, across the bottom, and comes with your third rebirth.
	local tradeTall = if touch then 62 else 46
	local trade = Lanterns.new("TradeList", UDim2.fromOffset(gap, roofAt + 17 + 2 * (tall2 + gap)), wide2 - gap * 2, Color3.fromRGB(132, 84, 206), left, tradeTall)
	trade.button.ZIndex = 5
	trade.button.Visible = false
	Icons.draw("Trade", UDim2.new(0, tradeTall * 0.8, 0.5, 0), math.floor(tradeTall * 1.05), trade.button).ZIndex = 4
	local tradeWord = Ui.label("Word", UDim2.new(0, tradeTall * 1.4, 0, 0), UDim2.new(1, -tradeTall * 1.6, 1, 0), if touch then 24 else 18, trade.button)
	tradeWord.Text = "TRADE"
	tradeWord.ZIndex = 5
	ink(tradeWord)
	lanterns.TradeList = trade
	lanterns.Rebirth = {
		button = rebirth,
		body = treeSpot,
		light = function() end,
		alert = function(text: string?)
			rebirthMark.Visible = text ~= nil
			rebirthMark.Text = text or ""
		end,
	}
	local blockTall = ribbonAt + ribbonTall + 10
	local besideAt = roofAt

	-- Beside the frame: the friends bonus
	local friends = Ui.button("Friends", UDim2.fromOffset(wide2 + 16, besideAt), UDim2.fromOffset(if touch then 130 else 92, if touch then 40 else 26), Vector2.zero, Ui.Panel, left)
	friends.TextSize = if touch then 18 else 13
	friends.BackgroundTransparency = 0.35
	friends.TextXAlignment = Enum.TextXAlignment.Right
	local space = Instance.new("UIPadding")
	space.PaddingRight = UDim.new(0, 8)
	space.Parent = friends
	Icons.draw("Friends", UDim2.new(0, if touch then 20 else 14, 0.5, 0), if touch then 28 else 18, friends)

	-- The middle, only while you wait for a match: which one, and a way out
	local queue = Ui.frame("Queue", UDim2.fromScale(0.5, 0.34), UDim2.fromOffset(560, 150), Vector2.new(0.5, 0.5), gui)
	queue.BackgroundTransparency = 1
	queue.Visible = false
	local queueWord = Chrome.line("Word", UDim2.fromOffset(0, 0), UDim2.fromOffset(560, 72), 54, queue)
	local queueTime = Ui.label("Time", UDim2.fromOffset(0, 68), UDim2.fromOffset(560, 24), 19, queue)
	queueTime.TextStrokeTransparency = 0.2
	local leave = Ui.button("LeaveQueue", UDim2.fromOffset(280, 100), UDim2.fromOffset(150, if touch then 50 else 40), Vector2.new(0.5, 0), Ui.Panel, queue)
	leave.Text = "CANCEL"
	leave.TextSize = 17

	-- Settings sits in Roblox's own top bar, right after the chat button.
	-- TopbarSafeInsets is exactly the free part of that bar on every device.
	local bar = Instance.new("ScreenGui")
	bar.Name = "TopBar"
	bar.ResetOnSpawn = false
	bar.ScreenInsets = Enum.ScreenInsets.TopbarSafeInsets
	local settings = Ui.button("Settings", UDim2.new(0, 8, 0.5, 0), UDim2.fromOffset(44, 44), Vector2.new(0, 0.5), Ui.Panel, bar)
	settings.Text = ""
	Ui.round(settings, 22)
	Icons.draw("Gear", UDim2.fromScale(0.5, 0.5), 28, settings)
	-- Only in Roblox Studio
	local test = Ui.button("Test", UDim2.new(0, 60, 0.5, 0), UDim2.fromOffset(52, 30), Vector2.new(0, 0.5), Ui.Panel, bar)
	test.Text = "TEST"
	test.TextSize = 13
	test.Visible = false
	Ui.outline(test, Ui.Green).Thickness = 1.5
	bar.Parent = parent

	-- Right side: the upgrades for sale. Ryo and keys appear once you own 2x Aura,
	-- hanging next to it, and each one goes when you have its last step.
	local charm = if touch then 84 else 58
	local offers: { Offer } = {}
	for _, info in
		{
			{ line = "Aura" :: Items.Line, color = Color3.fromRGB(255, 176, 48) },
			{ line = "Ryo" :: Items.Line, color = Color3.fromRGB(40, 176, 120) },
			{ line = "Keys" :: Items.Line, color = Color3.fromRGB(70, 132, 226) },
		}
	do
		local lantern = Lanterns.new("Offer" .. info.line, UDim2.new(1, -charm - 14, 0.5, -90), charm, info.color, gui)
		local big = Ui.label("Big", UDim2.fromScale(0, 0.1), UDim2.fromScale(1, 0.4), if touch then 30 else 21, lantern.body)
		local word = Ui.label("Word", UDim2.fromScale(0, 0.46), UDim2.fromScale(1, 0.22), if touch then 16 else 11, lantern.body)
		word.Text = string.upper(info.line)
		big.TextStrokeTransparency = 0.2
		word.TextStrokeTransparency = 0.2
		local price = Ui.label("Price", UDim2.fromScale(0.08, 0.68), UDim2.fromScale(0.84, 0.24), if touch then 16 else 11, lantern.body)
		price.BackgroundTransparency = 0
		price.BackgroundColor3 = Color3.fromRGB(28, 140, 84)
		Ui.round(price, 8)
		lantern.button.Visible = false
		table.insert(offers, { line = info.line, button = lantern.button, big = big, price = price })
	end
	-- Shows the ones in the list, side by side from the edge. nil hides one.
	local function showOffers(steps: { [string]: Items.Pass })
		local count = 0
		for _, offer in offers do
			local step = steps[offer.line]
			offer.button.Visible = step ~= nil
			if step then
				offer.big.Text = `{step.times}x`
				offer.price.Text = Sale.tag(step.key, step.robux)
				offer.button.Position = UDim2.new(1, -14 - charm - count * (charm + 10), 0.5, -90)
				count += 1
			end
		end
	end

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

	-- Bottom left: the boss's health while you fight it, and what's going on. On
	-- a phone it sits above the thumbstick.
	local low = if touch then UDim2.new(0, 16, 0, blockTall + 4) else UDim2.new(0, 16, 1, -112)
	local bossFill, bossText = Chrome.bar("Boss", low, UDim2.fromOffset(250, 20), Ui.Orange, Color3.fromRGB(170, 40, 30), gui)
	local boss = gui:FindFirstChild("Boss") :: Frame
	boss.Visible = false
	local news = Ui.label("News", low + UDim2.fromOffset(0, 26), UDim2.fromOffset(300, 74), if touch then 17 else 15, gui)
	news.TextStrokeTransparency = 0.3
	news.TextXAlignment = Enum.TextXAlignment.Left
	news.TextYAlignment = if touch then Enum.TextYAlignment.Top else Enum.TextYAlignment.Bottom
	news.Text = ""

	-- Makes room for the fifth lantern, or takes it away
	local moving: { GuiObject } = {}
	for _, item in left:GetChildren() do
		if item:IsA("GuiObject") and item.Position.Y.Offset >= ribbonAt then
			table.insert(moving, item)
		end
	end
	if touch then
		table.insert(moving, boss)
		table.insert(moving, news)
	end
	local trading = false
	local function showTrade(on: boolean)
		if on == trading then
			return
		end
		trading = on
		trade.button.Visible = on
		local by = (if on then 1 else -1) * (tradeTall + gap)
		frame.Size += UDim2.fromOffset(0, by)
		left.Size += UDim2.fromOffset(0, by)
		for _, item in moving do
			item.Position += UDim2.fromOffset(0, by)
		end
	end

	-- Spirits and Rewards come once you've trained a little, so the first few
	-- minutes only have two buttons.
	local second = true
	local function showSecond(on: boolean)
		if on == second then
			return
		end
		second = on
		lanterns.Spirits.button.Visible, lanterns.Rewards.button.Visible = on, on
		local by = (if on then 1 else -1) * (tall2 + gap)
		frame.Size += UDim2.fromOffset(0, by)
		left.Size += UDim2.fromOffset(0, by)
		trade.button.Position += UDim2.fromOffset(0, by)
		for _, item in moving do
			item.Position += UDim2.fromOffset(0, by)
		end
	end

	-- Top middle: messages, and your goal
	local notice = Ui.label("Notice", UDim2.new(0.5, -350, 0, 8), UDim2.fromOffset(700, 26), 20, gui)
	notice.TextStrokeTransparency = 0.3
	notice.Text = ""
	local status = Ui.label("Status", UDim2.new(0.5, 0, 0, 36), UDim2.fromOffset(0, 36), 24, gui)
	status.AnchorPoint = Vector2.new(0.5, 0)
	status.AutomaticSize = Enum.AutomaticSize.X
	status.TextStrokeTransparency = 0.4
	status.BackgroundColor3 = Ui.Ink -- a dark band behind it, so it reads over anything
	status.Text = ""
	Ui.round(status, 8)
	local room = Instance.new("UIPadding")
	room.PaddingLeft, room.PaddingRight = UDim.new(0, 14), UDim.new(0, 14)
	room.Parent = status
	-- How far you are, under the goal
	local track = Ui.frame("GoalBar", UDim2.new(0.5, 0, 0, 76), UDim2.fromOffset(300, 10), Vector2.new(0.5, 0), gui)
	track.BackgroundColor3, track.BackgroundTransparency = Ui.Ink, 0.35
	track.Visible = false
	Ui.round(track, 5)
	local full = Ui.frame("Fill", UDim2.fromScale(0, 0), UDim2.fromScale(0, 1), Vector2.zero, track)
	full.BackgroundColor3, full.BackgroundTransparency = Ui.Gold, 0
	Ui.round(full, 5)

	gui.Parent = parent
	return {
		gui = gui,
		menus = { left, notice } :: { GuiObject },
		scale = scale,
		levelFill = levelFill,
		levelText = levelText,
		strengthFill = strengthFill,
		strengthText = strengthText,
		staminaFill = staminaFill,
		staminaText = staminaText,
		energyFill = energyFill,
		hint = hint,
		hintRest = hint.Position,
		hintFight = UDim2.new(0.5, -300, 1, -84 - tall - 28), -- above your health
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
		rebirthWord = rebirthWord,
		rebirthFill = rebirthFill,
		queue = queue,
		queueWord = queueWord,
		queueTime = queueTime,
		leaveQueue = leave,
		showTrade = showTrade,
		showSecond = showSecond,
		offers = offers,
		showOffers = showOffers,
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
		boss = boss,
		bossFill = bossFill,
		bossText = bossText,
		notice = notice,
		status = status,
		setStatus = function(text: string)
			status.Text = text
			status.BackgroundTransparency = if text == "" then 1 else 0.25
		end,
		-- part is from 0 to 1, or nil for goals you either have or haven't done
		setProgress = function(part: number?)
			track.Visible = part ~= nil
			full.Size = UDim2.fromScale(math.clamp(part or 0, 0, 1), 1)
			track.Position = UDim2.new(0.5, 0, 0, status.Position.Y.Offset + 40)
		end,
		news = news,
	}
end

return Hud
