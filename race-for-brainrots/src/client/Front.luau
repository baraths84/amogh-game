--!strict
-- The look of both shops, measured from the one in Barath's other game: a red bar on top, money and
-- the time until new stock under it, and a list of wide cards in the color of how rare a thing is.
local Ui = require(script.Parent.Ui)

local INK, WHITE = Color3.fromRGB(21, 21, 27), Color3.new(1, 1, 1)

export type Tier = { name: string, color: Color3, low: Color3?, tile: Color3?, pill: Color3? }
export type Item = { id: string, name: string, about: string, icon: string, tier: string, more: number? }
export type Row = {
	box: Frame, -- the whole card
	face: Frame,
	buy: TextButton,
	tall: number,
	stock: (words: string, color: Color3) -> (), -- the words in the dark pill
	price: (words: string, color: Color3, sign: string?) -> (), -- sign is "cash" or "robux"
	place: (y: number) -> (),
}

local Front = {}
Front.Wide, Front.Tall = 630, 660
Front.Step = 174 -- from one card to the next
Front.Green, Front.Silver = Color3.fromRGB(92, 208, 84), Color3.fromRGB(182, 185, 200)
Front.In, Front.Out = Color3.fromRGB(184, 255, 137), Color3.fromRGB(240, 125, 122)
Front.Tiers = {
	Common = { name = "Common", color = Color3.fromRGB(240, 230, 205), low = Color3.fromRGB(189, 171, 139), tile = Color3.fromRGB(104, 94, 77), pill = Color3.fromRGB(180, 178, 173) },
	Rare = { name = "Rare", color = Color3.fromRGB(98, 149, 235), low = Color3.fromRGB(45, 82, 178), tile = Color3.fromRGB(23, 42, 98) },
	Hyper = { name = "Hyper Rare", color = Color3.fromRGB(178, 98, 229), low = Color3.fromRGB(107, 48, 169), tile = Color3.fromRGB(58, 26, 92) },
	Legendary = { name = "Legendary", color = Color3.fromRGB(250, 190, 70) },
	Mythic = { name = "Mythic", color = Color3.fromRGB(240, 92, 122) },
	Prize = { name = "Prize", color = Color3.fromRGB(72, 204, 190) },
	-- The Robux shop says what kind of thing it is
	Boost = { name = "Boost", color = Color3.fromRGB(98, 149, 235) },
	Bundle = { name = "All 3", color = Color3.fromRGB(236, 106, 94) },
	Forever = { name = "Forever", color = Color3.fromRGB(250, 190, 70) },
	Money = { name = "Money", color = Color3.fromRGB(104, 206, 106) },
	Upgrade = { name = "Upgrade", color = Color3.fromRGB(178, 98, 229) },
	Random = { name = "Random", color = Color3.fromRGB(228, 104, 206) },
} :: { [string]: Tier }

local function at(x: number, y: number): UDim2
	return UDim2.fromOffset(x, y)
end

local function dim(color: Color3, share: number): Color3
	return Color3.new(color.R * share, color.G * share, color.B * share)
end

-- From top to bottom: a light line, the color getting darker, and a dark lip. Each has a hard edge.
local function paint(what: GuiObject, tall: number, light: Color3, top: Color3, low: Color3, lip: Color3, lightPixels: number, lipPixels: number)
	local fade = what:FindFirstChildOfClass("UIGradient") or Instance.new("UIGradient")
	-- Roblox refuses colors that aren't in order from 0 to 1, so there is always room for the hard edges
	local a = math.clamp(lightPixels / tall, 0, 0.9)
	local b = math.clamp(1 - lipPixels / tall, a + 0.002, 0.998)
	what.BackgroundColor3 = WHITE
	fade.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, light), ColorSequenceKeypoint.new(a, light), ColorSequenceKeypoint.new(a + 0.002, top),
		ColorSequenceKeypoint.new(b, low), ColorSequenceKeypoint.new(math.min(b + 0.002, 1), lip), ColorSequenceKeypoint.new(1, lip),
	})
	fade.Rotation = 90
	fade.Parent = what
end

