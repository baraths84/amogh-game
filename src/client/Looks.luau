--!strict
-- Special auras: the shape that moves around someone wearing one. Everybody sees
-- them. Which item has which look is in src/shared/Items.luau.
local Endless = require(script.Parent.Endless)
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

-- Fireflies over tall grass that sways round your feet
function MAKERS.Fireflies(add, color)
	for i = 0, 19 do
		local angle, out = i * 2.4, 1.7 + i % 4 * 0.42
		local tall = 1 + i % 3 * 0.45
		add(v(0.13, tall, 0.13), if i % 2 == 0 then rgb(70, 130, 74) else rgb(110, 166, 84), false, false, function(now)
			return CFrame.new(math.cos(angle) * out, -2.9 + tall / 2, math.sin(angle) * out) * turn(math.sin(now * 1.1 + i) * 0.16, 0, math.cos(now * 0.9 + i) * 0.16)
		end)
	end
	for i = 1, 14 do
		add(v(0.17, 0.17, 0.17), if i % 3 == 0 then rgb(255, 240, 160) else color, true, false, function(now)
			local time = now * 0.5 + i * 2.1
			return CFrame.new(math.sin(time * 1.3) * 2.8, math.sin(time * 0.9 + i) * 2, math.cos(time) * 2.8)
		end)
	end
end

-- Three festival masks that look out for you
function MAKERS.Masks(add, color)
	local FACES = { { rgb(250, 246, 238), color }, { rgb(206, 52, 48), GOLD }, { rgb(52, 60, 96), rgb(150, 220, 255) } }
	for i, face in FACES do
		local function on(at: CFrame): Place
			return function(now)
				local angle = now * 0.45 + i * math.pi * 2 / 3
				return CFrame.new(math.cos(angle) * 3, 0.9 + math.sin(now * 1.2 + i * 2) * 0.35, math.sin(angle) * 3) * turn(0, -angle - math.pi / 2, 0) * at
			end
		end
		add(v(1.15, 1.4, 0.36), face[1], false, false, on(CFrame.identity))
		for side = -1, 1, 2 do
			add(v(0.36, 0.13, 0.12), rgb(28, 22, 34), false, false, on(CFrame.new(side * 0.26, 0.1, -0.18) * turn(0, 0, side * 0.35)))
			add(v(0.42, 0.11, 0.13), face[2], true, false, on(CFrame.new(side * 0.27, 0.32, -0.17) * turn(0, 0, side * 0.45)))
			add(v(0.13, 0.36, 0.12), face[2], false, false, on(CFrame.new(side * 0.4, -0.24, -0.13)))
			if i == 1 then -- fox ears, demon horns and a crest
				add(v(0.4, 0.66, 0.16), face[1], false, false, on(CFrame.new(side * 0.36, 0.78, 0) * turn(0, 0, side * -0.3)))
			elseif i == 2 then
				add(v(0.2, 0.7, 0.2), GOLD, false, false, on(CFrame.new(side * 0.34, 0.84, 0) * turn(0, 0, side * -0.35)))
			else
				add(v(0.16, 0.6, 0.12), face[2], true, false, on(CFrame.new(side * 0.16, 0.86, 0) * turn(0, 0, side * -0.5)))
			end
		end
		add(v(0.5, if i == 2 then 0.24 else 0.12, 0.12), if i == 2 then WHITE else rgb(190, 60, 60), false, false, on(CFrame.new(0, -0.42, -0.14)))
		for n = 0, 2 do -- a cord behind each
			add(v(0.09, 0.4, 0.09), rgb(206, 52, 48), false, false, on(CFrame.new(0.5, -0.5 - n * 0.32, 0.1) * turn(0, 0, 0.2)))
		end
	end
end

-- Three kites on strings that end at your hand
function MAKERS.Kites(add, color)
	for i = 1, 3 do
		local tint = ({ color, rgb(255, 214, 110), rgb(120, 210, 255) })[i]
		local function where(now: number): CFrame
			local swing = math.sin(now * 0.7 + i * 2.1)
			return CFrame.new((i - 2) * 2.5 + swing * 0.5, 4.6 + math.cos(now * 0.9 + i) * 0.4 + (i % 2) * 0.8, 2.2) * turn(0.35, 0, swing * 0.25)
		end
		for x = -1, 1, 2 do
			for y = -1, 1, 2 do
				add(v(0.94, 0.94, 0.1), if x == y then tint else tint:Lerp(WHITE, 0.55), false, true, function(now)
					return where(now) * CFrame.new(x * 0.34, y * 0.34, 0) * turn(0, 0, math.pi / 4)
				end)
			end
		end
		add(v(0.4, 0.4, 0.14), GOLD, true, true, where)
		for n = 1, 6 do -- a tail of bows
			add(v(if n % 2 == 0 then 0.5 else 0.2, 0.18, 0.09), if n % 2 == 0 then tint else WHITE, false, true, function(now)
				return where(now) * CFrame.new(math.sin(now * 2.4 - n * 0.7) * 0.12 * n, -0.8 - n * 0.32, 0) * turn(0, 0, math.sin(now * 2.4 - n * 0.7) * 0.4)
			end)
		end
		for n = 1, 5 do
			add(v(0.05, 1, 0.05), rgb(240, 234, 220), false, true, function(now)
				local from, to = where(now).Position, Vector3.new(1.2, -0.4, -0.2)
				local at = from:Lerp(to, (n - 0.5) / 5)
				return CFrame.lookAt(at, to) * turn(math.pi / 2, 0, 0)
			end)
		end
	end
end

-- A small winter: a cloud over your head, snow, and ice at your feet
function MAKERS.Snowfall(add, color)
	for i = 0, 8 do
		local angle, out = i * math.pi * 2 / 8, if i == 8 then 0 else 1.15
		add(v(1.5, 0.95, 1.5), if i % 2 == 0 then WHITE else color:Lerp(WHITE, 0.55), false, false, function(now)
			return CFrame.new(math.cos(angle) * out, 4.7 + math.sin(now + i) * 0.06 + (if i == 8 then 0.4 else 0), math.sin(angle) * out)
		end)
	end
	for i = 1, 22 do
		add(v(0.16, 0.16, 0.05), if i % 3 == 0 then color else WHITE, i % 3 == 0, false, function(now)
			local along = (now * 0.2 + i / 22) % 1
			return CFrame.new(math.cos(i * 2.4 + along) * (1 + i % 3 * 0.5), 4.3 - along * 7, math.sin(i * 2.4 + along) * (1 + i % 3 * 0.5)) * turn(now + i, now * 0.7, 0)
		end)
	end
	for i = 0, 10 do
		local angle = i * math.pi * 2 / 11
		local tall = 0.7 + i % 3 * 0.4
		add(v(0.3, tall, 0.3), color:Lerp(WHITE, 0.3), i % 3 == 0, false, function()
			return CFrame.new(math.cos(angle) * 2.3, -2.9 + tall * 0.35, math.sin(angle) * 2.3) * turn(math.sin(angle) * 0.4, 0, math.cos(angle) * -0.4)
		end)
	end
