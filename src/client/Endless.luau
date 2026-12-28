--!strict
-- The auras that never run out. Each is put together from its number: a shape, the
-- way it moves, and something around it. The three lists have lengths that don't
-- divide each other, so it takes 504 auras before the same three meet again, and
-- by then the colors are different.
local v, turn = Vector3.new, CFrame.Angles
local WHITE, GOLD, NIGHT = Color3.new(1, 1, 1), Color3.fromRGB(255, 214, 110), Color3.fromRGB(44, 36, 74)

type Place = (now: number) -> CFrame
type Add = (size: Vector3, color: Color3, neon: boolean, turns: boolean, place: Place) -> ()
-- Draws one piece of the aura, wherever at says it is
type Shape = (add: Add, color: Color3, other: Color3, turns: boolean, at: Place) -> ()

local function both(at: Place, more: CFrame): Place
	return function(now)
		return at(now) * more
	end
end

local SHAPES: { Shape } = {
	function(add, color, other, turns, at) -- a flower
		for petal = 0, 3 do
			add(v(0.3, 0.09, 0.2), if petal % 2 == 0 then color else other, false, turns, both(at, turn(0, petal * math.pi / 2, 0) * CFrame.new(0.18, 0, 0)))
		end
		add(v(0.16, 0.14, 0.16), GOLD, true, turns, at)
	end,
	function(add, color, other, turns, at) -- a crystal
		add(v(0.22, 0.86, 0.22), color, true, turns, at)
		add(v(0.32, 0.42, 0.32), other, false, turns, at)
	end,
	function(add, color, other, turns, at) -- a feather
		add(v(0.34, 0.95, 0.07), color, false, turns, at)
		add(v(0.06, 1.15, 0.1), other, true, turns, at)
	end,
	function(add, color, other, turns, at) -- a coin with a hole
		for i = 0, 5 do
			local angle = i * math.pi / 3
			add(v(0.27, 0.15, 0.1), if i % 2 == 0 then GOLD else color, false, turns, both(at, CFrame.new(math.cos(angle) * 0.24, math.sin(angle) * 0.24, 0) * turn(0, 0, angle + math.pi / 2)))
		end
		add(v(0.16, 0.16, 0.06), other, true, turns, at)
	end,
	function(add, color, other, turns, at) -- a four-pointed star
		add(v(0.13, 0.8, 0.1), color, true, turns, at)
		add(v(0.8, 0.13, 0.1), color, true, turns, at)
		add(v(0.24, 0.24, 0.14), other, true, turns, at)
	end,
	function(add, color, other, turns, at) -- a page
		add(v(0.52, 0.72, 0.05), WHITE:Lerp(color, 0.2), false, turns, at)
		for line = -1, 1 do
			add(v(0.34, 0.07, 0.07), if line == 0 then other else NIGHT, false, turns, both(at, CFrame.new(0, line * 0.18, 0)))
		end
	end,
	function(add, color, other, turns, at) -- a small lantern
		add(v(0.42, 0.48, 0.42), color, true, turns, at)
		add(v(0.27, 0.1, 0.27), NIGHT, false, turns, both(at, CFrame.new(0, 0.27, 0)))
		add(v(0.06, 0.34, 0.06), other, false, turns, both(at, CFrame.new(0, -0.38, 0)))
	end,
	function(add, color, other, turns, at) -- a blade
		add(v(0.17, 0.95, 0.07), WHITE:Lerp(color, 0.35), false, turns, both(at, CFrame.new(0, 0.3, 0)))
		add(v(0.44, 0.1, 0.13), GOLD, false, turns, both(at, CFrame.new(0, -0.2, 0)))
		add(v(0.11, 0.36, 0.11), other, false, turns, both(at, CFrame.new(0, -0.4, 0)))
	end,
	function(add, color, other, turns, at) -- a bird
		add(v(0.2, 0.2, 0.5), color, false, turns, at)
		for side = -1, 1, 2 do
			add(v(0.56, 0.06, 0.26), if side == 1 then color else other, false, turns, function(now)
				return at(now) * turn(0, 0, side * math.sin(now * 5) * 0.5) * CFrame.new(side * 0.3, 0, 0)
			end)
		end
	end,
}