local function plain(what: GuiObject, tall: number, color: Color3, lipPixels: number)
	paint(what, tall, color:Lerp(WHITE, 0.45), color, dim(color, 0.8), dim(color, 0.56), 2.5, lipPixels)
end

-- The black foot something stands on
local function foot(x: number, y: number, w: number, h: number, round: number, deep: number, parent: Instance)
	local new = Ui.box("Foot", at(x, y + deep), at(w, h), Vector2.zero, INK, parent, round);
	(new:FindFirstChildOfClass("UIStroke") :: UIStroke).Color = INK
end

local function plate(name: string, x: number, y: number, w: number, h: number, round: number, deep: number, parent: Instance): Frame
	foot(x, y, w, h, round, deep, parent)
	local new = Ui.box(name, at(x, y), at(w, h), Vector2.zero, WHITE, parent, round);
	(new:FindFirstChildOfClass("UIStroke") :: UIStroke).Color = INK
	return new
end

local function press(name: string, words: string, x: number, y: number, w: number, h: number, round: number, deep: number, parent: Instance, size: number): TextButton
	foot(x, y, w, h, round, deep, parent)
	local new = Ui.button(name, words, at(x + w / 2, y + h / 2), at(w, h), Vector2.new(0.5, 0.5), WHITE, parent, size)
	Ui.round(new, round)
	local line = new:FindFirstChildOfClass("UIStroke") :: UIStroke
	line.Thickness, line.Color = 3, INK
	return new
end

-- A soft white strip, like light on glass
local function shine(x: number, y: number, w: number, h: number, clear: number, parent: Instance)
	local new = Ui.group("Shine", at(x, y), at(w, h), Vector2.zero, parent)
	new.BackgroundTransparency, new.BackgroundColor3 = clear, WHITE
	Ui.round(new, h)
end

local function left(label: TextLabel, size: number): TextLabel
	label.TextXAlignment = Enum.TextXAlignment.Left
	return Ui.fit(label, size)
end

-- Rays of light behind a picture. It's a small 3D stage, because turned frames would show outside the list.
local function burst(parent: Instance, size: number)
	local view = Instance.new("ViewportFrame")
	view.Name = "Burst"
	view.BackgroundTransparency = 1
	view.Size = at(size, size)
	view.Ambient, view.LightColor = WHITE, Color3.new(0, 0, 0)
	view.ImageTransparency = 0.9
	local rays, long = 16, 5
	local wide = math.tan(math.pi / rays) * long
	for i = 1, rays do
		local ray = Instance.new("WedgePart") -- its thin end is in the middle
		ray.Anchored = true
		ray.Size = Vector3.new(0.05, wide, long)
		ray.Color, ray.Material = WHITE, Enum.Material.Neon
		ray.CFrame = CFrame.Angles(i / rays * math.pi * 2, 0, 0) * CFrame.new(0, wide / 2, long / 2)
		ray.Parent = view
	end
	local camera = Instance.new("Camera")
	camera.FieldOfView = 30
	camera.CFrame = CFrame.lookAt(Vector3.new(20.2, 0, 0), Vector3.zero)
	camera.Parent = view
	view.CurrentCamera = camera
	view.Parent = parent
	local glow = Ui.group("Glow", UDim2.fromScale(0.5, 0.5), at(82, 82), Vector2.new(0.5, 0.5), parent)
	glow.BackgroundTransparency, glow.BackgroundColor3 = 0.86, WHITE
	Ui.round(glow, 41)
end