end

-- A wooden door behind you, open a little, with warm light coming out
function MAKERS.Doorway(add, color)
	local function at(place: CFrame): Place
		return function(now)
			return CFrame.new(0, 0.5 + math.sin(now * 0.9) * 0.06, 1.7) * place
		end
	end
	for side = -1, 1, 2 do
		add(v(0.4, 6.4, 0.4), WOOD, false, true, at(CFrame.new(side * 1.75, 0, 0)))
		add(v(1.2, 5.4, 0.16), rgb(150, 100, 66), false, true, at(CFrame.new(side * 1.95, -0.2, -0.5) * turn(0, side * 1.1, 0)))
		add(v(1.5, 0.24, 0.9), rgb(120, 60, 50), false, true, at(CFrame.new(side * 1.2, 3.2, 0) * turn(0, 0, side * -0.2)))
	end
	add(v(3.9, 0.34, 0.5), WOOD, false, true, at(CFrame.new(0, 2.8, 0)))
	add(v(2.8, 5.4, 0.07), color, true, true, at(CFrame.new(0, -0.1, 0.1)))
	add(v(1.7, 4.4, 0.09), rgb(255, 244, 214), true, true, at(CFrame.new(0, -0.3, 0.06)))
	for i = 1, 10 do -- dust in the light
		add(v(0.13, 0.13, 0.13), if i % 2 == 0 then color else WHITE, true, true, function(now)
			local along = (now * 0.22 + i / 10) % 1
			return CFrame.new(math.sin(i * 2.4 + now * 0.4) * (0.6 + along * 1.5), math.cos(i * 1.7) * 2 + along, 1.5 - along * 3.4)
		end)
	end
end

-- Hundreds of lost lights finding their way up, round one tall lamp
function MAKERS.Guidelight(add, color)
	for i = 0, 3 do
		add(v(0.16, 2.4, 0.16), rgb(60, 66, 92), false, true, function()
			return CFrame.new(1.7, -2 + i * 1.7, 0.9)
		end)
	end
	add(v(0.9, 0.13, 0.13), rgb(60, 66, 92), false, true, function()
		return CFrame.new(1.35, 4, 0.9)
	end)
	for size = 0, 2 do
		add(v(1 - size * 0.27, 1.2 - size * 0.3, 1 - size * 0.27), if size == 0 then rgb(60, 66, 92) elseif size == 1 then color else WHITE, size > 0, true, function(now)
			return CFrame.new(1, 3.2 + math.sin(now * 1.3) * 0.05, 0.9 - size * 0.16)
		end)
	end
	for i = 1, 24 do
		add(v(0.2, 0.32, 0.2), if i % 4 == 0 then WHITE elseif i % 2 == 0 then color else rgb(130, 236, 224), true, false, function(now)
			local along = (now * 0.11 + i / 24) % 1
			local angle = along * math.pi * 5 + i * math.pi * 2 / 3
			local out = 3.1 - along * 2.2
			return CFrame.new(math.cos(angle) * out, along * 8.4 - 2.8, math.sin(angle) * out)
		end)
	end
end

-- A flock of folded cranes
function MAKERS.Cranes(add, color)
	for i = 1, 6 do
		local paper = if i % 3 == 0 then rgb(255, 214, 110) elseif i % 3 == 1 then color else WHITE
		local function on(at: (number) -> CFrame): Place
			return function(now)
				local angle = now * 0.7 + i * math.pi / 3
				return CFrame.new(math.cos(angle) * (2.7 + i % 2 * 0.8), 0.8 + math.sin(now * 0.9 + i * 1.7) * 1.4, math.sin(angle) * (2.7 + i % 2 * 0.8)) * turn(0, -angle + math.pi, 0) * at(now)
			end
		end
		add(v(0.3, 0.34, 0.8), paper, false, false, on(function() return CFrame.identity end))
		add(v(0.12, 0.62, 0.14), paper, false, false, on(function() return CFrame.new(0, 0.3, -0.44) * turn(-0.5, 0, 0) end))
		add(v(0.1, 0.12, 0.34), rgb(214, 80, 70), false, false, on(function() return CFrame.new(0, 0.56, -0.7) * turn(0.4, 0, 0) end))
		add(v(0.12, 0.62, 0.14), paper, false, false, on(function() return CFrame.new(0, 0.24, 0.5) * turn(0.7, 0, 0) end))
		for side = -1, 1, 2 do
			add(v(1, 0.07, 0.6), paper:Lerp(rgb(150, 140, 170), 0.12), false, false, on(function(now)
				return turn(0, 0, side * (0.3 + math.sin(now * 5 + i) * 0.5)) * CFrame.new(side * 0.5, 0.1, 0)
			end))
		end
	end
end

