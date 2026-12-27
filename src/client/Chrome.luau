--!strict
-- Big words, changing lines and glossy bars in the style of the game's lettering.
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Lettering = require(Shared:WaitForChild("Lettering"))
local Ui = require(script.Parent.Ui)

local Chrome = {}

local WHITE = Color3.new(1, 1, 1)
local rgb = Color3.fromRGB
-- How wide each capital is, as a share of the text size
local WIDTHS: { [string]: number } = { A = 0.8, B = 0.76, E = 0.68, H = 0.82, L = 0.62, O = 0.85, P = 0.74, S = 0.7, T = 0.68 }

-- What a power button shows. locked is what you need to unlock it. share is how
-- much of the wait, or of the power, is left.
export type PowerState = { word: string, locked: string?, seconds: number?, share: number?, active: boolean? }

local function holder(name: string, parent: Instance): Frame
	local new = Instance.new("Frame")
	new.Name = name
	new.BackgroundTransparency = 1
	new.Parent = parent
	return new
end

-- A big word, one letter at a time so it can arch, in the middle of the parent
function Chrome.word(text: string, size: number, parent: GuiObject)
	local total = 0
	for letter in string.gmatch(text, ".") do
		total += WIDTHS[letter] or 0.75
	end
	local x = -total / 2
	for letter in string.gmatch(text, ".") do
		local width = WIDTHS[letter] or 0.75
		local middle = (x + width / 2) / (total / 2) -- -1 at the left end, 1 at the right
		x += width
		local new = holder("Letter", parent)
		new.AnchorPoint = Vector2.new(0.5, 0.5)
		new.Size = UDim2.fromOffset(size * 1.2, size * 1.2)
		new.Position = UDim2.new(0.5, middle * total / 2 * size, 0.5, middle * middle * size * 0.12)
		new.Rotation = middle * 5
		Lettering.write(letter, size, new, Vector2.new(0.09, 0.15))
	end
end

-- One line of lettering that can change. Returns a function that sets the text.
function Chrome.line(name: string, position: UDim2, size: UDim2, textSize: number, parent: Instance): ((string) -> (), Frame)
	local new = holder(name, parent)
	new.Position = position
	new.Size = size
	new.ZIndex = 5
	Lettering.write("", textSize, new, Vector2.new(0.004, 0.09))
	return function(text: string)
		Lettering.set(new, text)
	end, new
end

-- A glossy plate with a silver rim and an orange edge underneath. Dark, unless given a color.
function Chrome.plate(name: string, position: UDim2, size: UDim2, parent: Instance, color: Color3?): Frame
	local new = holder(name, parent)
	new.Position = position
	new.Size = size
	local edge = Ui.frame("Edge", UDim2.fromOffset(0, 6), UDim2.fromScale(1, 1), Vector2.zero, new)
	edge.BackgroundColor3 = WHITE
	edge.BackgroundTransparency = 0
	Lettering.side(edge)
	local front = Ui.frame("Front", UDim2.fromScale(0, 0), UDim2.fromScale(1, 1), Vector2.zero, new)
	front.BackgroundColor3 = WHITE
	front.BackgroundTransparency = 0
	local tint: Color3 = color or rgb(18, 26, 58)
	local top, middle, bottom = tint:Lerp(WHITE, if color then 0.35 else 0.12), tint, tint:Lerp(rgb(8, 12, 34), if color then 0.35 else 0)
	Lettering.shade(front, { { at = 0, color = top }, { at = 0.45, color = middle }, { at = 1, color = bottom } })
	Lettering.rim(front).Thickness = 2.5
	return new
end

-- A bar that fills up. bright and deep are the two halves of its shine.
function Chrome.bar(name: string, position: UDim2, size: UDim2, bright: Color3, deep: Color3, parent: Instance): (Frame, TextLabel)
	local back = Chrome.plate(name, position, size, parent)
	local well = holder("Well", back)
	well.Position = UDim2.fromOffset(4, 4)
	well.Size = UDim2.new(1, -8, 1, -8)
	well.ZIndex = 2
	local fill = Ui.frame("Fill", UDim2.fromScale(0, 0), UDim2.fromScale(0, 1), Vector2.zero, well)
	fill.BackgroundColor3 = WHITE
	fill.BackgroundTransparency = 0
	Ui.round(fill, 6)
	Lettering.shade(fill, {
		{ at = 0, color = bright:Lerp(WHITE, 0.45) },
		{ at = 0.45, color = bright },
		{ at = 0.5, color = deep },
		{ at = 1, color = bright },
	})
	local text = Ui.label("Text", UDim2.fromScale(0, 0), UDim2.fromScale(1, 1), 17, back)
	text.ZIndex = 4
	local outline = Instance.new("UIStroke")
	outline.Thickness = 2
	outline.Color = rgb(8, 12, 34)
	outline.Parent = text
	return fill, text
