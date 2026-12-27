--!strict
-- Builds the on-screen display. init.client.luau fills in the numbers.
local WHITE = Color3.new(1, 1, 1)
local PANEL = Color3.fromRGB(22, 25, 38)
local STRENGTH = Color3.fromRGB(240, 80, 75)
local STAMINA = Color3.fromRGB(60, 200, 110)
local REBIRTH = Color3.fromRGB(130, 85, 235)

local Hud = {}

local function round(parent: Instance, radius: number)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, radius)
	corner.Parent = parent
end

local function frame(name: string, position: UDim2, size: UDim2, anchor: Vector2, parent: Instance): Frame
	local new = Instance.new("Frame")
	new.Name = name
	new.AnchorPoint = anchor
	new.Position = position
	new.Size = size
	new.BackgroundColor3 = PANEL
	new.BackgroundTransparency = 0.2
	new.BorderSizePixel = 0
	new.Parent = parent
	round(new, 10)
	return new
end

local function style(text: TextLabel | TextButton, size: number)
	text.Font = Enum.Font.GothamBold
	text.TextSize = size
	text.TextColor3 = WHITE
	text.BorderSizePixel = 0
end

local function label(name: string, position: UDim2, size: UDim2, textSize: number, parent: Instance): TextLabel
	local new = Instance.new("TextLabel")
	new.Name = name
	new.Position = position
	new.Size = size
	new.BackgroundTransparency = 1
	new.Parent = parent
	style(new, textSize)
	return new
end

local function button(name: string, position: UDim2, size: UDim2, anchor: Vector2, color: Color3, parent: Instance): TextButton
	local new = Instance.new("TextButton")
	new.Name = name
	new.AnchorPoint = anchor
	new.Position = position
	new.Size = size
	new.BackgroundColor3 = color
	new.Parent = parent
	style(new, 22)
	round(new, 12)
	return new
end

local function bar(name: string, y: number, color: Color3, parent: Instance): (Frame, TextLabel)
	local back = frame(name, UDim2.fromOffset(0, y), UDim2.new(1, 0, 0, 36), Vector2.zero, parent)
	local fill = frame("Fill", UDim2.fromScale(0, 0), UDim2.fromScale(0, 1), Vector2.zero, back)
	fill.BackgroundColor3 = color
	fill.BackgroundTransparency = 0
	local text = label("Text", UDim2.fromScale(0, 0), UDim2.fromScale(1, 1), 18, back)
	text.ZIndex = 2
	text.TextStrokeTransparency = 0.5
	return fill, text
end

function Hud.build(parent: Instance)
	local gui = Instance.new("ScreenGui")
	gui.Name = "Hud"
	gui.ResetOnSpawn = false
	local scale = Instance.new("UIScale")
	scale.Parent = gui

	-- Top: your nametag and aura
	local top = frame("Top", UDim2.new(0.5, 0, 0, 8), UDim2.fromOffset(320, 66), Vector2.new(0.5, 0), gui)
	local playerName = label("PlayerName", UDim2.fromOffset(0, 6), UDim2.new(1, 0, 0, 28), 22, top)
	local aura = label("Aura", UDim2.fromOffset(0, 34), UDim2.new(1, 0, 0, 24), 18, top)

	-- Bottom: strength and stamina
	local bottom = frame("Bottom", UDim2.new(0.5, 0, 1, -14), UDim2.fromOffset(500, 106), Vector2.new(0.5, 1), gui)
	bottom.BackgroundTransparency = 1
	local level = label("Level", UDim2.fromOffset(0, 0), UDim2.new(1, 0, 0, 24), 18, bottom)
	level.TextStrokeTransparency = 0.5
	local strengthFill, strengthText = bar("Strength", 26, STRENGTH, bottom)
	local staminaFill, staminaText = bar("Stamina", 70, STAMINA, bottom)

	-- Middle: what to do in this area, and the train button
	local hint = label("Hint", UDim2.new(0.5, -250, 1, -232), UDim2.fromOffset(500, 28), 20, gui)
	hint.TextStrokeTransparency = 0.4
	local trainButton =
		button("Train", UDim2.new(0.5, 0, 1, -136), UDim2.fromOffset(190, 60), Vector2.new(0.5, 1), STRENGTH, gui)
	trainButton.Text = "TRAIN"
	trainButton.Visible = false

	-- Right: rebirth
	local panel = frame("Rebirth", UDim2.new(1, -14, 0.5, -30), UDim2.fromOffset(220, 150), Vector2.new(1, 0.5), gui)
	local rebirthInfo = label("Info", UDim2.fromOffset(0, 8), UDim2.new(1, 0, 0, 84), 16, panel)
	local rebirthButton =
		button("Button", UDim2.new(0.5, 0, 1, -10), UDim2.new(1, -20, 0, 42), Vector2.new(0.5, 1), REBIRTH, panel)

	-- Phones: sprint button beside the jump button
	local sprintButton =
		button("Sprint", UDim2.new(1, -200, 1, -24), UDim2.fromOffset(120, 80), Vector2.new(1, 1), STAMINA, gui)
	sprintButton.Text = "SPRINT"
	sprintButton.Visible = false

	local notice = label("Notice", UDim2.new(0.5, -350, 0, 90), UDim2.fromOffset(700, 36), 26, gui)
	notice.TextStrokeTransparency = 0.3
	notice.Text = ""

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
		trainButton = trainButton,
		rebirthInfo = rebirthInfo,
		rebirthButton = rebirthButton,
		sprintButton = sprintButton,
		notice = notice,
	}
end

-- A small piece of text that floats in the world
function Hud.popup(message: string, color: Color3): (BillboardGui, TextLabel)
	local gui = Instance.new("BillboardGui")
	gui.Name = "Popup"
	gui.Size = UDim2.fromScale(4, 1)
	gui.LightInfluence = 0
	gui.Brightness = 2
	gui.ResetOnSpawn = false
	local text = label("Text", UDim2.fromScale(0, 0), UDim2.fromScale(1, 1), 20, gui)
	text.TextScaled = true
	text.Text = message
	text.TextColor3 = color
	text.TextStrokeTransparency = 0.3
	return gui, text
end

return Hud