-- A long bone dragon asleep in the air around you
function MAKERS.Dragonbone(add, color)
	local BONE = rgb(236, 226, 204)
	local function along(now: number, back: number): CFrame
		local function point(at: number): Vector3
			local angle = now * 0.35 - at * 0.17
			return Vector3.new(math.cos(angle) * 3.2, 1.7 - at * 0.14 + math.sin(at * 0.5 + now) * 0.22, math.sin(angle) * 3.2)
		end
		return CFrame.lookAt(point(back), point(back - 0.6))
	end
	for i = 0, 24 do
		local wide = 0.42 - i * 0.012
		add(v(wide, wide, 0.42), BONE, false, false, function(now)
			return along(now, i + 2)
		end)
		if i % 2 == 0 and i < 19 then
			for side = -1, 1, 2 do
				add(v(0.1, 1 - i * 0.025, 0.12), BONE, false, false, function(now)
					return along(now, i + 2) * CFrame.new(side * 0.34, -0.36, 0) * turn(0, 0, side * 0.5)
				end)
			end
		else
			add(v(0.09, 0.4, 0.2), color, true, false, function(now)
				return along(now, i + 2) * CFrame.new(0, wide * 0.7, 0)
			end)
		end
	end
	for _, part in { { v(0.76, 0.6, 0.86), CFrame.identity }, { v(0.5, 0.3, 0.8), CFrame.new(0, -0.05, -0.62) }, { v(0.42, 0.14, 0.86), CFrame.new(0, -0.34, -0.44) * turn(-0.3, 0, 0) } } :: { { any } } do
		add(part[1], BONE, false, false, function(now)
			return along(now, 0.6) * part[2]
		end)
	end
	for side = -1, 1, 2 do
		add(v(0.2, 0.2, 0.12), color, true, false, function(now)
			return along(now, 0.6) * CFrame.new(side * 0.26, 0.08, -0.36)
		end)
		add(v(0.13, 0.13, 0.9), BONE, false, false, function(now)
			return along(now, 0.6) * CFrame.new(side * 0.26, 0.42, 0.44) * turn(0.5, side * 0.2, 0)
		end)
	end
end

-- Brush strokes that paint themselves in the air, then fade
function MAKERS.Calligraphy(add, color)
	for ring = 0, 2 do
		for i = 0, 13 do
			local along = i / 13
			local thick = 0.1 + math.sin(along * math.pi) ^ 0.7 * 0.62
			add(v(0.1, thick, 0.66), if ring == 1 then color else rgb(30, 26, 40), ring == 1, false, function(now)
				local drawn = math.clamp((now * 0.32 + ring / 3) % 1 * 2.6 - along, 0, 1)
				local angle = now * (0.25 + ring * 0.08) + ring * 2.1 + along * 3.7
				local out = 2.4 + ring * 0.45
				return if drawn <= 0 then AWAY else CFrame.new(math.cos(angle) * out, -1.3 + ring * 1.7 + math.sin(along * 4 + ring) * 0.7, math.sin(angle) * out) * turn(0, -angle, 0.2 * (ring - 1))
			end)
		end
	end
	for i = 1, 9 do -- drops of ink
		add(v(0.2, 0.26, 0.2), if i % 3 == 0 then color else rgb(30, 26, 40), i % 3 == 0, false, function(now)
			local time = (now * 0.4 + i / 9) % 1
			return CFrame.new(math.cos(i * 2.4) * 2.7, 2.6 - time * 5.4, math.sin(i * 2.4) * 2.7)
		end)
	end
end

-- Open books, and loose pages that turn round you
function MAKERS.Pages(add, color)
	for i = 1, 3 do
		local function on(at: CFrame): Place
			return function(now)
				local angle = now * 0.4 + i * math.pi * 2 / 3
				return CFrame.new(math.cos(angle) * 2.9, 0.4 + math.sin(now + i * 2) * 0.5, math.sin(angle) * 2.9) * turn(-0.5, -angle - math.pi / 2, 0) * at
			end
		end
		for side = -1, 1, 2 do
			add(v(0.86, 0.11, 1.15), ({ rgb(150, 50, 60), rgb(52, 80, 130), rgb(60, 110, 80) })[i], false, false, on(CFrame.new(side * 0.42, 0, 0) * turn(0, 0, side * 0.3)))
			add(v(0.78, 0.16, 1.04), rgb(250, 240, 214), false, false, on(CFrame.new(side * 0.41, 0.09, 0) * turn(0, 0, side * 0.3)))
			for row = -1, 1 do
				add(v(0.5, 0.06, 0.07), color, true, false, on(CFrame.new(side * 0.42, 0.19, row * 0.26) * turn(0, 0, side * 0.3)))
			end
		end
	end
	climb(add, 16, { rgb(250, 240, 214), WHITE, color }, v(0.56, 0.05, 0.72), 2.6)
end

-- Brass gears that really turn each other, and two clock hands
function MAKERS.Clockwork(add, color)
	local function gear(x: number, y: number, size: number, teeth: number, speed: number, tint: Color3)
		for i = 0, teeth - 1 do
			add(v(0.36, 0.3, 0.26), tint, false, true, function(now)
				return CFrame.new(x, y, 1.6) * turn(0, 0, i * math.pi * 2 / teeth + now * speed) * CFrame.new(size, 0, 0)
			end)
			add(v(0.3, size * math.pi * 2 / teeth * 1.15, 0.2), tint:Lerp(WOOD, 0.35), false, true, function(now)
				return CFrame.new(x, y, 1.6) * turn(0, 0, i * math.pi * 2 / teeth + now * speed) * CFrame.new(size - 0.26, 0, 0)
			end)
		end
		add(v(0.4, 0.4, 0.34), color, true, true, function()
			return CFrame.new(x, y, 1.6)
		end)
	end
	gear(0, 1, 1.9, 16, 0.4, GOLD)
	gear(-2.5, 2.9, 0.98, 8, -0.8, rgb(206, 140, 90))
	gear(2.55, -0.8, 0.98, 8, -0.8, rgb(180, 190, 206))
	for hand = 0, 1 do
		add(v(0.16, 1.3 - hand * 0.4, 0.12), color, true, true, function(now)
			return CFrame.new(0, 1, 1.44) * turn(0, 0, now * (if hand == 0 then -1.2 else -0.1)) * CFrame.new(0, 0.55 - hand * 0.18, 0)
		end)
	end
end

-- Pillars of dawn, a high seat of light behind you and a crown over your head
function MAKERS.Throne(add, color)
	for i = -3, 3 do
		local tall = 6.4 - math.abs(i) * 1.1
		add(v(0.62, tall, 0.42), if i % 2 == 0 then rgb(255, 246, 226) else GOLD, false, true, function(now)
			return CFrame.new(i * 0.72, -2.9 + tall / 2 + math.sin(now + i) * 0.05, 1.6 + math.abs(i) * 0.1)
		end)
		add(v(0.4, 0.62, 0.4), color, true, true, function(now)
			return CFrame.new(i * 0.72, -2.6 + tall + math.sin(now + i) * 0.05, 1.6 + math.abs(i) * 0.1) * turn(0, 0, math.pi / 4)
		end)
	end
	for i = 0, 8 do
		local angle = i * math.pi * 2 / 9
		add(v(0.22, 0.4 + i % 3 % 2 * 0.36, 0.13), GOLD, i % 3 == 1, true, function(now)
			return CFrame.new(math.cos(angle) * 0.72, 3.1 + math.sin(now * 1.2) * 0.08, math.sin(angle) * 0.72) * turn(0, -angle + math.pi / 2, 0)
		end)
	end
	for i = 0, 1 do
		add(v(0.34, 0.34, 1.5), rgb(255, 246, 226), false, true, function()
			return CFrame.new((i * 2 - 1) * 1.85, -0.9, 0.8)
		end)
	end
