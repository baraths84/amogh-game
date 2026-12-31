--!strict
-- What everything alive looks like, built from plain parts: the brainrots, the
-- Husatron, and racers for players who have no Roblox friends yet. Nothing here is copied or uploaded.
-- All of them stand on y = 0 and face -Z. Parts belong to a group, such as "legL",
-- so Rig.luau can move that group around its joint.
export type Piece = {
	group: string,
	shape: string, -- "Block", "Ball" (any oval), "Cylinder" (lies along X), "Wedge", or "Mesh": a smooth one, see Smooth.luau
	size: Vector3,
	place: CFrame,
	color: Color3,
	material: string,
	clear: number,
	mesh: string?,
}
export type Look = { pieces: { Piece }, joints: { [string]: Vector3 }, height: number, wide: number, tall: number, deep: number, glow: Color3?, smooth: boolean? }

local Shapes = require(script.Parent:WaitForChild("Shapes"))
local Skins = require(script.Parent:WaitForChild("Skins"))
local Smooth = require(script.Parent:WaitForChild("Smooth"))
local Stock = require(script.Parent:WaitForChild("Stock"))
local Storms = require(script.Parent:WaitForChild("Storms"))
local Themes = require(script.Parent:WaitForChild("Themes"))

local Looks = {}

local function rgb(r: number, g: number, b: number): Color3
	return Color3.fromRGB(r, g, b)
end
local WHITE, BLACK, PINK = rgb(255, 255, 255), rgb(24, 22, 28), rgb(255, 140, 165)
local GREY, STEEL, GOLD, WOOD = rgb(120, 124, 136), rgb(196, 204, 216), rgb(255, 200, 48), rgb(150, 98, 56)
local RED, ORANGE, YELLOW, GREEN = rgb(236, 62, 56), rgb(255, 146, 44), rgb(255, 220, 66), rgb(82, 190, 84)
local BLUE, SKY, PURPLE, BROWN = rgb(52, 112, 232), rgb(128, 214, 255), rgb(150, 84, 224), rgb(120, 76, 46)

local Build = {}
Build.__index = Build
type Builder = typeof(setmetatable({} :: { look: Look, group: string }, Build))

local function start(): Builder
	return setmetatable({ look = { pieces = {}, joints = { body = Vector3.new(0, 1.6, 0) }, height = 5, wide = 4, tall = 5, deep = 2 }, group = "body" }, Build)
end

-- x, y, z is where its middle is; turns are in degrees
function Build.add(self: Builder, shape: string, x: number, y: number, z: number, w: number, h: number, d: number, color: Color3, turnX: number?, turnY: number?, turnZ: number?, material: string?, clear: number?)
	local turn = CFrame.Angles(math.rad(turnX or 0), math.rad(turnY or 0), math.rad(turnZ or 0))
	-- No two faces end up at exactly the same depth, because those would flicker
	local more = 1 + #self.look.pieces % 9 * 0.0015
	table.insert(self.look.pieces, {
		group = self.group, shape = shape, size = Vector3.new(w, h, d) * more, place = CFrame.new(x, y, z) * turn,
		color = color, material = material or "SmoothPlastic", clear = clear or 0,
	})
end
-- Big boxes get round corners, seen from the front
function Build.box(self: Builder, x: number, y: number, z: number, w: number, h: number, d: number, color: Color3, tx: number?, ty: number?, tz: number?, material: string?)
	if material or w < 1.6 or h < 1.3 or d < 0.5 then
		self:add("Block", x, y, z, w, h, d, color, tx, ty, tz, material)
		return
	end
	local round = math.min(w, h) * 0.16
	local turn = CFrame.Angles(math.rad(tx or 0), math.rad(ty or 0), math.rad(tz or 0))
	local function piece(shape: string, at: Vector3, size: Vector3, turned: CFrame)
		table.insert(self.look.pieces, {
			group = self.group, shape = shape, size = size, place = CFrame.new(x, y, z) * turn * CFrame.new(at) * turned,
			color = color, material = "SmoothPlastic", clear = 0,
		})
	end
	piece("Block", Vector3.zero, Vector3.new(w - round * 2, h, d), CFrame.new())
	piece("Block", Vector3.zero, Vector3.new(w, h - round * 2, d), CFrame.new())
	for _, sx in { -1, 1 } do
		for _, sy in { -1, 1 } do
			piece("Cylinder", Vector3.new(sx * (w / 2 - round), sy * (h / 2 - round), 0), Vector3.new(d, round * 2, round * 2), CFrame.Angles(0, math.rad(90), 0))
		end
	end
end
function Build.ball(self: Builder, x: number, y: number, z: number, w: number, h: number, d: number, color: Color3, tx: number?, ty: number?, tz: number?, material: string?)
	self:add("Ball", x, y, z, w, h, d, color, tx, ty, tz, material)
end
-- A round pillar: h tall, w across
function Build.post(self: Builder, x: number, y: number, z: number, w: number, h: number, color: Color3, tx: number?, tz: number?, material: string?)
	self:add("Cylinder", x, y, z, h, w, w, color, tx, 0, (tz or 0) + 90, material)
end
-- A coin facing forward
function Build.disc(self: Builder, x: number, y: number, z: number, w: number, thick: number, color: Color3, material: string?)
	self:add("Cylinder", x, y, z, thick, w, w, color, 0, 90, 0, material)
end
function Build.wheel(self: Builder, x: number, y: number, z: number, w: number, thick: number, color: Color3)
	self:add("Cylinder", x, y, z, thick, w, w, color)
end

-- Big round eyes that don't quite agree on where to look
function Build.eyes(self: Builder, y: number, z: number, apart: number, size: number, sleepy: Color3?)
	for _, side in { -1, 1 } do
		local x = side * apart / 2
		self:ball(x, y, z + size * 0.07, size * 1.13, size * 1.23, size * 0.56, BLACK) -- a dark line around the eye
		self:ball(x, y, z, size, size * 1.1, size * 0.6, WHITE)
		self:ball(x + size * 0.1, y - side * size * 0.07, z - size * 0.24, size * 0.46, size * 0.52, size * 0.2, BLACK)
		self:ball(x + size * 0.2, y + size * 0.14, z - size * 0.32, size * 0.15, size * 0.15, size * 0.08, WHITE)
		self:ball(x + size * 0.03, y - side * size * 0.07 - size * 0.12, z - size * 0.33, size * 0.09, size * 0.09, size * 0.06, WHITE)
		if sleepy then
			self:ball(x, y + size * 0.26, z - size * 0.03, size * 1.08, size * 0.66, size * 0.7, sleepy)
		end
	end
end
function Build.grin(self: Builder, y: number, z: number, width: number)
	self:ball(0, y, z, width, width * 0.42, 0.2, BLACK)
	self:ball(0, y - width * 0.08, z - 0.06, width * 0.6, width * 0.2, 0.16, PINK)
	self:box(0, y + width * 0.12, z - 0.07, width * 0.5, width * 0.12, 0.12, WHITE)
end

-- Two legs in big shoes. top is where they join the body.
function Build.legs(self: Builder, top: number, apart: number, thick: number, leg: Color3, shoe: Color3)
	local before = self.group
	for _, side in { -1, 1 } do
		self.group = if side < 0 then "legL" else "legR"
		self.look.joints[self.group] = Vector3.new(side * apart / 2, top, 0)
		self:post(side * apart / 2, top / 2 + 0.15, 0, thick, top, leg)
		self:ball(side * apart / 2, 0.32, -0.22, thick * 1.9, 0.68, thick * 2.9, shoe)
		self:ball(side * apart / 2, 0.14, -0.24, thick * 2.05, 0.28, thick * 3.1, WHITE) -- the sole
		self:ball(side * apart / 2, 0.2, -0.22 - thick * 1.15, thick * 1.35, 0.36, thick * 0.8, WHITE) -- the toe cap
		self:post(side * apart / 2, 0.66, 0, thick * 1.4, 0.18, WHITE) -- the sock
		self:box(side * apart / 2, 0.6, -0.22 - thick * 0.5, thick * 0.9, 0.08, 0.1, WHITE, 26)
	end
	self.group = before
end
function Build.arms(self: Builder, y: number, apart: number, thick: number, length: number, color: Color3, hand: Color3, out: number?)
	local before = self.group
	for _, side in { -1, 1 } do
		self.group = if side < 0 then "armL" else "armR"
		self.look.joints[self.group] = Vector3.new(side * apart / 2, y, 0)
		local turn = math.rad(out or 24)
		local dx, dy = math.sin(turn) * length, math.cos(turn) * length
		self:post(side * (apart / 2 + dx / 2), y - dy / 2, 0, thick, length, color, 0, side * (out or 24))
		-- A round glove with a thumb and a cuff
		local wide = math.max(0.46, thick * 1.8)
		self:ball(side * (apart / 2 + dx), y - dy, 0, wide, wide, wide, hand)
		self:ball(side * (apart / 2 + dx) - side * wide * 0.3, y - dy + wide * 0.18, -wide * 0.42, wide * 0.42, wide * 0.6, wide * 0.42, hand)
		self:post(side * (apart / 2 + dx * 0.84), y - dy * 0.84, 0, thick * 1.45, 0.16, hand, 0, side * (out or 24))
	end
	self.group = before
end
function Build.joint(self: Builder, group: string, x: number, y: number, z: number)
	self.group = group
	self.look.joints[group] = Vector3.new(x, y, z)
end

local MAKE: { [string]: (Builder) -> () } = {}

-- COMMON
function MAKE.toast(b)
	b:legs(1.3, 1.1, 0.4, rgb(214, 160, 96), RED)
	b:box(0, 2.7, 0, 2.7, 2.4, 0.8, rgb(176, 106, 48))
	b:box(0, 2.7, -0.06, 2.3, 2.1, 0.8, rgb(250, 214, 150))
	b:ball(-0.65, 3.95, 0, 1.5, 1.1, 0.82, rgb(176, 106, 48))
	b:ball(0.65, 3.95, 0, 1.5, 1.1, 0.82, rgb(176, 106, 48))
	b:box(0.55, 3.75, -0.42, 0.9, 0.7, 0.24, rgb(255, 240, 130), 0, 0, 14)
	b:eyes(3, -0.45, 0.95, 0.8)
	b:grin(2.1, -0.46, 1)
	b:arms(2.9, 2.7, 0.3, 1.1, rgb(214, 160, 96), WHITE, 40)
	b.look.height = 4.6
end
function MAKE.banana(b)
	for _, z in { -1.1, 1.1 } do
		b:wheel(-0.5, 0.35, z, 0.7, 0.3, BLACK)
		b:wheel(0.5, 0.35, z, 0.7, 0.3, BLACK)
	end
	b:box(0, 0.78, 0, 1.4, 0.2, 3.6, RED)
	b:box(0, 0.95, -2, 1.4, 0.2, 0.7, RED, 28)
	b:legs(1.9, 0.8, 0.3, YELLOW, SKY)
	b:ball(0, 2.4, 0.1, 1.5, 2, 1.5, YELLOW, 10)
	b:ball(0, 3.5, 0, 1.4, 2, 1.4, YELLOW, -4)
	b:ball(0, 4.5, -0.25, 1.05, 1.7, 1.05, YELLOW, -22)
	b:post(0, 5.35, -0.65, 0.35, 0.7, BROWN, -24)
	b:eyes(3.8, -0.7, 0.75, 0.75)
	b:grin(3.05, -0.72, 0.85)
	b:arms(3.1, 1.3, 0.25, 1.2, YELLOW, WHITE, 70)
	b.look.height = 5.6
end
function MAKE.sock(b)
	b:legs(1.1, 1.1, 0.35, rgb(190, 206, 160), BROWN)
	b:ball(0, 1.6, -0.7, 1.9, 1.5, 2.7, rgb(236, 240, 214))
	b:post(0, 2.9, 0.2, 1.7, 2.8, rgb(236, 240, 214))
	b:post(0, 4.2, 0.2, 1.95, 0.7, RED)
	b:post(0, 3.55, 0.2, 1.78, 0.35, BLUE)
	b:ball(0, 1.6, -1.8, 1.4, 1.1, 0.8, BLUE)
	b:eyes(2.75, -0.7, 0.9, 0.9)
	b:grin(1.75, -2.16, 0.8)
	for i, spot in { Vector3.new(-1.3, 4.6, 0), Vector3.new(1.35, 5.1, 0.3), Vector3.new(-0.6, 5.4, 0.2) } do
		b:ball(spot.X, spot.Y, spot.Z, 0.7 - i * 0.1, 0.45, 0.5, rgb(150, 206, 72))
	end
	b.look.height = 5.4
end
function MAKE.duck(b)
	b:legs(1, 0.9, 0.3, ORANGE, ORANGE)
	b:ball(0, 1.8, 0.1, 2.3, 1.9, 2.8, YELLOW)
	b:ball(0, 2.1, 1.5, 0.9, 0.7, 1, YELLOW, 35)
	b:ball(-1.15, 1.85, 0.1, 0.45, 1.1, 1.7, rgb(246, 196, 44))
	b:ball(1.15, 1.85, 0.1, 0.45, 1.1, 1.7, rgb(246, 196, 44))
	b:ball(0, 3.25, -0.7, 1.7, 1.6, 1.6, YELLOW)
	b:ball(0, 3, -1.6, 1, 0.4, 0.9, ORANGE)
	b:eyes(3.5, -1.3, 0.8, 0.6)
	b:post(0, 4.6, -0.6, 0.14, 1.6, STEEL)
	b:ball(0, 5.2, -0.6, 3.2, 1.1, 3.2, PURPLE)
	b:ball(0, 5.24, -0.6, 1.5, 1.2, 3.24, PINK)
	b:ball(0, 5.85, -0.6, 0.25, 0.4, 0.25, STEEL)
	b.look.height = 6
end
function MAKE.cactus(b)
	b:legs(0.9, 1, 0.4, rgb(58, 146, 72), ORANGE)
	b:post(0, 1.2, 0, 2.1, 0.9, rgb(206, 104, 62))
	b:post(0, 1.6, 0, 2.4, 0.35, rgb(226, 124, 76))
	b:post(0, 2.8, 0, 1.7, 2.2, rgb(74, 176, 86))
	b:ball(0, 3.9, 0, 1.7, 1.5, 1.7, rgb(74, 176, 86))
	for _, x in { -0.55, 0, 0.55 } do
		b:box(x, 2.8, -0.72 - (if x == 0 then 0.13 else 0), 0.08, 2.2, 0.08, rgb(170, 230, 130))
	end
	b:ball(0, 4.8, 0, 1, 0.6, 1, PINK)
	b:ball(0, 5, 0, 0.4, 0.4, 0.4, YELLOW)
	b:eyes(3.6, -0.72, 0.8, 0.72)
	b:grin(2.8, -0.86, 0.9)
	b:arms(2.9, 1.6, 0.6, 1.3, rgb(74, 176, 86), rgb(92, 196, 100), 100)
	b.look.height = 5.2
end

-- UNCOMMON
function MAKE.mouse(b)
	b:legs(0.9, 0.8, 0.3, PINK, SKY)
	b:ball(0, 1.4, 0, 1.2, 1, 1.2, rgb(226, 164, 92))
	b:post(0, 2, 0, 1.7, 0.9, rgb(226, 164, 92))
	b:post(0, 2.5, 0, 2.3, 0.4, rgb(202, 136, 66))
	b:ball(0, 3.1, 0, 2.5, 1.5, 2.5, rgb(255, 176, 206))
	b:ball(0, 4, -0.05, 1.9, 1.6, 1.8, rgb(206, 210, 222))
	for _, side in { -1, 1 } do
		b:disc(side * 1.05, 4.95, 0.1, 1.3, 0.25, rgb(206, 210, 222))
		b:disc(side * 1.05, 4.95, -0.04, 0.85, 0.12, PINK)
		b:box(side * 0.85, 3.75, -0.9, 0.9, 0.05, 0.05, BLACK, 0, 0, side * 8)
	end
	b:ball(0, 3.8, -1, 0.35, 0.3, 0.3, RED)
	b:eyes(4.3, -0.76, 0.85, 0.7)
	b:ball(0.5, 4.95, 0, 0.55, 0.55, 0.55, RED)
	b.look.height = 5.6
end
function MAKE.pizza(b)
	b:legs(1.3, 1.5, 0.7, rgb(150, 172, 206), RED)
	b:ball(0, 2.5, 0.2, 2.9, 2.6, 2.9, rgb(150, 172, 206))
	b:ball(0, 3.8, -0.6, 2.2, 2, 2, rgb(150, 172, 206))
	for _, side in { -1, 1 } do
		b:disc(side * 1.85, 4, -0.4, 2.4, 0.24, rgb(206, 136, 62))
		b:disc(side * 1.85, 4, -0.5, 2, 0.2, rgb(255, 208, 84))
		for _, spot in { Vector2.new(-0.4, 0.4), Vector2.new(0.42, 0.2), Vector2.new(-0.1, -0.5) } do
			b:disc(side * 1.85 + spot.X, 4 + spot.Y, -0.6, 0.55, 0.14, RED)
		end
	end
	b:ball(0, 3.3, -1.7, 0.8, 0.8, 1.2, rgb(150, 172, 206))
	b:ball(0, 2.6, -2.1, 0.65, 1.5, 0.65, rgb(150, 172, 206))
	b:ball(0, 1.95, -2.4, 0.55, 0.55, 0.9, rgb(150, 172, 206))
	b:eyes(4.2, -1.45, 1, 0.8)
	b.look.height = 5.2
end
function MAKE.snail(b)
	b:ball(0, 0.5, 0, 1.6, 1, 4.6, rgb(255, 214, 150))
	b:ball(0, 1.4, -1.8, 1.2, 2.2, 1.1, rgb(255, 214, 150), 12)
	for _, side in { -1, 1 } do
		b:post(side * 0.4, 2.8, -1.9, 0.18, 1, rgb(255, 214, 150), 0, side * -14)
	end
	b:eyes(3.35, -1.95, 1, 0.72)
	b:grin(1.8, -2.36, 0.7)
	b:add("Cylinder", 0, 2, 0.5, 3.2, 2.2, 2.2, BLUE, 0, 90, 0)
	b:ball(0, 2, -1.1, 2.2, 2.2, 2, RED)
	b:add("Cylinder", 0, 2, 0.2, 0.4, 2.3, 2.3, YELLOW, 0, 90, 0)
	b:add("Cylinder", 0, 2, 2.3, 0.6, 1.6, 1.6, GREY, 0, 90, 0)
	for _, side in { -1, 1 } do
		b:box(side * 1.35, 2, 1.7, 1, 0.2, 1.1, RED, 0, side * -20)
	end
	b:box(0, 3.35, 1.7, 0.2, 1, 1.1, RED, -20)
	b:joint("flame", 0, 2, 2.6)
	b:ball(0, 2, 3.1, 1.1, 1.1, 1.9, ORANGE, 0, 0, 0, "Neon")
	b:ball(0, 2, 2.9, 0.6, 0.6, 1.3, YELLOW, 0, 0, 0, "Neon")
	b.look.height = 3.8