-- How the pieces move: where number i of count is now, and if they turn with you
type Motion = { count: number, turns: boolean, place: (i: number, along: number, now: number, seed: number) -> CFrame }
local TAU = math.pi * 2
local MOTIONS: { Motion } = {
	{ count = 9, turns = false, place = function(i, along, now) -- a slow ring that waves
		local angle = along * TAU + now * 0.7
		return CFrame.new(math.cos(angle) * 2.8, math.sin(now * 1.2 + i * 1.4) * 0.45, math.sin(angle) * 2.8) * turn(0, -angle + math.pi / 2, 0)
	end },
	{ count = 14, turns = false, place = function(_, along, now) -- two spirals that climb
		local rise = (along + now * 0.13) % 1
		local angle = rise * TAU * 1.5 + math.floor(along * 14) % 2 * math.pi
		return CFrame.new(math.cos(angle) * 2.3, rise * 6.6 - 2.7, math.sin(angle) * 2.3) * turn(0, -angle, 0)
	end },
	{ count = 12, turns = true, place = function(i, along, now, seed) -- wings
		local side = if i % 2 == 0 then 1 else -1
		local far = along * 6 // 1 + 1
		return CFrame.new(side * (0.7 + far * 0.42), 0.7 + math.sin(far * 0.55) * 1.6 + math.sin(now * 1.6 + far * 0.4) * 0.16, 1.1 + far * 0.06) * turn(0, 0, side * (-0.5 - far * (0.12 + seed % 3 * 0.05)))
	end },
	{ count = 12, turns = false, place = function(i, along, now) -- a fountain
		local age, angle = (along * 5 + now * 0.35) % 1, i * 2.4
		return CFrame.new(math.cos(angle) * age * 3, 2.4 + age * 3 - age * age * 7.5, math.sin(angle) * age * 3) * turn(age * 4, angle, 0)
	end },
	{ count = 12, turns = false, place = function(i, along, now) -- three rings that tip over each other
		local ring = i % 3
		local angle = along * TAU + now * (0.8 + ring * 0.15)
		return turn(now * 0.35 + ring * 1.05, ring * 1.05, 0) * CFrame.new(math.cos(angle) * 2.9, 0, math.sin(angle) * 2.9) * turn(0, -angle, 0)
	end },
	{ count = 10, turns = false, place = function(_, along, now) -- a figure of eight
		local angle = along * TAU + now * 0.8
		return CFrame.new(math.sin(angle) * 3.1, 0.4 + math.sin(angle * 2) * 0.9, math.cos(angle) * 1.7) * turn(0, angle, 0)
	end },
	{ count = 11, turns = true, place = function(_, along, now) -- a fan behind your back
		local angle = -0.25 + along * 1.1 * (math.pi + 0.5) / 1
		local out = 2.6 + math.sin(now * 1.1 + along * 6) * 0.14
		return CFrame.new(math.cos(angle) * out, 0.8 + math.sin(angle) * out, 1.4) * turn(0, 0, angle - math.pi / 2)
	end },
	{ count = 14, turns = false, place = function(i, along, now) -- a ball that breathes
		local high = 1 - (along * 2 + 0.07)
		local out = math.sqrt(math.max(0, 1 - high * high))
		local angle, size = i * 2.4 + now * 0.4, 2.9 + math.sin(now * 0.9) * 0.35
		return CFrame.new(math.cos(angle) * out * size, high * size, math.sin(angle) * out * size) * turn(0, -angle, 0)
	end },
}

