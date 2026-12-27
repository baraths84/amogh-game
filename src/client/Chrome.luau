--!strict
-- Big words, changing lines and glossy bars in the style of the game's lettering.
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Lettering = require(Shared:WaitForChild("Lettering"))
local Icons = require(script.Parent.Icons)
local Ui = require(script.Parent.Ui)

local Chrome = {}

local WHITE = Color3.new(1, 1, 1)
local rgb = Color3.fromRGB

-- What a power button shows. share is how much of
-- the wait, or of the power, is left.
export type PowerState = { word: string, seconds: number?, share: number?, active: boolean? }

local function holder(name: string, parent: Instance): Frame
	local new = Instance.new("Frame")
	new.Name = name
	new.BackgroundTransparency = 1
	new.Parent = parent
	return new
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

-- A glossy plate with a silver rim and an orange edge underneath. Dark, unless
-- given a color. depth is how far the edge shows, in pixels.
function Chrome.plate(name: string, position: UDim2, size: UDim2, parent: Instance, color: Color3?, depth: number?): Frame
	local new = holder(name, parent)
	new.Position = position
	new.Size = size
	local edge = Ui.frame("Edge", UDim2.fromOffset(0, depth or 6), UDim2.fromScale(1, 1), Vector2.zero, new)
	edge.BackgroundColor3 = WHITE
	edge.BackgroundTransparency = 0
	Lettering.side(edge)
	local front = Ui.frame("Front", UDim2.fromScale(0, 0), UDim2.fromScale(1, 1), Vector2.zero, new)
	front.BackgroundColor3 = WHITE
	front.BackgroundTransparency = 0
	local tint: Color3 = color or rgb(18, 26, 58)
	local top, middle, bottom = tint:Lerp(WHITE, if color then 0.35 else 0.12), tint, tint:Lerp(rgb(8, 12, 34), if color then 0.35 else 0)
	Lettering.shade(front, { { at = 0, color = top }, { at = 0.45, color = middle }, { at = 1, color = bottom } })
	Lettering.rim(front).Thickness = if depth then 1.5 else 2.5
	return new
end

-- A bar that fills up, thin or thick. bright and deep are the two halves of its shine.
function Chrome.bar(name: string, position: UDim2, size: UDim2, bright: Color3, deep: Color3, parent: Instance): (Frame, TextLabel)
	local thin = size.Y.Offset < 26
	local gap = if thin then 2 else 4
	local back = Chrome.plate(name, position, size, parent, nil, if thin then 2 else nil)
	local well = holder("Well", back)
	well.Position = UDim2.fromOffset(gap, gap)
	well.Size = UDim2.new(1, -gap * 2, 1, -gap * 2)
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
	local text = Ui.label("Text", UDim2.fromScale(0, 0), UDim2.fromScale(1, 1), if thin then 13 else 17, back)
	text.ZIndex = 4
	local outline = Instance.new("UIStroke")
	outline.Thickness = 2
	outline.Color = rgb(8, 12, 34)
	outline.Parent = text
	return fill, text
end

-- A small button for a power: a picture and its key. Its name shows only while
-- the mouse is on it. A shade drains away as it recharges, and its rim turns
-- gold in use. Returns the button and a function that updates it.
function Chrome.power(name: string, icon: string, key: string?, color: Color3, position: UDim2, size: number, parent: Instance): (TextButton, (PowerState) -> ())
	local button = Ui.button(name, position, UDim2.fromOffset(size, size), Vector2.new(1, 1), color, parent)
	button.Text = ""
	button.BackgroundColor3 = color:Lerp(rgb(10, 14, 36), 0.3)
	button.BackgroundTransparency = 0.1
	local rim = button:FindFirstChildOfClass("UIStroke") :: UIStroke
	rim.Color = WHITE
	local picture = Icons.draw(icon, UDim2.fromScale(0.5, 0.5), math.floor(size * 0.72), button)

	local shade = Ui.frame("Shade", UDim2.fromScale(0, 1), UDim2.fromScale(1, 0), Vector2.new(0, 1), button)
	shade.BackgroundColor3 = rgb(8, 12, 34)
	shade.BackgroundTransparency = 0.35
	shade.ZIndex = 4
	local note = Ui.label("Note", UDim2.fromScale(0, 0), UDim2.fromScale(1, 1), math.floor(size * 0.42), button)
	note.ZIndex = 6
	local ink = Instance.new("UIStroke")
	ink.Thickness = 2
	ink.Color = rgb(8, 12, 34)
	ink.Parent = note
	local word = Ui.label("Word", UDim2.new(0, -20, 0, -24), UDim2.new(1, 40, 0, 18), 14, button)
	word.TextStrokeTransparency = 0.2
	word.Visible = false

	if key then
		local cap = Ui.frame("Key", UDim2.fromOffset(-6, -6), UDim2.fromOffset(18, 18), Vector2.zero, button)
		cap.BackgroundColor3 = WHITE
		cap.BackgroundTransparency = 0
		cap.ZIndex = 8
		Ui.round(cap, 5)
		local letter = Ui.label("Letter", UDim2.fromScale(0, 0), UDim2.fromScale(1, 1), 13, cap)
		letter.Text = key
		letter.TextColor3 = rgb(18, 26, 58)
	end
	button.MouseEnter:Connect(function()
		word.Visible = true
	end)
	button.MouseLeave:Connect(function()
		word.Visible = false
	end)

	local faded = false
	return button, function(state: PowerState)
		local seconds = state.seconds
		word.Text = state.word
		note.Text = if seconds then tostring(math.ceil(seconds)) else ""
		note.TextColor3 = if state.active then Ui.Gold else WHITE
		if (seconds ~= nil) ~= faded then
			faded = seconds ~= nil
			Icons.fade(picture, if faded then 0.6 else 0)
		end
		shade.Size = UDim2.fromScale(1, if state.active then 0 else math.clamp(state.share or 0, 0, 1))
		rim.Thickness = if state.active then 3 else 1.5
		rim.Color = if state.active then Ui.Gold else WHITE
	end
end

return Chrome