end
function MAKE.teapot(b)
	b:legs(1.1, 1.1, 0.4, PURPLE, PURPLE)
	for _, side in { -1, 1 } do
		b:post(side * 1.2, 0.7, 0.8, 0.4, 1.5, PURPLE, 20, side * 30)
		b:post(side * 1.3, 0.7, -0.6, 0.4, 1.5, PURPLE, -20, side * 34)
	end
	b:ball(0, 2.5, 0, 3, 2.6, 3, rgb(120, 218, 206))
	b:ball(0, 2.5, 0, 3.06, 0.6, 3.06, WHITE)
	b:ball(0, 3.75, 0, 1.7, 0.6, 1.7, WHITE)
	b:ball(0, 4.15, 0, 0.5, 0.5, 0.5, GOLD)
	b:post(1.8, 2.9, 0, 0.5, 1.6, rgb(120, 218, 206), 0, -46)
	b:box(-1.7, 3.1, 0, 0.9, 0.3, 0.4, rgb(120, 218, 206))
	b:box(-2.05, 2.5, 0, 0.3, 1.4, 0.4, rgb(120, 218, 206))
	b:box(-1.7, 1.9, 0, 0.9, 0.3, 0.4, rgb(120, 218, 206))
	b:eyes(3, -1.24, 1, 0.8)
	b:grin(2.1, -1.36, 0.9)
	b:ball(2.6, 4, 0, 0.6, 0.6, 0.6, WHITE)
	b:ball(2.9, 4.6, 0, 0.45, 0.45, 0.45, WHITE)
	b.look.height = 4.7
end
function MAKE.crab(b)
	b:box(0, 0.25, 0, 2.2, 0.5, 4, WHITE)
	b:box(0, 0.95, 0.3, 2, 1.1, 3.2, SKY)
	b:ball(0, 0.85, -1.4, 2, 1.1, 1.3, WHITE)
	b:box(0, 1.8, 1.2, 1.9, 1.4, 1.3, SKY)
	for i = 0, 2 do
		b:box(0, 1.55 + i * 0.05, -0.6 + i * 0.5, 1.3, 0.12, 0.16, WHITE)
	end
	b:ball(0, 2.7, 0.3, 2.7, 1.8, 2.1, RED)
	for _, side in { -1, 1 } do
		b:post(side * 0.45, 3.7, -0.2, 0.16, 0.8, RED)
		b:box(side * 1.3, 1.8, 0.2, 0.2, 1.1, 0.2, RED, 0, 0, side * 24)
	end
	b:eyes(4.2, -0.3, 0.9, 0.7)
	b:grin(2.7, -0.72, 0.9)
	b:arms(2.9, 2.5, 0.4, 1, RED, RED, 120)
	for _, side in { -1, 1 } do
		b.group = if side < 0 then "armL" else "armR"
		b:ball(side * 2.3, 3.8, 0, 1.1, 1.2, 0.7, RED)
		b:box(side * 2.3, 4.3, 0, 0.2, 0.7, 0.8, rgb(150, 26, 30))
	end
	b.look.height = 4.7
end

-- UNCOMMON AND LEGENDARY
function MAKE.penguin(b)
	b:legs(0.7, 1.1, 0.4, ORANGE, ORANGE)
	b:post(0, 1.2, 0, 2.6, 1, GREY)
	b:disc(0, 1.2, -1.28, 0.5, 0.15, RED)
	b:add("Cylinder", 0, 3, 0, 2.7, 2.4, 2.4, SKY, 0, 0, 90, "Glass", 0.55)
	b:ball(0, 2.8, 0, 1.9, 2.5, 1.8, rgb(38, 44, 66))
	b:ball(0, 2.6, -0.3, 1.4, 1.9, 1.4, WHITE)
	b:ball(0, 3.05, -1.06, 0.5, 0.35, 0.7, ORANGE)
	b:eyes(3.55, -0.75, 0.75, 0.6)
	b:post(0, 4.5, 0, 2.5, 0.4, rgb(38, 44, 66))
	b:post(0, 4.9, 0, 0.9, 0.5, RED)
	b:joint("spin", 0, 1.8, 0)
	b:box(0, 1.85, 0, 2, 0.12, 0.3, STEEL)
	b.look.height = 5.2
end
function MAKE.pig(b)
	b:legs(1.1, 1.3, 0.45, PINK, BLACK)
	b:box(0, 2.4, 0.1, 3, 2, 2.4, STEEL, 0, 0, 0, "Metal")
	b:box(0, 3.45, 0.1, 2.6, 0.2, 2, GREY)
	b:box(-0.5, 3.9, 0.1, 0.5, 1.5, 1.6, rgb(226, 160, 84))
	b:box(0.5, 3.8, 0.1, 0.5, 1.4, 1.6, rgb(226, 160, 84))
	b:ball(0, 2.5, -1.2, 2.2, 1.9, 1.2, PINK)
	b:ball(0, 2.3, -1.85, 0.95, 0.7, 0.5, rgb(255, 106, 142))
	b:ball(-0.2, 2.3, -2.1, 0.18, 0.28, 0.12, rgb(150, 40, 70))
	b:ball(0.2, 2.3, -2.1, 0.18, 0.28, 0.12, rgb(150, 40, 70))
	b:eyes(2.95, -1.62, 1, 0.6)
	b:arms(2.9, 3, 0.18, 0.3, WHITE, WHITE, 90)
	for _, side in { -1, 1 } do
		b.group = if side < 0 then "armL" else "armR"
		b:ball(side * 2.5, 3.2, 0.3, 1.9, 0.3, 1.1, WHITE, 0, 0, side * 22)
		b:ball(side * 2.3, 2.85, 0.4, 1.4, 0.26, 0.9, rgb(226, 236, 255), 0, 0, side * 8)
	end
	b.look.height = 4.8
end
function MAKE.hippo(b)
	b:post(0, 0.2, 0, 4, 0.35, WHITE)
	b:post(0, 1.5, 0, 3, 2.4, rgb(255, 92, 92))
	b:post(0, 1.6, 0, 3.06, 0.6, WHITE)
	b:box(2, 2.1, 0, 0.9, 0.3, 0.4, rgb(255, 92, 92))
	b:box(2.3, 1.5, 0, 0.3, 1.4, 0.4, rgb(255, 92, 92))
	b:box(2, 1, 0, 0.9, 0.3, 0.4, rgb(255, 92, 92))
	b:post(0, 2.66, 0, 2.7, 0.12, rgb(92, 54, 32))
	b:ball(0, 3.6, 0, 2.3, 2, 2.1, rgb(158, 128, 190))
	b:ball(0, 3.2, -1, 2.3, 1.4, 1.6, rgb(180, 150, 208))
	b:ball(-0.5, 3.6, -1.7, 0.25, 0.2, 0.2, BLACK)
	b:ball(0.5, 3.6, -1.7, 0.25, 0.2, 0.2, BLACK)
	b:box(-0.4, 2.65, -1.65, 0.35, 0.4, 0.2, WHITE)
	b:box(0.4, 2.65, -1.65, 0.35, 0.4, 0.2, WHITE)
	b:ball(-0.85, 4.6, 0.1, 0.6, 0.6, 0.4, rgb(158, 128, 190))
	b:ball(0.85, 4.6, 0.1, 0.6, 0.6, 0.4, rgb(158, 128, 190))
	b:eyes(4.2, -0.75, 1, 0.66)
	b.look.height = 5
end
function MAKE.giraffe(b)
	b:legs(1.6, 1.1, 0.45, rgb(255, 200, 92), BROWN)
	b:ball(0, 2.2, 0.3, 2, 1.7, 2.6, rgb(255, 200, 92))
	for _, spot in { Vector3.new(0.95, 2.3, 0), Vector3.new(-0.95, 2.1, 0.8), Vector3.new(0.9, 2.2, 1), Vector3.new(-0.95, 2.5, -0.2) } do
		b:ball(spot.X, spot.Y, spot.Z, 0.24, 0.6, 0.6, BROWN)
	end
	b:post(0, 3.2, -0.5, 0.6, 2.2, GREY)
	b:box(0, 5, -0.5, 1.5, 3, 1.1, rgb(44, 48, 56))
	b:disc(0, 5.95, -1.1, 0.8, 0.3, RED, "Neon")
	b:disc(0, 5, -1.1, 0.8, 0.3, YELLOW, "Neon")
	b:disc(0, 4.05, -1.1, 0.8, 0.3, GREEN, "Neon")
	b:ball(0, 7.1, -0.7, 1.4, 1.2, 1.6, rgb(255, 200, 92))
	b:ball(0, 6.85, -1.45, 1, 0.7, 0.9, rgb(255, 226, 164))
	b:eyes(7.35, -1.2, 0.9, 0.62)
	for _, side in { -1, 1 } do
		b:post(side * 0.35, 7.95, -0.6, 0.16, 0.7, BROWN)
		b:ball(side * 0.35, 8.35, -0.6, 0.35, 0.35, 0.35, BROWN)
	end
	b.look.height = 8.4
end
function MAKE.koala(b)
	b:post(0, 0.2, 0, 2.6, 0.4, WOOD)
	b:post(0, 2.6, 0, 0.35, 4.8, GOLD)
	b:ball(0, 2, -0.7, 1.7, 1.8, 1.4, rgb(150, 160, 178))
	b:ball(0, 1.9, -1.2, 1.1, 1.3, 0.7, WHITE)
	b:ball(0, 3.4, -0.8, 1.9, 1.6, 1.5, rgb(150, 160, 178))
	for _, side in { -1, 1 } do
		b:ball(side * 1.1, 3.9, -0.7, 0.9, 0.9, 0.5, rgb(150, 160, 178))
		b:ball(side * 1.1, 3.9, -0.9, 0.5, 0.5, 0.3, PINK)
		b:ball(side * 0.6, 2.4, -0.3, 0.6, 0.5, 1.3, rgb(150, 160, 178), 0, side * 24)
		b:ball(side * 0.6, 1.3, -0.3, 0.6, 0.5, 1.4, rgb(150, 160, 178), 0, side * 24)
	end
	b:ball(0, 3.3, -1.55, 0.5, 0.7, 0.4, BLACK)
	b:eyes(3.65, -1.35, 1, 0.6, rgb(126, 136, 156))
	b:post(0, 5.2, 0, 3, 0.7, rgb(255, 226, 150), 0, 0, "Neon")
	b:post(0, 5.8, 0, 2.3, 0.7, rgb(255, 236, 180), 0, 0, "Neon")
	b:post(0, 6.3, 0, 1.6, 0.4, rgb(255, 226, 150), 0, 0, "Neon")
	b.look.height = 6.5
end

-- MORE COMMON ONES
function MAKE.egg(b)
	b:legs(1.1, 1, 0.35, YELLOW, RED)
	b:ball(0, 2.7, 0, 2.4, 3, 2.3, rgb(255, 244, 224))
	b:ball(0, 3.7, 0.1, 2.6, 1.8, 2.6, BLUE)
	b:box(0, 3.5, -1.25, 1.8, 0.2, 0.7, BLUE)
	b:box(0, 4.3, 0, 0.4, 0.8, 2, WHITE)
	b:eyes(2.9, -1, 0.95, 0.8)
	b:grin(2.05, -1.06, 0.9)
	b:arms(2.6, 2.3, 0.28, 1, YELLOW, WHITE, 50)
	b.look.height = 4.8
end
function MAKE.pencil(b)
	b:legs(1.1, 0.8, 0.3, BLACK, GREEN)
	b:post(0, 1.4, 0, 1.4, 0.8, PINK)
	b:post(0, 1.95, 0, 1.46, 0.4, STEEL)
	b:post(0, 3.5, 0, 1.4, 2.8, YELLOW)
	b:post(0, 5.05, 0, 1.15, 0.4, rgb(240, 206, 156))
	b:post(0, 5.4, 0, 0.8, 0.4, rgb(240, 206, 156))
	b:post(0, 5.75, 0, 0.4, 0.5, BLACK)
	b:eyes(4, -0.66, 0.75, 0.7)
	b:ball(0, 3.4, -1.1, 0.5, 0.5, 1.3, rgb(255, 176, 60))
	b:grin(2.8, -0.68, 0.7)
	b:arms(3.2, 1.4, 0.24, 1.2, BLACK, WHITE, 60)
	b.look.height = 6
end
function MAKE.apple(b)
	b:legs(1, 1.1, 0.35, BROWN, WHITE)
	b:ball(-0.35, 2.4, 0, 2.3, 2.7, 2.5, RED)
	b:ball(0.35, 2.4, 0, 2.3, 2.7, 2.5, RED)
	b:post(0, 3.95, 0, 0.22, 0.9, BROWN, 0, 12)
	b:ball(0.6, 4.1, 0, 1.1, 0.25, 0.6, GREEN, 0, 0, 20)
	b:eyes(2.8, -1.1, 1, 0.8)
	b:grin(1.9, -1.16, 0.9)
	b:ball(1.35, 3, -0.6, 0.6, 0.6, 0.6, rgb(90, 20, 24))
	b:ball(1.75, 3.2, -0.8, 0.55, 0.55, 0.9, rgb(160, 226, 96), 0, -50)
	b:ball(2, 3.65, -1, 0.65, 0.75, 0.65, rgb(160, 226, 96))
	b:ball(1.88, 3.75, -1.3, 0.2, 0.22, 0.14, BLACK)
	b:ball(2.12, 3.75, -1.3, 0.2, 0.22, 0.14, BLACK)
	b.look.height = 4.5
end
function MAKE.lemon(b)
	b:legs(1.1, 1, 0.35, rgb(240, 200, 40), BLUE)
	b:ball(0, 2.5, 0, 2.4, 2.7, 2.3, YELLOW)
	b:ball(0, 3.95, 0, 0.7, 0.7, 0.7, YELLOW)
	b:ball(0.4, 4.3, 0, 1, 0.22, 0.5, GREEN, 0, 0, 24)
	b:box(0, 3, -1.1, 1.9, 0.18, 0.2, BLACK)
	b:box(-0.5, 2.8, -1.16, 0.85, 0.6, 0.18, BLACK)
	b:box(0.5, 2.8, -1.16, 0.85, 0.6, 0.18, BLACK)
	b:box(-0.62, 2.92, -1.27, 0.3, 0.12, 0.04, WHITE, 0, 0, 30)
	b:box(0.38, 2.92, -1.27, 0.3, 0.12, 0.04, WHITE, 0, 0, 30)
	b:grin(1.95, -1.05, 0.9)
	b:arms(2.5, 2.3, 0.28, 1.1, rgb(240, 200, 40), WHITE, 34)
	b.look.height = 4.5
end
function MAKE.roll(b)
	b:legs(1.1, 1, 0.3, SKY, PINK)
	b:post(0, 2.7, 0, 2.5, 2.7, WHITE)
	b:post(0, 4.07, 0, 1, 0.08, rgb(170, 130, 96))
	b:post(0, 4.1, 0, 0.7, 0.08, BLACK)
	b:box(1.2, 1.9, 0.5, 0.1, 2.9, 1.8, rgb(240, 244, 255), 0, 0, 5)
	b:box(1.75, 0.45, 0.5, 1.2, 0.1, 1.8, rgb(240, 244, 255), 0, 0, -8)
	b:eyes(3.1, -1.15, 0.95, 0.8)
	b:grin(2.25, -1.24, 0.9)
	b:arms(2.6, 2.4, 0.26, 1, SKY, WHITE, 40)
	b.look.height = 4.2
end
function MAKE.mushroom(b)
	b:legs(0.9, 0.9, 0.35, rgb(246, 232, 206), BROWN)
	b:ball(0, 1.9, 0, 1.9, 2.4, 1.8, rgb(246, 232, 206))
	b:ball(0, 3.6, 0, 3.8, 2.4, 3.8, PURPLE)
	b:ball(0, 3, 0, 3.4, 0.7, 3.4, rgb(246, 232, 206))
	for _, spot in { Vector3.new(0, 4.6, -0.7), Vector3.new(-1.2, 4, -0.8), Vector3.new(1.25, 4.05, -0.6), Vector3.new(0.3, 3.75, -1.6), Vector3.new(0.6, 4.3, 1) } do
		b:ball(spot.X, spot.Y, spot.Z, 0.75, 0.6, 0.75, WHITE)
	end
	b:eyes(2.4, -0.85, 0.8, 0.65)
	b:grin(1.7, -0.86, 0.7)
	b.look.height = 5
end
function MAKE.carrot(b)
	b:legs(0.9, 0.7, 0.3, ORANGE, RED)
	b:ball(0, 1.5, 0, 1.1, 1.6, 1.1, ORANGE)
	b:ball(0, 2.5, 0, 1.6, 2.2, 1.5, ORANGE)
	b:ball(0, 3.5, 0, 1.9, 2, 1.8, ORANGE)
	b:box(0, 4.15, -0.05, 1.86, 0.35, 1.76, WHITE)
	b:box(0, 4.15, -0.08, 1.88, 0.14, 1.78, RED)
	for i = -1, 1 do
		b:ball(i * 0.4, 5.1, 0, 0.4, 1.7, 0.4, GREEN, 0, 0, i * -20)
	end
	b:eyes(3.55, -0.8, 0.85, 0.7)
	b:grin(2.75, -0.76, 0.75)
	b:arms(2.9, 1.6, 0.26, 1.1, ORANGE, WHITE, 74)
	b.look.height = 5.8
end

-- MORE ANIMAL MASHUPS
-- A simple round animal: body, belly, head and ears. head is where its head is.
local function animal(b: Builder, color: Color3, belly: Color3, y: number, wide: number, headY: number)
	b:ball(0, y, 0.1, wide, wide * 0.95, wide * 0.95, color)
	b:ball(0, y - 0.1, -0.35, wide * 0.7, wide * 0.72, wide * 0.6, belly)
	b:ball(0, headY, -0.2, wide * 0.92, wide * 0.78, wide * 0.8, color)
	b:eyes(headY + 0.25, -0.2 - wide * 0.36, wide * 0.42, wide * 0.27)
end
function MAKE.bee(b)
	b:add("Cylinder", 0, 1.9, 0.4, 2.2, 0.9, 0.9, GREY, 0, 90, 0)
	b:ball(0, 2, -1, 1.9, 1.9, 1.9, STEEL, 0, 0, 0, "Metal")
	b:ball(0, 2, -1, 1.98, 0.3, 1.98, BLACK)
	b:ball(0, 2.1, 0.7, 1.9, 1.8, 2.4, YELLOW)
	for i = 0, 1 do
		b:add("Cylinder", 0, 2.1, 0.4 + i * 0.8, 0.35, 1.84 - i * 0.2, 1.84 - i * 0.2, BLACK, 0, 90, 0)
	end
	b:ball(0, 2, 1.95, 0.3, 0.3, 0.7, BLACK)
	b:eyes(2.4, -1.7, 0.9, 0.7)
	b:grin(1.6, -1.9, 0.7)
	for _, side in { -1, 1 } do
		b:post(side * 0.4, 3.3, -1, 0.1, 0.9, BLACK, 0, side * -20)
		b:ball(side * 0.56, 3.75, -1, 0.3, 0.3, 0.3, BLACK)
	end
	b:arms(2.9, 1, 0.1, 0.1, WHITE, WHITE, 90)
	for _, side in { -1, 1 } do
		b.group = if side < 0 then "armL" else "armR"
		b:ball(side * 1.3, 3.2, 0.5, 1.8, 0.16, 1.1, rgb(226, 244, 255), 0, side * 16, side * 26)
	end
	b.look.height = 4
