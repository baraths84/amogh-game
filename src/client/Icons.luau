--!strict
-- Shows the small models from Props.luau as pictures, lit from the top left and
-- with an ink edge, so every icon in the game belongs to one set.
local Props = require(script.Parent.Props)
local Ui = require(script.Parent.Ui)

local CAMERA = CFrame.lookAt(Vector3.new(1.5, 1.5, 6.4), Vector3.zero)
local FIELD = 20.5
local BIG = 60 -- pixels. From here on the ink edge follows the shape exactly

local Icons = {}

function Icons.has(name: string): boolean
	return Props.has(name)
end

-- Draws a picture, size pixels wide, around a point. Change what it shows with
-- another call to the function it returns.
function Icons.new(position: UDim2, size: number, parent: Instance): (Frame, (string) -> ())
	local holder = Ui.frame("Icon", position, UDim2.fromOffset(size, size), Vector2.new(0.5, 0.5), parent)
	holder.BackgroundTransparency = 1
	holder.ZIndex = 3
	local shown = ""
	local function view(name: string, x: number, y: number, grow: number, color: Color3, layer: number)
		local new = Instance.new("ViewportFrame")
		new.Name = name
		new.AnchorPoint = Vector2.new(0.5, 0.5)
		new.Position = UDim2.new(0.5, x, 0.5, y)
		new.Size = UDim2.new(1, grow, 1, grow)
		new.BackgroundTransparency = 1
		new.Ambient = Color3.fromRGB(168, 158, 180)
		new.LightColor = Color3.fromRGB(255, 246, 228)
		new.LightDirection = Vector3.new(0.6, -1, -0.8)
		new.ImageColor3 = color
		new.ZIndex = layer
		Props.build(name, new)
		local camera = Instance.new("Camera")
		camera.FieldOfView = FIELD
		camera.CFrame = CAMERA
		camera.Parent = new
		new.CurrentCamera = camera
		new.Parent = holder
	end
	return holder, function(name: string)
		if name == shown then
			return
		end
		shown = name
		holder:ClearAllChildren()
		local line = math.clamp(size * 0.03, 1, 3)
		if size >= BIG then
			for _, at in { { -1, -1 }, { 1, -1 }, { -1, 1 }, { 1, 1 } } do
				view(name, at[1] * line, at[2] * line, 0, Props.Edge, 1)
			end
		else
			view(name, 0, line * 0.5, line * 2, Props.Edge, 1)
		end
		view(name, 0, 0, 0, Color3.new(1, 1, 1), 2)
	end
end

function Icons.draw(name: string, position: UDim2, size: number, parent: Instance): Frame
	local holder, show = Icons.new(position, size, parent)
	show(name)
	return holder
end

-- The picture for a prize that isn't a pet
function Icons.prize(prize: { cash: number?, keys: number? }): string
	if prize.cash then
		return if prize.cash >= 700 then "Pile" elseif prize.cash >= 250 then "Coins" else "Coin"
	end
	return if prize.keys then "Key" else "Bolt"
end

-- Shows a picture as dimmed, for things you can't use yet
function Icons.fade(holder: Frame, amount: number)
	for _, item in holder:GetChildren() do
		if item:IsA("ViewportFrame") then
			item.ImageTransparency = amount
		end
	end
end

return Icons
