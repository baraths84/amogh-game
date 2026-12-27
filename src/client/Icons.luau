--!strict
-- Every small picture in the menus, drawn with plain shapes in one style, so
-- there is nothing to upload and nothing looks different on another device.
local Ui = require(script.Parent.Ui)

local rgb = Color3.fromRGB
local INK = rgb(34, 18, 28)
local WHITE, CREAM, SOFT = rgb(255, 255, 255), rgb(255, 240, 214), rgb(206, 222, 246)
local GOLD, AMBER, RUST = rgb(255, 208, 84), rgb(236, 162, 44), rgb(168, 98, 28)
local RED, FLAME, BLUE, SKY, AQUA = rgb(236, 74, 66), rgb(255, 132, 46), rgb(66, 132, 236), rgb(140, 206, 255), rgb(120, 236, 214)
local GREEN, PURPLE, LILAC, PINK, WOOD = rgb(76, 190, 116), rgb(140, 92, 230), rgb(206, 176, 255), rgb(255, 160, 196), rgb(150, 92, 58)

-- Middle, size, color, turn, and "box" for square corners. Shares of the
-- picture. Anything after the flat mark sits on top without an ink line.
type Shape = { x: number, y: number, w: number, h: number, color: Color3, turn: number, box: boolean, flat: boolean }

local function shapes(list: { any }): { Shape }
	local out: { Shape } = {}
	local flat = false
	for _, item in list do
		if item == "flat" then
			flat = true
		else
			table.insert(out, { x = item[1], y = item[2], w = item[3], h = item[4], color = item[5], turn = item[6] or 0, box = item[7] == "box", flat = flat })
		end
	end
	return out
end

