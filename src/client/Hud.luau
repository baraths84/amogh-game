--!strict
-- Builds the main on-screen display. init.client.luau fills in the numbers.
local Chrome = require(script.Parent.Chrome)
local Ui = require(script.Parent.Ui)

local Hud = {}

function Hud.build(parent: Instance)
	local gui = Instance.new("ScreenGui")
	gui.Name = "Hud"
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling -- so menus cover what is behind them
	gui.ResetOnSpawn = false
	local scale = Instance.new("UIScale")
	scale.Parent = gui

	-- Top: your nametag and aura
	local top = Ui.frame("Top", UDim2.new(0.5, 0, 0, 8), UDim2.fromOffset(320, 66), Vector2.new(0.5, 0), gui)
	local auraRim = Ui.outline(top, Ui.Rim) -- takes on your aura's color
	local playerName = Ui.label("PlayerName", UDim2.fromOffset(0, 6), UDim2.new(1, 0, 0, 28), 22, top)
	local setAura, aura = Chrome.line("Aura", UDim2.fromOffset(0, 28), UDim2.new(1, 0, 0, 38), 30, top)

	-- Bottom: your level and rebirth, then strength and stamina
	local bottom = Ui.frame("Bottom", UDim2.new(0.5, 0, 1, -18), UDim2.fromOffset(580, 98), Vector2.new(0.5, 1), gui)
	bottom.BackgroundTransparency = 1
	local levelFill = Chrome.bar("Level", UDim2.fromOffset(0, 0), UDim2.fromOffset(432, 38), Ui.Orange, Color3.fromRGB(214, 74, 14), bottom)
	local setLevel = Chrome.line("LevelText", UDim2.fromOffset(0, -5), UDim2.fromOffset(432, 44), 36, bottom)
	local rebirth = Ui.button("Rebirth", UDim2.fromOffset(444, 0), UDim2.fromOffset(136, 38), Vector2.zero, Ui.Panel, bottom)
	rebirth.Text = "REBIRTH"
	rebirth.TextSize = 18
	Ui.outline(rebirth, Ui.Rim)
	local strengthFill, strengthText =
		Chrome.bar("Strength", UDim2.fromOffset(0, 54), UDim2.fromOffset(284, 38), Ui.Red, Color3.fromRGB(170, 30, 36), bottom)
	local staminaFill, staminaText =
		Chrome.bar("Stamina", UDim2.fromOffset(296, 54), UDim2.fromOffset(284, 38), Ui.Blue, Color3.fromRGB(20, 84, 190), bottom)
	local energyFill = Ui.frame("Energy", UDim2.new(0, 5, 1, -9), UDim2.new(1, -10, 0, 4), Vector2.zero, bottom:FindFirstChild("Stamina") :: Frame)
	energyFill.BackgroundColor3 = Ui.Green
	energyFill.BackgroundTransparency = 0
	energyFill.ZIndex = 3

	-- Middle: the main action, what to do here, and your combo
	local hint = Ui.label("Hint", UDim2.new(0.5, -300, 1, -236), UDim2.fromOffset(600, 28), 20, gui)
	hint.TextStrokeTransparency = 0.4
	local combo = Ui.label("Combo", UDim2.new(0.5, -300, 1, -288), UDim2.fromOffset(600, 46), 34, gui)
	combo.TextStrokeTransparency = 0.2
	combo.TextColor3 = Ui.Gold
	local action = Ui.button("Action", UDim2.new(0.5, 0, 1, -136), UDim2.fromOffset(190, 60), Vector2.new(0.5, 1), Ui.Red, gui)
	action.Visible = false

	local stop = Ui.button("Stop", UDim2.new(0.5, 0, 1, -142), UDim2.fromOffset(150, 46), Vector2.new(0.5, 1), Ui.Panel, gui)
	stop.Text = "STOP"
	stop.TextSize = 18
	stop.Visible = false

	-- Fighting: health, burst and shield
	local healthFill, healthText =
		Chrome.bar("Health", UDim2.new(0.5, -250, 1, -240), UDim2.fromOffset(500, 34), Ui.Green, Color3.fromRGB(24, 130, 66), gui)
	local health = gui:FindFirstChild("Health") :: Frame
	health.Visible = false
	local burst = Ui.button("Burst", UDim2.new(0.5, 105, 1, -136), UDim2.fromOffset(145, 60), Vector2.new(0, 1), Ui.Purple, gui)
	burst.TextSize = 18
	burst.Visible = false
	local shield = Ui.button("Shield", UDim2.new(0.5, -105, 1, -136), UDim2.fromOffset(145, 60), Vector2.new(1, 1), Ui.Blue, gui)
	shield.TextSize = 18
	shield.Visible = false

	-- Left: ryo, and the two menus
	local left = Ui.frame("Left", UDim2.new(0, 16, 0.5, -40), UDim2.fromOffset(220, 260), Vector2.new(0, 0.5), gui)
	left.BackgroundTransparency = 1
	local pill = Ui.frame("Wallet", UDim2.fromOffset(0, 0), UDim2.fromOffset(142, 38), Vector2.zero, left)
	Ui.outline(pill, Ui.Rim)
	Ui.coin(UDim2.fromOffset(20, 19), 28, pill)
	local cash = Ui.label("Cash", UDim2.fromOffset(36, 0), UDim2.new(1, -44, 1, 0), 20, pill)
	cash.TextColor3 = Ui.Gold
	local music = Ui.button("Music", UDim2.fromOffset(152, 0), UDim2.fromOffset(38, 38), Vector2.zero, Ui.Panel, left)
	music.Text = "♪"
	Ui.outline(music, Ui.Rim)
	local voice = Ui.button("Voice", UDim2.fromOffset(196, 0), UDim2.fromOffset(38, 38), Vector2.zero, Ui.Panel, left)
	voice.Text = "🗣️"
	Ui.outline(voice, Ui.Rim)
	local help = Ui.button("Help", UDim2.fromOffset(240, 0), UDim2.fromOffset(38, 38), Vector2.zero, Ui.Panel, left)
	help.Text = "?"
	Ui.outline(help, Ui.Rim)
	-- Only in Roblox Studio
	local test = Ui.button("Test", UDim2.fromOffset(288, 0), UDim2.fromOffset(64, 38), Vector2.zero, Ui.Panel, left)
	test.Text = "TEST"
	test.TextSize = 15
	test.Visible = false
	Ui.outline(test, Ui.Green)
	-- Each menu has its own plate, color and icon, so the two never read as one sign
	local function menu(name: string, y: number, color: Color3, icon: string): TextButton
		local new = Ui.button(name, UDim2.fromOffset(0, y), UDim2.fromOffset(212, 72), Vector2.zero, Ui.Panel, left)
		new.Text = ""
		new.BackgroundTransparency = 1;
		(new:FindFirstChildOfClass("UIStroke") :: UIStroke):Destroy()
		Chrome.plate("Plate", UDim2.fromScale(0, 0), UDim2.fromScale(1, 1), new, color)
		local picture = Ui.label("Icon", UDim2.fromOffset(6, 0), UDim2.new(0, 44, 1, 0), 30, new)
		picture.Text = icon
		local letters = Ui.frame("Word", UDim2.fromOffset(48, 0), UDim2.new(1, -54, 1, -4), Vector2.zero, new)
		letters.BackgroundTransparency = 1
		Chrome.word(string.upper(name), 34, letters)
		local grow = Instance.new("UIScale")
		grow.Parent = new
		new.MouseEnter:Connect(function()
			grow.Scale = 1.07
		end)
		new.MouseLeave:Connect(function()
			grow.Scale = 1
		end)
		return new
	end
	local battle = menu("Battle", 50, Ui.Red, "⚔️")
	local queue = Ui.label("Queue", UDim2.fromOffset(0, 134), UDim2.fromOffset(212, 20), 15, left)
	queue.TextColor3 = Ui.Gold
	queue.TextStrokeTransparency = 0.2
	queue.Text = ""
	local shop = menu("Shop", 166, Ui.Green, "🛒")
	local badge = Ui.label("Badge", UDim2.new(1, -52, 0, -8), UDim2.fromOffset(62, 24), 14, shop)
	badge.BackgroundColor3 = Ui.Gold
	badge.BackgroundTransparency = 0
	badge.TextColor3 = Ui.Panel
	badge.Text = "FREE!"
	badge.ZIndex = 8
	badge.Visible = false
	Ui.round(badge, 12)
	-- Friends in your server, and what they add. Tap it to invite more.
	local friends = Ui.button("Friends", UDim2.fromOffset(0, 252), UDim2.fromOffset(212, 34), Vector2.zero, Ui.Panel, left)
	friends.TextSize = 16
	friends.BackgroundTransparency = 0.15
	Ui.round(friends, 17)

	-- Powers, shown once you unlock them. They fill two short columns: beside the
	-- jump button on a phone, or in the corner on a computer.
	local touch = game:GetService("UserInputService").TouchEnabled
	local size = if touch then 90 else 104
	local order: { TextButton } = {}
	local function power(name: string, icon: string, key: string?, color: Color3): (TextButton, (Chrome.PowerState) -> ())
		local button, show = Chrome.power(name, icon, if touch then nil else key, color, UDim2.new(1, 0, 1, 0), size, gui)
		button.Visible = false
		table.insert(order, button)
		return button, show
	end
	local sprint, showSprint = power("Sprint", "👟", nil, Ui.Green)
	showSprint({ word = "SPRINT" })
	local dash, showDash = power("Dash", "💨", nil, Ui.Purple)
	showDash({ word = "DASH" })
	local form, showForm = power("Form", "⚡", "T", Ui.Orange)
	local fly, showFly = power("Fly", "🦅", "R", Ui.Blue)
	local warp, showWarp = power("Warp", "✨", "G", Ui.Purple)
	local slam, showSlam = power("Slam", "☄️", "C", Ui.Red)
	local clone, showClone = power("Clone", "👥", "X", Ui.Green)
	local function arrange()
		local rows = if touch then 4 else 3
		local count = 0
		for _, button in order do
			if button.Visible then
				local column, row = count // rows, count % rows
				button.Position = if touch
					then UDim2.new(1, -200 - column * 102, 1, -28 - row * 102)
					else UDim2.new(1, -28 - column * 120, 1, -30 - row * 122)
				count += 1
			end
		end
	end

	-- The guardian's health, while you fight it
	local bossFill, bossText =
		Chrome.bar("Boss", UDim2.new(0.5, -300, 0, 156), UDim2.fromOffset(600, 34), Ui.Orange, Color3.fromRGB(170, 40, 30), gui)
	bossText.Text = "STONEHEART"
	local boss = gui:FindFirstChild("Boss") :: Frame
	boss.Visible = false

	local notice = Ui.label("Notice", UDim2.new(0.5, -350, 0, 84), UDim2.fromOffset(700, 36), 26, gui)
	notice.TextStrokeTransparency = 0.3
	notice.Text = ""
	local status = Ui.label("Status", UDim2.new(0.5, -350, 0, 122), UDim2.fromOffset(700, 24), 17, gui)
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
		setLevel = setLevel,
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
		battle = battle,
		shop = shop,
		queue = queue,
		badge = badge,
		music = music,
		rebirth = rebirth,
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
		help = help,
		test = test,
		friends = friends,
		voice = voice,
		top = top,
		boss = boss,
		bossFill = bossFill,
		bossText = bossText,
		notice = notice,
		status = status,
	}
end

return Hud