end

-- Sixteen swords in a wheel, and four that guard you
function MAKERS.Blades(add, color)
	local function sword(place: Place, turns: boolean, tint: Color3)
		for _, part in { { v(0.26, 1.7, 0.09), CFrame.new(0, 0.86, 0), rgb(224, 230, 244), false }, { v(0.09, 1.5, 0.11), CFrame.new(0, 0.86, 0), tint, true }, { v(0.56, 0.13, 0.2), CFrame.identity, GOLD, false }, { v(0.15, 0.5, 0.15), CFrame.new(0, -0.28, 0), rgb(120, 40, 50), false } } :: { { any } } do
			add(part[1], part[3], part[4], turns, function(now)
				return place(now) * part[2]
			end)
		end
	end
	for i = 0, 11 do
		sword(function(now)
			return CFrame.new(0, 1, 1.5) * turn(0, 0, i * math.pi / 6 + math.sin(now * 0.5) * 0.16) * CFrame.new(0, 1.35 + math.sin(now * 1.4 + i) * 0.08, 0)
		end, true, color)
	end
	for i = 1, 4 do
		sword(function(now)
			local angle = now * 0.8 + i * math.pi / 2
			return CFrame.new(math.cos(angle) * 3, math.sin(now + i) * 0.3, math.sin(angle) * 3) * turn(math.pi, -angle, 0)
		end, false, if i % 2 == 0 then rgb(255, 120, 120) else color)
	end
end

-- A whole mountain rises behind you, with a cloud sea and a tiny shrine at the top
function MAKERS.Mountain(add, color)
	for row = 0, 5 do
		for i = -(5 - row), 5 - row, 2 do
			add(v(1.25, 1.35, 0.9), if row >= 4 then WHITE elseif (i + row) % 3 == 0 then rgb(110, 104, 134) else rgb(82, 80, 112), false, true, function(now)
				return CFrame.new(i * 0.46, -2.2 + row * 1.02 + math.sin(now * 0.6) * 0.05, 2 + (i + row) % 2 * 0.2) * turn(0.2, 0, 0.78 + i * 0.1)
			end)
		end
	end
	for side = -1, 1, 2 do
		add(v(0.13, 0.7, 0.13), rgb(214, 60, 50), false, true, function()
			return CFrame.new(side * 0.32, 4.1, 1.9)
		end)
	end
	add(v(1.2, 0.16, 0.2), rgb(214, 60, 50), false, true, function()
		return CFrame.new(0, 4.45, 1.9)
	end)
	for i = 0, 11 do
		add(v(1.3, 0.5, 0.8), WHITE:Lerp(color, i % 3 * 0.2), false, true, function(now)
			return CFrame.new((i - 5.5) * 0.56 + math.sin(now * 0.4 + i) * 0.3, -0.6 + math.sin(i * 1.9) * 0.45, 1.3 + i % 2 * 1.4)
		end)
	end
	for i = 0, 10 do
		add(v(0.7, 0.16, 0.08), color, true, true, function(now)
			return behind(i * math.pi / 10, 3.6 + math.sin(now + i) * 0.08, 0.9, 2.5)
		end)
	end
end

-- Ultimate auras, seen from right across the islands --------------------------

-- A phoenix that spreads its wings behind you
function MAKERS.Phoenix(add, color)
	for side = -1, 1, 2 do
		for i = 0, 8 do
			local long = 3.9 - math.abs(i - 2) * 0.32
			for piece = 0, 2 do
				add(v(long * 0.46, 0.5 - piece * 0.09, 0.14), if piece == 2 then rgb(255, 240, 170) elseif piece == 1 then rgb(255, 180, 70) else color, piece > 0, true, function(now)
					local beat = math.sin(now * 1.7) * 0.16
					return CFrame.new(side * 0.4, 1.1, 1.1) * turn(0, side * -0.32, side * (1.18 - i * 0.24 + beat)) * CFrame.new(side * (long * 0.24 + piece * long * 0.33), 0, i * 0.02)
				end)
			end
		end
	end
	for i = 0, 3 do -- its neck and head above yours
		add(v(0.7 - i * 0.06, 0.8, 0.7 - i * 0.06), if i % 2 == 0 then color else rgb(255, 180, 70), true, true, function(now)
			return CFrame.new(math.sin(now * 1.1 + i * 0.5) * 0.1, 2.3 + i * 0.6, 1.2 - i * i * 0.12)
		end)
	end
	add(v(0.3, 0.26, 0.8), GOLD, false, true, function()
		return CFrame.new(0, 4.3, -0.56) * turn(-0.2, 0, 0)
	end)
	for i = -1, 1 do
		add(v(0.16, 1.1, 0.16), rgb(255, 240, 170), true, true, function(now)
			return CFrame.new(i * 0.2, 4.9, 0.3) * turn(0.6 + math.sin(now * 2 + i) * 0.1, 0, i * -0.4)
		end)
		for n = 1, 5 do
			add(v(0.5 - n * 0.04, 0.16, 0.9), if n % 2 == 0 then rgb(255, 180, 70) else color, true, true, function(now)
				return CFrame.new(i * n * 0.3, -0.6 - n * 0.34 + math.sin(now * 2 - n * 0.6) * 0.1, 1 + n * 0.62) * turn(-0.4, i * 0.3, 0)
			end)
		end
	end
	climb(add, 12, { color, rgb(255, 220, 120) }, v(0.2, 0.3, 0.2), 3.2)
end