end
function MAKE.turtle(b)
	b:legs(0.8, 1.8, 0.6, GREEN, GREEN)
	b:post(0, 1.2, 0.2, 3.3, 0.6, rgb(232, 166, 84))
	b:post(0, 1.62, 0.2, 3.5, 0.3, rgb(110, 60, 36))
	b:box(0, 1.85, 0.2, 3.1, 0.14, 3.1, YELLOW, 0, 45)
	b:post(0, 2, 0.2, 3.6, 0.2, rgb(120, 210, 86))
	b:post(0, 2.2, 0.2, 3.3, 0.24, RED)
	b:ball(0, 2.5, 0.2, 3.5, 2.3, 3.5, rgb(236, 170, 86))
	for i = 0, 6 do
		local a = i * 2.4
		b:ball(math.cos(a) * (0.3 + i * 0.13), 3.6 - i * 0.05, 0.2 + math.sin(a) * (0.3 + i * 0.13), 0.24, 0.16, 0.16, rgb(255, 240, 200))
	end
	b:ball(0, 2.2, -2, 1.5, 1.4, 1.5, GREEN)
	b:eyes(2.55, -2.45, 0.85, 0.62)
	b:grin(1.95, -2.7, 0.7)
	b.look.height = 3.9
end
function MAKE.hedgehog(b)
	b:legs(0.8, 1, 0.35, rgb(244, 206, 160), BLUE)
	b:ball(0, 2, 0, 2.2, 2, 2.4, rgb(244, 206, 160))
	b:ball(0, 2.3, 0.4, 2.4, 2.2, 2.4, SKY)
	for ring = 0, 2 do
		for i = 0, 5 do
			local a = i / 5 * math.pi
			b:post(math.cos(a) * (1 - ring * 0.1), 2.5 + math.sin(a) * 1.1, 0.2 + ring * 0.55, 0.22, 1.1, if i % 2 == 0 then WHITE else BLUE, 0, math.deg(a) - 90)
		end
	end
	b:ball(0, 1.9, -1.3, 0.8, 0.7, 1, rgb(244, 206, 160))
	b:ball(0, 2, -1.8, 0.4, 0.36, 0.36, BLACK)
	b:eyes(2.45, -1.05, 0.9, 0.65)
	b:arms(1.9, 2, 0.24, 0.9, rgb(244, 206, 160), WHITE, 50)
	b.look.height = 4.4
end
function MAKE.fox(b)
	b:legs(1.1, 1.1, 0.4, BLACK, BLACK)
	b:box(0, 2.3, 0.1, 2.3, 1.7, 2.6, RED)
	b:add("Cylinder", 0, 3.15, 0.1, 2.6, 2.3, 2.3, RED, 0, 90, 0)
	b:box(0, 2.9, -1.22, 1.5, 0.22, 0.1, BLACK)
	b:box(0, 2.4, -1.4, 1.2, 0.8, 0.12, WHITE, -14)
	b:ball(0, 2.45, -1.5, 0.3, 0.3, 0.12, RED)
	b:box(1.25, 3, 0.4, 0.14, 0.9, 0.2, YELLOW)
	b:ball(0, 4.7, -0.3, 2.1, 1.6, 1.7, ORANGE)
	b:ball(0, 4.4, -1.1, 1, 0.7, 1.2, WHITE)
	b:ball(0, 4.55, -1.7, 0.36, 0.3, 0.3, BLACK)
	b:add("Wedge", -0.7, 5.75, -0.2, 0.5, 0.9, 0.7, ORANGE, 0, 90)
	b:add("Wedge", 0.7, 5.75, -0.2, 0.5, 0.9, 0.7, ORANGE, 0, -90)
	b:eyes(5, -0.95, 0.9, 0.58)
	b:ball(0, 2.3, 2, 0.9, 0.9, 1.8, ORANGE, 30)
	b:ball(0, 2.8, 2.8, 0.7, 0.7, 0.9, WHITE, 30)
	b.look.height = 6.2
end
function MAKE.panda(b)
	b:legs(1, 1.3, 0.6, BLACK, BLACK)
	for _, side in { -1, 1 } do
		b:add("Cylinder", side * 1.05, 2.5, 0.2, 0.3, 3.6, 3.6, rgb(246, 196, 82), 0, 0, side * -12)
		for i = -1, 1 do
			b:ball(side * 0.75, 4.1, 0.2 + i * 0.9, 0.7, 0.6, 0.9, if i == 0 then RED else rgb(110, 206, 80))
		end
	end
	b:ball(0, 2.4, 0, 1.9, 2.4, 2.8, WHITE)
	b:ball(0, 4.1, -1, 2.2, 1.9, 1.8, WHITE)
	for _, side in { -1, 1 } do
		b:ball(side * 0.9, 5, -0.9, 0.75, 0.75, 0.5, BLACK)
		b:ball(side * 0.48, 4.3, -1.72, 0.76, 0.86, 0.4, BLACK)
	end
	b:eyes(4.35, -1.88, 0.95, 0.48)
	b:ball(0, 3.85, -1.9, 0.36, 0.26, 0.2, BLACK)
	b:grin(3.55, -1.78, 0.6)
	b.look.height = 5.4