-- A bundle of money with a gold band around it
local function bills(position: UDim2, size: number, parent: Instance): ViewportFrame
	local view = Instance.new("ViewportFrame")
	view.Name = "Bills"
	view.BackgroundTransparency = 1
	view.Position, view.Size = position, at(size, size)
	view.Ambient, view.LightColor, view.LightDirection = Color3.fromRGB(190, 190, 190), Color3.fromRGB(110, 110, 110), Vector3.new(0.5, -1, -0.3)
	local turn = CFrame.Angles(0, math.rad(32), 0)
	local eye = Vector3.new(0, 6.2, 8)
	local function block(size3: Vector3, spot: Vector3, color: Color3, back: number?)
		local one = Instance.new("Part")
		one.Anchored = true
		one.Size, one.Color, one.Material = size3, color, Enum.Material.SmoothPlastic
		one.CFrame = turn * CFrame.new(spot) - eye.Unit * (back or 0)
		one.Parent = view
	end
	block(Vector3.new(3.55, 1.6, 2.35), Vector3.zero, INK, 2.2) -- the black line around it
	for i = 0, 2 do
		block(Vector3.new(3.1, 0.36, 1.9), Vector3.new(0, i * 0.4 - 0.4, 0), Color3.fromRGB(62, 168, 72))
		block(Vector3.new(3.04, 0.05, 1.84), Vector3.new(0, i * 0.4 - 0.2, 0), Color3.fromRGB(30, 104, 44))
	end
	block(Vector3.new(2.7, 0.04, 1.5), Vector3.new(0, 0.6, 0), Color3.fromRGB(104, 206, 100))
	block(Vector3.new(0.75, 1.24, 1.96), Vector3.new(0, 0.02, 0), Color3.fromRGB(250, 190, 66))
	local camera = Instance.new("Camera")
	camera.FieldOfView = 20
	camera.CFrame = CFrame.lookAt(eye, Vector3.zero)
	camera.Parent = view
	view.CurrentCamera = camera
	view.Parent = parent
	return view
end

-- Turns an empty window into a shop. Gives back the list and the label for the money.
function Front.dress(frame: Frame, title: string, icon: string, close: TextButton): (ScrollingFrame, TextLabel)
	local wide, tall = Front.Wide, Front.Tall
	local sand, low = Color3.fromRGB(209, 176, 129), Color3.fromRGB(161, 121, 80)
	for _, old in frame:GetChildren() do
		if old:IsA("GuiObject") and old ~= close or old:IsA("UIGradient") then
			old:Destroy()
		end
	end
	Ui.round(frame, 16);
	(frame:FindFirstChildOfClass("UIStroke") :: UIStroke).Color = INK;
	(frame:FindFirstChildOfClass("UIStroke") :: UIStroke).Thickness = 3
	paint(frame, tall, sand, sand, low, low, 90, 2)
	-- The red bar. It goes on under the sand, so that only its upper corners are round.
	local top = Ui.group("Top", at(0, 0), at(wide, 90), Vector2.zero, frame)
	top.BackgroundTransparency, top.BackgroundColor3 = 0, WHITE
	Ui.round(top, 16)
	local red = {
		{ 0, 236, 114, 109 }, { 19, 229, 104, 101 }, { 19.3, 223, 96, 94 }, { 60, 208, 72, 73 }, { 60.3, 167, 55, 58 }, { 65, 167, 55, 58 },
		{ 65.3, 21, 21, 27 }, { 69, 21, 21, 27 }, { 69.3, 209, 176, 129 }, { 90, 209, 176, 129 },
	}
	local points = {}
	for _, one in red do
		table.insert(points, ColorSequenceKeypoint.new(one[1] / 90, Color3.fromRGB(one[2], one[3], one[4])))
	end
	local fade = Instance.new("UIGradient")
	fade.Color, fade.Rotation = ColorSequence.new(points), 90
	fade.Parent = top
	Ui.group("Floor", at(0, 70), at(wide, 21), Vector2.zero, frame).BackgroundColor3 = sand
	local floor = frame:FindFirstChild("Floor") :: Frame
	floor.BackgroundTransparency, floor.BorderSizePixel = 0, 0
	Ui.icon(icon, at(17, 9), at(46, 46), frame)
	left(Ui.text("Title", title, at(74, 8), at(270, 48), 32, frame), 32)
	-- X
	close.Parent = nil
	foot(572, 9, 44, 44, 8, 6, frame)
	close.AnchorPoint, close.Position, close.Size = Vector2.new(0.5, 0.5), at(594, 31), at(44, 44)
	Ui.round(close, 8);
	(close:FindFirstChildOfClass("UIStroke") :: UIStroke).Thickness = 3;
	(close:FindFirstChild("Words") :: TextLabel).TextSize = 25;
	(close:FindFirstChild("Words") :: TextLabel).Position = at(4, -2)
	paint(close, 44, Color3.fromRGB(242, 176, 174), Color3.fromRGB(231, 108, 104), Color3.fromRGB(206, 70, 71), Color3.fromRGB(151, 44, 47), 2.5, 5)
	close.Parent = frame
	-- Money
	local purse = plate("Purse", 16, 79, 165, 28, 8, 6, frame)
	paint(purse, 28, Color3.fromRGB(125, 102, 80), Color3.fromRGB(95, 66, 42), Color3.fromRGB(65, 46, 26), Color3.fromRGB(65, 46, 26), 2.5, 1)
	bills(at(3, -1), 29, purse)
	local money = left(Ui.text("Money", "", at(34, 1), at(126, 26), 19, purse, Color3.fromRGB(150, 240, 104)), 19)
	local list = Instance.new("ScrollingFrame")
	list.Name = "List"
	list.Position, list.Size = at(0, 117), at(wide - 3, tall - 126)
	list.BackgroundTransparency, list.BorderSizePixel = 1, 0
	list.ScrollBarThickness, list.ScrollBarImageColor3 = 8, Color3.fromRGB(220, 197, 166)
	list.Parent = frame
	return list, money