-- Something more around it
local EXTRAS: { (add: Add, color: Color3, other: Color3) -> () } = {
	function(add, color, other) -- a ring on the ground
		for i = 0, 15 do
			local angle = i * math.pi / 8
			add(v(0.9, 0.08, if i % 2 == 0 then 0.32 else 0.12), if i % 2 == 0 then color else other, i % 2 == 1, false, function(now)
				local at = angle - now * 0.3
				return CFrame.new(math.cos(at) * 2.5, -2.75, math.sin(at) * 2.5) * turn(0, -at + math.pi / 2, 0)
			end)
		end
	end,
	function(add, color, other) -- a crown
		for i = 0, 6 do
			local angle = i * TAU / 7
			add(v(0.16, if i % 2 == 0 then 0.6 else 0.34, 0.12), if i % 2 == 0 then color else other, true, false, function(now)
				local at = angle + now * 0.4
				return CFrame.new(math.cos(at) * 0.85, 2.9 + math.sin(now * 1.4) * 0.07, math.sin(at) * 0.85) * turn(0, -at, 0)
			end)
		end
	end,
	function(add, color, other) -- two moons
		for i = 0, 1 do
			add(v(0.72, 0.72, 0.72), if i == 0 then color else other, i == 0, false, function(now)
				local at = now * 0.5 + i * math.pi
				return CFrame.new(math.cos(at) * 3.7, 1.4 + math.sin(at * 2) * 0.5, math.sin(at) * 3.7)
			end)
			add(v(1.15, 0.05, 1.15), GOLD, true, false, function(now)
				local at = now * 0.5 + i * math.pi
				return CFrame.new(math.cos(at) * 3.7, 1.4 + math.sin(at * 2) * 0.5, math.sin(at) * 3.7) * turn(0.4, 0, 0.3)
			end)
		end
	end,
	function(add, color, other) -- light that rises
		for i = 0, 12 do
			add(v(0.12, 0.3, 0.12), if i % 3 == 0 then other else color, true, false, function(now)
				local along, angle = (now * 0.2 + i / 13) % 1, i * 2.4
				return CFrame.new(math.cos(angle) * 1.8, along * 6 - 2.8, math.sin(angle) * 1.8)
			end)
		end
	end,
	function(add, color, other) -- rays behind you
		for i = 0, 11 do
			local long = if i % 2 == 0 then 1.3 else 0.7
			add(v(0.12, long, 0.07), if i % 2 == 0 then color else other, true, true, function(now)
				return CFrame.new(0, 1.2, 1.5) * turn(0, 0, i * math.pi / 6 + now * 0.15) * CFrame.new(0, 1.5 + long / 2, 0)
			end)
		end
	end,
	function(add, color, other) -- broken pillars
		for i = 0, 3 do
			for piece = 0, 2 do
				add(v(0.52 - piece * 0.08, 0.62, 0.52 - piece * 0.08), if piece == 1 then color else NIGHT:Lerp(other, 0.3), piece == 1, false, function(now)
					local angle = i * math.pi / 2 + 0.78
					return CFrame.new(math.cos(angle) * 3.4, -2.2 + piece * 0.8 + math.sin(now + i + piece) * 0.09, math.sin(angle) * 3.4) * turn(0, now * 0.2 + piece * 0.5, 0)
				end)
			end
		end
	end,
	function(add, color, other) -- a ribbon that chases itself
		for i = 0, 17 do
			local wide = 0.34 - i * 0.014
			add(v(0.42, wide, 0.07), color:Lerp(other, i / 17), i % 3 == 0, false, function(now)
				local at = now * 1.1 - i * 0.14
				return CFrame.new(math.cos(at) * 3.3, 0.6 + math.sin(at * 2.5) * 1, math.sin(at) * 3.3) * turn(0, -at + math.pi / 2, 0)
			end)
		end
	end,
}

local PARTS = 60

local Endless = {}

function Endless.make(number: number, add: Add, color: Color3)
	local other = Color3.fromHSV((number * 0.618 + 0.14 + number % 4 * 0.17) % 1, 0.45, 1)
	local shape, motion = SHAPES[number % #SHAPES + 1], MOTIONS[number % #MOTIONS + 1]
	local pieces = 0
	shape(function()
		pieces += 1
	end, color, other, false, function()
		return CFrame.new()
	end)
	local count = math.min(motion.count, PARTS // pieces) -- so a full server still runs smoothly on a phone
	for i = 0, count - 1 do
		shape(add, if i % 2 == 0 then color else other, if i % 2 == 0 then other else WHITE, motion.turns, function(now)
			return motion.place(i, i / count, now, number)
		end)
	end
	EXTRAS[number % #EXTRAS + 1](add, color, other)
end

return Endless