-- A guardian of light, twice your size, that moves its arms when you do
function MAKERS.Colossus(add, color)
	local PLATE = color:Lerp(rgb(40, 34, 80), 0.55)
	local function on(at: CFrame, sway: number?): Place
		return function(now)
			return CFrame.new(0, 2.4 + math.sin(now * 0.9) * 0.14, 2.6) * turn(0, 0, math.sin(now * 0.7) * (sway or 0)) * at
		end
	end
	add(v(3.6, 3.2, 1.5), PLATE, false, true, on(CFrame.new(0, 0, 0)))
	add(v(2.4, 2.2, 1.3), PLATE:Lerp(WHITE, 0.12), false, true, on(CFrame.new(0, -1.7, 0)))
	add(v(0.8, 0.8, 0.4), color, true, true, on(CFrame.new(0, 0.2, -0.76) * turn(0, 0, math.pi / 4)))
	add(v(1.5, 1.7, 1.5), PLATE:Lerp(WHITE, 0.12), false, true, on(CFrame.new(0, 2.5, -0.1)))
	for i = -2, 2 do
		add(v(0.3, 1.1 - math.abs(i) * 0.2, 0.24), GOLD, i == 0, true, on(CFrame.new(i * 0.34, 3.6 - math.abs(i) * 0.16, -0.2) * turn(0, 0, i * -0.2)))
	end
	for side = -1, 1, 2 do
		add(v(0.42, 0.17, 0.16), color, true, true, on(CFrame.new(side * 0.36, 2.56, -0.82) * turn(0, 0, side * 0.24)))
		add(v(1.7, 1.4, 1.5), GOLD:Lerp(PLATE, 0.4), false, true, on(CFrame.new(side * 2.2, 1, 0) * turn(0, 0, side * -0.3), 0.04))
		add(v(0.95, 2.6, 0.95), PLATE, false, true, on(CFrame.new(side * 2.7, -0.8, -0.3) * turn(0.3, 0, side * 0.16), 0.05))
		add(v(1.05, 2.3, 1.05), PLATE:Lerp(WHITE, 0.12), false, true, on(CFrame.new(side * 2.6, -2.2, -1.5) * turn(1.15, 0, side * -0.1), 0.06))
		for n = 0, 3 do -- open hands
			add(v(0.26, 0.26, 0.8), color, true, true, on(CFrame.new(side * 2.4 + (n - 1.5) * 0.3, -2.5, -2.9) * turn(0.2, 0, 0), 0.06))
		end
	end
	for i = 0, 19 do
		add(v(0.8, 0.16, 0.1), color, i % 2 == 0, true, function(now)
			local at = behind(i * math.pi / 10 + now * 0.15, 2.5, 5, 3.1)
			return at * turn(0, 0, math.pi / 2)
		end)
	end
end

-- A black hole over your shoulder that bends light around it
function MAKERS.Singularity(add, color)
	local MIDDLE = CFrame.new(0, 2.6, 2) * turn(0.42, 0, 0.3)
	add(v(2.3, 2.3, 2.3), rgb(6, 4, 14), false, true, function()
		return MIDDLE
	end)
	for ring = 0, 2 do
		local count = 22 + ring * 4
		for i = 0, count - 1 do
			local out = 1.75 + ring * 0.62
			add(v(0.62, 0.09, 0.26 + ring * 0.05), if ring == 0 then rgb(255, 248, 226) elseif ring == 1 then color else color:Lerp(rgb(90, 60, 190), 0.6), true, true, function(now)
				local angle = i * math.pi * 2 / count + now * (1.5 - ring * 0.4)
				return MIDDLE * CFrame.new(math.cos(angle) * out, 0, math.sin(angle) * out) * turn(0, -angle + math.pi / 2, 0)
			end)
		end
	end
	for i = 0, 17 do -- the light it bends over the top
		add(v(0.5, 0.13, 0.1), rgb(255, 236, 200), true, true, function()
			return MIDDLE * turn(0, 0, i * math.pi / 9) * CFrame.new(0, 1.36, 0)
		end)
	end
	for i = 1, 16 do -- and what it's still swallowing
		local size = 0.15 + i % 3 * 0.1
		add(v(size, size, size), if i % 2 == 0 then WHITE else rgb(150, 130, 220), i % 2 == 0, true, function(now)
			local along = (now * 0.17 + i / 16) % 1
			local angle = i * 2.4 + along * along * 9
			local out = 5.2 - along * 4
			return MIDDLE * CFrame.new(math.cos(angle) * out, math.sin(i) * (1 - along) * 1.6, math.sin(angle) * out) * turn(now, i, 0)
		end)
	end
end

-- The sky breaks behind you, and there's another one inside
function MAKERS.Shattered(add, color)
	for i = 0, 23 do
		local angle, ring = i * 2.4, math.sqrt(i / 23)
		local wide = 0.6 + i % 4 * 0.2
		add(v(wide, wide * 1.7, 0.08), if i % 3 == 0 then WHITE elseif i % 3 == 1 then color else color:Lerp(rgb(60, 50, 150), 0.5), i % 3 ~= 2, true, function(now)
			local breath = 1 + math.sin(now * 0.8) * 0.08
			return CFrame.new(math.cos(angle) * (0.8 + ring * 3) * breath, 1.3 + math.sin(angle) * (0.6 + ring * 2.7) * breath, 1.8 + ring * 0.3) * turn(math.sin(now * 0.6 + i) * 0.3, math.cos(now * 0.5 + i) * 0.4, angle)
		end)
	end
	for i = 0, 8 do -- cracks that run out from the middle
		for n = 0, 3 do
			add(v(1.05, 0.09 - n * 0.012, 0.06), rgb(255, 250, 235), true, true, function()
				return CFrame.new(0, 1.3, 2.3) * turn(0, 0, i * math.pi * 2 / 9 + (n % 2 - 0.5) * 0.24) * CFrame.new(0.8 + n * 0.95, (n % 2 - 0.5) * 0.3, 0)
			end)
		end
	end
	for i = 1, 8 do -- pieces that got away
		add(v(0.34, 0.6, 0.07), if i % 2 == 0 then color else WHITE, true, false, function(now)
			local angle = now * 0.5 + i * math.pi / 4
			return CFrame.new(math.cos(angle) * 3.4, math.sin(now * 0.8 + i * 1.3) * 2, math.sin(angle) * 3.4) * turn(now + i, now * 0.8, i)
		end)
	end
end

