--!strict
-- Special auras: the shape that moves around someone wearing one. Everybody sees
-- them. Which item has which look is in src/shared/Items.luau.
local Glow = require(script.Parent.Glow)

local rgb, v, turn = Color3.fromRGB, Vector3.new, CFrame.Angles
local WHITE, GOLD, WOOD = Color3.new(1, 1, 1), rgb(255, 214, 110), rgb(88, 48, 40)
local AWAY = CFrame.new(0, -500, 0)

-- Where a piece is now: from the middle of the body, turned the way it faces
type Place = (now: number) -> CFrame
type Piece = { part: BasePart, place: Place, turns: boolean }
export type Look = { Piece }

local Looks = {}

type Add = (size: Vector3, color: Color3, neon: boolean, turns: boolean, place: Place) -> ()
local MAKERS: { [string]: (add: Add, color: Color3) -> () } = {}

-- Petals that climb around you and tumble as they go
local function climb(add: Add, count: number, colors: { Color3 }, size: Vector3, wide: number)
	for i = 1, count do
		add(size, colors[i % #colors + 1], i % 3 == 0, false, function(now)
			local along = (now * 0.16 + i / count) % 1
			local angle = along * math.pi * 4 + i * 2.4
			local out = wide * (0.55 + math.sin(along * math.pi) * 0.45)
			return CFrame.new(math.cos(angle) * out, along * 6.4 - 2.8, math.sin(angle) * out) * turn(now * 1.4 + i, now + i, 0)
		end)
	end
end

function MAKERS.Petals(add, color)
	climb(add, 18, { color, color:Lerp(WHITE, 0.5), rgb(255, 214, 226) }, v(0.44, 0.08, 0.3), 3)
end

-- Flames over your head, and coals that float round your feet
function MAKERS.Crown(add, color)
	for i = 0, 8 do
		local angle = i * math.pi * 2 / 9
		for inner = 0, 1 do
			local tall = (if i % 3 == 0 then 1.15 else 0.75) * (1 - inner * 0.35)
			add(v(0.3 - inner * 0.12, tall, 0.3 - inner * 0.12), if inner == 1 then rgb(255, 232, 150) else color, true, true, function(now)
				local flick = math.sin(now * 3 + i * 1.7) * 0.12
				return CFrame.new(math.cos(angle) * 0.95, 2.75 + tall * 0.4 + flick, math.sin(angle) * 0.95) * turn(math.sin(angle) * 0.25, 0, math.cos(angle) * -0.25)
			end)
		end
	end
	for i = 1, 6 do
		add(v(0.4, 0.32, 0.4), if i % 2 == 0 then rgb(74, 40, 38) else color, i % 2 == 1, false, function(now)
			local angle = now * 0.7 + i * math.pi / 3
			return CFrame.new(math.cos(angle) * 2.6, -2 + math.sin(now * 1.3 + i) * 0.4, math.sin(angle) * 2.6) * turn(now + i, now * 0.6, 0)
		end)
	end
end

-- Two koi that chase each other in a circle
function MAKERS.Koi(add, color)
	local coats = { { rgb(255, 250, 244), rgb(240, 84, 58) }, { rgb(44, 48, 74), GOLD } }
	for fish, coat in coats do
		local function on(back: number, up: number, out: number, tilt: CFrame): Place
			return function(now)
				local angle = now * 0.95 + fish * math.pi - back * 0.15
				local wave = math.sin(now * 3.4 - back * 0.9) * 0.16
				local radius = 3.3 + wave + out
				return CFrame.new(math.cos(angle) * radius, math.sin(angle * 2) * 0.8 + 0.3 + up, math.sin(angle) * radius) * turn(0, -angle, 0) * tilt
			end
		end
		for i = 0, 6 do
			local thick = ({ 0.56, 0.74, 0.8, 0.7, 0.54, 0.38, 0.24 })[i + 1]
			add(v(thick * 0.8, thick, 0.72), if i == 1 or i == 4 then coat[2] else coat[1], false, false, on(i, 0, 0, CFrame.identity))
		end
		for side = -1, 1, 2 do
			add(v(0.62, 0.07, 0.4), coat[2], false, false, on(1.6, -0.12, side * 0.5, turn(0, side * 0.5, side * -0.4)))
			add(v(0.12, 0.13, 0.13), rgb(24, 22, 36), false, false, on(0, 0.12, side * 0.2, CFrame.identity))
			add(v(0.07, 0.6, 0.7), coat[2], false, false, on(8, side * 0.2, 0, turn(side * 0.6, 0, 0)))
		end
		add(v(0.07, 0.42, 0.7), coat[2], false, false, on(2.4, 0.5, 0, turn(0.3, 0, 0)))
	end
	for i = 1, 8 do
		add(v(0.18, 0.18, 0.18), color:Lerp(WHITE, 0.4), true, false, function(now)
			local along = (now * 0.3 + i / 8) % 1
			return CFrame.new(math.cos(i * 2.4) * 3, along * 5 - 2.6, math.sin(i * 2.4) * 3)
		end)
	end
end

-- Four paper lanterns on a slow walk around you
function MAKERS.Lanterns(add, color)
	for i = 1, 4 do
		local paper = if i % 2 == 0 then rgb(236, 74, 60) else color
		local function on(up: number): Place
			return function(now)
				local angle = now * 0.5 + i * math.pi / 2
				return CFrame.new(math.cos(angle) * 3.1, 0.6 + math.sin(now * 1.1 + i * 1.6) * 0.5 + up, math.sin(angle) * 3.1) * turn(0, -angle, math.sin(now * 1.4 + i) * 0.1)
			end
		end
		add(v(0.95, 0.72, 0.95), paper, false, false, on(0))
		add(v(1.02, 0.34, 1.02), paper:Lerp(rgb(255, 236, 170), 0.6), true, false, on(0))
		add(v(0.56, 0.12, 0.56), WOOD, false, false, on(0.42))
		add(v(0.56, 0.12, 0.56), WOOD, false, false, on(-0.42))
		add(v(0.1, 0.5, 0.1), GOLD, false, false, on(-0.72))
	end
end

-- A small galaxy tipped on its side
function MAKERS.Stars(add, color)
	for i = 1, 26 do
		local arm, along = i % 2, i / 26
		local size = 0.14 + (i % 4) * 0.07
		add(v(size, size, size), if i % 5 == 0 then GOLD elseif i % 3 == 0 then WHITE else color, true, false, function(now)
			local angle = now * (0.75 - along * 0.35) + arm * math.pi + along * 4
			local out = 1.7 + along * 2.4
			local x, z = math.cos(angle) * out, math.sin(angle) * out
			return CFrame.new(x, z * 0.45 + 0.4, z) * turn(now + i, 0, math.pi / 4)
		end)
	end
end

-- Something behind your back: a point on a circle there, facing the same way
local function behind(angle: number, out: number, up: number, back: number): CFrame
	return CFrame.new(math.cos(angle) * out, math.sin(angle) * out + up, back) * turn(0, 0, angle)
end

-- A crescent moon behind you, with small stars in its arms
function MAKERS.Moon(add, color)
	for i = 0, 16 do
		local along = i / 16
		local thick = math.sin(along * math.pi) * 0.72 + 0.12
		add(v(thick, 0.52, 0.16), color:Lerp(WHITE, 0.35), true, true, function(now)
			return behind(math.pi * 0.62 + along * math.pi * 1.36 + math.sin(now * 0.5) * 0.06, 2.35 - thick * 0.3, 0.7, 1.3)
		end)
	end
	for i = 1, 6 do
		add(v(0.2, 0.2, 0.1), if i % 2 == 0 then GOLD else WHITE, true, true, function(now)
			return CFrame.new(0.3 + math.cos(i * 1.9) * 1.2, 1 + math.sin(i * 1.9) * 1.3 + math.sin(now + i) * 0.1, 1.3) * turn(0, 0, math.pi / 4 + now * 0.3)
		end)
	end
end

-- A ring of thunder drums behind you
function MAKERS.Drums(add, color)
	for i = 0, 6 do
		local function on(back: number): Place
			return function(now)
				return behind(i * math.pi * 2 / 7 + now * 0.22, 2.5, 0.7, 1.35 + back)
			end
		end
		add(v(0.86, 0.86, 0.5), rgb(150, 48, 52), false, true, on(0))
		add(v(0.7, 0.7, 0.56), rgb(255, 244, 220), false, true, on(0))
		add(v(0.3, 0.3, 0.6), color, true, true, on(0))
	end
	for i = 0, 13 do
		add(v(0.12, 0.6, 0.12), if i % 2 == 0 then GOLD else WOOD, i % 2 == 0, true, function(now)
			return behind(i * math.pi / 7 + now * 0.22, 2.05 + (i % 2) * 0.16, 0.7, 1.35) * turn(0, 0, if i % 2 == 0 then 0.4 else -0.4)
		end)
	end
end

-- The sun coming up behind your shoulders
function MAKERS.Sun(add, color)
	for i = 0, 15 do
		local long = if i % 2 == 0 then 1.5 else 0.85
		add(v(long, 0.26, 0.1), if i % 2 == 0 then color else GOLD, true, true, function(now)
			return behind(i * math.pi / 8 + now * 0.18, 1.95 + long / 2 + math.sin(now * 1.2 + i) * 0.06, 0.8, 1.4)
		end)
	end
	for i = 0, 17 do
		add(v(0.2, 0.7, 0.14), rgb(255, 232, 160), true, true, function()
			return behind(i * math.pi / 9, 1.78, 0.8, 1.4)
		end)
	end
end

-- Branches of light that grow into a crown, and leaves that rise from the ground
function MAKERS.Tree(add, color)
	for side = -1, 1, 2 do
		for i = 0, 5 do
			local x, y = side * (0.35 + i * 0.4), 0.2 + i * 0.62 - i * i * 0.03
			add(v(0.2, 0.92, 0.2), rgb(150, 104, 74), false, true, function(now)
				return CFrame.new(x, y, 1.1) * turn(0, 0, side * (-0.62 + math.sin(now * 0.9 + i) * 0.03))
			end)
			for leaf = 0, 2 do
				add(v(0.62, 0.52, 0.5), if leaf == 0 then color else color:Lerp(if leaf == 1 then rgb(60, 150, 90) else rgb(255, 180, 210), 0.5), leaf == 0, true, function(now)
					return CFrame.new(x + side * 0.3 + math.cos(leaf * 2.1) * 0.4, y + 0.5 + math.sin(leaf * 2.1) * 0.34, 1.1 + math.sin(now + i + leaf) * 0.06)
				end)
			end
		end
	end
	climb(add, 10, { color, rgb(255, 214, 120) }, v(0.36, 0.08, 0.26), 2.6)
end

-- Cold little flames that wander round you, each with a tail of light
function MAKERS.Wisps(add, color)
	for i = 1, 5 do
		local function on(back: number): Place
			return function(now)
				local time = now * 0.8 + i * 1.9 - back * 0.13
				local out = 2.7 + math.sin(time * 1.3 + i) * 0.6
				return CFrame.new(math.cos(time) * out, 0.6 + math.sin(time * 1.7 + i * 2) * 1.5 + back * 0.05, math.sin(time) * out)
			end
		end
		add(v(0.42, 0.6, 0.42), color, true, false, on(0))
		add(v(0.22, 0.32, 0.22), WHITE, true, false, on(-0.1))
		for back = 1, 4 do
			local size = 0.36 - back * 0.065
			add(v(size, size * 1.3, size), color:Lerp(rgb(60, 80, 160), back * 0.18), true, false, on(back))
		end
	end
end

-- Dead roots that curl up out of the ground around you, still glowing inside
function MAKERS.Roots(add, color)
	for i = 0, 6 do
		local angle = i * math.pi * 2 / 7
		for step = 0, 5 do
			local thick = 0.4 - step * 0.055
			local out = 2.9 - step * step * 0.06 + math.sin(i * 2.1) * 0.3
			local function on(near: number): Place
				return function(now)
					local sway = math.sin(now * 0.8 + i + step * 0.4) * 0.03 * step
					return turn(0, angle + sway + step * 0.09, 0) * CFrame.new(0, -2.7 + step * 0.62, out - near) * turn(-0.1 - step * 0.17, 0, 0.12)
				end
			end
			add(v(thick * 1.2, 1.25, thick * 1.2), rgb(58, 46, 62), false, false, on(0))
			if step % 2 == 1 then
				add(v(thick * 0.5, 0.6, thick * 0.4), color, true, false, on(thick * 0.5))
			end
		end
	end
	climb(add, 8, { color, color:Lerp(WHITE, 0.4) }, v(0.14, 0.14, 0.14), 2.4)
end

-- Two ribbons of black water that pour round you the wrong way up
function MAKERS.Ink(add, color)
	for ribbon = 0, 1 do
		for i = 0, 15 do
			local along = i / 15
			local thick = 0.2 + math.sin(along * math.pi) * 0.42
			local function on(up: number): Place
				return function(now)
					local angle = now * 1.1 + ribbon * math.pi + along * 4.6
					local out = 2.2 + along * 0.7 + math.sin(now * 1.6 + i * 0.5) * 0.1
					return CFrame.new(math.cos(angle) * out, along * 4.8 - 2.5 + up, math.sin(angle) * out) * turn(0, -angle, 0.3)
				end
			end
			add(v(0.34, thick * 1.25, 1.5), if i % 4 == 0 then color:Lerp(rgb(16, 18, 40), 0.55) else rgb(16, 18, 40), false, false, on(0))
			if i % 3 == 0 then
				add(v(0.14, 0.12, 1.3), color:Lerp(WHITE, 0.3), true, false, on(thick * 0.6))
			end
		end
	end
	climb(add, 6, { rgb(20, 24, 52), color }, v(0.26, 0.34, 0.26), 3)
end

-- Makes the named look. It's nil for a plain color.
function Looks.build(name: string?, color: Color3, folder: Instance): Look?
	local make = name and MAKERS[name]
	if not make then
		return nil
	end
	local look: Look = {}
	make(function(size, tint, neon, turns, place)
		local part = Glow.solid("Look", size, tint, folder, true)
		if neon then
			part.Material = Enum.Material.Neon
		end
		table.insert(look, { part = part, place = place, turns = turns })
	end, color)
	return look
end

function Looks.move(look: Look, center: Vector3, facing: CFrame, shown: boolean)
	local now = os.clock()
	local middle = CFrame.new(center)
	for _, piece in look do
		piece.part.CFrame = if not shown then AWAY elseif piece.turns then middle * facing * piece.place(now) else middle * piece.place(now)
	end
end

return Looks
