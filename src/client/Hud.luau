--!strict
-- Builds the main on-screen display. init.client.luau fills in the numbers.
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
	local playerName = Ui.label("PlayerName", UDim2.fromOffset(0, 6), UDim2.new(1, 0, 0, 28), 22, top)
	local aura = Ui.label("Aura", UDim2.fromOffset(0, 34), UDim2.new(1, 0, 0, 24), 18, top)

	-- Bottom: strength and stamina
	local bottom = Ui.frame("Bottom", UDim2.new(0.5, 0, 1, -14), UDim2.fromOffset(500, 106), Vector2.new(0.5, 1), gui)
	bottom.BackgroundTransparency = 1
	local level = Ui.label("Level", UDim2.fromOffset(0, 0), UDim2.new(1, 0, 0, 24), 18, bottom)
	level.TextStrokeTransparency = 0.5
	local strengthFill, strengthText = Ui.bar("Strength", 26, Ui.Red, bottom)
	local staminaFill, staminaText = Ui.bar("Stamina", 70, Ui.Green, bottom)

	-- Middle: the main action, what to do here, and your combo
	local hint = Ui.label("Hint", UDim2.new(0.5, -300, 1, -236), UDim2.fromOffset(600, 28), 20, gui)
	hint.TextStrokeTransparency = 0.4
	local combo = Ui.label("Combo", UDim2.new(0.5, -300, 1, -288), UDim2.fromOffset(600, 46), 34, gui)
	combo.TextStrokeTransparency = 0.2
	combo.TextColor3 = Ui.Gold
	local action = Ui.button("Action", UDim2.new(0.5, 0, 1, -136), UDim2.fromOffset(190, 60), Vector2.new(0.5, 1), Ui.Red, gui)
	action.Visible = false

	-- The beat: this outline shrinks onto the button, and you tap when they meet
	local beat = Ui.frame("Beat", UDim2.new(0.5, 0, 1, -166), UDim2.fromOffset(190, 60), Vector2.new(0.5, 0.5), gui)
	beat.BackgroundTransparency = 1
	beat.Visible = false
	local outline = Instance.new("UIStroke")
	outline.Color = Ui.Gold
	outline.Thickness = 4
	outline.Parent = beat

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

	-- Left: cash and menus
	local left = Ui.frame("Left", UDim2.new(0, 14, 0.5, -40), UDim2.fromOffset(180, 244), Vector2.new(0, 0.5), gui)
	left.BackgroundTransparency = 1
	local cash = Ui.label("Cash", UDim2.fromOffset(0, 0), UDim2.new(1, 0, 0, 36), 26, left)
	cash.TextColor3 = Ui.Green
	cash.TextStrokeTransparency = 0.4
	cash.TextXAlignment = Enum.TextXAlignment.Left
	local function menu(name: string, y: number, color: Color3): TextButton
		local new = Ui.button(name, UDim2.fromOffset(0, y), UDim2.fromOffset(170, 46), Vector2.zero, color, left)
		new.Text = string.upper(name)
		new.TextSize = 20
		return new
	end
	local battle = menu("Battle", 40, Ui.Red)
	local shop = menu("Shop", 92, Ui.Purple)
	local rewards = menu("Rewards", 144, Ui.Gold)
	rewards.TextColor3 = Ui.Panel
	local invite = menu("Invite", 196, Ui.Blue)

	-- Right: rebirth, and what the next one unlocks
	local panel = Ui.frame("Rebirth", UDim2.new(1, -14, 0.5, -40), UDim2.fromOffset(230, 206), Vector2.new(1, 0.5), gui)
	local rebirthInfo = Ui.label("Info", UDim2.fromOffset(0, 8), UDim2.new(1, 0, 0, 72), 16, panel)
	local nextUnlock = Ui.label("Next", UDim2.fromOffset(6, 84), UDim2.new(1, -12, 0, 60), 14, panel)
	nextUnlock.TextColor3 = Ui.Gold
	nextUnlock.TextWrapped = true
	local rebirthButton =
		Ui.button("Button", UDim2.new(0.5, 0, 1, -10), UDim2.new(1, -20, 0, 42), Vector2.new(0.5, 1), Ui.Purple, panel)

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
		scale = scale,
		playerName = playerName,
		aura = aura,
		level = level,
		strengthFill = strengthFill,
		strengthText = strengthText,
		staminaFill = staminaFill,
		staminaText = staminaText,
		hint = hint,
		combo = combo,
		action = action,
		beat = beat,
		health = health,
		healthFill = healthFill,
		healthText = healthText,
		burst = burst,
		shield = shield,
		cash = cash,
		battle = battle,
		shop = shop,
		rewards = rewards,
		invite = invite,
		rebirthInfo = rebirthInfo,
		nextUnlock = nextUnlock,
		rebirthButton = rebirthButton,
		sprint = sprint,
		dash = dash,
		notice = notice,
		status = status,
	}
end

return Hud