end
function MAKE.octopus(b)
	for i = 0, 7 do
		local a = (i + 0.5) / 8 * math.pi * 2
		b.group = if i % 2 == 0 then "legL" else "legR"
		b.look.joints[b.group] = Vector3.new(0, 1.9, 0)
		b:post(math.cos(a) * 0.9, 1.1, math.sin(a) * 0.9, 0.46, 1.8, rgb(255, 120, 170), math.sin(a) * -22, math.cos(a) * 22)
		b:ball(math.cos(a) * 1.35, 0.3, math.sin(a) * 1.35, 0.8, 0.5, 0.8, rgb(255, 120, 170))
	end
	b.group = "body"
	b:ball(0, 2.1, 0, 2.4, 1.2, 2.4, rgb(255, 120, 170))
	b:joint("spin", 0, 3.9, 0)
	b:ball(0, 3.9, 0, 3, 3, 3, STEEL, 0, 0, 0, "Metal")
	for row = -2, 2 do
		local lift = row * 0.5
		local r = math.sqrt(1.5 ^ 2 - lift ^ 2)
		for i = 0, 7 do
			if (i + row) % 2 == 0 then
				local a = i / 8 * 360
				b:box(math.sin(math.rad(a)) * r, 3.9 + lift, math.cos(math.rad(a)) * r, 0.5, 0.42, 0.2, ({ PINK, SKY, YELLOW, PURPLE })[1 + (i // 2 + row) % 4], 0, a)
			end
		end
	end
	b.group = "body"
	b:eyes(3.9, -1.6, 1, 0.85)
	b:grin(3, -1.5, 0.8)
	b.look.height = 5.5
end
function MAKE.snake(b)
	b:ball(0, 0.5, 0, 3.4, 1, 3.2, rgb(110, 210, 120))
	b:ball(0, 1.2, 0.1, 2.6, 0.9, 2.4, rgb(76, 176, 96))
	b:ball(0, 1.8, 0.2, 1.8, 0.8, 1.7, rgb(110, 210, 120))
	b:post(0, 3.1, 0.3, 0.8, 2.6, STEEL, 0, 0, "Metal")
	b:box(0, 4.3, 0.3, 1.9, 0.3, 0.3, STEEL, 0, 0, 0, "Metal")
	b:ball(-0.95, 4.3, 0.3, 0.6, 0.6, 0.6, RED)
	b:ball(0.95, 4.3, 0.3, 0.6, 0.6, 0.6, BLUE)
	b:ball(0, 4.7, -0.4, 1.5, 1.2, 2.2, rgb(110, 210, 120))
	b:eyes(5.1, -0.95, 0.95, 0.65)
	b:box(0, 4.35, -1.7, 0.18, 0.06, 0.8, RED)
	b:ball(0, 3.4, -1.1, 0.45, 0.7, 0.45, SKY)
	b:ball(0, 2.5, -1.2, 0.35, 0.55, 0.35, SKY)
	b.look.height = 5.5
end
function MAKE.gorilla(b)
	b:legs(1, 1.7, 0.7, rgb(66, 66, 82), BLACK)
	b:box(0, 3, 0.1, 3, 4, 2.2, RED)
	b:box(-0.35, 3.2, -1.03, 1.9, 2.8, 0.1, rgb(160, 226, 255))
	for row = 0, 2 do
		for i = 0, 2 do
			b:post(-0.95 + i * 0.6, 2.3 + row * 0.85, -1.12, 0.36, 0.56, ({ ORANGE, GREEN, PURPLE, YELLOW, BLUE })[1 + (row * 3 + i) % 5])
		end
	end
	b:box(1.05, 3.6, -1.05, 0.5, 0.8, 0.12, BLACK)
	b:box(0, 1.35, -1.05, 2.2, 0.4, 0.12, BLACK)
	b:ball(0, 5.8, -0.1, 2.3, 2, 1.9, rgb(66, 66, 82))
	b:ball(0, 5.55, -0.8, 1.7, 1.3, 0.9, rgb(150, 140, 150))
	b:ball(-0.2, 5.6, -1.24, 0.2, 0.16, 0.12, BLACK)
	b:ball(0.2, 5.6, -1.24, 0.2, 0.16, 0.12, BLACK)
	b:eyes(6.05, -1, 0.85, 0.55)
	b:grin(5.15, -1.16, 0.8)
	b:arms(4.6, 3.1, 0.9, 2.3, rgb(66, 66, 82), rgb(46, 46, 58), 20)
	b.look.height = 6.9
end
function MAKE.phoenix(b)
	b:legs(1.2, 0.9, 0.24, ORANGE, YELLOW)
	b:ball(0, 2.2, 0.1, 1.9, 2, 2.2, RED)
	b:ball(0, 2.1, -0.4, 1.4, 1.5, 1.3, ORANGE)
	b:add("Cylinder", 0, 4, -0.4, 2.6, 1.6, 1.6, PINK, 0, 90, 0)
	b:add("Cylinder", 0, 4, -1.8, 0.4, 1.8, 1.8, BLACK, 0, 90, 0)
	b:add("Cylinder", 0, 4, 1, 0.3, 1.4, 1.4, GREY, 0, 90, 0)
	b:eyes(4.5, -1.1, 1.5, 0.7)
	b:joint("flame", 0, 4, -2)
	b:ball(0, 4, -2.5, 1.2, 1.2, 1.6, ORANGE, 0, 0, 0, "Neon")
	b:ball(0, 4, -2.3, 0.7, 0.7, 1.1, YELLOW, 0, 0, 0, "Neon")
	b.group = "body"
	for i = -1, 1 do
		b:ball(i * 0.5, 5.2, -0.2, 0.4, 1.2, 0.5, if i == 0 then YELLOW else ORANGE, 0, 0, i * -24)
		b:ball(i * 0.7, 2.2, 1.8, 0.6, 0.5, 2.2, if i == 0 then YELLOW else ORANGE, 20, i * 20)
	end
	b:arms(2.9, 1.7, 0.2, 0.2, RED, RED, 90)
	for _, side in { -1, 1 } do
		b.group = if side < 0 then "armL" else "armR"
		b:ball(side * 1.8, 3, 0.2, 2.1, 0.4, 1.3, RED, 0, side * 10, side * 24)
		b:ball(side * 2.1, 2.7, 0.4, 1.6, 0.3, 1, YELLOW, 0, side * 16, side * 10)
	end
	b.look.height = 5.7
end
function MAKE.rhino(b)
	for _, side in { -1, 1 } do
		b:box(side * 1.35, 0.7, 0.2, 0.9, 1.4, 4, BLACK)
		for i = -1, 1 do
			b:wheel(side * 1.82, 0.7, 0.2 + i * 1.2, 0.9, 0.1, YELLOW)
		end
	end
	b:box(0, 1.8, 0.4, 2.6, 1.3, 3.6, YELLOW)
	b:ball(0, 2.8, 0.5, 2.7, 2.2, 3.2, rgb(150, 156, 172))
	b:ball(0, 3.3, -1.2, 2, 1.9, 2, rgb(150, 156, 172))
	b:ball(0, 2.9, -2.1, 1.5, 1.2, 1.3, rgb(170, 176, 190))
	b:ball(0, 3.8, -2.5, 0.5, 1.5, 0.5, WHITE, -24)
	b:ball(0, 3.9, -1.75, 0.36, 0.8, 0.36, WHITE, -14)
	b:ball(-0.75, 4.35, -0.8, 0.4, 0.7, 0.3, rgb(150, 156, 172))
	b:ball(0.75, 4.35, -0.8, 0.4, 0.7, 0.3, rgb(150, 156, 172))
	b:eyes(3.7, -1.95, 1.4, 0.6)
	b:box(0, 1, -3, 3.8, 1.6, 0.3, STEEL, 10, 0, 0, "Metal")
	b:box(-1.1, 1.3, -2, 0.25, 0.3, 1.8, YELLOW)
	b:box(1.1, 1.3, -2, 0.25, 0.3, 1.8, YELLOW)
	b.look.height = 4.8
end
function MAKE.trex(b)
	b:legs(1.6, 1.5, 0.8, rgb(96, 190, 90), RED)
	b:ball(0, 2.7, 0.2, 2.4, 2.4, 2.8, rgb(96, 190, 90))
	b:ball(0, 2.6, -0.4, 1.8, 2, 1.8, rgb(220, 246, 170))
	b:ball(0, 2.2, 2, 1.2, 1.1, 2.4, rgb(96, 190, 90), -12)
	b:ball(0, 2.1, 3.3, 0.7, 0.7, 1.8, rgb(96, 190, 90), 10)
	b:ball(0, 5, -0.5, 2.1, 1.9, 2.3, rgb(96, 190, 90))
	b:ball(0, 4.6, -1.6, 1.8, 1.1, 1.8, rgb(96, 190, 90))
	b:box(0, 4.15, -1.7, 1.4, 0.3, 1.3, BLACK)
	for i = -1, 1 do
		b:box(i * 0.45, 4.25, -2.36, 0.24, 0.3, 0.14, WHITE)
	end
	b:post(0, 5.55, -0.4, 2.14, 0.35, RED)
	b:eyes(5.5, -1.45, 1.1, 0.72)
	b:post(0, 3.2, -2, 0.2, 4.6, STEEL, 0, 90, "Metal")
	for _, side in { -1, 1 } do
		b:post(side * 0.7, 3.1, -1.4, 0.32, 1.2, rgb(96, 190, 90), 90)
		b:wheel(side * 1.9, 3.2, -2, 1.7, 0.4, BLACK)
		b:wheel(side * 2.25, 3.2, -2, 1.2, 0.3, BLUE)
	end
	b.look.height = 6.2
end
function MAKE.ufo(b)
	b:ball(0, 2.1, 0, 4.4, 1.2, 4.4, STEEL, 0, 0, 0, "Metal")
	b:ball(0, 1.8, 0, 2.6, 1, 2.6, PURPLE)
	b:joint("spin", 0, 2.1, 0)
	for i = 0, 7 do
		local a = i / 8 * math.pi * 2
		b:ball(math.cos(a) * 2, 2.15, math.sin(a) * 2, 0.46, 0.46, 0.46, if i % 2 == 0 then YELLOW else rgb(255, 80, 200), 0, 0, 0, "Neon")
	end
	b.group = "body"
	b:ball(0, 3.2, 0, 1.6, 1.9, 1.5, rgb(140, 236, 90))
	b:eyes(3.6, -0.6, 0.75, 0.72)
	b:grin(2.95, -0.72, 0.6)
	b:post(0, 4.5, 0, 0.1, 0.8, rgb(140, 236, 90))
	b:ball(0, 4.9, 0, 0.36, 0.36, 0.36, rgb(255, 80, 200))
	b:add("Ball", 0, 3.1, 0, 2.7, 3, 2.7, SKY, 0, 0, 0, "Glass", 0.65)
	b:post(0, 0.7, 0, 1.6, 1.2, rgb(190, 255, 160), 0, 0, "Neon")
	b.look.height = 5.1
end
function MAKE.volcano(b)
	b:legs(0.8, 1.8, 0.6, rgb(84, 62, 62), RED)
	b:post(0, 1.2, 0, 4, 0.9, rgb(98, 74, 72))
	b:post(0, 2, 0, 3.3, 0.9, rgb(110, 84, 80))
	b:post(0, 2.8, 0, 2.6, 0.9, rgb(98, 74, 72))
	b:post(0, 3.5, 0, 2, 0.7, rgb(110, 84, 80))
	b:post(0, 3.88, 0, 1.7, 0.16, ORANGE, 0, 0, "Neon")
	b:ball(-0.6, 3.3, -0.9, 0.5, 1.5, 0.5, ORANGE, -20, 0, 0, "Neon")
	b:ball(0.8, 2.9, -1, 0.5, 2, 0.6, ORANGE, -24, 0, 0, "Neon")
	b:eyes(2.7, -1.4, 1.2, 0.85, rgb(84, 62, 62))
	b:grin(1.6, -1.95, 1)
	b:ball(1.5, 5, 0, 1.1, 0.9, 0.9, WHITE)
	b:ball(2.2, 5.9, 0, 0.8, 0.7, 0.7, WHITE)
	b:ball(1.1, 4.3, 0, 0.6, 0.5, 0.5, WHITE)
	b.look.height = 5.4
end
function MAKE.astrochick(b)
	b:legs(1, 1, 0.45, WHITE, ORANGE)
	animal(b, WHITE, rgb(226, 232, 246), 2.2, 2.3, 4)
	b:ball(0, 3.75, -1.25, 0.5, 0.4, 0.8, ORANGE)
	b:ball(0, 3.4, -1.15, 0.36, 0.5, 0.3, RED)
	for i = -1, 1 do
		b:ball(0, 5 - math.abs(i) * 0.1, -0.2 + i * 0.4, 0.3, 0.7, 0.5, RED)
	end
	b:add("Ball", 0, 4.15, -0.3, 3.1, 2.9, 3, SKY, 0, 0, 0, "Glass", 0.7)
	b:post(0, 3, 0, 2, 0.35, GREY)
	b:box(0, 2.3, 1.4, 1.6, 1.8, 0.8, GREY)
	b:box(0, 2.2, -1.05, 0.9, 0.5, 0.2, BLUE)
	b:ball(-0.25, 2.2, -1.18, 0.2, 0.2, 0.1, RED)
	b:ball(0.2, 2.2, -1.18, 0.2, 0.2, 0.1, GREEN)
	b:arms(2.8, 2.2, 0.5, 0.9, WHITE, ORANGE, 60)
	b.look.height = 5.7
end
function MAKE.planet(b)
	b:ball(0, 3, 0, 3.4, 3.4, 3.4, rgb(110, 70, 210))
	b:ball(0, 3.5, 0, 3.3, 0.7, 3.3, rgb(170, 110, 255))
	b:ball(0, 2.5, 0, 3.36, 0.5, 3.36, rgb(255, 130, 210))
	b:add("Wedge", -1.05, 4.9, 0, 0.7, 1.2, 1, rgb(110, 70, 210), 0, 90)
	b:add("Wedge", 1.05, 4.9, 0, 0.7, 1.2, 1, rgb(110, 70, 210), 0, -90)
	b:eyes(3.3, -1.5, 1.2, 1)
	b:ball(0, 2.8, -1.75, 0.35, 0.26, 0.3, PINK)
	b:grin(2.35, -1.62, 0.7)
	b:joint("spin", 0, 3, 0)
	for i = 0, 15 do
		local a = i / 16 * 360
		local r = math.rad(a)
		b:box(math.sin(r) * 2.6, 3, math.cos(r) * 2.6, 1.1, 0.12, 0.7, if i % 2 == 0 then GOLD else rgb(255, 236, 160), 0, a)
	end
	b:ball(2.9, 3.6, 0.6, 0.7, 0.7, 0.7, SKY)
	b:ball(-2.6, 2.3, 1.4, 0.5, 0.5, 0.5, YELLOW, 0, 0, 0, "Neon")
	b.look.height = 5.6
end

-- LEGENDARY
function MAKE.frog(b)
	b:legs(1, 1.7, 0.5, GREEN, YELLOW)
	b:post(0, 1.9, 0, 3, 1.9, RED)
	b:post(0, 2.85, 0, 3.15, 0.2, GOLD)
	b:post(0, 0.98, 0, 3.15, 0.2, GOLD)
	b:post(0, 2.98, 0, 2.8, 0.16, WHITE)
	for i = 0, 5 do
		local a = i / 6 * math.pi * 2
		b:box(math.cos(a) * 1.5, 1.9, math.sin(a) * 1.5, 0.16, 1.7, 0.16, WHITE, 0, -math.deg(a))
	end
	b:ball(0, 3.8, 0, 2.7, 1.8, 2.3, GREEN)
	b:ball(0, 3.55, -0.5, 2.2, 1.1, 1.6, rgb(200, 244, 156))
	b:box(0, 3.7, -1.2, 1.6, 0.1, 0.2, rgb(24, 92, 44))
	b:eyes(4.8, -0.5, 1.4, 0.95)
	b:arms(3.4, 2.6, 0.35, 1.2, GREEN, GREEN, 70)
	for _, side in { -1, 1 } do
		b.group = if side < 0 then "armL" else "armR"
		b:post(side * 2.4, 3.6, -0.5, 0.16, 1.8, WOOD, 60)
		b:ball(side * 2.4, 4.05, -1.3, 0.45, 0.45, 0.45, WHITE)
	end
	b.look.height = 5.4
end
function MAKE.unicorn(b)
	for _, x in { -1, 1 } do
		for _, z in { -1.2, 1.2 } do
			b:wheel(x, 0.35, z, 0.7, 0.25, BLACK)
		end
	end
	b:box(0, 0.9, 0, 2.4, 0.2, 3.2, STEEL)
	for _, side in { -1, 1 } do
		b:box(side * 1.25, 1.7, 0, 0.12, 0.14, 3.3, STEEL)
		b:box(side * 1.25, 2.4, 0, 0.16, 0.18, 3.4, RED)
		for z = -1, 1 do
			b:box(side * 1.25, 1.65, z * 1.4, 0.12, 1.5, 0.12, STEEL)
		end
	end
	b:box(0, 2.8, 2, 2.6, 0.2, 0.2, RED)
	b:ball(0, 2.1, 0.2, 2, 2, 2.7, WHITE)
	b:ball(0, 3.4, -0.9, 1.1, 2.2, 1.2, WHITE, 18)
	b:ball(0, 4.4, -1.4, 1.4, 1.3, 1.9, WHITE)
	b:ball(0, 4.1, -2.1, 1.1, 0.9, 0.9, PINK)
	b:post(0, 5.6, -1.6, 0.4, 0.8, GOLD, -14)
	b:post(0, 6.2, -1.75, 0.24, 0.7, GOLD, -14)
	b:eyes(4.65, -1.95, 1.1, 0.62)
	for i, color in { RED, ORANGE, YELLOW, GREEN, BLUE, PURPLE } do
		b:ball(0, 5.3 - i * 0.48, -0.75 + i * 0.13, 0.55, 0.65, 0.8, color)
	end
	b.look.height = 6.5
end
function MAKE.bear(b)
	b:legs(1, 1.7, 0.7, BROWN, BLUE)
	b:box(0, 2.6, 0, 3.2, 3.2, 2.6, WHITE)
	b:box(0, 3.9, -1.32, 2.9, 0.45, 0.1, SKY)
	b:disc(1.1, 3.9, -1.42, 0.35, 0.14, RED)
	b:disc(0, 2.4, -1.34, 2.3, 0.2, GREY)
	b:disc(0, 2.4, -1.42, 1.9, 0.16, SKY)
	b:joint("spin", 0, 2.4, -1.5)
	b:ball(0.35, 2.2, -1.5, 0.9, 0.45, 0.2, PINK, 0, 0, 30)
	b:ball(-0.35, 2.6, -1.5, 0.7, 0.4, 0.2, YELLOW, 0, 0, 80)
	b.group = "body"
	b:ball(0, 5.1, -0.1, 2.4, 2.1, 2.1, BROWN)
	b:ball(-0.95, 6, 0, 0.8, 0.8, 0.5, BROWN)
	b:ball(0.95, 6, 0, 0.8, 0.8, 0.5, BROWN)
	b:ball(0, 4.8, -1.05, 1.1, 0.85, 0.7, rgb(226, 186, 140))
	b:ball(0, 5.05, -1.4, 0.4, 0.3, 0.25, BLACK)
	b:eyes(5.45, -0.95, 1, 0.62)
	b:arms(3.6, 3.2, 0.6, 1.4, BROWN, BROWN, 30)
	b:ball(-1.3, 6.6, -0.2, 0.6, 0.6, 0.6, SKY)
	b:ball(1.2, 6.9, 0.2, 0.45, 0.45, 0.45, SKY)
	b.look.height = 6.6
end
function MAKE.owl(b)
	b:legs(1, 0.9, 0.3, GOLD, GOLD)
	b:ball(0, 2.4, 0, 2.2, 2.6, 2, rgb(140, 92, 60))
	b:ball(0, 2.2, -0.5, 1.6, 1.9, 1.2, rgb(240, 212, 164))
	b:ball(0, 3.9, 0, 2.2, 1.7, 1.8, rgb(140, 92, 60))
	b:add("Wedge", -0.8, 4.85, 0, 0.5, 0.8, 0.5, rgb(110, 70, 46), 0, 90)
	b:add("Wedge", 0.8, 4.85, 0, 0.5, 0.8, 0.5, rgb(110, 70, 46), 0, -90)
	b:eyes(4.05, -0.8, 1.05, 1)
	b:add("Cylinder", 0, 3.4, -1.7, 1.6, 0.4, 0.4, GOLD, 0, 90, 0, "Metal")
	b:add("Cylinder", 0, 3.4, -2.6, 0.4, 0.9, 0.9, GOLD, 0, 90, 0, "Metal")
	b:add("Cylinder", 0, 3.4, -2.9, 0.3, 1.6, 1.6, GOLD, 0, 90, 0, "Metal")
	b:add("Cylinder", 0, 3.4, -3.07, 0.05, 1.2, 1.2, rgb(130, 84, 20), 0, 90, 0)
	b:arms(2.9, 2, 0.4, 0.5, rgb(110, 70, 46), rgb(110, 70, 46), 60)
	for _, side in { -1, 1 } do
		b.group = if side < 0 then "armL" else "armR"
		b:ball(side * 1.55, 2.4, 0.1, 0.5, 1.8, 1.3, rgb(110, 70, 46), 0, 0, side * 28)
	end
	b.look.height = 5.2
end

-- BRAINROT GOD
function MAKE.dragon(b)
	b:legs(1.1, 1.2, 0.5, RED, GREEN)
	b:ball(0, 2.2, 0.1, 2.1, 2.2, 2.3, RED)
	b:ball(0, 2.1, -0.45, 1.5, 1.7, 1.4, ORANGE)
	b:ball(0, 1.7, 1.5, 1.1, 1, 1.8, RED, -16)
	b:ball(0, 2, 2.6, 0.7, 0.7, 1.5, rgb(196, 30, 36), 20)
	b:ball(0, 3.8, -0.4, 2, 1.7, 1.9, RED)
	b:ball(0, 3.5, -1.3, 1.5, 0.95, 1.2, RED)
	b:ball(-0.3, 3.75, -1.8, 0.2, 0.2, 0.2, BLACK)
	b:ball(0.3, 3.75, -1.8, 0.2, 0.2, 0.2, BLACK)
	b:ball(0, 4.65, -0.3, 1.4, 0.6, 1.4, GREEN)
	b:post(0, 5.15, -0.2, 0.3, 0.8, GREEN, 20)
	b:eyes(4.2, -1.05, 1, 0.66)
	b:arms(2.9, 1.8, 0.3, 0.3, GREEN, GREEN, 90)
	for _, side in { -1, 1 } do
		b.group = if side < 0 then "armL" else "armR"
		b:ball(side * 1.9, 3.5, 0.6, 2, 1.5, 0.22, GREEN, 0, side * -14, side * 24)
		b:ball(side * 2.2, 3.1, 0.65, 1.3, 1, 0.2, rgb(140, 224, 100), 0, side * -14, side * 10)
	end
	b:joint("flame", 0, 3.3, -2)
	b:ball(0, 3.25, -2.5, 0.8, 0.8, 1.6, ORANGE, 0, 0, 0, "Neon")
	b:ball(0, 3.25, -2.3, 0.45, 0.45, 1, YELLOW, 0, 0, 0, "Neon")
	b.look.height = 5.5
end
function MAKE.whale(b)
	for _, x in { -1.2, 1.2 } do
		for _, z in { -1.5, 1.6 } do
			b:wheel(x, 0.55, z, 1.1, 0.4, BLACK)
			b:wheel(x * 1.12, 0.55, z, 0.5, 0.3, STEEL)
		end
	end
	b:box(0, 1.7, 0.2, 2.8, 1.8, 4.6, BLUE)
	b:ball(0, 2.5, 0.1, 2.9, 2.4, 5.2, BLUE)
	b:ball(0, 1.5, -1.6, 2.7, 1.7, 2.4, WHITE)
	for _, side in { -1, 1 } do
		for z = 0, 2 do
			b:box(side * 1.42, 2.4, -0.3 + z * 0.95, 0.12, 0.7, 0.7, SKY)
		end
		b:ball(side * 0.8, 3.5, 3.5, 1.5, 0.3, 1, BLUE, 0, side * 20, side * 16)
		b:disc(side * 0.9, 1.4, -2.72, 0.5, 0.2, YELLOW, "Neon")
	end
	b:ball(0, 2.8, 2.9, 0.9, 0.9, 1.5, BLUE, -30)
	b:eyes(2.7, -2.15, 1.7, 0.8)
	b:post(0, 4.1, -0.2, 0.3, 0.9, SKY)
	b:ball(-0.5, 4.7, -0.2, 0.9, 0.5, 0.5, SKY)
	b:ball(0.5, 4.7, -0.2, 0.9, 0.5, 0.5, SKY)
	b.look.height = 5
end
function MAKE.robocat(b)
	b:legs(1.2, 1.3, 0.5, STEEL, PURPLE)
	b:box(0, 2.3, 0.1, 2.2, 2, 1.5, STEEL, 0, 0, 0, "Metal")
	b:box(0, 2.3, -0.75, 1.7, 1.6, 0.3, rgb(224, 156, 70))
	for i = -1, 1 do
		b:box(i * 0.55, 2.3, -0.92, 0.12, 1.6, 0.12, rgb(250, 200, 116))
		b:box(0, 2.3 + i * 0.5, -0.92, 1.7, 0.12, 0.12, rgb(250, 200, 116))
	end
	b:box(0, 4.2, 0, 2.6, 1.8, 1.8, STEEL, 0, 0, 0, "Metal")
	b:box(0, 4.2, -0.92, 2.2, 1.4, 0.12, BLACK)
	for _, side in { -1, 1 } do
		b:add("Wedge", side * 0.9, 5.4, 0, 0.5, 0.8, 0.8, PURPLE, 0, side * -90)
		b:box(side * 0.55, 4.4, -1.02, 0.55, 0.55, 0.1, rgb(90, 255, 230), 0, 0, 45, "Neon")
		b:wheel(side * 1.4, 4.2, 0, 0.8, 0.3, PURPLE)
	end
	b:box(0, 3.8, -1.02, 0.7, 0.12, 0.1, rgb(90, 255, 230), 0, 0, 0, "Neon")
	b:box(0.4, 5.2, -0.2, 0.9, 0.35, 0.9, YELLOW)
	b:arms(2.9, 2.2, 0.35, 1.3, STEEL, PURPLE, 34)
	b.look.height = 5.8
end
function MAKE.lion(b)
	b:legs(1.2, 1.2, 0.5, rgb(244, 176, 76), RED)
	b:ball(0, 2.2, 0.3, 2, 1.9, 2.3, rgb(244, 176, 76))
	b:post(0, 2.5, 1.6, 0.2, 1.4, rgb(244, 176, 76), 40)
	b:ball(0, 3.1, 2, 0.6, 0.6, 0.6, BROWN)
	b:disc(0, 4.1, 0.1, 3.7, 0.2, GREY)
	b:joint("spin", 0, 4.1, -0.2)
	for i = 0, 7 do
		local a = i / 8 * 360
		local r = math.rad(a)
		b:ball(math.sin(r) * 1.25, 4.1 + math.cos(r) * 1.25, -0.2, 0.95, 1.3, 0.24, if i % 2 == 0 then ORANGE else rgb(206, 84, 30), 0, 16, -a)
	end
	b.group = "body"
	b:ball(0, 4.1, -0.7, 1.9, 1.8, 1.4, rgb(255, 200, 104))
	b:ball(0, 3.75, -1.35, 0.95, 0.65, 0.5, rgb(255, 232, 186))
	b:ball(0, 3.98, -1.55, 0.36, 0.26, 0.25, BLACK)
	b:eyes(4.4, -1.25, 0.9, 0.58)
	b:arms(2.6, 1.8, 0.4, 1.1, rgb(244, 176, 76), rgb(255, 200, 104), 36)
	b.look.height = 6
end

-- SECRET
function MAKE.ghost(b)
	b:ball(0, 3.2, 0, 2.8, 3, 2.4, rgb(236, 242, 255))
	b:post(0, 2, 0, 2.6, 2, rgb(236, 242, 255))
	for i = 0, 5 do
		local a = i / 6 * math.pi * 2
		b:ball(math.cos(a) * 0.9, 1, math.sin(a) * 0.9, 0.9, 1, 0.9, rgb(214, 224, 255))
	end
	b:box(0, 2.6, -1.28, 1.8, 2.9, 0.3, BLACK)
	b:box(0, 2.6, -1.42, 1.6, 2.5, 0.1, rgb(94, 214, 255), 0, 0, 0, "Neon")
	b:eyes(3.1, -1.5, 0.8, 0.62)
	b:grin(2.3, -1.52, 0.9)
	b:post(0.9, 5, 0, 0.12, 1.4, GREY)
	b:ball(0.9, 5.8, 0, 0.4, 0.4, 0.4, RED)
	b:arms(2.8, 2.6, 0.55, 0.9, rgb(236, 242, 255), rgb(236, 242, 255), 80)
	b.look.height = 5.8
end
function MAKE.sloth(b)
	b:add("Cylinder", 0, 1.6, 0.2, 4.6, 1.9, 1.9, WHITE, 0, 90, 0)
	b:ball(0, 1.6, -2.1, 1.9, 1.9, 2.4, RED)
	b:add("Cylinder", 0, 1.6, 1, 0.4, 2, 2, RED, 0, 90, 0)
	b:add("Cylinder", 0, 1.6, 2.8, 0.7, 1.4, 1.4, GREY, 0, 90, 0)
	for _, side in { -1, 1 } do
		b:box(side * 1.35, 1.6, 2, 1.2, 0.2, 1.3, RED, 0, side * -22)
		b:ball(side * 0.85, 2.3, -0.7, 0.55, 1.6, 0.6, rgb(150, 116, 84), 0, 0, side * 14)
		b:ball(side * 0.95, 2.2, 0.8, 0.55, 1.5, 0.6, rgb(150, 116, 84), 0, 0, side * 14)
	end
	b:box(0, 2.9, 2, 0.2, 1.2, 1.3, RED, -22)
	b:ball(0, 3, 0.1, 1.8, 1.4, 2.4, rgb(150, 116, 84))
	b:ball(0, 3.9, -0.9, 1.9, 1.6, 1.5, rgb(150, 116, 84))
	b:ball(0, 3.85, -1.35, 1.5, 1.2, 0.8, rgb(236, 214, 180))
	b:ball(0, 3.75, -1.75, 0.4, 0.3, 0.2, BLACK)
	b:eyes(4.05, -1.6, 0.85, 0.55, rgb(110, 82, 58))
	b:box(0, 3.45, -1.73, 0.6, 0.08, 0.1, BLACK)
	b:joint("flame", 0, 1.6, 3.1)
	b:ball(0, 1.6, 3.8, 1.2, 1.2, 2.2, ORANGE, 0, 0, 0, "Neon")
	b:ball(0, 1.6, 3.5, 0.7, 0.7, 1.5, YELLOW, 0, 0, 0, "Neon")
	b.look.height = 4.8
end
function MAKE.cube(b)
	b:legs(1.1, 1.4, 0.45, BLACK, rgb(255, 50, 200))
	b:box(0, 2.7, 0, 2.6, 2.6, 2.6, rgb(30, 30, 44))
	b:box(0.24, 2.84, 0.14, 2.6, 2.3, 2.6, rgb(0, 214, 220))
	b:box(-0.24, 2.56, 0.14, 2.6, 2.3, 2.6, rgb(255, 50, 200))
	b:box(-0.9, 4.3, 0.4, 0.8, 0.8, 0.8, rgb(0, 214, 220))
	b:box(1.7, 3.6, -0.3, 0.6, 0.6, 0.6, rgb(255, 50, 200))
	b:box(1, 4.5, -0.6, 0.45, 0.45, 0.45, YELLOW)
	b:box(-1.8, 1.9, 0.5, 0.45, 0.45, 0.45, WHITE)
	b:box(-0.6, 3, -1.36, 0.8, 0.8, 0.12, WHITE)
	b:box(-0.5, 2.9, -1.44, 0.4, 0.4, 0.1, BLACK)
	b:box(0.6, 3, -1.36, 0.75, 0.2, 0.12, RED, 0, 0, 45)
	b:box(0.6, 3, -1.36, 0.75, 0.2, 0.12, RED, 0, 0, -45)
	for i = 0, 4 do
		b:box(-0.8 + i * 0.4, 2.05 + (i % 2) * 0.22, -1.36, 0.42, 0.22, 0.12, WHITE)
	end
	b:arms(2.8, 2.9, 0.35, 1.2, BLACK, rgb(0, 214, 220), 44)
	b.look.height = 4.9
end

-- FANTASTIC
function MAKE.king(b)
	b:legs(1.2, 1.4, 0.5, rgb(255, 214, 120), RED)
	b:post(0, 1.5, 0, 3.3, 0.5, WHITE)
	b:ball(0, 2.1, 0, 3.2, 1.6, 3.2, rgb(255, 214, 120))
	for i = 0, 7 do
		local a = i / 8 * math.pi * 2
		b:ball(math.cos(a) * 1.3, 2.1 + (i % 2) * 0.4, math.sin(a) * 1.3, 1.1, 0.4, 1.5, if i % 2 == 0 then rgb(255, 226, 146) else rgb(244, 190, 84), 0, i * 45, 20)
	end
	b:ball(0, 3.3, 0, 2.8, 2.4, 2.6, rgb(255, 214, 120))
	b:ball(0, 4.3, 0, 2.6, 1, 2.4, RED)
	b:ball(-0.9, 3.8, -0.9, 0.6, 1.3, 0.5, RED)
	b:ball(1, 3.9, -0.8, 0.5, 1, 0.5, RED)
	b:ball(-1.2, 4.7, 0.2, 1, 1, 1, rgb(140, 72, 44))
	b:ball(1.2, 4.7, 0.2, 1, 1, 1, rgb(140, 72, 44))
	b:post(0, 5, 0, 1.9, 0.6, GOLD, 0, 0, "Metal")
	for i = 0, 5 do
		local a = i / 6 * math.pi * 2
		b:box(math.cos(a) * 0.85, 5.6, math.sin(a) * 0.85, 0.36, 0.8, 0.36, GOLD, 0, -math.deg(a), 0, "Metal")
		b:ball(math.cos(a) * 0.85, 6.1, math.sin(a) * 0.85, 0.35, 0.35, 0.35, if i % 2 == 0 then RED else BLUE)
	end
	b:eyes(3.6, -1.2, 1.1, 0.95)
	b:ball(-0.45, 2.95, -1.4, 1, 0.35, 0.4, BROWN, 0, 0, 16)
	b:ball(0.45, 2.95, -1.4, 1, 0.35, 0.4, BROWN, 0, 0, -16)
	b:arms(3, 2.6, 0.35, 1.4, rgb(255, 214, 120), GOLD, 50)
	b.group = "armR"
	b:post(2.45, 2.8, -0.4, 0.2, 3.4, STEEL)
	for i = -1, 1 do
		b:box(2.45 + i * 0.3, 4.9, -0.4, 0.12, 0.9, 0.12, STEEL)
	end
	b:box(2.45, 4.5, -0.4, 0.8, 0.14, 0.14, STEEL)
	b.look.height = 6.4
end

-- The Husatron: a big, goofy wooden log with a drumming bat, in the style of Tung
-- Tung Tung Sahur. To change who he is, change this function, his calls in
-- Config.Husatron.Calls and his sounds in client/Sounds.luau.
local function husatron(b: Builder, baby: boolean)
	local bark, face, dark = rgb(168, 108, 58), rgb(206, 148, 90), rgb(104, 62, 32)
	b.look.joints.body = Vector3.new(0, 2, 0)
	for _, side in { -1, 1 } do
		b.group = if side < 0 then "legL" else "legR"
		b.look.joints[b.group] = Vector3.new(side * 0.5, 2, 0)
		b:post(side * 0.5, 1.2, 0, 0.4, 1.7, bark)
		b:ball(side * 0.5, 1.1, 0, 0.5, 0.5, 0.5, dark)
		b:ball(side * 0.55, 0.28, -0.35, 0.85, 0.56, 1.6, face)
		for i = -1, 1 do
			b:ball(side * 0.55 + i * 0.25, 0.26, -1.1, 0.26, 0.3, 0.34, face)
		end
	end
	b.group = "body"
	b:post(0, 4.4, 0, 2.1, 5, bark, 0, 0, "Wood")
	b:ball(0, 1.95, 0, 2.1, 0.8, 2.1, bark)
	b:post(0, 6.92, 0, 2.16, 0.16, dark)
	b:post(0, 7, 0, 1.9, 0.1, face)
	b:post(0, 7.04, 0, 1.2, 0.1, bark)
	b:post(0, 7.08, 0, 0.6, 0.1, face)
	b:ball(0, 5.2, -0.42, 1.8, 2.7, 1.4, face)
	for _, side in { -1, 1 } do
		b:ball(side * 0.46, 5.75, -0.98, 0.86, 0.92, 0.5, WHITE)
		b:ball(side * 0.46 + 0.05, 5.72, -1.2, 0.36, 0.42, 0.16, BLACK)
		b:ball(side * 0.46 + 0.13, 5.82, -1.27, 0.12, 0.12, 0.06, WHITE)
		b:ball(side * 0.48, 6.36, -1, 0.9, 0.2, 0.3, dark, 0, 0, side * (if baby then -14 else 12))
		b:ball(side * 0.95, 5.1, -0.75, 0.4, 0.3, 0.3, rgb(236, 142, 100))
	end
	b:ball(0, 5.15, -1.2, 0.36, 0.72, 0.5, rgb(188, 126, 70))
	b:ball(0, 4.42, -1.02, 1.1, 0.5, 0.3, rgb(70, 30, 24))
	b:box(0, 4.56, -1.15, 0.8, 0.16, 0.1, WHITE)
	b:ball(0, 4.3, -1.14, 0.5, 0.16, 0.12, PINK)
	for i, spot in { Vector3.new(0.7, 3.2, -0.72), Vector3.new(-0.5, 2.7, -0.86), Vector3.new(-0.8, 3.6, -0.62) } do
		b:ball(spot.X, spot.Y, spot.Z, 0.16, 0.5 + i * 0.12, 0.16, dark)
	end
	b:arms(4.3, 2, 0.34, 2, bark, face, 22)
	b.group = "armR" -- his drumming bat
	b:add("Cylinder", 1.75, 2.75, -1.1, 1.7, 0.3, 0.3, dark, 0, 90, 0, "Wood")
	b:add("Cylinder", 1.75, 2.75, -2.7, 2.2, 0.56, 0.56, rgb(222, 172, 110), 0, 90, 0, "Wood")
	b:ball(1.75, 2.75, -3.8, 0.56, 0.56, 0.5, rgb(222, 172, 110))
	b:ball(1.75, 2.75, -0.2, 0.42, 0.42, 0.3, dark)
	b.look.height = 7.2
	if baby then
		b.group = "body"
		b:ball(0, 4.15, -1.35, 0.8, 0.6, 0.3, YELLOW)
		b:ball(0, 4.15, -1.55, 0.4, 0.4, 0.3, RED)
		b:ball(0, 7.4, 0, 0.7, 0.7, 0.7, PINK)
	end
end
function MAKE.baby(b)
	husatron(b, true)
	for _, piece in b.look.pieces do
		piece.size *= 0.7
		piece.place = CFrame.new(piece.place.Position * 0.7) * piece.place.Rotation
	end
	for group, joint in b.look.joints do
		b.look.joints[group] = joint * 0.7
	end
	b.look.height = 5.3
end
-- PICTURES FOR THE SHOPS
function MAKE.shoe(b)
	b:box(0, 0.62, 0, 3.5, 0.34, 1.3, WHITE, 0, 0, 12)
	b:ball(-0.95, 1, 0, 2, 1.15, 1.3, RED, 0, 0, 12)
	b:box(0.45, 1.35, 0, 1.9, 1.15, 1.2, RED, 0, 0, 12)
	b:box(1.1, 2.05, 0, 0.95, 0.9, 1.15, RED, 0, 0, 12)
	b:box(0.35, 1.4, -0.62, 0.5, 1.1, 0.12, WHITE, 0, 0, -28)
	for i = 0, 2 do
		b:box(-0.45 + i * 0.36, 1.62 + i * 0.22, 0, 0.14, 0.2, 1, WHITE, 0, 0, 40)
	end
	b.look.height = 3
end
function MAKE.dumbbell(b)
	b:add("Cylinder", 0, 1.4, 0, 3.4, 0.4, 0.4, STEEL, 0, 0, 24)
	for _, side in { -1, 1 } do
		b:add("Cylinder", side * 0.95, 1.4 + side * 0.42, 0, 0.6, 2, 2, rgb(60, 66, 84), 0, 0, 24)
		b:add("Cylinder", side * 1.45, 1.4 + side * 0.65, 0, 0.45, 1.4, 1.4, RED, 0, 0, 24)
	end
	b.look.height = 3
end
function MAKE.basket(b)
	b:box(0, 1, 0, 2.7, 1.3, 1.7, RED)
	b:box(0, 1.7, 0, 3, 0.3, 2, rgb(255, 110, 100))
	for i = -2, 2 do
		b:box(i * 0.5, 0.95, -0.88, 0.16, 0.9, 0.06, rgb(170, 30, 34))
	end
	for _, side in { -1, 1 } do
		b:box(side * 1.05, 2.25, 0, 0.2, 1, 0.24, STEEL)
	end
	b:box(0, 2.75, 0, 2.3, 0.2, 0.24, STEEL)
	b.look.height = 3.1
end
function MAKE.book(b)
	b:box(0, 1.5, 0, 2.4, 2.9, 0.8, rgb(24, 104, 214), 0, 0, 24)
	b:box(0.16, 1.42, 0, 2.4, 2.7, 0.56, rgb(255, 214, 120), 0, 0, 24)
	b:box(0, 1.5, -0.36, 2.4, 2.9, 0.16, rgb(52, 146, 246), 0, 0, 24)
	b:box(0.12, 1.86, -0.46, 1.4, 0.2, 0.06, rgb(140, 204, 255), 0, 0, 24)
	b:box(0.02, 1.46, -0.46, 1.4, 0.2, 0.06, rgb(140, 204, 255), 0, 0, 24)
	b.look.height = 3.1
end
-- Two arrows chasing each other around a circle
function MAKE.rebirth(b)
	for half = 0, 1 do
		local color = if half == 0 then rgb(226, 44, 74) else rgb(236, 250, 255)
		for i = 0, 5 do
			local a = half * math.pi + math.rad(12 + i * 22)
			b:box(math.cos(a) * 1.05, 1.5 + math.sin(a) * 1.05, 0, 0.8, 0.6, 0.5, color, 0, 0, math.deg(a))
		end
		local a = half * math.pi + math.rad(150)
		for _, side in { -1, 1 } do -- the head
			local r = 1.05 + side * 0.36
			b:box(math.cos(a) * r, 1.5 + math.sin(a) * r, 0, 1.1, 0.5, 0.5, color, 0, 0, math.deg(a) + 90 + side * 42)
		end
	end
	b.look.height = 3
end
-- The picture on the disaster button
function MAKE.crystal(b)
	for _, one in { { 0, 1.5, 0.8, 2.8, 0 }, { -0.75, 1.1, 0.6, 1.9, 20 }, { 0.75, 1.15, 0.6, 2, -20 } } do
		b:box(one[1], one[2], 0, one[3], one[4], one[3], rgb(120, 255, 170), 0, 45, one[5])
		b:box(one[1] - 0.14, one[2] + 0.1, -0.3, one[3] * 0.3, one[4] * 0.8, 0.3, rgb(214, 255, 230), 0, 45, one[5])
	end
	b.look.height = 3
end
function MAKE.trade(b)
	for _, way in { -1, 1 } do
		local color = if way > 0 then rgb(80, 220, 100) else rgb(255, 176, 50)
		local y = 1.5 + way * 0.72
		b:box(-way * 0.35, y, 0, 2.1, 0.5, 0.5, color)
		for _, side in { -1, 1 } do
			b:box(way * 1.02, y + side * 0.3, 0, 1.05, 0.45, 0.5, color, 0, 0, -way * side * 42)
		end
	end
	b.look.height = 3
end
function MAKE.flag(b)
	b:post(-1.3, 1.5, 0, 0.22, 3.1, STEEL)
	for x = 0, 3 do
		for y = 0, 2 do
			b:box(-0.85 + x * 0.66, 1.35 + y * 0.6, 0, 0.66, 0.6, 0.2, if (x + y) % 2 == 0 then BLACK else WHITE)
		end
	end
	b.look.height = 3.1
end
function MAKE.backpack(b)
	b:box(0, 1.3, 0, 2, 2.2, 1.1, rgb(66, 150, 80))
	b:ball(0, 2.35, 0, 2, 1, 1.1, rgb(66, 150, 80))
	b:box(0, 0.95, -0.65, 1.5, 1.1, 0.4, rgb(48, 118, 62))
	b:box(0, 1.5, -0.7, 1.6, 0.25, 0.45, YELLOW)
	b:box(0, 2.95, 0, 0.8, 0.2, 0.25, BROWN)
	b.look.height = 3
end
-- Pictures for the shop
function MAKE.cart(b)
	b:box(-1.55, 2.75, 0, 0.9, 0.24, 0.3, WHITE, 0, 0, -8)
	b:box(-1.05, 1.8, 0, 0.24, 2, 0.3, WHITE, 0, 0, 14)
	for i = 0, 3 do -- the basket gets narrower toward the bottom
		b:box(0.3 + i * 0.02, 2.5 - i * 0.42, 0, 2.7 - i * 0.24, 0.18, 0.3, WHITE)
	end
	for i = 0, 3 do
		b:box(-0.75 + i * 0.7, 1.87, 0, 0.18, 1.35, 0.3, WHITE, 0, 0, 8 - i * 6)
	end
	b:box(0.2, 0.86, 0, 2.3, 0.2, 0.3, WHITE)
	b:disc(-0.6, 0.35, 0, 0.62, 0.4, WHITE)
	b:disc(1, 0.35, 0, 0.62, 0.4, WHITE)
	b.look.height = 3
end
function MAKE.gift(b)
	b:box(0, 1, 0, 2.4, 1.6, 1.5, WHITE)
	b:box(0, 2, 0, 2.8, 0.55, 1.8, WHITE)
	b:box(0, 1.2, -0.2, 0.36, 2.2, 1.5, GREEN)
	for _, side in { -1, 1 } do
		b:ball(side * 0.55, 2.65, 0, 1, 0.6, 0.5, WHITE, 0, 0, side * 28)
	end
	b.look.height = 3
end
function MAKE.juice(b)
	b:post(0, 1.2, 0, 1.7, 2.2, rgb(90, 220, 70))
	b:ball(0, 0.2, 0, 1.7, 0.5, 1.7, rgb(90, 220, 70))
	b:post(0, 2.35, 0, 1.75, 0.2, rgb(170, 230, 255))
	b:post(0, 2.6, 0, 1.2, 0.35, rgb(170, 230, 255))
	b:post(0, 2.9, 0, 1.4, 0.35, ORANGE)
	b:eyes(1.6, -0.8, 0.72, 0.62)
	b:grin(0.95, -0.82, 0.7)
	b:box(-1.25, 1.9, 0.2, 0.7, 0.16, 0.16, WHITE)
	b:box(-1.35, 1.4, 0.2, 0.9, 0.16, 0.16, WHITE)
	b:box(-1.25, 0.9, 0.2, 0.7, 0.16, 0.16, WHITE)
	b.look.height = 3.1
end
function MAKE.helmet(b)
	b:ball(0, 1.3, 0, 2.7, 2.5, 2.7, RED)
	b:box(0, 1.1, -1.2, 2.2, 0.24, 1.1, RED, 8)
	b:box(0, 1.4, 0, 0.5, 2.5, 2.74, YELLOW)
	b:ball(-0.65, 2.55, -0.3, 0.8, 0.6, 0.8, rgb(255, 170, 150)) -- where he hit it
	for i = -1, 1 do
		b:box(i * 0.9 - 0.3, 3 + (1 - math.abs(i)) * 0.3, -0.3, 0.16, 0.55, 0.16, YELLOW, 0, 0, -i * 32)
	end
	b.look.height = 3
end
function MAKE.bonkbat(b)
	local GOLD, DARK = rgb(255, 204, 40), rgb(214, 146, 18)
	for i = 0, 6 do -- thin at the bottom left, fat at the top right
		local w = if i < 2 then 0.42 else 0.42 + (i - 1) * 0.1
		b:post(-1.05 + i * 0.36, 0.5 + i * 0.36, 0, w, 0.62, if i < 2 then DARK else GOLD, 0, -45)
	end
	b:ball(-1.3, 0.26, 0, 0.6, 0.6, 0.6, GOLD)
	b:ball(1.25, 2.8, 0, 0.92, 0.92, 0.92, GOLD)
	b:disc(-0.7, 2.4, 0, 1, 0.24, DARK)
	b:disc(-0.7, 2.4, -0.08, 0.78, 0.24, rgb(255, 226, 90))
	b:disc(1.2, 0.7, 0, 1, 0.24, DARK)
	b:disc(1.2, 0.7, -0.08, 0.78, 0.24, rgb(255, 226, 90))
	b.look.height = 3.1
end
function MAKE.husspack(b)
	local WOOD, GOLD = rgb(150, 78, 36), rgb(255, 204, 40)
	b:box(0, 0.65, 0, 3, 1.3, 1.7, WOOD)
	for _, x in { -1.4, 0, 1.4 } do
		b:box(x, 0.65, 0, 0.3, 1.34, 1.78, GOLD)
	end
	b:box(0, 2, 1, 3, 1.3, 0.3, WOOD, -20)
	b:box(0, 2.6, 1.2, 3.1, 0.25, 0.4, GOLD, -20)
	b:post(-0.85, 1.7, -0.1, 0.75, 1.2, rgb(90, 220, 70))
	b:post(-0.85, 2.4, -0.1, 0.5, 0.3, ORANGE)
	b:ball(0.15, 1.6, 0, 1.2, 1.1, 1.2, RED)
	b:post(1, 1.9, 0, 0.42, 1.8, GOLD, 0, -16)
	b:disc(0, 0.9, -0.9, 0.6, 0.2, rgb(255, 226, 90))
	b.look.height = 3
end
function MAKE.cash(b)
	for i = 0, 2 do -- bundles of notes, and coins in front
		b:box((i % 2) * 0.24 - 0.12, 0.45 + i * 0.7, 0.2, 2.8, 0.62, 1.7, if i % 2 == 0 then rgb(70, 190, 84) else rgb(96, 214, 108), 0, i * 9 - 9)
		b:box((i % 2) * 0.24 - 0.12, 0.45 + i * 0.7, 0.2, 0.62, 0.66, 1.76, WHITE, 0, i * 9 - 9)
	end
	b:disc(0.95, 0.75, -1.1, 1.4, 0.3, ORANGE)
	b:disc(0.95, 0.75, -1.18, 1.1, 0.3, YELLOW)
	b:disc(-0.85, 0.6, -1.3, 1.15, 0.3, ORANGE)
	b:disc(-0.85, 0.6, -1.38, 0.88, 0.3, YELLOW)
	b.look.height = 2.9
end
function MAKE.truck(b)
	b:box(0.55, 1.55, 0, 2.5, 1.7, 1.6, rgb(70, 190, 84))
	b:box(-1.25, 1.2, 0, 1.1, 1.1, 1.6, WHITE)
	b:box(-1.45, 1.4, 0, 0.8, 0.55, 1.66, SKY)
	b:box(0, 0.55, 0, 3.8, 0.3, 1.5, rgb(60, 66, 84))
	b:disc(0.6, 1.6, -0.82, 1.1, 0.14, YELLOW)
	b:disc(0.6, 1.6, -0.88, 0.75, 0.14, ORANGE)
	for _, x in { -1.2, 1 } do
		b:disc(x, 0.45, -0.75, 0.9, 0.3, BLACK)
		b:disc(x, 0.45, -0.82, 0.42, 0.3, STEEL)
	end
	for i = 0, 2 do
		b:box(0.1 + i * 0.5, 2.6, 0.1, 0.7, 0.4, 0.9, rgb(120, 230, 130), 0, i * 20, i * 14 - 14)
	end
	b.look.height = 3
end
function MAKE.husatron(b)
	husatron(b, false)
end

-- A made-up racer, or a shopkeeper. style picks clothes, skin and hat.
local SKINS = { rgb(255, 214, 178), rgb(222, 168, 120), rgb(160, 106, 70), rgb(110, 72, 50), rgb(255, 216, 70), rgb(132, 214, 120) }
local SHIRTS = { RED, BLUE, GREEN, PURPLE, ORANGE, rgb(38, 44, 60), rgb(255, 110, 180), rgb(30, 190, 190) }
function Looks.racer(style: number): Look
	local b = start()
	local skin = SKINS[1 + style % #SKINS]
	local shirt = SHIRTS[1 + (style * 3) % #SHIRTS]
	local pants = SHIRTS[1 + (style * 5 + 2) % #SHIRTS]
	for _, side in { -1, 1 } do
		b:joint(if side < 0 then "legL" else "legR", side * 0.5, 2, 0)
		b:box(side * 0.5, 1.1, 0, 0.92, 1.8, 0.95, pants)
		b:box(side * 0.5, 0.2, -0.12, 0.96, 0.4, 1.25, WHITE)
	end
	b:joint("body", 0, 2, 0)
	b:box(0, 3, 0, 2, 2, 1, shirt)
	b:box(0, 3.1, -0.52, 1, 0.7, 0.06, WHITE)
	for _, side in { -1, 1 } do
		b:joint(if side < 0 then "armL" else "armR", side * 1.5, 3.8, 0)
		b:box(side * 1.5, 3.55, 0, 0.94, 0.9, 0.96, shirt)
		b:box(side * 1.5, 2.55, 0, 0.9, 1.1, 0.92, skin)
	end
	b:joint("head", 0, 4, 0)
	b:post(0, 4.65, 0, 1.35, 1.25, skin)
	b:eyes(4.8, -0.6, 0.6, 0.42)
	b:grin(4.38, -0.66, 0.55)
	local hat = style % 6
	if hat == 0 then
		b:post(0, 5.35, 0, 1.5, 0.35, shirt)
		b:box(0, 5.25, -0.9, 1.2, 0.12, 0.8, shirt)
	elseif hat == 1 then
		for i = -1, 1 do
			b:ball(i * 0.4, 5.45, 0, 0.6, 1, 0.9, BROWN, 0, 0, i * -20)
		end
	elseif hat == 2 then
		b:post(0, 5.35, 0, 2.1, 0.16, BLACK)
		b:post(0, 5.85, 0, 1.3, 0.9, BLACK)
		b:post(0, 5.55, 0, 1.34, 0.2, RED)
	elseif hat == 3 then
		b:ball(0, 5.2, 0.1, 1.7, 1.2, 1.7, YELLOW)
	elseif hat == 4 then
		b:post(0, 5.2, 0, 1.45, 0.3, RED)
		b:box(0, 5.2, 0.85, 0.5, 0.2, 0.7, RED, 20)
	else
		b:ball(0, 5.35, 0, 1.5, 0.9, 1.5, PURPLE)
		b:ball(0, 5.95, 0, 0.5, 0.5, 0.5, WHITE)
	end
	b.look.height = 6
	return b.look
end

require(script.Parent:WaitForChild("MoreLooks"))(MAKE :: any)
require(script.Parent:WaitForChild("EggLooks"))(MAKE :: any)
local giftLook = require(script.Parent:WaitForChild("GiftLook"))

-- Small pictures of the base skins, and of the trails
for _, skin in Skins.List do
	(MAKE :: any)["skin_" .. skin.id] = function(b)
		for _, piece in Skins.small(skin.id) do
			table.insert(b.look.pieces, {
				group = "body", shape = piece.shape, size = piece.size * 0.1, color = piece.color, material = piece.material, clear = piece.clear,
				place = CFrame.new(piece.place.Position * 0.1) * piece.place.Rotation,
			})
		end
		b.look.height = 3.6
	end
end
for _, good in Stock.ById do
	local colors = good.trail
	if colors then
		(MAKE :: any)["trail_" .. good.id] = function(b)
			for i = 0, 11 do -- a wave of it
				local color = colors[1 + i * #colors // 12]
				b:box(-1.2 + i * 0.26, 1.5 + math.sin(i * 0.7) * 0.22, 0, 0.34, 1.7 - i * 0.1, 0.5, color, 0, 0, math.cos(i * 0.7) * 16)
			end
			b.look.height = 3
		end
	end
end

-- MUTATIONS: the same brainrot in other colors, with something of the storm on it.
-- Eyes and mouths stay as they are.
-- One brainrot as it is: its smooth model if that was imported, or else the drawing made of parts
local function draw(b: Builder, id: string)
	local model = Smooth.get(id)
	if not model then
		MAKE[id](b)
		return
	end
	local shape = Shapes[id]
	local big = math.min(5 / shape.size.Y, 7 / shape.size.X, 8.5 / shape.size.Z)
	local middle = Vector3.new(-shape.middle.X, shape.size.Y / 2, -shape.middle.Z) * big
	table.insert(b.look.pieces, {
		group = "body", shape = "Mesh", mesh = id, size = shape.size * big, color = WHITE, material = "SmoothPlastic", clear = 0,
		place = CFrame.new(middle) * CFrame.Angles(0, if model:GetAttribute("Backwards") then 0 else math.pi, 0),
	})
	b.look.height, b.look.smooth = shape.size.Y * big, true
end

local function paint(b: Builder, color: Color3, much: number)
	for _, piece in b.look.pieces do
		local c = piece.color
		local most, least = math.max(c.R, c.G, c.B), math.min(c.R, c.G, c.B)
		if most > 0.2 then
			if piece.shape == "Mesh" then -- this colors its whole picture, so the light parts take the color
				piece.color = c:Lerp(color:Lerp(WHITE, 0.12), math.min(1, much * 1.15))
				continue
			end
			local shade = color:Lerp(if most < 0.55 then BLACK else WHITE, if most < 0.55 then 0.3 else most * 0.25)
			piece.color = c:Lerp(shade, if least > 0.9 then much * 0.3 else much)
		end
	end
end
-- The brainrots of a weekly theme: another one's shape in the colors of the theme, with
-- a ring of the theme around its feet and little gems over its head
for _, theme in Themes.List do
	local material = if theme.neon then "Neon" else "SmoothPlastic"
	local function themed(id: string, like: string, much: number)
		(MAKE :: any)[id] = function(b: Builder)
			draw(b, like)
			paint(b, theme.paint, much)
			local w, h, d = 0 :: number, 0 :: number, 0 :: number
			for _, piece in b.look.pieces do
				local at, half = piece.place.Position, math.min(piece.size.X, piece.size.Y, piece.size.Z) / 2
				w, h, d = math.max(w, math.abs(at.X) + half), math.max(h, at.Y + half), math.max(d, math.abs(at.Z) + half)
			end
			for i = 0, 9 do
				local a: number = i * math.pi / 5
				local deep: any, wide: any = d, w
				b:ball(math.cos(a) * wide * 1.02, 0.18, math.sin(a) * (deep + 0.3), 0.62, 0.36, 0.62, if i % 2 == 0 then theme.glow else theme.colors[2], 0, 0, 0, material)
			end
			for i = 0, 4 do
				local a = i * math.pi * 0.4 + 0.3
				b:box(math.cos(a) * 0.95, h + 0.55 + i % 2 * 0.25, math.sin(a) * 0.95, 0.34, 0.34, 0.34, theme.glow, 45, 0, 45, material)
			end
		end
	end
	for n, prize in theme.block do
		themed(Themes.kind(theme, n), prize.like, 0.62)
	end
	themed(Themes.wheelKind(theme), "wheely", 0.3);
	(MAKE :: any)["block_" .. theme.id] = giftLook -- the same block every week, only what's inside changes
end
(MAKE :: any).luckyblock = giftLook

-- w, h and d are how wide, tall and deep it is
local MUTATE: { [string]: (Builder, number, number, number) -> () } = {
	soaked = function(b, w, h, d)
		paint(b, rgb(50, 130, 250), 0.62)
		b:ball(0, 0.1, 0, w * 1.15, 0.24, d * 1.3 + 1, rgb(110, 190, 255))
		for i, one in { { -0.5, 0.95, 0.5 }, { 0.46, 0.8, 0.4 }, { 0.54, 0.45, 0.32 }, { -0.56, 0.5, 0.36 }, { 0.1, 1.08, 0.36 } } do
			b:ball(one[1] * w, one[2] * h, -0.3, one[3] * 1.1, one[3] * 1.6, one[3] * 1.1, if i % 2 == 0 then SKY else rgb(90, 170, 255))
		end
	end,
	windy = function(b, w, h, d)
		paint(b, rgb(130, 240, 190), 0.55)
		for i = 0, 17 do -- a swirl around it
			local a, up = i * 0.72, i / 17
			local out = 0.42 + up * 0.22
			b:ball(math.cos(a) * w * out, h * (0.08 + up * 0.95), math.sin(a) * (d * out + 0.4), 0.3 + up * 0.3, 0.2 + up * 0.14, 0.3 + up * 0.3, WHITE)
		end
	end,
	frozen = function(b, w, h, d)
		paint(b, rgb(130, 214, 255), 0.7)
		b:add("Block", 0, h * 0.25, 0, w * 0.96, h * 0.5, d + 0.5, rgb(190, 238, 255), 0, 0, 0, "SmoothPlastic", 0.5)
		for _, side in { -1, 1 } do
			b:box(side * w * 0.5, h * 0.3, -0.2, 0.55, h * 0.6, 0.55, rgb(214, 244, 255), 0, 45, side * -12)
			b:box(side * w * 0.4, h * 0.18, -d * 0.5, 0.45, h * 0.36, 0.45, WHITE, 0, 45, side * -20)
		end
	end,
	lava = function(b, w, h, d)
		paint(b, rgb(92, 58, 56), 0.74)
		b:ball(0, 0.1, 0, w * 1.15, 0.26, d * 1.3 + 1, ORANGE, 0, 0, 0, "Neon")
		for i, one in { { -0.34, 0.86, 0.6 }, { 0.36, 0.7, 0.5 }, { -0.4, 0.4, 0.5 }, { 0.3, 0.28, 0.6 }, { 0.05, 1, 0.7 } } do
			b:ball(one[1] * w, one[2] * h, if i == 5 then 0 else -d * 0.3, one[3] * 0.6, one[3] * 0.8, 0.35, if i % 2 == 0 then YELLOW else ORANGE, 0, 0, 0, "Neon")
		end
	end,
	cosmic = function(b, w, h, d)
		paint(b, rgb(112, 60, 226), 0.72)
		b:post(0, h * 0.62, 0, math.min(math.max(w, d) * 1.45, w * 1.6 + 1), 0.09, rgb(190, 150, 255), 6, 7)
		for i = 0, 8 do
			local a = i * 2.4
			b:box(math.cos(a) * w * 0.55, h * (0.2 + (i * 5 % 9) / 10), math.sin(a) * d * 0.6 - 0.2, 0.28, 0.28, 0.28, if i % 2 == 0 then YELLOW else rgb(150, 230, 255), 45, 0, 45, "Neon")
		end
	end,
	sandy = function(b, w, h, d)
		paint(b, rgb(226, 182, 104), 0.68)
		for i, one in { { 0, 0, 1.25 }, { -0.42, -0.25, 0.7 }, { 0.44, 0.1, 0.8 } } do -- it stands in a heap of sand
			b:ball(one[1] * w, 0.12, one[2] * d, w * one[3], 0.5 + i * 0.14, d * one[3] + 0.8, if i == 1 then rgb(238, 204, 136) else rgb(222, 180, 108))
		end
		b:ball(w * 0.14, h * 1.01, 0, w * 0.4, 0.4, d * 0.5, rgb(238, 204, 136))
	end,
	foggy = function(b, w, h, d)
		paint(b, rgb(196, 206, 224), 0.62)
		for i, one in { { -0.45, 0.16, -0.4 }, { 0.42, 0.24, -0.3 }, { -0.5, 0.62, 0.2 }, { 0.5, 0.7, 0.1 }, { 0, 0.08, 0.5 } } do
			b:add("Ball", one[1] * w, one[2] * h, one[3] * d, w * 0.6, 0.7 + i % 2 * 0.3, d * 0.6 + 0.5, WHITE, 0, 0, 0, "SmoothPlastic", 0.45)
		end
	end,
	slimy = function(b, w, h, d)
		local GOO = rgb(112, 220, 60)
		paint(b, GOO, 0.7)
		b:ball(0, 0.12, 0, w * 1.25, 0.3, d * 1.4 + 0.8, GOO)
		b:ball(0, h * 0.97, 0, w * 0.66, h * 0.13, d * 0.8 + 0.3, GOO)
		for i, one in { { -0.27, 0.86, 0.3 }, { -0.08, 0.9, 0.2 }, { 0.14, 0.84, 0.36 }, { 0.3, 0.9, 0.2 } } do -- drips
			b:ball(one[1] * w, h * one[2], -d * 0.42, 0.26, h * one[3], 0.26, if i % 2 == 0 then rgb(150, 244, 90) else GOO)
		end
	end,
	bubbly = function(b, w, h, d)
		paint(b, rgb(120, 220, 250), 0.6)
		for i = 0, 7 do
			local a, big = i * 2.4, 0.4 + i % 3 * 0.26
			local x, y, z = math.cos(a) * w * 0.55, h * (0.1 + (i * 3 % 8) / 7.5), math.sin(a) * d * 0.55 - 0.2
			b:add("Ball", x, y, z, big, big, big, rgb(206, 246, 255), 0, 0, 0, "SmoothPlastic", 0.35)
			b:ball(x - big * 0.16, y + big * 0.2, z - big * 0.4, big * 0.22, big * 0.22, big * 0.12, WHITE)
		end
	end,
	sugary = function(b, w, h, d)
		paint(b, rgb(255, 150, 212), 0.62)
		local colors = { rgb(255, 92, 130), rgb(255, 214, 80), rgb(110, 210, 255), rgb(140, 230, 110), WHITE }
		for i = 0, 11 do -- sprinkles
			local a = i * 2.4
			b:box(math.cos(a) * w * 0.52, h * (0.12 + (i * 5 % 12) / 13), math.sin(a) * d * 0.5 - 0.15, 0.14, 0.42, 0.14, colors[1 + i % 5], i * 30, 0, i * 50)
		end
		b:post(w * 0.42, h * 0.98, 0, 0.1, 0.9, WHITE, 0, -16) -- a lollipop
		b:disc(w * 0.46, h * 0.98 + 0.75, 0, 0.85, 0.2, rgb(255, 92, 130))
		b:disc(w * 0.46, h * 0.98 + 0.75, -0.04, 0.5, 0.2, WHITE)
	end,
	blossom = function(b, w, h, d)
		paint(b, rgb(255, 190, 214), 0.64)
		for i, one in { { -0.36, 0.96, 0.8 }, { 0.38, 0.86, 0.66 }, { -0.5, 0.42, 0.56 }, { 0.5, 0.3, 0.6 }, { 0.04, 1.03, 0.9 } } do -- flowers
			for k = 0, 4 do
				local a = k * math.pi * 0.4
				b:ball(one[1] * w + math.cos(a) * one[3] * 0.32, one[2] * h + math.sin(a) * one[3] * 0.32, -d * 0.34, one[3] * 0.42, one[3] * 0.42, 0.18, if i % 2 == 0 then WHITE else rgb(255, 138, 180))
			end
			b:ball(one[1] * w, one[2] * h, -d * 0.34 - 0.06, one[3] * 0.32, one[3] * 0.32, 0.22, YELLOW)
		end
	end,
	charged = function(b, w, h, d)
		paint(b, rgb(255, 226, 70), 0.66)
		for i = 0, 4 do -- little bolts around it
			local a = i * 1.257 + 0.4
			local x, y, z = math.cos(a) * w * 0.62, h * (0.3 + i % 3 * 0.26), math.sin(a) * d * 0.6 - 0.2
			b:box(x + 0.1, y + 0.26, z, 0.16, 0.56, 0.14, rgb(255, 250, 170), 0, 0, -26, "Neon")
			b:box(x, y, z, 0.42, 0.14, 0.14, rgb(255, 250, 170), 0, 0, 12, "Neon")
			b:box(x - 0.1, y - 0.26, z, 0.14, 0.56, 0.14, rgb(255, 250, 170), 0, 0, -26, "Neon")
		end
	end,
	prisma = function(b, w, h, d)
		local colors = { rgb(255, 92, 92), rgb(255, 166, 62), rgb(255, 230, 84), rgb(110, 224, 100), rgb(90, 176, 255), rgb(180, 120, 255) }
		for _, piece in b.look.pieces do -- stripes from top to bottom
			local c = piece.color
			if math.max(c.R, c.G, c.B) > 0.2 then
				local at = math.clamp(piece.place.Position.Y / h, 0, 0.99)
				piece.color = c:Lerp(colors[6 - math.floor(at * 6)], if math.min(c.R, c.G, c.B) > 0.9 then 0.35 else 0.72)
			end
		end
		for i, color in colors do -- and an arc behind it
			for k = 0, 8 do
				local a, out = math.rad(k * 22.5), (w * 0.62 + 0.75) - i * 0.16
				b:box(math.cos(a) * out, h * 0.45 + math.sin(a) * out, d * 0.5 + 0.3, 0.17, out * 0.42, 0.16, color, 0, 0, k * 22.5)
			end
		end
	end,
	golden = function(b, w, h, d)
		paint(b, rgb(255, 200, 44), 0.86)
		for i = 0, 5 do -- sparkles
			local a = i * 2.4
			local x, y, z = math.cos(a) * w * 0.56, h * (0.2 + (i * 5 % 6) / 6.5), math.sin(a) * d * 0.55 - 0.3
			b:box(x, y, z, 0.12, 0.6, 0.12, rgb(255, 250, 206), 0, 0, 0, "Neon")
			b:box(x, y, z, 0.6, 0.12, 0.12, rgb(255, 250, 206), 0, 0, 0, "Neon")
		end
	end,
	shadow = function(b, w, h, d)
		paint(b, rgb(48, 36, 74), 0.84)
		b:ball(0, 0.1, 0, w * 1.3, 0.22, d * 1.5 + 1, rgb(44, 32, 70))
		for i = 0, 6 do -- dark smoke that rises from it
			local a = i * 2.4
			b:add("Ball", math.cos(a) * w * 0.5, h * (0.1 + i * 0.15), math.sin(a) * d * 0.5 + 0.2, 0.9 - i * 0.07, 1.2 - i * 0.08, 0.9 - i * 0.07, rgb(74, 54, 116), 0, 0, 0, "SmoothPlastic", 0.35)
		end
	end,
	aurora = function(b, w, h, d)
		paint(b, rgb(60, 170, 160), 0.6)
		for band = 0, 1 do -- two ribbons of light around it
			for i = 0, 11 do
				local a = i * 0.524 + band * 0.26
				local color = rgb(110, 255, 200):Lerp(rgb(170, 120, 255), (math.sin(a * 2) + 1) / 2)
				b:add("Block", math.cos(a) * (w * 0.62 + 0.2), h * (0.34 + band * 0.36) + math.sin(a * 3) * 0.24, math.sin(a) * (d * 0.62 + 0.4), 0.12, 0.7, (w + d) * 0.2, color, 0, -math.deg(a), 0, "Neon", 0.3)
			end
		end
	end,
	ghostly = function(b, w, h, d)
		paint(b, rgb(226, 240, 255), 0.86)
		for _, piece in b.look.pieces do
			piece.clear = math.max(piece.clear, 0.25)
		end
		for i, one in { { -0.62, 0.9 }, { 0.64, 0.62 } } do -- two little ghosts keep it company
			local x, y = one[1] * w - (if i == 1 then 0.3 else -0.3), one[2] * h
			b:ball(x, y, -0.2, 0.8, 0.9, 0.7, WHITE)
			b:post(x, y - 0.34, -0.2, 0.74, 0.5, WHITE)
			for _, side in { -1, 1 } do
				b:ball(x + side * 0.16, y + 0.06, -0.55, 0.14, 0.2, 0.1, BLACK)
			end
		end
	end,
	void = function(b, w, h, d)
		paint(b, rgb(30, 14, 52), 0.88)
		for i = 0, 15 do -- a ring of stars that falls into it
			local a = i * 0.393
			b:ball(math.cos(a) * (w * 0.66 + 0.3), h * 0.5 + math.sin(a) * 0.5, math.sin(a) * (d * 0.66 + 0.5), 0.34, 0.34, 0.34, if i % 3 == 0 then WHITE else rgb(190, 90, 255), 0, 0, 0, "Neon")
		end
		b:ball(0, h + 0.75, 0, 1.1, 1.1, 1.1, rgb(10, 6, 20))
		b:post(0, h + 0.75, 0, 1.9, 0.08, rgb(200, 110, 255), 14, 8, "Neon")
	end,
	huss = function(b, w, h, d)
		paint(b, rgb(176, 116, 64), 0.74)
		for i = 0, 6 do -- wood chips flying off
			local a = i * 2.2
			b:box(math.cos(a) * w * 0.62, h * (0.15 + (i * 4 % 7) / 8), math.sin(a) * d * 0.5 - 0.3, 0.42, 0.16, 0.2, if i % 2 == 0 then rgb(236, 192, 128) else GOLD, 0, 0, i * 40)
		end
		-- a bat on its back
		b:post(w * 0.34, h * 0.72, d * 0.5 + 0.3, 0.8, h * 0.62, rgb(232, 186, 122), 0, -32)
		b:post(w * 0.34 - h * 0.24, h * 0.72 - h * 0.385, d * 0.5 + 0.3, 0.42, h * 0.32, BROWN, 0, -32)
	end,
}

-- What a brainrot wears for its trait (see Traits.luau). Hats sit on top, so they fit any of them.
local TRAIT: { [string]: (Builder, number, number, number) -> () } = {
	cool = function(b, w, h, d)
		local size, y, z = math.min(w * 0.36, h * 0.3), h * 0.72, -d * 0.5 - 0.22
		for _, side in { -1, 1 } do
			b:box(side * size * 0.58, y, z, size, size * 0.66, 0.16, rgb(20, 20, 26))
			b:box(side * size * 0.58 - size * 0.12, y + size * 0.08, z - 0.09, size * 0.1, size * 0.4, 0.03, rgb(150, 170, 200), 0, 0, -28)
			b:box(side * size * 1.1, y + size * 0.16, z + d * 0.25, 0.12, 0.14, d * 0.5, rgb(20, 20, 26))
		end
		b:box(0, y + size * 0.16, z, size * 0.4, size * 0.16, 0.14, rgb(20, 20, 26))
	end,
	party = function(b, w, h)
		local big = math.min(w * 0.42, 1.5)
		for i = 0, 5 do
			b:post(0, h + big * 0.1 + i * big * 0.24, 0, big * (1 - i * 0.16), big * 0.25, if i % 2 == 0 then rgb(255, 92, 160) else rgb(255, 224, 80))
		end
		b:ball(0, h + big * 1.6, 0, big * 0.36, big * 0.36, big * 0.36, rgb(110, 214, 255))
	end,
	chef = function(b, w, h)
		local big = math.min(w * 0.5, 1.7)
		b:post(0, h + big * 0.2, 0, big * 0.86, big * 0.5, WHITE)
		for i = 0, 4 do
			local a = i * 1.257
			b:ball(math.cos(a) * big * 0.28, h + big * 0.62, math.sin(a) * big * 0.28, big * 0.62, big * 0.56, big * 0.62, WHITE)
		end
		b:ball(0, h + big * 0.78, 0, big * 0.6, big * 0.5, big * 0.6, WHITE)
	end,
	cowboy = function(b, w, h)
		local big = math.min(w * 0.6, 2)
		b:ball(0, h + 0.06, 0, big * 1.7, big * 0.16, big * 1.2, rgb(150, 92, 46))
		b:ball(0, h + big * 0.28, 0, big * 0.86, big * 0.74, big * 0.8, rgb(170, 106, 54))
		b:post(0, h + big * 0.16, 0, big * 0.88, big * 0.12, rgb(70, 40, 24))
		b:ball(0, h + big * 0.17, -big * 0.44, big * 0.2, big * 0.2, 0.1, GOLD)
	end,
	bonked = function(b, w, h, d)
		b:ball(w * 0.1, h + 0.12, 0, 0.8, 0.95, 0.8, rgb(255, 140, 130))
		b:box(w * 0.1, h + 0.42, -0.3, 0.62, 0.2, 0.12, rgb(246, 214, 170), -20, 0, 30)
		b:box(w * 0.1, h + 0.42, -0.31, 0.62, 0.2, 0.12, rgb(246, 214, 170), -20, 0, -30)
		for i = 0, 4 do -- it sees stars
			local a = i * 1.257
			local x, z = math.cos(a) * (w * 0.4 + 0.4), math.sin(a) * (d * 0.4 + 0.5)
			b:box(x, h + 0.75, z, 0.32, 0.32, 0.14, YELLOW, 0, 0, 0, "Neon")
			b:box(x, h + 0.75, z, 0.32, 0.32, 0.14, YELLOW, 0, 0, 45, "Neon")
		end
	end,
	wizard = function(b, w, h)
		local big = math.min(w * 0.52, 1.8)
		b:ball(0, h + 0.06, 0, big * 1.5, big * 0.14, big * 1.5, rgb(74, 52, 160))
		for i = 0, 6 do
			b:post(i * i * big * 0.012, h + big * 0.14 + i * big * 0.22, 0, big * (0.86 - i * 0.12), big * 0.24, rgb(94, 68, 196))
		end
		b:post(0, h + big * 0.16, 0, big * 0.9, big * 0.12, GOLD)
		b:ball(-big * 0.14, h + big * 0.62, -big * 0.34, big * 0.16, big * 0.16, 0.1, YELLOW)
		b:ball(big * 0.16, h + big * 0.4, -big * 0.38, big * 0.14, big * 0.14, 0.1, WHITE)
	end,
	rich = function(b, w, h, d)
		local big = math.min(w * 0.5, 1.6)
		b:post(0, h + 0.06, 0, big * 1.4, 0.14, rgb(26, 26, 34))
		b:post(0, h + big * 0.45, 0, big * 0.86, big * 0.84, rgb(34, 34, 44))
		b:post(0, h + big * 0.17, 0, big * 0.9, big * 0.16, rgb(120, 230, 110))
		for i = 0, 8 do -- a gold chain
			local a = math.rad(200 + i * 17.5)
			b:ball(math.cos(a) * w * 0.34, h * 0.42 + math.sin(a) * h * 0.14, -d * 0.5 - 0.16, 0.26, 0.26, 0.2, GOLD)
		end
		b:disc(0, h * 0.42 - h * 0.14 - 0.3, -d * 0.5 - 0.22, 0.62, 0.16, YELLOW)
	end,
	angel = function(b, w, h, d)
		for i = 0, 11 do
			local a = i * 0.524
			b:ball(math.cos(a) * math.min(w * 0.3, 0.9), h + 0.62, math.sin(a) * math.min(w * 0.3, 0.9), 0.32, 0.2, 0.32, rgb(255, 236, 130), 0, 0, 0, "Neon")
		end
		for _, side in { -1, 1 } do
			for i = 0, 3 do
				b:ball(side * (w * 0.42 + i * 0.36), h * 0.62 + i * 0.16, d * 0.5 + 0.1, 0.66, 1.5 - i * 0.2, 0.24, WHITE, 0, 0, side * (-34 - i * 10))
			end
		end
	end,
	royal = function(b, w, h)
		local big = math.min(w * 0.3, 0.95)
		for i = 0, 7 do
			local a = i * math.pi / 4
			local x, z = math.cos(a) * big, math.sin(a) * big
			b:box(x, h + 0.28, z, 0.12, 0.56, big * 0.84, GOLD, 0, -math.deg(a), 0)
			b:box(x, h + 0.66, z, 0.12, big * 0.4, big * 0.4, GOLD, 45, -math.deg(a), 0)
			b:ball(x * 1.1, h + 0.3, z * 1.1, 0.2, 0.24, 0.2, if i % 2 == 0 then rgb(255, 70, 90) else rgb(90, 170, 255))
			b:ball(x, h + 0.68 + big * 0.3, z, 0.22, 0.22, 0.22, YELLOW)
		end
	end,
	sahur = function(b, w, h, d) -- two of his bats crossed on its back, and his headband
		for _, side in { -1, 1 } do
			b:post(side * h * 0.2, h * 0.86, d * 0.5 + 0.35, 0.62, h * 0.62, rgb(232, 186, 122), 0, side * -36)
			b:post(side * -h * 0.1, h * 0.46, d * 0.5 + 0.35, 0.3, h * 0.42, BROWN, 0, side * -36)
		end
		b:post(0, h * 0.9, 0, math.min(w, d + 0.6) * 0.9, 0.3, rgb(226, 60, 50))
		b:ball(0, h * 0.9, -math.min(w, d + 0.6) * 0.45, 0.4, 0.4, 0.2, YELLOW)
	end,
}
local function mutate(b: Builder, id: string, w: number, h: number, d: number)
	MUTATE[id](b, w, h, d)
end

-- Each species has a permanent shell color, accent, silhouette and marking.
type Shell = { color: Color3, trim: Color3, crest: string, pattern: number }
local shells: { [string]: Shell } = {
	["apple"] = { color = Color3.fromHex("ef3948"), trim = rgb(66, 252, 181), crest = "leaf", pattern = 0 },
	["lemon"] = { color = Color3.fromHex("fad329"), trim = rgb(130, 252, 66), crest = "leaf", pattern = 1 },
	["cactus"] = { color = Color3.fromHex("1fb579"), trim = rgb(252, 66, 73), crest = "leaf", pattern = 2 },
	["banana"] = { color = Color3.fromHex("ffbf24"), trim = rgb(252, 66, 135), crest = "leaf", pattern = 3 },
	["carrot"] = { color = Color3.fromHex("ff7030"), trim = rgb(66, 251, 252), crest = "leaf", pattern = 4 },
	["pumpkin"] = { color = Color3.fromHex("f57823"), trim = rgb(207, 252, 66), crest = "leaf", pattern = 5 },
	["mushroom"] = { color = Color3.fromHex("d74658"), trim = rgb(66, 208, 252), crest = "leaf", pattern = 6 },
	["potion"] = { color = Color3.fromHex("ab47dc"), trim = rgb(66, 142, 252), crest = "leaf", pattern = 7 },
	["honeypot"] = { color = Color3.fromHex("f6a019"), trim = rgb(66, 194, 252), crest = "leaf", pattern = 8 },
	["rabbit"] = { color = Color3.fromHex("ffb5cf"), trim = rgb(252, 157, 66), crest = "bunny", pattern = 0 },
	["sock"] = { color = Color3.fromHex("8095ea"), trim = rgb(222, 252, 66), crest = "bunny", pattern = 1 },
	["baby"] = { color = Color3.fromHex("84c7ff"), trim = rgb(66, 252, 136), crest = "bunny", pattern = 2 },
	["koala"] = { color = Color3.fromHex("98a7c4"), trim = rgb(252, 133, 66), crest = "bunny", pattern = 3 },
	["duck"] = { color = Color3.fromHex("ffe13d"), trim = rgb(124, 252, 66), crest = "beak", pattern = 4 },
	["penguin"] = { color = Color3.fromHex("233e62"), trim = rgb(252, 240, 66), crest = "beak", pattern = 5 },
	["crow"] = { color = Color3.fromHex("44326c"), trim = rgb(66, 209, 252), crest = "beak", pattern = 6 },
	["dodo"] = { color = Color3.fromHex("79d2ac"), trim = rgb(252, 66, 201), crest = "beak", pattern = 7 },
	["parrot"] = { color = Color3.fromHex("ef4e37"), trim = rgb(252, 246, 66), crest = "beak", pattern = 8 },
	["owl"] = { color = Color3.fromHex("a56a47"), trim = rgb(66, 116, 252), crest = "beak", pattern = 0 },
	["astrochick"] = { color = Color3.fromHex("f5ac46"), trim = rgb(252, 66, 159), crest = "beak", pattern = 1 },
	["camel"] = { color = Color3.fromHex("d9a65a"), trim = rgb(66, 197, 252), crest = "horn", pattern = 2 },
	["hippo"] = { color = Color3.fromHex("aa89d5"), trim = rgb(252, 66, 201), crest = "horn", pattern = 3 },
	["giraffe"] = { color = Color3.fromHex("ffb732"), trim = rgb(67, 66, 252), crest = "horn", pattern = 4 },
	["cow"] = { color = Color3.fromHex("f5ede0"), trim = rgb(252, 66, 152), crest = "horn", pattern = 5 },
	["gorilla"] = { color = Color3.fromHex("594060"), trim = rgb(163, 252, 66), crest = "horn", pattern = 6 },
	["mammoth"] = { color = Color3.fromHex("936451"), trim = rgb(229, 252, 66), crest = "horn", pattern = 7 },
	["rhino"] = { color = Color3.fromHex("728faa"), trim = rgb(252, 223, 66), crest = "horn", pattern = 8 },
	["dragon"] = { color = Color3.fromHex("df2733"), trim = rgb(225, 66, 252), crest = "horn", pattern = 0 },
	["trex"] = { color = Color3.fromHex("569649"), trim = rgb(165, 66, 252), crest = "horn", pattern = 1 },
	["eggcerberus"] = { color = Color3.fromHex("53283b"), trim = rgb(252, 140, 66), crest = "horn", pattern = 2 },
	["piggy"] = { color = Color3.fromHex("ff7796"), trim = rgb(66, 228, 252), crest = "ear", pattern = 3 },
	["fox"] = { color = Color3.fromHex("f87428"), trim = rgb(252, 66, 199), crest = "ear", pattern = 4 },
	["mouse"] = { color = Color3.fromHex("a0a1bc"), trim = rgb(252, 190, 66), crest = "ear", pattern = 5 },
	["pig"] = { color = Color3.fromHex("f99aa9"), trim = rgb(252, 193, 66), crest = "ear", pattern = 6 },
	["bear"] = { color = Color3.fromHex("985633"), trim = rgb(66, 120, 252), crest = "ear", pattern = 7 },
	["panda"] = { color = Color3.fromHex("f6f3ed"), trim = rgb(252, 66, 143), crest = "ear", pattern = 8 },
	["robocat"] = { color = Color3.fromHex("6189f1"), trim = rgb(252, 145, 66), crest = "ear", pattern = 0 },
	["sloth"] = { color = Color3.fromHex("bc986c"), trim = rgb(180, 252, 66), crest = "ear", pattern = 1 },
	["eggkitsune"] = { color = Color3.fromHex("e04564"), trim = rgb(66, 223, 252), crest = "ear", pattern = 2 },
	["snake"] = { color = Color3.fromHex("78c638"), trim = rgb(252, 153, 66), crest = "fin", pattern = 3 },
	["jellyfish"] = { color = Color3.fromHex("f679ed"), trim = rgb(108, 252, 66), crest = "fin", pattern = 4 },
	["crab"] = { color = Color3.fromHex("e44130"), trim = rgb(252, 240, 66), crest = "fin", pattern = 5 },
	["shark"] = { color = Color3.fromHex("2872c7"), trim = rgb(252, 233, 66), crest = "fin", pattern = 6 },
	["octopus"] = { color = Color3.fromHex("ad51bc"), trim = rgb(66, 107, 252), crest = "fin", pattern = 7 },
	["whale"] = { color = Color3.fromHex("288ddf"), trim = rgb(252, 93, 66), crest = "fin", pattern = 8 },
	["turtle"] = { color = Color3.fromHex("21ac90"), trim = rgb(66, 133, 252), crest = "fin", pattern = 0 },
	["koi"] = { color = Color3.fromHex("ff8954"), trim = rgb(66, 127, 252), crest = "fin", pattern = 1 },
	["eel"] = { color = Color3.fromHex("64c0db"), trim = rgb(66, 252, 93), crest = "fin", pattern = 2 },
	["eggkraken"] = { color = Color3.fromHex("5150be"), trim = rgb(252, 198, 66), crest = "fin", pattern = 3 },
	["pencil"] = { color = Color3.fromHex("fbb522"), trim = rgb(156, 252, 66), crest = "crystal", pattern = 4 },
	["star"] = { color = Color3.fromHex("ffdf46"), trim = rgb(101, 66, 252), crest = "crystal", pattern = 5 },
	["hedgehog"] = { color = Color3.fromHex("ab6647"), trim = rgb(252, 66, 209), crest = "crystal", pattern = 6 },
	["popsicle"] = { color = Color3.fromHex("59d9fe"), trim = rgb(252, 66, 80), crest = "crystal", pattern = 7 },
	["yeti"] = { color = Color3.fromHex("bae7fc"), trim = rgb(95, 66, 252), crest = "crystal", pattern = 8 },
	["diamond"] = { color = Color3.fromHex("21dfec"), trim = rgb(252, 145, 66), crest = "crystal", pattern = 0 },
	["volcano"] = { color = Color3.fromHex("4f3943"), trim = rgb(153, 66, 252), crest = "crystal", pattern = 1 },
	["fries"] = { color = Color3.fromHex("e63a22"), trim = rgb(66, 252, 219), crest = "crystal", pattern = 2 },
	["supremo"] = { color = Color3.fromHex("1c86bb"), trim = rgb(98, 66, 252), crest = "crystal", pattern = 3 },
	["roll"] = { color = Color3.fromHex("f6d6ad"), trim = rgb(66, 80, 252), crest = "orbit", pattern = 4 },
	["yoyo"] = { color = Color3.fromHex("ef4577"), trim = rgb(183, 66, 252), crest = "orbit", pattern = 5 },
	["ring"] = { color = Color3.fromHex("ffcf24"), trim = rgb(66, 163, 252), crest = "orbit", pattern = 6 },
	["balloon"] = { color = Color3.fromHex("ed4b57"), trim = rgb(252, 209, 66), crest = "orbit", pattern = 7 },
	["cloud"] = { color = Color3.fromHex("9eddff"), trim = rgb(252, 198, 66), crest = "orbit", pattern = 8 },
	["ufo"] = { color = Color3.fromHex("8e41e2"), trim = rgb(66, 178, 252), crest = "orbit", pattern = 0 },
	["tornado"] = { color = Color3.fromHex("76a5b7"), trim = rgb(252, 66, 70), crest = "orbit", pattern = 1 },
	["planet"] = { color = Color3.fromHex("6446d9"), trim = rgb(252, 66, 244), crest = "orbit", pattern = 2 },
	["rainbow"] = { color = Color3.fromHex("ff7dbc"), trim = rgb(66, 252, 229), crest = "orbit", pattern = 3 },
	["egg"] = { color = Color3.fromHex("fff0c3"), trim = rgb(252, 66, 127), crest = "royal", pattern = 4 },
	["mystery"] = { color = Color3.fromHex("923af1"), trim = rgb(219, 252, 66), crest = "royal", pattern = 5 },
	["chest"] = { color = Color3.fromHex("95521d"), trim = rgb(200, 252, 66), crest = "royal", pattern = 6 },
	["king"] = { color = Color3.fromHex("df2649"), trim = rgb(66, 221, 252), crest = "royal", pattern = 7 },
	["lion"] = { color = Color3.fromHex("d58824"), trim = rgb(252, 66, 162), crest = "royal", pattern = 8 },
	["goldbat"] = { color = Color3.fromHex("fbd024"), trim = rgb(66, 159, 252), crest = "royal", pattern = 0 },
	["topcup"] = { color = Color3.fromHex("ecac21"), trim = rgb(154, 252, 66), crest = "royal", pattern = 1 },
	["eggrider"] = { color = Color3.fromHex("342344"), trim = rgb(89, 252, 66), crest = "royal", pattern = 2 },
	["bee"] = { color = Color3.fromHex("f1c028"), trim = rgb(252, 66, 126), crest = "wing", pattern = 3 },
	["ladybug"] = { color = Color3.fromHex("ee294e"), trim = rgb(66, 252, 161), crest = "wing", pattern = 4 },
	["phoenix"] = { color = Color3.fromHex("ff4720"), trim = rgb(250, 252, 66), crest = "wing", pattern = 5 },
	["ghost"] = { color = Color3.fromHex("c2ffed"), trim = rgb(252, 78, 66), crest = "wing", pattern = 6 },
	["eggphoenix"] = { color = Color3.fromHex("ff6922"), trim = rgb(252, 66, 207), crest = "wing", pattern = 7 },
	["eggriffin"] = { color = Color3.fromHex("f4c458"), trim = rgb(66, 179, 252), crest = "wing", pattern = 8 },
	["snail"] = { color = Color3.fromHex("efb58a"), trim = rgb(203, 252, 66), crest = "antenna", pattern = 0 },
	["gamepad"] = { color = Color3.fromHex("40388d"), trim = rgb(168, 252, 66), crest = "antenna", pattern = 1 },
	["tv"] = { color = Color3.fromHex("6299b1"), trim = rgb(66, 252, 107), crest = "antenna", pattern = 2 },
	["train"] = { color = Color3.fromHex("e84943"), trim = rgb(66, 252, 203), crest = "antenna", pattern = 3 },
	["bulb"] = { color = Color3.fromHex("ffeb80"), trim = rgb(125, 252, 66), crest = "antenna", pattern = 4 },
	["clock"] = { color = Color3.fromHex("27b2af"), trim = rgb(252, 129, 66), crest = "antenna", pattern = 5 },
	["taxi"] = { color = Color3.fromHex("fabe1a"), trim = rgb(252, 66, 131), crest = "antenna", pattern = 6 },
	["battery"] = { color = Color3.fromHex("45e08f"), trim = rgb(252, 66, 219), crest = "antenna", pattern = 7 },
	["vacuum"] = { color = Color3.fromHex("5979c9"), trim = rgb(169, 66, 252), crest = "antenna", pattern = 8 },
	["toast"] = { color = Color3.fromHex("dd9348"), trim = rgb(66, 91, 252), crest = "hat", pattern = 0 },
	["teapot"] = { color = Color3.fromHex("91e9de"), trim = rgb(104, 252, 66), crest = "hat", pattern = 1 },
	["cheese"] = { color = Color3.fromHex("ffc541"), trim = rgb(66, 179, 252), crest = "hat", pattern = 2 },
	["fondue"] = { color = Color3.fromHex("e4a13a"), trim = rgb(169, 252, 66), crest = "hat", pattern = 3 },
	["jackbox"] = { color = Color3.fromHex("ee3b90"), trim = rgb(66, 252, 231), crest = "hat", pattern = 4 },
	["guitar"] = { color = Color3.fromHex("a94727"), trim = rgb(252, 66, 221), crest = "hat", pattern = 5 },
	["gnome"] = { color = Color3.fromHex("47b6a1"), trim = rgb(252, 66, 157), crest = "hat", pattern = 6 },
	["mole"] = { color = Color3.fromHex("865950"), trim = rgb(251, 252, 66), crest = "hat", pattern = 7 },
	["cannon"] = { color = Color3.fromHex("455470"), trim = rgb(250, 252, 66), crest = "hat", pattern = 8 },
	["pizza"] = { color = Color3.fromHex("ffa446"), trim = rgb(252, 66, 172), crest = "hat", pattern = 0 },
	["lantern"] = { color = Color3.fromHex("d22c36"), trim = rgb(66, 252, 185), crest = "hat", pattern = 1 },
	["sushi"] = { color = Color3.fromHex("fc8964"), trim = rgb(237, 252, 66), crest = "hat", pattern = 2 },
	["drummer"] = { color = Color3.fromHex("2175cf"), trim = rgb(252, 230, 66), crest = "hat", pattern = 3 },
	["topcash"] = { color = Color3.fromHex("1fbb76"), trim = rgb(163, 252, 66), crest = "hat", pattern = 4 },
	["wizard"] = { color = Color3.fromHex("3d278f"), trim = rgb(252, 236, 66), crest = "magic", pattern = 5 },
	["unicorn"] = { color = Color3.fromHex("f59eeb"), trim = rgb(252, 66, 74), crest = "magic", pattern = 6 },
	["jester"] = { color = Color3.fromHex("bc37c9"), trim = rgb(66, 252, 116), crest = "magic", pattern = 7 },
	["candy"] = { color = Color3.fromHex("ff81b4"), trim = rgb(162, 66, 252), crest = "magic", pattern = 8 },
	["frog"] = { color = Color3.fromHex("6fc644"), trim = rgb(135, 66, 252), crest = "magic", pattern = 0 },
	["anchor"] = { color = Color3.fromHex("1a589c"), trim = rgb(133, 66, 252), crest = "magic", pattern = 1 },
	["cube"] = { color = Color3.fromHex("39cd9b"), trim = rgb(252, 70, 66), crest = "crystal", pattern = 2 },
	["lava1"] = { color = Color3.fromHex("b75f2c"), trim = rgb(252, 66, 199), crest = "hat", pattern = 3 },
	["lava2"] = { color = Color3.fromHex("c26131"), trim = rgb(66, 247, 252), crest = "hat", pattern = 4 },
	["lava3"] = { color = Color3.fromHex("c23a21"), trim = rgb(252, 252, 66), crest = "wing", pattern = 5 },
	["lava4"] = { color = Color3.fromHex("b52c29"), trim = rgb(66, 181, 252), crest = "horn", pattern = 6 },
	["lava5"] = { color = Color3.fromHex("783430"), trim = rgb(248, 66, 252), crest = "crystal", pattern = 7 },
	["wheel_lava"] = { color = Color3.fromHex("81396f"), trim = rgb(75, 252, 66), crest = "orbit", pattern = 8 },
	["ice1"] = { color = Color3.fromHex("65cfff"), trim = rgb(94, 66, 252), crest = "crystal", pattern = 0 },
	["ice2"] = { color = Color3.fromHex("4e8ebd"), trim = rgb(252, 212, 66), crest = "beak", pattern = 1 },
	["ice3"] = { color = Color3.fromHex("8ed5fe"), trim = rgb(66, 252, 119), crest = "crystal", pattern = 2 },
	["ice4"] = { color = Color3.fromHex("7e9eb6"), trim = rgb(252, 90, 66), crest = "horn", pattern = 3 },
	["ice5"] = { color = Color3.fromHex("51aff2"), trim = rgb(113, 66, 252), crest = "fin", pattern = 4 },
	["wheel_ice"] = { color = Color3.fromHex("6a91ef"), trim = rgb(240, 252, 66), crest = "orbit", pattern = 5 },
	["candy1"] = { color = Color3.fromHex("ff82c0"), trim = rgb(145, 66, 252), crest = "magic", pattern = 6 },
	["candy2"] = { color = Color3.fromHex("f99c85"), trim = rgb(66, 252, 233), crest = "wing", pattern = 7 },
	["candy3"] = { color = Color3.fromHex("fb8f7e"), trim = rgb(252, 248, 66), crest = "leaf", pattern = 8 },
	["candy4"] = { color = Color3.fromHex("f864b0"), trim = rgb(66, 252, 224), crest = "hat", pattern = 0 },
	["candy5"] = { color = Color3.fromHex("fb8ed7"), trim = rgb(112, 66, 252), crest = "magic", pattern = 1 },
	["wheel_candy"] = { color = Color3.fromHex("be69cf"), trim = rgb(153, 252, 66), crest = "orbit", pattern = 2 },
	["galaxy1"] = { color = Color3.fromHex("a47e9a"), trim = rgb(252, 85, 66), crest = "crystal", pattern = 3 },
	["galaxy2"] = { color = Color3.fromHex("a053e0"), trim = rgb(83, 252, 66), crest = "fin", pattern = 4 },
	["galaxy3"] = { color = Color3.fromHex("743cdb"), trim = rgb(66, 202, 252), crest = "orbit", pattern = 5 },
	["galaxy4"] = { color = Color3.fromHex("a0699a"), trim = rgb(101, 252, 66), crest = "beak", pattern = 6 },
	["galaxy5"] = { color = Color3.fromHex("633ed7"), trim = rgb(252, 66, 237), crest = "orbit", pattern = 7 },
	["wheel_galaxy"] = { color = Color3.fromHex("26126f"), trim = rgb(145, 252, 66), crest = "royal", pattern = 8 },
}
local function collectibleEgg(b: Builder, spec: Shell)
	local c, trim, crest, n = spec.color, spec.trim, spec.crest, spec.pattern
	local pale = c:Lerp(WHITE, 0.62)
	local dark = c:Lerp(BLACK, 0.52)
	-- A full lower half and a narrower, tapered tip.
	b:ball(0, 2.05, 0, 4, 4.1, 3.84, c)
	b:ball(0, 2.83, 0, 3.52, 4.26, 3.42, c)
	b:ball(-0.55, 4.08, -1.12, 0.35, 0.64, 0.14, pale, -36, 18, -28)
	-- The lower shell has a repeating pattern all the way around.
	local count = 8 + 2 * (n % 3)
	for i = 0, count - 1 do
		local a = i * 2 * math.pi / count
		local even = i % 2 == 0
		local y = if even then 1.22 else 0.93
		local r = math.sqrt(1 - ((y - 2.05) / 2.05)^2)
		local x, z = 2 * r * math.sin(a), -1.92 * r * math.cos(a)
		local color = if even then trim else pale
		if n < 3 then
			b:ball(x, y, z, 0.54, if even then 0.64 else 0.36, 0.22, color, -27, -math.deg(a))
		elseif n < 6 then
			b:box(x, y, z, 0.52, 0.52, 0.17, color, -26, -math.deg(a), 45)
		else
			b:box(x, y, z, 0.28, 0.84, 0.2, color, -26, -math.deg(a), if even then 35 else -35)
		end
	end
	for _, s in { -1, 1 } do
		b:ball(s * 0.65, 2.47, -1.78, 0.41, 0.62, 0.23, BLACK)
		b:ball(s * 0.65 - 0.045, 2.61, -1.9, 0.135, 0.16, 0.08, WHITE)
		b:ball(s * 1.08, 2.02, -1.62, 0.42, 0.19, 0.16, pale, 0, -s * 34)
		if crest == "leaf" then
			b:ball(s * 0.56, 5.03, 0, 0.68, 1.64, 0.38, if s < 0 then GREEN else rgb(135,231,73), 0, 0, -s * 55)
		elseif crest == "ear" or crest == "bunny" then
			local h = if crest == "bunny" then 2.1 else 1.26
			b:ball(s * 1.06, 4.52, 0, 1.04, h, 0.68, dark, 0, 0, -s * 24)
			b:ball(s * 1.06, 4.52, -0.25, 0.65, h * 0.7, 0.27, pale, 0, 0, -s * 24)
		elseif crest == "horn" then
			b:box(s * 1.22, 4.27, 0, 0.59, 1.32, 0.66, trim, 0, 0, -s * 36)
			b:box(s * 1.57, 5.02, 0, 0.36, 0.84, 0.42, pale, 0, 0, s * 9)
		elseif crest == "fin" or crest == "wing" or crest == "beak" then
			b:joint(if s < 0 then "armL" else "armR", s * 1.6, 2.45, 0)
			for k = 0, 2 do
				b:ball(s * (2.36 - k * 0.12), 2.72 - k * 0.36, 0, 1.68 - k * 0.17, 0.56, 0.56, if k == 1 then trim else pale, 0, 0, s * (32 - k * 18))
			end
			b.group = "body"
		elseif crest == "antenna" then
			b:box(s * 0.79, 4.85, 0, 0.13, 1.5, 0.13, dark, 0, 0, -s * 28)
			b:ball(s * 1.12, 5.51, 0, 0.52, 0.52, 0.52, trim, 0, 0, 0, "Neon")
		end
	end
	if crest == "beak" then
		b:ball(0, 2.05, -1.92, 0.89, 0.37, 0.78, ORANGE)
	elseif crest == "leaf" then
		b:box(0, 5.1, 0, 0.24, 0.8, 0.24, WOOD, 0, 0, -14)
	elseif crest == "crystal" or crest == "magic" then
		for i = -1, 1 do
			b:box(i * 0.81, if i == 0 then 5.09 else 4.65, 0, 0.56, if i == 0 then 1.65 else 1.1, 0.56, if i == 0 then trim else pale, 0, 45, -i * 33, "Glass")
		end
		b:box(0, 3.43, -1.63, 0.43, 0.43, 0.14, trim, -16, 0, 45, "Neon")
	elseif crest == "orbit" then
		for i = 0, 15 do
			local a = math.pi * i / 8
			b:ball(2.58 * math.cos(a), 3.48 + 0.52 * math.cos(a), 2.36 * math.sin(a), 0.23, 0.2, 1.13, if i % 4 == 0 then pale else trim, 0, -math.deg(a))
		end
		b:ball(2.58, 4, 0, 0.68, 0.68, 0.68, pale)
	elseif crest == "royal" then
		b:post(0, 4.58, 0, 2.46, 0.46, GOLD)
		for i = 0, 5 do
			local a = i * math.pi / 3
			b:box(math.sin(a), 4.99, -math.cos(a), 0.73, 0.73, 0.25, GOLD, 0, -math.deg(a), 45)
			b:ball(math.sin(a), 5.46, -math.cos(a), 0.25, 0.25, 0.25, trim)
		end
	elseif crest == "hat" then
		b:post(0, 4.54, 0, 3.38, 0.21, dark)
		b:post(0, 5.06, 0, 2.13, 1.06, dark)
		b:post(0, 4.83, 0, 2.18, 0.29, trim)
	elseif crest == "fin" then
		b:ball(0, 4.6, 0.23, 0.45, 1.5, 1.06, trim, 30)
	end
	b.look.height = if crest == "wing" or crest == "beak" or crest == "orbit" then 5 else 5.55
end

-- Egg keys are cosmetic only. The regular key always draws the hatched model.
local EggKinds = require(script.Parent:WaitForChild("Brainrots"))
local pool: {string} = {}
local assigned: {[string]: string} = {}
local rng = Random.new()
function Looks.shuffleEggs()
	table.clear(assigned)
	table.clear(pool)
	for key in shells do
		table.insert(pool, key)
	end
end
Looks.shuffleEggs()
function Looks.eggKey(kind: string): string
	local plain = Storms.split(kind)
	local key = assigned[plain]
	if not key then
		if #pool == 0 then
			Looks.shuffleEggs()
		end
		local rarity = EggKinds.ById[kind].rarity
		local prefix = if rarity == "Fantastic" then "goldx_" elseif rarity == "Secret" then "silvr_" else "shell_"
		key = prefix .. (table.remove(pool, rng:NextInteger(1, #pool)) :: string)
		assigned[plain] = key
	end
	return key
end
local made: { [string]: Look } = {}
function Looks.get(id: string): Look
	local look = made[id]
	if not look then
		local plain, mutation, trait = Storms.split(id)
		local b = start()
		local prefix = string.sub(plain, 1, 6)
		local shell = if prefix == "shell_" or prefix == "goldx_" or prefix == "silvr_" then shells[string.sub(plain, 7)] else nil
		if shell then
			local spec = table.clone(shell)
			if prefix == "goldx_" then
				spec.color = rgb(255,181,22)
				spec.trim = rgb(255,240,122)
			end
			collectibleEgg(b, spec)
			if prefix == "goldx_" then
				b.look.pieces[1].material = "Metal"
				b.look.pieces[2].material = "Metal"
				for i = 0, 7 do
					local a = math.pi * i / 4
					b:box(1.45 * math.sin(a), 3.84, -1.45 * math.cos(a), 0.32, 0.32, 0.17, rgb(255,239,138), -28, -math.deg(a), 45, "Neon")
				end
			elseif prefix == "silvr_" then
				local silver = rgb(206,222,246)
				b:ball(0,4.08,0,3.0,2.02,2.92,silver,0,0,0,"Metal")
				b:post(0,3.88,0,3.2,0.18,rgb(235,248,255),0,0,"Metal")
				b:box(0,3.91,-1.61,0.37,0.37,0.13,WHITE,0,0,45,"Neon")
			end
		else
			draw(b, plain)
		end
		look = b.look
		if mutation then
			local before = Looks.get(plain)
			mutate(b, mutation, before.wide, before.height, before.deep)
		end
		if trait then
			local before = Looks.get(plain)
			TRAIT[trait](b, before.wide, before.height, before.deep)
		end
		local reach, top, back = 0, 0, 0
		for _, piece in look.pieces do
			local at, size = piece.place, piece.size
			local half = (math.abs(at.RightVector.X) * size.X + math.abs(at.UpVector.X) * size.Y + math.abs(at.LookVector.X) * size.Z) / 2
			top = math.max(top, at.Position.Y + (math.abs(at.RightVector.Y) * size.X + math.abs(at.UpVector.Y) * size.Y + math.abs(at.LookVector.Y) * size.Z) / 2)
			back = math.max(back, math.abs(at.Position.Z) + (math.abs(at.RightVector.Z) * size.X + math.abs(at.UpVector.Z) * size.Y + math.abs(at.LookVector.Z) * size.Z) / 2)
			reach = math.max(reach, math.abs(at.Position.X) + half)
		end
		look.wide, look.tall, look.deep = reach * 2, top, back * 2
		if mutation or trait then -- just as big as without it
			look.wide = math.min(look.wide, Looks.get(plain).wide * 1.15)
		end
		made[id] = look
	end
	return look
end

-- How much to scale one so it stands this tall, and never wider than this
function Looks.fit(id: string, tall: number, wide: number): number
	local look = Looks.get(id)
	return math.min(tall / look.height, wide / look.wide, if look.smooth then wide * 1.25 / look.deep else math.huge)
end

return Looks