end

-- The gold button in the red bar, with a price in Robux
function Front.restock(parent: Instance, robux: number): (TextButton, TextLabel)
	local new = press("Restock", "RESTOCK", 355, 12, 199, 38, 8, 6, parent, 20)
	paint(new, 38, Color3.fromRGB(252, 238, 178), Color3.fromRGB(249, 222, 119), Color3.fromRGB(245, 190, 82), Color3.fromRGB(183, 138, 56), 2.5, 5)
	local words = new:FindFirstChild("Words") :: TextLabel
	words.Position, words.Size = at(5, 0), at(112, 34)
	local pill = Ui.group("Price", at(120, 5), at(74, 25), Vector2.zero, new)
	pill.BackgroundTransparency, pill.BackgroundColor3 = 0, INK
	Ui.round(pill, 9)
	return new, Ui.text("Words", `\u{E002} {robux}`, UDim2.new(), UDim2.fromScale(1, 1), 18, pill, Color3.fromRGB(255, 232, 130))
end

-- A clock, and gold behind the words that gets shorter
function Front.timer(parent: Instance): (words: string, share: number) -> ()
	local new = plate("Timer", 420, 79, 196, 28, 8, 6, parent)
	paint(new, 28, Color3.fromRGB(53, 55, 74), Color3.fromRGB(48, 50, 68), Color3.fromRGB(30, 31, 42), Color3.fromRGB(30, 31, 42), 2.5, 1)
	local fill = Ui.group("Fill", at(0, 0), UDim2.fromScale(0.5, 1), Vector2.zero, new)
	fill.BackgroundTransparency = 0
	Ui.round(fill, 8)
	paint(fill, 28, Color3.fromRGB(251, 231, 127), Color3.fromRGB(251, 226, 122), Color3.fromRGB(242, 168, 68), Color3.fromRGB(242, 168, 68), 2.5, 1)
	shine(24, 3, 165, 3.5, 0.65, new)
	local face = Ui.box("Clock", at(7, 5), at(17, 17), Vector2.zero, WHITE, new, 9);
	(face:FindFirstChildOfClass("UIStroke") :: UIStroke).Color = Color3.fromRGB(44, 92, 160)
	local knob = Ui.group("Knob", at(6, -6), at(5, 3), Vector2.zero, face)
	knob.BackgroundTransparency, knob.BackgroundColor3, knob.BorderSizePixel = 0, Color3.fromRGB(226, 72, 72), 0
	for _, hand in { { 7, 3, 2, 7 }, { 7, 8, 6, 2 } } do
		local one = Ui.group("Hand", at(hand[1], hand[2]), at(hand[3], hand[4]), Vector2.zero, face)
		one.BackgroundTransparency, one.BackgroundColor3, one.BorderSizePixel = 0, INK, 0
	end
	local words = Ui.fit(Ui.text("Words", "", at(34, 1), at(156, 26), 17, new), 17)
	return function(text, share)
		words.Text = text
		fill.Size = UDim2.fromScale(math.clamp(share, 0.09, 1), 1)
	end
