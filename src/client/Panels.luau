--!strict
-- What every pop-up screen shares: the panel itself, cards, tags and headings.
-- Only one panel is open at a time, and only that one keeps itself up to date.
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local PetList = require(Shared:WaitForChild("Pets"))
local Chrome = require(script.Parent.Chrome)
local Icons = require(script.Parent.Icons)
local PetBodies = require(script.Parent.Pets)
local Ui = require(script.Parent.Ui)

local Panels = {
	Card = Color3.fromRGB(82, 58, 58),
	Rim = Ui.Ink,
	Soft = Color3.fromRGB(232, 212, 184), -- for the small print
	Robux = Color3.fromRGB(52, 122, 82),
}

local rgb = Color3.fromRGB
local TILE, BEAM, WOOD, TRIM = rgb(52, 58, 78), rgb(206, 62, 44), rgb(36, 24, 28), rgb(246, 190, 78)

local FIBERS = { { 0.08, 0.22, 26, 12 }, { 0.9, 0.31, 18, -28 }, { 0.04, 0.78, 22, -9 }, { 0.62, 0.95, 34, 4 }, { 0.93, 0.86, 14, 41 }, { 0.36, 0.12, 20, -15 }, { 0.78, 0.13, 28, 7 } }

local player = Players.LocalPlayer
local panels: { [string]: Frame } = {}
local refreshers: { [string]: { () -> () } } = {}
local building = ""

export type Card = { button: TextButton, picture: Frame, name: TextLabel, line: TextLabel, tag: TextLabel }

function Panels.stat(name: string): number
	return player:GetAttribute(name) :: number? or 0
end

-- Is something in one of the player's lists, like "a,b,c"?
function Panels.has(attribute: string, key: string): boolean
	return table.find(string.split(player:GetAttribute(attribute) :: string? or "", ","), key) ~= nil
end

-- A button you can't use yet goes dull, but stays easy to read.
function Panels.dim(button: GuiObject, off: boolean, bright: Color3)
	button.BackgroundColor3 = if off then Panels.Card else bright
end

-- Passes show as their own attribute.
function Panels.pass(key: string): boolean
	return player:GetAttribute(key) == true
end

-- One number from a list like "a=1,b=2"
function Panels.count(attribute: string, key: string): number
	local found = string.match("," .. (player:GetAttribute(attribute) :: string? or ""), `,{key}=(%d+)`)
	return tonumber(found) or 0
end

-- A shrine roof over a panel: dark tiles that curl up at the ends, a red beam,
-- and a lantern hanging from each side
local function roof(width: number, parent: Frame)
	local function board(x: number, y: number, wide: number, tall: number, color: Color3, turn: number, layer: number): Frame
		local new = Ui.frame("Roof", UDim2.fromOffset(x, y), UDim2.fromOffset(wide, tall), Vector2.new(0.5, 0.5), parent)
		new.BackgroundColor3 = color
		new.BackgroundTransparency = 0
		new.Rotation = turn
		new.ZIndex = layer
		Ui.round(new, 5)
		return new
	end
	local middle = width / 2
	board(middle, -6, width + 26, 13, BEAM, 0, 2)
	board(middle, -1, width + 26, 3, TRIM, 0, 3)
	for side = -1, 1, 2 do
		local x = middle + side * (middle + 21)
		board(x, 6, 2, 26, WOOD, 0, 2)
		Icons.draw("Lantern", UDim2.fromOffset(x, 34), 34, parent)
		board(middle + side * (middle + 16), -23, 66, 13, TILE, side * -13, 3)
		board(middle + side * (middle + 45), -31, 9, 9, TRIM, 45, 4)
	end
	board(middle, -17, width + 14, 14, TILE, 0, 4)
	board(middle, -23, width - 10, 3, rgb(92, 104, 130), 0, 5)
end