-- A serpent as long as the sky, three times round you
function MAKERS.Serpent(add, color)
	local COUNT = 54
	local function point(now: number, at: number): Vector3
		local angle = now * 0.6 - at * 0.33
		local along = at / COUNT
		return Vector3.new(math.cos(angle) * (3.5 - along * 0.7), 4.6 - along * 7.4 + math.sin(now * 1.2 - at * 0.4) * 0.2, math.sin(angle) * (3.5 - along * 0.7))
	end
	local function on(at: number, offset: CFrame): Place
		return function(now)
			return CFrame.lookAt(point(now, at), point(now, at - 0.5)) * offset
		end
	end
	for i = 0, COUNT do
		local wide = math.min(0.95, 0.66 + i * 0.05) * (1 - (i / COUNT) ^ 2 * 0.72)
		add(v(wide, wide, 1.3), if i % 2 == 0 then color else color:Lerp(rgb(30, 40, 90), 0.45), false, false, on(i + 1, CFrame.identity))
		if i % 2 == 0 then
			add(v(0.12, 0.62, 0.5), rgb(255, 224, 140), true, false, on(i + 1, CFrame.new(0, wide * 0.6, 0.1) * turn(-0.4, 0, 0)))
		else
			add(v(wide * 0.8, 0.12, 0.9), rgb(255, 240, 210), false, false, on(i + 1, CFrame.new(0, -wide * 0.46, 0)))
		end
	end
	add(v(1.15, 0.95, 1.4), color, false, false, on(0, CFrame.identity))
	add(v(0.84, 0.5, 1.1), color:Lerp(WHITE, 0.15), false, false, on(0, CFrame.new(0, -0.06, -0.95)))
	for side = -1, 1, 2 do
		add(v(0.22, 0.26, 0.2), rgb(255, 240, 150), true, false, on(0, CFrame.new(side * 0.42, 0.24, -0.5)))
		add(v(0.17, 0.17, 1.3), rgb(255, 224, 140), false, false, on(0, CFrame.new(side * 0.4, 0.66, 0.5) * turn(0.55, side * 0.24, 0)))
		for n = 1, 4 do
			add(v(0.07, 0.07, 0.6), rgb(255, 240, 200), true, false, function(now)
				return CFrame.lookAt(point(now, 0), point(now, -0.5)) * CFrame.new(side * (0.42 + n * 0.16), math.sin(now * 2.4 - n * 0.8) * 0.2, -1 + n * 0.45) * turn(0, side * -0.3, 0)
			end)
		end
	end
end

-- A small solar system with you as its sun
function MAKERS.Creation(add, color)
	local WORLDS = { { 2.2, 0.42, rgb(230, 170, 120), 1.5 }, { 2.9, 0.62, rgb(90, 170, 240), 1.05 }, { 3.7, 0.54, rgb(224, 96, 76), 0.8 }, { 4.7, 1.15, rgb(236, 196, 140), 0.5 }, { 5.9, 0.9, rgb(150, 120, 236), 0.34 } } :: { { any } }
	for n, world in WORLDS do
		local out, size, tint, speed = world[1] :: number, world[2] :: number, world[3] :: Color3, world[4] :: number
		local lean = turn(math.sin(n * 1.7) * 0.24, 0, math.cos(n * 2.3) * 0.24)
		for i = 0, 17 do -- its path
			add(v(0.05, 0.05, out * 0.2), color, true, false, function()
				local angle = i * math.pi / 9
				return CFrame.new(0, 0.4, 0) * lean * CFrame.new(math.cos(angle) * out, 0, math.sin(angle) * out) * turn(0, -angle, 0)
			end)
		end
		local function on(at: CFrame): Place
			return function(now)
				local angle = now * speed + n * 1.9
				return CFrame.new(0, 0.4, 0) * lean * CFrame.new(math.cos(angle) * out, 0, math.sin(angle) * out) * at
			end
		end
		add(v(size, size, size), tint, false, false, on(CFrame.identity))
		add(v(size * 1.03, size * 0.24, size * 1.03), tint:Lerp(WHITE, 0.5), false, false, on(turn(0, 0, 0.3)))
		if n == 4 then
			for i = 0, 13 do
				local angle = i * math.pi / 7
				add(v(0.42, 0.05, 0.24), rgb(255, 230, 180), true, false, on(turn(0.4, 0, 0.2) * CFrame.new(math.cos(angle) * 0.98, 0, math.sin(angle) * 0.98) * turn(0, -angle + math.pi / 2, 0)))
			end
		elseif n == 2 then
			add(v(0.18, 0.18, 0.18), WHITE, false, false, function(now)
				return on(CFrame.identity)(now) * CFrame.new(math.cos(now * 3) * 0.6, 0, math.sin(now * 3) * 0.6)
			end)
		end
	end
	for i = 0, 11 do -- a corona
		add(v(0.16, if i % 2 == 0 then 1.2 else 0.7, 0.1), if i % 2 == 0 then GOLD else WHITE, true, true, function(now)
			return CFrame.new(0, 1.6, 0.9) * turn(0, 0, i * math.pi / 6 + now * 0.2) * CFrame.new(0, 1.7, 0)
		end)
	end
end

-- A small grove that sways round you, with leaves on the wind
function MAKERS.Bamboo(add, color)
	for stalk = 0, 6 do
		local angle = stalk * math.pi * 2 / 7 + stalk % 2 * 0.25
		local out, joints = 2.7 + stalk % 3 * 0.35, 5 + stalk % 3
		for joint = 0, joints - 1 do
			local function at(now: number): CFrame
				local sway = math.sin(now * 0.9 + stalk) * 0.02 * joint
				return CFrame.new(math.cos(angle) * out + sway * joint, -2.4 + joint * 0.86, math.sin(angle) * out) * turn(0, 0, sway * 2)
			end
			add(v(0.24, 0.8, 0.24), color:Lerp(rgb(70, 130, 60), joint / joints * 0.5), false, false, at)
			add(v(0.3, 0.09, 0.3), rgb(226, 240, 170), true, false, function(now)
				return at(now) * CFrame.new(0, 0.43, 0)
			end)
			if joint >= 2 then
				for side = -1, 1, 2 do
					add(v(0.62, 0.06, 0.17), rgb(96, 176, 84), false, false, function(now)
						return at(now) * turn(0, joint * 1.3, 0) * CFrame.new(side * 0.36, 0.34, 0) * turn(0, 0, side * -0.45 + math.sin(now * 1.6 + joint) * 0.1)
					end)
				end
			end
		end
	end
	climb(add, 9, { color, rgb(200, 232, 130) }, v(0.4, 0.05, 0.13), 3.2)
end