local LIST: { [string]: { Shape } } = {
	Coin = shapes({
		{ 0.5, 0.5, 0.58, 0.9, AMBER, 12 }, { 0.48, 0.48, 0.46, 0.78, GOLD, 12 }, "flat",
		{ 0.5, 0.36, 0.28, 0.06, RUST, 12 }, { 0.48, 0.48, 0.28, 0.06, RUST, 12 }, { 0.46, 0.6, 0.28, 0.06, RUST, 12 },
	}),
	Coins = shapes({
		{ 0.27, 0.6, 0.36, 0.62, AMBER, -10 }, { 0.74, 0.6, 0.36, 0.62, AMBER, 12 }, { 0.5, 0.46, 0.42, 0.74, GOLD, 2 }, "flat",
		{ 0.5, 0.36, 0.22, 0.06, RUST }, { 0.5, 0.48, 0.22, 0.06, RUST }, { 0.5, 0.6, 0.22, 0.06, RUST },
	}),
	Pile = shapes({
		{ 0.5, 0.82, 0.92, 0.26, AMBER }, { 0.38, 0.64, 0.66, 0.24, GOLD }, { 0.66, 0.5, 0.6, 0.24, AMBER }, { 0.46, 0.34, 0.6, 0.24, GOLD }, { 0.5, 0.18, 0.44, 0.22, GOLD }, "flat",
		{ 0.5, 0.16, 0.2, 0.05, WHITE }, { 0.4, 0.31, 0.26, 0.05, CREAM }, { 0.32, 0.61, 0.28, 0.05, CREAM },
	}),
	Key = shapes({
		{ 0.6, 0.6, 0.16, 0.72, GOLD, -45, "box" }, { 0.8, 0.62, 0.14, 0.28, GOLD, 45, "box" }, { 0.68, 0.76, 0.14, 0.24, GOLD, 45, "box" }, { 0.3, 0.3, 0.52, 0.52, GOLD }, "flat",
		{ 0.3, 0.3, 0.22, 0.22, INK }, { 0.22, 0.18, 0.14, 0.08, WHITE, -40 },
	}),
	Bolt = shapes({
		{ 0.6, 0.27, 0.26, 0.5, GOLD, 30, "box" }, { 0.52, 0.5, 0.56, 0.17, GOLD, -8, "box" }, { 0.4, 0.74, 0.17, 0.5, GOLD, 30, "box" }, "flat",
		{ 0.52, 0.48, 0.3, 0.26, GOLD, 30, "box" }, { 0.63, 0.23, 0.08, 0.34, CREAM, 30 },
	}),
	Gift = shapes({
		{ 0.34, 0.16, 0.34, 0.22, GOLD, 26 }, { 0.66, 0.16, 0.34, 0.22, GOLD, -26 }, { 0.5, 0.66, 0.76, 0.58, RED, 0, "box" }, { 0.5, 0.36, 0.92, 0.22, rgb(255, 104, 90), 0, "box" }, "flat",
		{ 0.5, 0.64, 0.16, 0.62, GOLD, 0, "box" }, { 0.5, 0.36, 0.18, 0.22, CREAM, 0, "box" },
	}),
	Egg = shapes({
		{ 0.5, 0.52, 0.68, 0.88, CREAM }, "flat", { 0.36, 0.4, 0.16, 0.16, PINK }, { 0.62, 0.3, 0.12, 0.12, AQUA }, { 0.62, 0.62, 0.2, 0.2, LILAC }, { 0.36, 0.72, 0.12, 0.12, GOLD },
	}),
	Lantern = shapes({
		{ 0.5, 0.52, 0.76, 0.66, RED }, { 0.5, 0.16, 0.4, 0.12, WOOD, 0, "box" }, { 0.5, 0.88, 0.36, 0.12, WOOD, 0, "box" }, "flat",
		{ 0.5, 0.52, 0.42, 0.54, FLAME }, { 0.5, 0.54, 0.2, 0.4, GOLD }, { 0.5, 0.04, 0.05, 0.12, INK },
	}),
	Scroll = shapes({
		{ 0.5, 0.5, 0.62, 0.72, CREAM, 0, "box" }, { 0.5, 0.14, 0.86, 0.18, WOOD }, { 0.5, 0.86, 0.86, 0.18, WOOD }, "flat",
		{ 0.5, 0.36, 0.4, 0.06, RUST }, { 0.46, 0.5, 0.32, 0.06, RUST }, { 0.5, 0.64, 0.4, 0.06, RUST }, { 0.66, 0.58, 0.16, 0.16, RED },
	}),
	Gear = shapes({
		{ 0.5, 0.5, 0.2, 0.92, SOFT, 0, "box" }, { 0.5, 0.5, 0.2, 0.92, SOFT, 60, "box" }, { 0.5, 0.5, 0.2, 0.92, SOFT, 120, "box" }, { 0.5, 0.5, 0.66, 0.66, SOFT }, "flat",
		{ 0.5, 0.5, 0.28, 0.28, INK },
	}),
	Shoe = shapes({
		{ 0.3, 0.42, 0.36, 0.46, GREEN, 0, "box" }, { 0.56, 0.58, 0.72, 0.3, GREEN, 8 }, { 0.52, 0.76, 0.86, 0.16, WHITE }, "flat",
		{ 0.52, 0.5, 0.05, 0.16, WHITE, 28 }, { 0.62, 0.53, 0.05, 0.16, WHITE, 28 }, { 0.3, 0.3, 0.28, 0.08, CREAM },
	}),
	Wind = shapes({
		{ 0.46, 0.26, 0.7, 0.14, SOFT }, { 0.84, 0.2, 0.24, 0.24, SOFT }, { 0.42, 0.5, 0.78, 0.14, WHITE }, { 0.54, 0.74, 0.66, 0.14, SOFT }, { 0.86, 0.68, 0.22, 0.24, SOFT },
	}),
	Flame = shapes({
		{ 0.5, 0.64, 0.7, 0.66, FLAME }, { 0.5, 0.3, 0.32, 0.56, FLAME, 10 }, { 0.24, 0.52, 0.22, 0.46, FLAME, -12 }, { 0.76, 0.5, 0.22, 0.44, FLAME, 14 }, "flat",
		{ 0.5, 0.7, 0.42, 0.46, GOLD }, { 0.5, 0.76, 0.2, 0.28, WHITE },
	}),
	Drop = shapes({
		{ 0.5, 0.64, 0.66, 0.64, BLUE }, { 0.5, 0.42, 0.42, 0.42, BLUE, 45, "box" }, { 0.5, 0.24, 0.16, 0.34, BLUE }, "flat", { 0.36, 0.62, 0.12, 0.26, SKY, 14 }, { 0.42, 0.8, 0.1, 0.1, WHITE },
	}),
	Swirl = shapes({
		{ 0.5, 0.2, 0.86, 0.2, AQUA, -4 }, { 0.54, 0.42, 0.62, 0.18, WHITE, -4 }, { 0.46, 0.62, 0.42, 0.17, AQUA, -4 }, { 0.54, 0.8, 0.24, 0.16, WHITE, -4 },
	}),
	Wing = shapes({
		{ 0.6, 0.3, 0.26, 0.84, WHITE, 62 }, { 0.62, 0.48, 0.24, 0.7, SKY, 74 }, { 0.6, 0.64, 0.22, 0.54, WHITE, 86 }, { 0.54, 0.78, 0.18, 0.36, SKY, 98 }, { 0.24, 0.54, 0.26, 0.6, WHITE, 14 },
	}),
	Warp = shapes({
		{ 0.5, 0.5, 0.9, 0.9, PURPLE }, "flat", { 0.5, 0.5, 0.68, 0.68, rgb(74, 40, 140) }, { 0.5, 0.5, 0.48, 0.48, LILAC }, { 0.5, 0.5, 0.28, 0.28, WHITE },
		{ 0.16, 0.2, 0.14, 0.14, GOLD, 45, "box" }, { 0.86, 0.76, 0.16, 0.16, GOLD, 45, "box" },
	}),
	Slam = shapes({
		{ 0.62, 0.3, 0.2, 0.66, GOLD, 38 }, { 0.76, 0.46, 0.14, 0.46, FLAME, 38 }, { 0.46, 0.22, 0.14, 0.4, FLAME, 38 }, { 0.38, 0.62, 0.54, 0.54, RED }, { 0.42, 0.92, 0.84, 0.12, SOFT }, "flat",
		{ 0.32, 0.56, 0.2, 0.2, GOLD },
	}),
	Twins = shapes({
		{ 0.68, 0.76, 0.52, 0.42, AQUA }, { 0.68, 0.32, 0.34, 0.36, AQUA }, { 0.34, 0.82, 0.58, 0.42, GREEN }, { 0.34, 0.38, 0.38, 0.4, CREAM }, "flat",
		{ 0.28, 0.4, 0.06, 0.1, INK }, { 0.42, 0.4, 0.06, 0.1, INK },
	}),
	Friends = shapes({
		{ 0.7, 0.8, 0.5, 0.4, PURPLE }, { 0.7, 0.4, 0.34, 0.36, CREAM }, { 0.32, 0.82, 0.56, 0.42, BLUE }, { 0.32, 0.38, 0.38, 0.4, CREAM },
	}),
	Jump = shapes({
		{ 0.38, 0.3, 0.18, 0.5, SKY, 45, "box" }, { 0.62, 0.3, 0.18, 0.5, SKY, -45, "box" }, { 0.38, 0.64, 0.18, 0.5, WHITE, 45, "box" }, { 0.62, 0.64, 0.18, 0.5, WHITE, -45, "box" },
	}),
	Crown = shapes({
		{ 0.2, 0.46, 0.18, 0.56, GOLD, -16, "box" }, { 0.8, 0.46, 0.18, 0.56, GOLD, 16, "box" }, { 0.5, 0.42, 0.24, 0.6, GOLD, 0, "box" }, { 0.5, 0.72, 0.78, 0.34, GOLD, 0, "box" },
		{ 0.12, 0.2, 0.18, 0.18, RED }, { 0.88, 0.2, 0.18, 0.18, RED }, { 0.5, 0.12, 0.2, 0.2, AQUA }, "flat", { 0.5, 0.72, 0.16, 0.16, RED }, { 0.26, 0.72, 0.1, 0.1, WHITE }, { 0.74, 0.72, 0.1, 0.1, WHITE },
	}),
	Dumbbell = shapes({
		{ 0.5, 0.5, 0.72, 0.16, SOFT, -28, "box" }, { 0.2, 0.66, 0.24, 0.6, RED, -28, "box" }, { 0.8, 0.34, 0.24, 0.6, RED, -28, "box" }, "flat",
		{ 0.16, 0.6, 0.06, 0.32, rgb(255, 150, 140), -28 }, { 0.76, 0.28, 0.06, 0.32, rgb(255, 150, 140), -28 },
	}),
	Star = shapes({
		{ 0.500, 0.270, 0.24, 0.46, GOLD, 0 }, { 0.747, 0.450, 0.24, 0.46, GOLD, 72 }, { 0.653, 0.740, 0.24, 0.46, GOLD, 144 }, { 0.347, 0.740, 0.24, 0.46, GOLD, 216 }, { 0.253, 0.450, 0.24, 0.46, GOLD, 288 }, "flat",
		{ 0.5, 0.53, 0.5, 0.5, GOLD }, { 0.4, 0.5, 0.08, 0.14, INK }, { 0.6, 0.5, 0.08, 0.14, INK }, { 0.5, 0.62, 0.12, 0.05, INK },
	}),
	Spark = shapes({
		{ 0.44, 0.52, 0.2, 0.86, GOLD }, { 0.44, 0.52, 0.86, 0.2, GOLD }, { 0.44, 0.52, 0.4, 0.4, GOLD, 45, "box" }, { 0.84, 0.2, 0.12, 0.36, WHITE }, { 0.84, 0.2, 0.36, 0.12, WHITE }, "flat", { 0.44, 0.52, 0.22, 0.22, WHITE },
	}),
	Target = shapes({
		{ 0.5, 0.5, 0.9, 0.9, WHITE }, "flat", { 0.5, 0.5, 0.74, 0.74, RED }, { 0.5, 0.5, 0.5, 0.5, WHITE }, { 0.5, 0.5, 0.26, 0.26, RED },
	}),
	Rocket = shapes({
		{ 0.3, 0.74, 0.2, 0.38, FLAME, 45 }, { 0.36, 0.44, 0.22, 0.4, RED, 80 }, { 0.6, 0.7, 0.22, 0.4, RED, 10 }, { 0.6, 0.4, 0.4, 0.84, WHITE, 45 }, "flat", { 0.66, 0.34, 0.2, 0.2, BLUE }, { 0.8, 0.2, 0.16, 0.2, RED, 45 },
	}),
	Chest = shapes({
		{ 0.5, 0.7, 0.8, 0.46, WOOD, 0, "box" }, { 0.5, 0.36, 0.9, 0.3, rgb(196, 120, 66), 0, "box" }, "flat", { 0.2, 0.6, 0.08, 0.72, GOLD, 0, "box" }, { 0.8, 0.6, 0.08, 0.72, GOLD, 0, "box" }, { 0.5, 0.54, 0.2, 0.22, GOLD }, { 0.5, 0.55, 0.07, 0.1, INK },
	}),
	Lock = shapes({
		{ 0.5, 0.34, 0.52, 0.56, SOFT }, { 0.5, 0.66, 0.72, 0.56, GOLD, 0, "box" }, "flat", { 0.5, 0.34, 0.26, 0.3, INK }, { 0.5, 0.47, 0.72, 0.2, GOLD, 0, "box" }, { 0.5, 0.66, 0.14, 0.22, INK },
	}),
	Sound = shapes({
		{ 0.28, 0.76, 0.34, 0.28, WHITE, -12 }, { 0.72, 0.68, 0.34, 0.28, WHITE, -12 }, { 0.4, 0.46, 0.1, 0.62, WHITE, 0, "box" }, { 0.84, 0.38, 0.1, 0.62, WHITE, 0, "box" }, { 0.62, 0.18, 0.54, 0.16, WHITE, -10, "box" },
	}),
	Talk = shapes({
		{ 0.5, 0.42, 0.9, 0.62, WHITE }, { 0.3, 0.76, 0.18, 0.34, WHITE, 26 }, "flat", { 0.28, 0.42, 0.12, 0.12, BLUE }, { 0.5, 0.42, 0.12, 0.12, BLUE }, { 0.72, 0.42, 0.12, 0.12, BLUE },
	}),
	Book = shapes({
		{ 0.28, 0.5, 0.46, 0.7, BLUE, 0, "box" }, { 0.72, 0.5, 0.46, 0.7, BLUE, 0, "box" }, { 0.3, 0.46, 0.38, 0.62, CREAM, 0, "box" }, { 0.7, 0.46, 0.38, 0.62, CREAM, 0, "box" }, "flat",
		{ 0.3, 0.34, 0.24, 0.05, RUST }, { 0.3, 0.46, 0.24, 0.05, RUST }, { 0.7, 0.34, 0.24, 0.05, RUST }, { 0.7, 0.46, 0.24, 0.05, RUST }, { 0.7, 0.58, 0.18, 0.05, RUST },
	}),
	Tower = shapes({
		{ 0.5, 0.74, 0.5, 0.4, RED, 0, "box" }, { 0.5, 0.44, 0.36, 0.3, CREAM, 0, "box" }, { 0.5, 0.58, 0.8, 0.13, BLUE, 0, "box" }, { 0.5, 0.3, 0.6, 0.13, BLUE, 0, "box" }, { 0.5, 0.16, 0.24, 0.22, CREAM, 0, "box" }, { 0.5, 0.08, 0.4, 0.12, BLUE, 0, "box" }, "flat",
		{ 0.5, 0.82, 0.16, 0.24, INK }, { 0.5, 0.45, 0.12, 0.12, GOLD },
	}),
	Boss = shapes({
		{ 0.16, 0.26, 0.18, 0.5, CREAM, -22 }, { 0.84, 0.26, 0.18, 0.5, CREAM, 22 }, { 0.5, 0.54, 0.76, 0.66, PURPLE }, { 0.5, 0.82, 0.46, 0.26, CREAM, 0, "box" }, "flat",
		{ 0.32, 0.52, 0.2, 0.13, GOLD, 16 }, { 0.68, 0.52, 0.2, 0.13, GOLD, -16 }, { 0.4, 0.82, 0.04, 0.2, INK, 0, "box" }, { 0.5, 0.82, 0.04, 0.2, INK, 0, "box" }, { 0.6, 0.82, 0.04, 0.2, INK, 0, "box" },
	}),
}

