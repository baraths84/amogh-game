--!strict
-- Paper lanterns, drawn with plain frames so there is nothing to upload. They
-- are the main buttons, the seven daily rewards and the lights of the wheel.
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Lettering = require(Shared:WaitForChild("Lettering"))
local Ui = require(script.Parent.Ui)

local rgb = Color3.fromRGB
local WHITE = Color3.new(1, 1, 1)
local WOOD, INK = rgb(74, 40, 34), rgb(34, 18, 28)

export type Lantern = {
	button: TextButton,
	body: Frame, -- pictures go in here
	light: (boolean) -> (), -- lit or not
	alert: (string?) -> (), -- a red mark with a word in it, or nothing
}

local Lanterns = {}

-- A lantern on a short string, width wide and a little taller
function Lanterns.new(name: string, position: UDim2, width: number, color: Color3, parent: Instance): Lantern
	local button = Instance.new("TextButton")
	button.Name = name
	button.Position = position
	button.Size = UDim2.fromOffset(width, math.floor(width * 1.16))
	button.BackgroundTransparency = 1
	button.Text = ""
	button.Parent = parent

	local function wood(y: number, wide: number)
		local bar = Ui.frame("Wood", UDim2.fromScale(0.5, y), UDim2.fromScale(wide, 0.09), Vector2.new(0.5, 0.5), button)
		bar.BackgroundColor3 = WOOD
		bar.BackgroundTransparency = 0
		bar.ZIndex = 3
		Ui.round(bar, 3)
	end
	local cord = Ui.frame("Cord", UDim2.new(0.5, 0, 0, -8), UDim2.new(0, 2, 0, 12), Vector2.new(0.5, 0), button)
	cord.BackgroundColor3 = WOOD
	cord.BackgroundTransparency = 0
	wood(0.06, 0.5)
	wood(0.95, 0.42)

	local body = Ui.frame("Body", UDim2.fromScale(0.5, 0.5), UDim2.fromScale(0.96, 0.86), Vector2.new(0.5, 0.5), button)
	body.BackgroundColor3 = WHITE
	body.BackgroundTransparency = 0
	Ui.round(body, math.floor(width * 0.3))
	Lettering.shade(body, {
		{ at = 0, color = color:Lerp(INK, 0.22) },
		{ at = 0.3, color = color },
		{ at = 0.62, color = color:Lerp(rgb(255, 214, 130), 0.28) },
		{ at = 1, color = color:Lerp(INK, 0.3) },
	})
	local edge = Ui.outline(body, INK)
	for _, y in { 0.2, 0.8 } do -- the bamboo ribs under the paper
		local rib = Ui.frame("Rib", UDim2.fromScale(0.5, y), UDim2.new(0.94, 0, 0, 1), Vector2.new(0.5, 0.5), body)
		rib.BackgroundColor3 = INK
		rib.BackgroundTransparency = 0.65
	end
	local unlit = Ui.frame("Unlit", UDim2.fromScale(0, 0), UDim2.fromScale(1, 1), Vector2.zero, body)
	unlit.BackgroundColor3 = rgb(20, 18, 44)
	unlit.BackgroundTransparency = 1
	Ui.round(unlit, math.floor(width * 0.3))

	local mark = Ui.label("Alert", UDim2.new(1, -math.floor(width * 0.34), 0, -4), UDim2.fromOffset(math.floor(width * 0.42), math.floor(width * 0.3)), math.floor(width * 0.24), button)
	mark.BackgroundTransparency = 0
	mark.BackgroundColor3 = Ui.Red
	mark.ZIndex = 6
	mark.Visible = false
	Ui.round(mark, 20)
	Ui.outline(mark, WHITE)

	local grow = Instance.new("UIScale")
	grow.Parent = button
	button.MouseEnter:Connect(function()
		grow.Scale = 1.08
	end)
	button.MouseLeave:Connect(function()
		grow.Scale = 1
	end)
	return {
		button = button,
		body = body,
		light = function(on: boolean)
			unlit.BackgroundTransparency = if on then 1 else 0.35
			edge.Color = if on then Ui.Gold else INK
		end,
		alert = function(text: string?)
			mark.Visible = text ~= nil
			mark.Text = text or ""
		end,
	}