-- Falling stars that burn out at your feet
function MAKERS.Starfall(add, color)
	for star = 0, 6 do
		local angle, speed = star * 2.4, 0.3 + star % 3 * 0.05
		local out = 1.9 + star % 3 * 0.8
		for piece = 0, 5 do
			local wide = 0.4 - piece * 0.055
			add(if piece == 0 then v(0.44, 0.44, 0.44) else v(wide, 0.5, wide), if piece == 0 then rgb(120, 78, 70) elseif piece < 3 then rgb(255, 238, 180) else color, piece > 0, false, function(now)
				local along = (now * speed + star * 0.37) % 1
				local high = 5.4 - along * 8 + piece * 0.4
				local lean = (1 - along) * 1.1 + piece * 0.09
				return CFrame.new(math.cos(angle) * out + lean, math.max(high, -2.6), math.sin(angle) * out) * turn(0, 0, -0.22)
			end)
		end
	end
	for i = 0, 15 do -- the ring they land on
		local angle = i * math.pi / 8
		add(v(0.7, 0.09, 0.2), if i % 2 == 0 then color else rgb(120, 78, 70), i % 2 == 0, false, function(now)
			return CFrame.new(math.cos(angle + now * 0.2) * 2.9, -2.7, math.sin(angle + now * 0.2) * 2.9) * turn(0, -angle - now * 0.2 + math.pi / 2, 0)
		end)
	end
end

-- You're the calm middle of a storm
function MAKERS.Cyclone(add, color)
	for ring = 0, 7 do
		local out, high = 1.3 + ring * 0.33, -2.5 + ring * 0.92
		for i = 0, 6 do
			add(v(out * 0.72, 0.13, 0.16), if (i + ring) % 3 == 0 then WHITE else color:Lerp(rgb(90, 130, 140), ring / 12), (i + ring) % 3 == 0, false, function(now)
				local angle = i * math.pi * 2 / 7 + now * (2.1 - ring * 0.13) + ring * 0.5
				local drift = math.sin(now * 0.8 + ring * 0.6) * ring * 0.06
				return CFrame.new(math.cos(angle) * out + drift, high + math.sin(angle * 2) * 0.12, math.sin(angle) * out) * turn(0.1, -angle + math.pi / 2, 0)
			end)
		end
	end
	for i = 0, 6 do -- things it took along
		add(if i % 3 == 0 then v(0.7, 0.1, 0.3) else v(0.26, 0.2, 0.22), if i % 3 == 0 then WOOD elseif i % 3 == 1 then rgb(130, 132, 138) else rgb(110, 170, 90), false, false, function(now)
			local angle = now * 1.5 + i * 0.9
			return CFrame.new(math.cos(angle) * (2.2 + i * 0.24), -1.6 + i * 0.85, math.sin(angle) * (2.2 + i * 0.24)) * turn(now * 1.7 + i, now, 0)
		end)
	end
end

-- A rainbow over your shoulders, and soft rain falling up
function MAKERS.Rainbow(add, _)
	local BANDS = { rgb(255, 108, 104), rgb(255, 176, 92), rgb(255, 232, 120), rgb(140, 226, 140), rgb(116, 196, 255), rgb(178, 146, 255) }
	for band, tint in BANDS do
		local out = 3.5 - band * 0.2
		for i = 0, 14 do
			local angle = i * math.pi / 14
			add(v(out * 0.25, 0.19, 0.16), tint, band % 2 == 1, true, function(now)
				return CFrame.new(math.cos(angle) * out, -0.7 + math.sin(angle) * out + math.sin(now + i * 0.4) * 0.05, 1.2) * turn(0, 0, angle + math.pi / 2)
			end)
		end
	end
	for side = -1, 1, 2 do -- clouds at both ends
		for i = 0, 4 do
			local size = 1 - math.abs(i - 2) * 0.2
			add(v(size, size * 0.7, size * 0.8), if i % 2 == 0 then WHITE else rgb(222, 234, 250), false, true, function(now)
				return CFrame.new(side * 2.9 + (i - 2) * 0.42, -0.9 + i % 2 * 0.25 + math.sin(now * 0.8 + side) * 0.08, 1.1 + i % 3 * 0.2)
			end)
		end
	end
	for i = 0, 11 do
		add(v(0.08, 0.32, 0.08), rgb(170, 220, 255), true, false, function(now)
			local along, angle = (now * 0.24 + i / 12) % 1, i * 2.4
			return CFrame.new(math.cos(angle) * (1.6 + i % 3 * 0.5), along * 5.6 - 2.7, math.sin(angle) * (1.6 + i % 3 * 0.5))
		end)
	end
end

-- A paper lantern for each day of the week, on one long cord
function MAKERS.Seven(add, _)
	local TINTS = { rgb(236, 78, 70), rgb(140, 220, 130), rgb(240, 128, 60), rgb(255, 206, 80), rgb(90, 170, 240), rgb(130, 110, 210), rgb(255, 160, 200) }
	local function round(now: number, along: number): CFrame
		local angle = now * 0.42 + along * math.pi * 2
		return CFrame.new(math.cos(angle) * 2.8, 1.2 + math.sin(angle * 2 + now * 0.3) * 0.55, math.sin(angle) * 2.8) * turn(0, -angle + math.pi / 2, 0)
	end
	for i, tint in TINTS do
		local function on(at: CFrame): Place
			return function(now)
				return round(now, i / 7) * turn(math.sin(now * 1.5 + i) * 0.12, 0, 0) * at
			end
		end
		for rib = 0, 3 do
			local wide = 0.62 + (if rib == 1 or rib == 2 then 0.2 else 0)
			add(v(wide, 0.27, wide), if rib % 2 == 0 then tint else tint:Lerp(WHITE, 0.4), rib == 1 or rib == 2, false, on(CFrame.new(0, -0.35 - rib * 0.24, 0)))
		end
		add(v(0.42, 0.1, 0.42), WOOD, false, false, on(CFrame.new(0, -0.18, 0)))
		add(v(0.42, 0.1, 0.42), WOOD, false, false, on(CFrame.new(0, -1.24, 0)))
		add(v(0.08, 0.5, 0.08), GOLD, false, false, on(CFrame.new(0, -1.5, 0)))
	end
	for i = 0, 27 do
		add(v(0.66, 0.06, 0.06), rgb(150, 44, 44), false, false, function(now)
			return round(now, i / 28)
		end)
	end
end