function Panels.new(name: string, title: string, width: number, height: number, gui: Instance): Frame
	local new = Ui.frame(name, UDim2.new(0.5, 0, 0.5, -10), UDim2.fromOffset(width, height), Vector2.new(0.5, 0.5), gui)
	new.BackgroundColor3 = Ui.Paper
	new.BackgroundTransparency = 0
	new.ZIndex = 10
	new.Visible = false
	new.Active = true -- so taps on the panel don't also train
	Ui.outline(new, WOOD).Thickness = 4
	local inner = Ui.frame("Trim", UDim2.fromOffset(5, 5), UDim2.new(1, -10, 1, -10), Vector2.zero, new)
	inner.BackgroundTransparency = 1
	local trim = Ui.outline(inner, rgb(176, 142, 104))
	trim.Thickness, trim.Transparency = 1.5, 0.3
	for _, spot in FIBERS do -- flecks in the paper, never quite even
		local fleck = Ui.frame("Fleck", UDim2.fromScale(spot[1], spot[2]), UDim2.fromOffset(spot[3], 2), Vector2.zero, new)
		fleck.BackgroundColor3 = rgb(206, 180, 142)
		fleck.BackgroundTransparency = 0.45
		fleck.Rotation = spot[4]
	end
	roof(width, new)
	local grow = Instance.new("UIScale")
	grow.Name = "Grow"
	grow.Parent = new
	Chrome.line("Title", UDim2.fromOffset(20, 4), UDim2.new(1, -40, 0, 46), 34, new)(title)
	local close = Ui.button("Close", UDim2.new(1, -11, 0, 11), UDim2.fromOffset(38, 38), Vector2.new(1, 0), Ui.Red, new)
	close.Text = ""
	Ui.round(close, 19)
	for turn = -45, 45, 90 do
		local line = Ui.frame("Cross", UDim2.fromScale(0.5, 0.5), UDim2.fromOffset(20, 5), Vector2.new(0.5, 0.5), close)
		line.BackgroundColor3 = Ui.White
		line.BackgroundTransparency = 0
		line.Rotation = turn
		line.ZIndex = 3
	end
	close.Activated:Connect(function()
		new.Visible = false
	end)
	panels[name] = new
	refreshers[name] = {}
	building = name
	return new
end

-- A small button in a panel's top left corner that opens another panel
function Panels.corner(name: string, text: string, opens: string, frame: Frame): TextButton
	local new = Ui.button(name, UDim2.fromOffset(14, 12), UDim2.fromOffset(112, 34), Vector2.zero, Ui.Orange, frame)
	new.Text = text
	new.TextSize = 16
	new.Activated:Connect(function()
		Panels.open(opens)
	end)
	return new
end

-- Runs while the panel made last is open, a few times a second
function Panels.onRefresh(refresh: () -> ())
	table.insert(refreshers[building], refresh)
end

-- Words written straight on the paper, not on a card or a button
local words: { [string]: { TextLabel } } = {}
local function onPaper(frame: Instance): { TextLabel }
	local found = {}
	for _, child in frame:GetChildren() do
		if child:IsA("TextLabel") and child.BackgroundTransparency == 1 and not child:FindFirstChildOfClass("UIStroke") then
			table.insert(found, child)
		end
		local clear = child:IsA("GuiObject") and child.BackgroundTransparency == 1 and child.Name ~= "Title"
		if clear and not child:FindFirstChild("Front") then -- not a bar or a plate
			for _, word in onPaper(child) do
				table.insert(found, word)
			end
		end
	end
	return found
end

-- Pale words would vanish on paper, so they're written in a darker shade.
local function ink(list: { TextLabel })
	for _, word in list do
		local color = word.TextColor3
		local bright = color.R * 0.3 + color.G * 0.59 + color.B * 0.11
		if bright > 0.42 then
			local strong = math.max(color.R, color.G, color.B) - math.min(color.R, color.G, color.B) > 0.3
			word.TextColor3 = if strong then color:Lerp(Ui.Ink, 0.5) else Ui.Ink
			word.TextStrokeTransparency = 1
		end
	end