end

-- A simple shape for the pictures below, placed by its middle
local function shape(name: string, x: number, y: number, wide: number, tall: number, color: Color3, round: boolean, parent: Instance): Frame
	local new = Ui.frame(name, UDim2.fromScale(x, y), UDim2.fromScale(wide, tall), Vector2.new(0.5, 0.5), parent)
	new.BackgroundColor3 = color
	new.BackgroundTransparency = 0
	Ui.round(new, if round then 100 else 2)
	return new
end

local function canvas(parent: Instance): Frame
	local new = Ui.frame("Picture", UDim2.fromScale(0.5, 0.42), UDim2.fromScale(0.72, 0.72), Vector2.new(0.5, 0.5), parent)
	new.BackgroundTransparency = 1
	new.ZIndex = 2
	local square = Instance.new("UIAspectRatioConstraint")
	square.Parent = new
	return new
end

Lanterns.Pictures = {}

-- Two brushes of energy crossing
function Lanterns.Pictures.Battle(parent: Instance)
	local new = canvas(parent)
	for side = -1, 1, 2 do
		local blade = shape("Blade", 0.5, 0.42, 0.17, 1.05, WHITE, true, new)
		blade.Rotation = side * 42
		Ui.outline(blade, INK)
		local grip = shape("Grip", 0.5 - side * 0.33, 0.8, 0.36, 0.14, WOOD, true, new)
		grip.Rotation = side * 42
		Ui.outline(grip, INK)
	end
	Ui.outline(shape("Spark", 0.5, 0.42, 0.3, 0.3, rgb(255, 226, 110), true, new), INK)
end

function Lanterns.Pictures.Shop(parent: Instance)
	local new = canvas(parent)
	for i, at in { { 0.3, 0.6 }, { 0.72, 0.6 }, { 0.5, 0.4 } } do
		local coin = shape("Coin", at[1], at[2], 0.42, 0.68, if i == 3 then rgb(255, 214, 92) else rgb(236, 170, 52), true, new)
		coin.Rotation = (i - 2) * 9
		Ui.outline(coin, INK)
		shape("Line", 0.5, 0.42, 0.55, 0.06, rgb(150, 92, 20), true, coin)
		shape("Line", 0.5, 0.58, 0.55, 0.06, rgb(150, 92, 20), true, coin)
	end
end

-- A round little spirit with a flame on top
function Lanterns.Pictures.Spirits(parent: Instance)
	local new = canvas(parent)
	local flame = shape("Flame", 0.5, 0.16, 0.28, 0.42, rgb(120, 236, 222), true, new)
	flame.Rotation = 14
	Ui.outline(flame, INK)
	for _, x in { 0.2, 0.8 } do
		Ui.outline(shape("Ear", x, 0.4, 0.28, 0.3, rgb(214, 250, 244), true, new), INK)
	end
	local head = shape("Head", 0.5, 0.62, 0.86, 0.74, rgb(240, 255, 252), true, new)
	Ui.outline(head, INK)
	for _, x in { 0.32, 0.68 } do
		shape("Eye", x, 0.5, 0.13, 0.26, INK, true, head)
		shape("Cheek", x + (x - 0.5) * 0.7, 0.72, 0.16, 0.12, rgb(255, 160, 170), true, head)
	end
end

-- Your spirit tree. It grows a clear step with every rebirth: taller, with one more
-- thing on it each time, and past those its leaves change color. The number is
-- rebirths, and the part after the point is how close the next one is.
local STEPS = { -- x, y, size, and what it is, in the order they grow
	{ 0.5, 0.3, 0.4, "Leaf" }, { 0.27, 0.42, 0.34, "Leaf" }, { 0.73, 0.42, 0.34, "Leaf" }, { 0.38, 0.16, 0.36, "Leaf" }, { 0.64, 0.16, 0.36, "Leaf" },
	{ 0.12, 0.3, 0.28, "Leaf" }, { 0.88, 0.3, 0.28, "Leaf" }, { 0.24, 0.62, 0.12, "Lantern" }, { 0.78, 0.6, 0.12, "Lantern" }, { 0.5, 0.02, 0.3, "Leaf" },
	{ 0.36, 0.34, 0.1, "Fruit" }, { 0.62, 0.3, 0.1, "Fruit" }, { 0.5, 0.12, 0.1, "Fruit" }, { 0.12, 0.08, 0.11, "Star" }, { 0.88, 0.08, 0.11, "Star" },
}
local LEAVES = { rgb(255, 186, 210), rgb(255, 206, 110), rgb(140, 226, 170), rgb(150, 196, 255), rgb(206, 166, 255), rgb(255, 150, 130) }