local Icons = {}

function Icons.has(name: string): boolean
	return LIST[name] ~= nil
end

-- Draws a picture, size pixels wide, around a point. Change what it shows with
-- another call to the function it returns.
function Icons.new(position: UDim2, size: number, parent: Instance): (Frame, (string) -> ())
	local holder = Ui.frame("Icon", position, UDim2.fromOffset(size, size), Vector2.new(0.5, 0.5), parent)
	holder.BackgroundTransparency = 1
	holder.ZIndex = 3
	local shown = ""
	local line = math.clamp(size * 0.045, 1, 3)
	local function piece(shape: Shape, color: Color3, extra: number, layer: number)
		local new = Ui.frame("Shape", UDim2.fromScale(shape.x, shape.y), UDim2.new(shape.w, extra * 2, shape.h, extra * 2), Vector2.new(0.5, 0.5), holder)
		new.BackgroundColor3 = color
		new.BackgroundTransparency = 0
		new.Rotation = shape.turn
		new.ZIndex = layer
		Ui.round(new, if shape.box then math.max(1, math.floor(size * 0.05)) else 200)
	end
	return holder, function(name: string)
		if name == shown then
			return
		end
		shown = name
		holder:ClearAllChildren()
		-- All the ink goes underneath, so joined shapes share one outline.
		for _, shape in LIST[name] or {} do
			if not shape.flat then
				piece(shape, INK, line, 1)
			end
		end
		for i, shape in LIST[name] or {} do
			piece(shape, shape.color, 0, i + 1)
		end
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
		if item:IsA("Frame") then
			item.BackgroundTransparency = amount
		end
	end
end

Icons.List = LIST

return Icons