-- Pale singers from deep down, humming in a ring
function MAKERS.Choir(add, color)
	for singer = 0, 5 do
		local function on(at: CFrame): Place
			return function(now)
				local angle = singer * math.pi / 3 + now * 0.22
				return CFrame.new(math.cos(angle) * 2.9, 0.2 + math.sin(now * 0.9 + singer) * 0.3, math.sin(angle) * 2.9) * turn(0, -angle + math.pi / 2, 0) * at
			end
		end
		add(v(0.62, 0.7, 0.6), color:Lerp(WHITE, 0.45), true, false, on(CFrame.new(0, 0.7, 0)))
		for fold = 0, 4 do -- a robe that thins to nothing
			local wide = 0.84 - fold * 0.13
			add(v(wide, 0.4, wide * 0.8), color:Lerp(rgb(30, 50, 82), 0.25 + fold * 0.13), false, false, function(now)
				return on(CFrame.new(math.sin(now * 1.4 + fold * 0.8) * 0.06 * fold, 0.24 - fold * 0.34, 0))(now)
			end)
		end
		for side = -1, 1, 2 do
			add(v(0.1, 0.05, 0.06), rgb(20, 30, 54), false, false, on(CFrame.new(side * 0.14, 0.78, 0.3)))
		end
		add(v(0.13, 0.2, 0.06), rgb(20, 30, 54), false, false, on(CFrame.new(0, 0.58, 0.31)))
		for note = 0, 1 do -- what they sing goes up
			add(v(0.16, 0.16, 0.16), color, true, false, function(now)
				local along = (now * 0.3 + singer / 6 + note / 2) % 1
				return on(CFrame.new(math.sin(along * 9) * 0.22, 1.1 + along * 2.2, 0))(now)
			end)
		end
	end
end

-- Lines of writing that circle you, struck out by a red brush
function MAKERS.Unwritten(add, color)
	for ring = 0, 2 do
		local out, high = 2.9 - ring * 0.35, -1.5 + ring * 1.7
		for i = 0, 11 do
			local function at(now: number): CFrame
				local angle = i * math.pi / 6 + now * (if ring % 2 == 0 then 0.34 else -0.34)
				return CFrame.new(math.cos(angle) * out, high + math.sin(now + i) * 0.07, math.sin(angle) * out) * turn(0, -angle + math.pi / 2, 0)
			end
			add(v(0.94, 0.7, 0.05), rgb(238, 228, 206), false, false, at)
			for line = 0, 2 do
				add(v(0.62 - (i + line) % 3 * 0.16, 0.07, 0.07), rgb(34, 28, 44), false, false, function(now)
					return at(now) * CFrame.new(0, 0.2 - line * 0.2, 0)
				end)
			end
			if (i + ring) % 3 == 0 then
				add(v(0.96, 0.13, 0.1), color, true, false, function(now)
					return at(now) * turn(0, 0, 0.45)
				end)
			end
		end
	end
	for piece = 0, 4 do -- the brush behind you
		local size = ({ v(0.2, 1.3, 0.2), v(0.2, 1.3, 0.2), v(0.34, 0.24, 0.34), v(0.42, 0.5, 0.42), v(0.24, 0.42, 0.24) })[piece + 1]
		local high = ({ 1.6, 0.4, -0.35, -0.7, -1.1 })[piece + 1]
		add(size, if piece < 2 then WOOD elseif piece == 2 then GOLD elseif piece == 3 then rgb(34, 28, 44) else color, piece == 4, true, function(now)
			return CFrame.new(0, 0.9, 1.5) * turn(0, 0, 0.7 + math.sin(now * 1.1) * 0.12) * CFrame.new(0, high, 0)
		end)
	end
end

-- The mask of the Hush, broken, with the light it was hiding
function MAKERS.Hushbreaker(add, color)
	for half = -1, 1, 2 do -- two halves behind your shoulders
		local function on(at: CFrame): Place
			return function(now)
				return CFrame.new(half * (1.55 + math.sin(now * 0.8) * 0.1), 2 + math.sin(now * 0.8 + half) * 0.1, 1.5) * turn(0, half * -0.3, half * -0.28) * at
			end
		end
		for row = 0, 4 do
			local wide = ({ 0.7, 1.05, 1.15, 0.95, 0.5 })[row + 1]
			add(v(wide, 0.52, 0.3), rgb(236, 232, 244):Lerp(rgb(120, 104, 160), row / 8), false, true, on(CFrame.new(half * (wide / 2 - 0.5), 0.95 - row * 0.48, 0)))
		end
		add(v(0.6, 0.17, 0.2), rgb(30, 22, 48), false, true, on(CFrame.new(half * 0.12, 0.3, -0.12) * turn(0, 0, half * 0.25)))
		for crack = 0, 4 do
			add(v(0.09, 0.5, 0.36), color, true, true, on(CFrame.new(half * -0.5 + (crack % 2) * 0.12 * half, 0.95 - crack * 0.46, 0) * turn(0, 0, (crack % 2 - 0.5) * 0.9)))
		end
		for i = 0, 4 do -- wings of light through the gap
			local long = 2.5 - i * 0.32
			add(v(long, 0.2 - i * 0.02, 0.09), if i % 2 == 0 then color else WHITE, true, true, function(now)
				return CFrame.new(half * 0.35, 1.1, 1.2) * turn(0, half * 0.25, half * (0.95 - i * 0.36 + math.sin(now * 1.3 + i * 0.4) * 0.07)) * CFrame.new(half * long / 2, 0, 0)
			end)
		end
	end
	for i = 0, 9 do -- pieces still falling away
		add(v(0.3, 0.2 + i % 3 * 0.08, 0.1), if i % 3 == 0 then color else rgb(214, 206, 230), i % 3 == 0, false, function(now)
			local along, angle = (now * 0.12 + i / 10) % 1, i * 2.4 + now * 0.3
			return CFrame.new(math.cos(angle) * (2 + along), 2.6 - along * 5, math.sin(angle) * (2 + along)) * turn(now + i, now * 0.8, 0)
		end)
	end
end

-- Makes the named look. It's nil for a plain color.
function Looks.build(name: string?, color: Color3, folder: Instance): Look?
	local number = tonumber(string.match(name or "", "^Endless(%d+)$"))
	local make = name and MAKERS[name]
	if not make and not number then
		return nil
	end
	local look: Look = {}
	local function add(size: Vector3, tint: Color3, neon: boolean, turns: boolean, place: Place)
		local part = Glow.solid("Look", size, tint, folder, true)
		if neon then
			part.Material = Enum.Material.Neon
		end
		table.insert(look, { part = part, place = place, turns = turns })
	end
	if make then
		make(add, color)
	else
		Endless.make(number :: number, add, color)
	end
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
