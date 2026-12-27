--!strict
-- What every pop-up screen shares: the panel itself, cards, tags and headings.
-- Only one panel is open at a time, and only that one keeps itself up to date.
local Players = game:GetService("Players")

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local PetList = require(Shared:WaitForChild("Pets"))
local Chrome = require(script.Parent.Chrome)
local PetBodies = require(script.Parent.Pets)
local Ui = require(script.Parent.Ui)

local Panels = {
	Card = Color3.fromRGB(34, 46, 92),
	Rim = Color3.fromRGB(74, 92, 150), -- quiet edges, so the chosen card stands out
	Soft = Color3.fromRGB(196, 208, 236), -- for the small print
	Robux = Color3.fromRGB(28, 140, 84),
}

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

-- Passes show as their own attribute.
function Panels.pass(key: string): boolean
	return player:GetAttribute(key) == true
end

-- One number from a list like "a=1,b=2"
function Panels.count(attribute: string, key: string): number
	local found = string.match("," .. (player:GetAttribute(attribute) :: string? or ""), `,{key}=(%d+)`)
	return tonumber(found) or 0
end

function Panels.new(name: string, title: string, width: number, height: number, gui: Instance): Frame
	local new = Ui.frame(name, UDim2.new(0.5, 0, 0.5, -10), UDim2.fromOffset(width, height), Vector2.new(0.5, 0.5), gui)
	new.BackgroundTransparency = 0.05
	new.ZIndex = 10
	new.Visible = false
	new.Active = true -- so taps on the panel don't also train
	Ui.outline(new, Ui.Rim).Thickness = 3
	Chrome.line("Title", UDim2.fromOffset(20, 4), UDim2.new(1, -40, 0, 46), 34, new)(title)
	local close = Ui.button("Close", UDim2.new(1, -10, 0, 10), UDim2.fromOffset(40, 40), Vector2.new(1, 0), Ui.Red, new)
	close.Text = "X"
	close.Activated:Connect(function()
		new.Visible = false
	end)
	panels[name] = new
	refreshers[name] = {}
	building = name
	return new
end

-- Runs while the panel made last is open, a few times a second
function Panels.onRefresh(refresh: () -> ())
	table.insert(refreshers[building], refresh)
end

function Panels.refresh()
	for name, frame in panels do
		if frame.Visible then
			for _, refresh in refreshers[name] do
				refresh()
			end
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
	panels[name].Visible = true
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