end

-- A square button for a power: a picture, its name in the game's lettering, and
-- its key. A shade drains away as it recharges, and its rim turns gold in use.
-- Returns the button and a function that updates it.
function Chrome.power(name: string, icon: string, key: string?, color: Color3, position: UDim2, size: number, parent: Instance): (TextButton, (PowerState) -> ())
	local button = Ui.button(name, position, UDim2.fromOffset(size, size), Vector2.new(1, 1), color, parent)
	button.Text = ""
	button.BackgroundTransparency = 1;
	(button:FindFirstChildOfClass("UIStroke") :: UIStroke):Destroy()
	local plate = Chrome.plate("Plate", UDim2.fromScale(0, 0), UDim2.fromScale(1, 1), button, color)
	local front = plate:FindFirstChild("Front") :: Frame
	local rim = front:FindFirstChildOfClass("UIStroke") :: UIStroke
	local shine = Ui.frame("Shine", UDim2.fromScale(0.08, 0.05), UDim2.fromScale(0.84, 0.3), Vector2.zero, button)
	shine.BackgroundColor3 = WHITE
	shine.BackgroundTransparency = 0.82
	shine.ZIndex = 2
	local picture = Ui.label("Icon", UDim2.fromScale(0, 0.06), UDim2.fromScale(1, 0.56), math.floor(size * 0.46), button)
	picture.Text = icon
	picture.ZIndex = 3

	local shade = Ui.frame("Shade", UDim2.fromScale(0, 1), UDim2.fromScale(1, 0), Vector2.new(0, 1), button)
	shade.BackgroundColor3 = rgb(8, 12, 34)
	shade.BackgroundTransparency = 0.35
	shade.ZIndex = 4
	local note = Ui.label("Note", UDim2.fromScale(0, 0.1), UDim2.fromScale(1, 0.48), math.floor(size * 0.36), button)
	note.ZIndex = 6
	local ink = Instance.new("UIStroke")
	ink.Thickness = 2.5
	ink.Color = rgb(8, 12, 34)
	ink.Parent = note
	local setWord, word = Chrome.line("Word", UDim2.fromScale(0, 0.62), UDim2.fromScale(1, 0.3), math.floor(size * 0.25), button)
	word.ZIndex = 7

	if key then
		local cap = Ui.frame("Key", UDim2.fromOffset(-7, -7), UDim2.fromOffset(28, 28), Vector2.zero, button)
		cap.BackgroundColor3 = WHITE
		cap.BackgroundTransparency = 0
		cap.ZIndex = 8
		Ui.round(cap, 8)
		Ui.outline(cap, rgb(18, 26, 58))
		local letter = Ui.label("Letter", UDim2.fromScale(0, 0), UDim2.fromScale(1, 1), 17, cap)
		letter.Text = key
		letter.TextColor3 = rgb(18, 26, 58)
	end

	local grow = Instance.new("UIScale")
	grow.Parent = button
	button.MouseEnter:Connect(function()
		grow.Scale = 1.07
	end)
	button.MouseLeave:Connect(function()
		grow.Scale = 1
	end)

	return button, function(state: PowerState)
		local seconds = state.seconds
		setWord(state.word)
		note.Text = if state.locked then state.locked elseif seconds then tostring(math.ceil(seconds)) else ""
		note.TextSize = math.floor(size * (if state.locked then 0.17 else 0.36))
		note.TextColor3 = if state.active or state.locked then Ui.Gold else WHITE
		picture.TextTransparency = if state.locked then 0.65 elseif seconds then 0.55 else 0
		shade.Size = UDim2.fromScale(1, if state.locked then 1 elseif state.active then 0 else math.clamp(state.share or 0, 0, 1))
		rim.Thickness = if state.active then 5 else 2.5
		rim.Color = if state.active then Ui.Gold else WHITE
	end
end

return Chrome