end

function Front.card(item: Item, parent: Instance): Row
	local tier = Front.Tiers[item.tier]
	local color = tier.color
	local low = tier.low or dim(color, 0.7)
	local wide, tall = 591, 159 + (item.more or 0)
	local box = Ui.group(item.id, at(18, 0), at(wide, tall + 5), Vector2.zero, parent)
	local face = plate("Face", 0, 0, wide, tall, 13, 4, box)
	paint(face, tall, color:Lerp(WHITE, 0.36), color, low, dim(low, 0.77), 3, 7)
	-- The picture
	local dark = tier.tile or dim(color, 0.32)
	local tile = Ui.box("Tile", at(9, 9), at(142, 142), Vector2.zero, WHITE, face, 8);
	(tile:FindFirstChildOfClass("UIStroke") :: UIStroke).Color = INK
	paint(tile, 142, dark, dark, dim(dark, 0.63), dim(dark, 0.42), 1, 5)
	burst(tile, 142)
	Ui.icon(item.icon, at(16, 14), at(110, 110), tile)
	left(Ui.text("Name", item.name, at(167, 14), at(196, 44), 31, face), 31)
	-- How many are left
	local pill = Ui.group("Stock", at(167, 74), at(194, 31), Vector2.zero, face)
	pill.BackgroundTransparency, pill.BackgroundColor3 = 0.42, Color3.fromRGB(14, 14, 24)
	Ui.round(pill, 16)
	local count = Ui.fit(Ui.text("Words", "", at(8, 2), UDim2.new(1, -16, 1, -4), 21, pill), 21)
	local about = left(Ui.text("About", item.about, at(169, 110), at(192, 38), 17, face), 17)
	about.Visible = false
	-- How rare it is
	local rank = plate("Tier", 375, 47, 206, 27, 13, 5, face)
	local glass = tier.pill or color
	paint(rank, 27, glass:Lerp(WHITE, 0.4), glass, dim(glass, 0.8), dim(glass, 0.47), 2, 5.5)
	shine(4, 2, 198, 10, 0.68, rank)
	Ui.text("Words", tier.name, at(0, -1), UDim2.fromScale(1, 1), 20, rank)
	-- The price
	local buy = press("Buy", "", 376, 87, 205, 58, 8, 4, face, 31)
	local words = Ui.fit(buy:FindFirstChild("Words") :: TextLabel, 31)
	local cash = bills(at(6, 4), 46, buy)
	local robux = Ui.text("Robux", "\u{E002}", at(9, 6), at(42, 42), 34, buy)
	local shown: Color3? = nil
	-- What it does, for a tap on the i
	foot(556, 7, 27, 27, 14, 3, face)
	local info = Ui.button("Info", "i", at(569, 20), at(27, 27), Vector2.new(0.5, 0.5), WHITE, face, 19)
	Ui.round(info, 14);
	(info:FindFirstChildOfClass("UIStroke") :: UIStroke).Thickness = 3
	paint(info, 27, Color3.fromRGB(160, 220, 248), Color3.fromRGB(155, 214, 247), Color3.fromRGB(84, 140, 228), Color3.fromRGB(84, 140, 228), 1, 1)
	info.Activated:Connect(function()
		about.Visible = not about.Visible
	end)
	return {
		box = box, face = face, buy = buy, tall = tall,
		stock = function(text, itsColor)
			count.Text, count.TextColor3 = text, itsColor
		end,
		price = function(text, itsColor, sign)
			words.Text = text
			cash.Visible, robux.Visible = sign == "cash", sign == "robux"
			words.Position = at(if sign then 52 else 8, 4)
			words.Size = at(if sign then 145 else 189, 46)
			if shown ~= itsColor then
				shown = itsColor
				plain(buy, 58, itsColor, 5)
			end
		end,
		place = function(y)
			box.Position = at(18, y)
		end,
	}
end

return Front
