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
	local health = Ui.frame("Health", UDim2.new(0.5, 0, 1, -206), UDim2.fromOffset(500, 28), Vector2.new(0.5, 1), gui)
	local healthFill = Ui.frame("Fill", UDim2.fromScale(0, 0), UDim2.fromScale(1, 1), Vector2.zero, health)
	healthFill.BackgroundColor3 = Ui.Blue
	healthFill.BackgroundTransparency = 0
	local healthText = Ui.label("Text", UDim2.fromScale(0, 0), UDim2.fromScale(1, 1), 16, health)
	healthText.ZIndex = 2
	health.Visible = false
	local burst = Ui.button("Burst", UDim2.new(0.5, 105, 1, -136), UDim2.fromOffset(145, 60), Vector2.new(0, 1), Ui.Purple, gui)
	burst.TextSize = 18
	burst.Visible = false
	local shield = Ui.button("Shield", UDim2.new(0.5, -105, 1, -136), UDim2.fromOffset(145, 60), Vector2.new(1, 1), Ui.Blue, gui)
	shield.TextSize = 18
	shield.Visible = false

	-- Left: cash, and the two menus
	local left = Ui.frame("Left", UDim2.new(0, 16, 0.5, -40), UDim2.fromOffset(220, 236), Vector2.new(0, 0.5), gui)
	left.BackgroundTransparency = 1
	local pill = Ui.frame("Wallet", UDim2.fromOffset(0, 0), UDim2.fromOffset(142, 38), Vector2.zero, left)
	Ui.outline(pill, Ui.Rim)
	local cash = Ui.label("Cash", UDim2.fromScale(0, 0), UDim2.fromScale(1, 1), 22, pill)
	cash.TextColor3 = Ui.Green
	local music = Ui.button("Music", UDim2.fromOffset(152, 0), UDim2.fromOffset(38, 38), Vector2.zero, Ui.Panel, left)
	music.Text = "♪"
	Ui.outline(music, Ui.Rim)
	local function menu(name: string, y: number, size: number): TextButton
		local new = Ui.button(name, UDim2.fromOffset(0, y), UDim2.fromOffset(212, 74), Vector2.zero, Ui.Panel, left)
		new.Text = ""
		new.BackgroundTransparency = 1
		Chrome.word(string.upper(name), size, new)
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
	local battle = menu("Battle", 50, 50)
	local queue = Ui.label("Queue", UDim2.fromOffset(0, 124), UDim2.fromOffset(212, 20), 15, left)
	queue.TextColor3 = Ui.Gold
	queue.TextStrokeTransparency = 0.2
	queue.Text = ""
	local shop = menu("Shop", 146, 50)
	local badge = Ui.label("Badge", UDim2.new(1, -52, 0, -8), UDim2.fromOffset(62, 24), 14, shop)
	badge.BackgroundColor3 = Ui.Gold
	badge.BackgroundTransparency = 0
	badge.TextColor3 = Ui.Panel
	badge.Text = "FREE!"
	badge.ZIndex = 8
	badge.Visible = false
	Ui.round(badge, 12)

	-- Phones: buttons beside the jump button
	local sprint = Ui.button("Sprint", UDim2.new(1, -200, 1, -24), UDim2.fromOffset(120, 74), Vector2.new(1, 1), Ui.Green, gui)
	sprint.Text = "SPRINT"
	sprint.Visible = false
	local dash = Ui.button("Dash", UDim2.new(1, -200, 1, -108), UDim2.fromOffset(120, 74), Vector2.new(1, 1), Ui.Purple, gui)
	dash.Text = "DASH"
	dash.Visible = false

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
		dash = dash,
		notice = notice,
		status = status,
	}
end

return Hud