function Lanterns.Pictures.Rebirth(parent: Instance): (number) -> ()
	local new = canvas(parent)
	local trunk = shape("Trunk", 0.5, 1, 0.1, 0.6, rgb(110, 62, 44), false, new)
	trunk.AnchorPoint = Vector2.new(0.5, 1)
	Ui.outline(trunk, INK)
	local arms = {}
	for side = -1, 1, 2 do
		arms[side] = shape("Branch", 0.5, 0.6, 0.06, 0.34, rgb(110, 62, 44), false, new)
		arms[side].Rotation = side * 48
	end
	local grass = shape("Grass", 0.5, 0.99, 0.5, 0.08, rgb(104, 176, 96), true, new)
	Ui.outline(grass, INK)
	local pieces: { Frame } = {}
	for i, step in STEPS do
		local kind = step[4] :: string
		local color = if kind == "Lantern" then rgb(240, 84, 62) elseif kind == "Leaf" then LEAVES[1] else rgb(255, 214, 92)
		local piece = shape(kind, step[1] :: number, step[2] :: number, 0, 0, color, kind ~= "Star", new)
		piece.ZIndex = if kind == "Leaf" then 2 else 3
		if kind == "Star" then
			piece.Rotation = 45
		end
		Ui.outline(piece, INK)
		pieces[i] = piece
	end
	return function(grown: number)
		local rebirths = math.floor(grown)
		local size = 0.5 + 0.5 * (1 - 0.82 ^ grown)
		-- Everything grows out from the foot of the tree.
		local function at(x: number, y: number): UDim2
			return UDim2.fromScale(0.5 + (x - 0.5) * size, 0.98 - (0.98 - y) * size)
		end
		trunk.Position = UDim2.fromScale(0.5, 0.98)
		trunk.Size = UDim2.fromScale((0.08 + math.min(grown, 14) * 0.009) * size + 0.02, 0.6 * size)
		for side, arm in arms do
			arm.Visible = rebirths >= 1
			arm.Position = at(0.5 + side * 0.12, 0.56)
			arm.Size = UDim2.fromScale(0.07 * size, 0.34 * size)
		end
		local shade = math.max(0, rebirths - #STEPS + 1)
		for i, step in STEPS do
			-- One is always there, and the next one swells as you get closer.
			local share = math.clamp(grown - (i - 2), 0, 1)
			local piece = pieces[i]
			piece.Visible = share > 0.12
			local wide = (step[3] :: number) * size * share
			piece.Size = UDim2.fromScale(wide, wide * (if step[4] == "Lantern" then 1.25 else 1))
			piece.Position = at(step[1] :: number, step[2] :: number)
			if step[4] == "Leaf" then
				local color = LEAVES[(shade + (if i % 2 == 0 and shade > 0 then 1 else 0)) % #LEAVES + 1]
				piece.BackgroundColor3 = if i % 2 == 0 then color:Lerp(WHITE, 0.25) else color
			end
		end
	end
end

-- A wrapped box
function Lanterns.Pictures.Rewards(parent: Instance)
	local new = canvas(parent)
	for side = -1, 1, 2 do
		local loop = shape("Bow", 0.5 + side * 0.17, 0.16, 0.36, 0.24, rgb(255, 214, 92), true, new)
		loop.Rotation = side * 24
		Ui.outline(loop, INK)
	end
	Ui.outline(shape("Box", 0.5, 0.7, 0.78, 0.56, rgb(250, 250, 255), false, new), INK)
	Ui.outline(shape("Lid", 0.5, 0.38, 0.92, 0.22, rgb(226, 234, 255), false, new), INK)
	shape("Ribbon", 0.5, 0.62, 0.16, 0.7, rgb(255, 176, 52), false, new)
end

return Lanterns