end

function Panels.refresh()
	for name, frame in panels do
		if frame.Visible then
			for _, refresh in refreshers[name] do
				refresh()
			end
			words[name] = words[name] or onPaper(frame)
			ink(words[name])
		end
	end
end

function Panels.close()
	for _, frame in panels do
		frame.Visible = false
	end
end

function Panels.open(name: string)
	Panels.close()
	local frame = panels[name]
	frame.Visible = true
	local grow = frame:FindFirstChild("Grow") :: UIScale
	grow.Scale = 0.9
	TweenService:Create(grow, TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	Panels.refresh()
end

function Panels.toggle(name: string)
	if panels[name].Visible then
		Panels.close()
	else
		Panels.open(name)
	end
end

function Panels.isOpen(): boolean
	for _, frame in panels do
		if frame.Visible then
			return true
		end
	end
	return false
end

function Panels.heading(text: string, y: number, color: Color3, parent: Instance): TextLabel
	local new = Ui.label("Heading", UDim2.fromOffset(22, y), UDim2.new(1, -44, 0, 20), 15, parent)
	new.Text = text
	new.TextColor3 = color
	new.TextXAlignment = Enum.TextXAlignment.Left
	return new
end

-- A small pill that says what something costs, or what a tap does
function Panels.tag(position: UDim2, size: UDim2, textSize: number, parent: Instance): TextLabel
	local new = Ui.label("Tag", position, size, textSize, parent)
	new.BackgroundTransparency = 0
	Ui.round(new, 11)
	return new
end

function Panels.setTag(tag: TextLabel, text: string, color: Color3)
	tag.Text = text
	tag.BackgroundColor3 = color
	tag.TextColor3 = if color == Ui.Gold then Ui.Panel else Ui.White
end

-- A picture, a name, one short line, and a tag
function Panels.card(name: string, position: UDim2, size: Vector2, accent: Color3, parent: Instance): Card
	local button = Ui.button(name, position, UDim2.fromOffset(size.X, size.Y), Vector2.zero, Panels.Card, parent)
	button.Text = ""
	Ui.outline(button, Panels.Rim)
	local picture = Ui.frame("Picture", UDim2.fromOffset(6, 6), UDim2.new(1, -12, 1, -74), Vector2.zero, button)
	picture.BackgroundTransparency = 0
	picture.BackgroundColor3 = accent:Lerp(Ui.Panel, 0.6)
	picture.Active = false
	local title = Ui.label("Name", UDim2.new(0, 4, 1, -66), UDim2.new(1, -8, 0, 20), 16, button)
	local line = Ui.label("Line", UDim2.new(0, 4, 1, -48), UDim2.new(1, -8, 0, 16), 13, button)
	line.TextColor3 = Panels.Soft
	local tag = Panels.tag(UDim2.new(0, 8, 1, -28), UDim2.new(1, -16, 0, 22), 13, button)
	return { button = button, picture = picture, name = title, line = line, tag = tag }
end

-- A window onto a pet. Returns a function that draws one, only when it changes.
function Panels.petView(parent: Instance): (PetList.Pet, number, boolean?, boolean?) -> ()
	local view = Instance.new("ViewportFrame")
	view.Name = "View"
	view.Size = UDim2.fromScale(1, 1)
	view.BackgroundTransparency = 1
	view.Ambient = Color3.fromRGB(190, 180, 200)
	view.LightColor = Color3.fromRGB(255, 244, 226)
	view.LightDirection = Vector3.new(0.5, -1, 0.9)
	view.Parent = parent
	local shown = ""
	return function(pet: PetList.Pet, stage: number, radiant: boolean?, hidden: boolean?)
		local key = `{pet.id}{stage}{radiant}{hidden}`
		if key ~= shown then
			shown = key
			PetBodies.picture(pet, stage, view, radiant, hidden)
		end
	end
end

return Panels
