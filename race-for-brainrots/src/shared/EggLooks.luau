--!strict
-- The six animals of the Jingle Egg, and the egg itself, built out of blocks after Barath's picture of them.
-- They look toward -Z, like everything in Looks.luau.
local function rgb(r: number, g: number, b: number): Color3
	return Color3.fromRGB(r, g, b)
end
local WHITE, BLACK = rgb(248, 248, 252), rgb(28, 26, 34)
local GOLD, YELLOW, ORANGE, RED = rgb(240, 184, 48), rgb(255, 214, 84), rgb(248, 132, 36), rgb(214, 40, 40)

return function(MAKE: any)
	-- Something on both sides
	local function two(b: any, x: number, y: number, z: number, w: number, h: number, d: number, color: Color3, tx: number?, ty: number?, tz: number?, material: string?)
		for _, s in { -1, 1 } do
			b:add("Block", x * s, y, z, w, h, d, color, tx, (ty or 0) * s, (tz or 0) * s, material)
		end
	end
	local function one(b: any, x: number, y: number, z: number, w: number, h: number, d: number, color: Color3, tx: number?, ty: number?, tz: number?, material: string?)
		b:add("Block", x, y, z, w, h, d, color, tx, ty, tz, material)
	end
	-- Both wings, each one a fan of feathers. Every feather gets longer toward the top.
	local function wings(b: any, x: number, y: number, z: number, count: number, long: number, from: number, step: number, inner: Color3, outer: Color3, tip: Color3)
		for _, s in { -1, 1 } do
			b.group = if s < 0 then "armL" else "armR"
			b.look.joints[b.group] = Vector3.new(x * s, y, z)
			for i = 0, count - 1 do
				local size = long * (0.55 + 0.45 * i / (count - 1))
				local angle = math.rad(from + i * step)
				for k, color in { inner, outer, tip } do
					local far = size * ({ 0.22, 0.58, 0.9 })[k]
					b:add("Block", s * (x + math.cos(angle) * far), y + math.sin(angle) * far, z + i * 0.05, size * ({ 0.46, 0.4, 0.26 })[k], 0.56 - k * 0.07, 0.3, color, 0, 0, s * math.deg(angle))
				end
			end
		end
		b.group = "body"
	end
	local function stare(b: any, x: number, y: number, z: number, size: number, iris: Color3)
		two(b, x, y, z, size, size, 0.12, iris)
		two(b, x * 0.86, y, z - 0.05, size * 0.45, size * 0.9, 0.12, BLACK)
		two(b, x * 0.98, y + size * 0.62, z - 0.05, size * 1.35, size * 0.32, 0.2, BLACK, 0, 0, 16)
	end

	function MAKE.eggriffin(b: any)
		local sky, sand = rgb(104, 196, 244), rgb(228, 170, 52)
		one(b, 0, 1.7, 0.9, 1.7, 1.6, 2.4, YELLOW)
		one(b, 0, 1.75, 1.9, 1.5, 1.3, 0.9, sand)
		one(b, 0, 2.1, -0.4, 1.8, 2, 1.2, WHITE) -- the chest, with blue stripes
		for i = 0, 2 do
			one(b, 0, 1.5 + i * 0.55, -1.02, 1.5 - i % 2 * 0.4, 0.24, 0.14, sky)
			two(b, 0.93, 1.6 + i * 0.5, -0.45, 0.1, 0.24, 0.8, sky)
		end
		one(b, 0, 3.55, -0.65, 1.7, 1.5, 1.5, WHITE)
		one(b, 0, 4.36, -0.5, 1.3, 0.3, 1.1, WHITE)
		one(b, 0, 2.85, -0.62, 1.9, 0.3, 1.5, sky)
		one(b, 0, 3.4, -1.62, 0.7, 0.55, 0.7, ORANGE)
		one(b, 0, 3.05, -1.8, 0.5, 0.4, 0.36, rgb(214, 96, 24))
		two(b, 0.62, 4.55, -0.25, 0.4, 0.7, 0.36, YELLOW, 0, 0, -14)
		stare(b, 0.52, 3.72, -1.42, 0.36, rgb(255, 170, 40))
		two(b, 0.55, 0.75, -0.6, 0.55, 1.2, 0.6, YELLOW)
		two(b, 0.55, 0.2, -0.78, 0.7, 0.4, 0.9, WHITE)
		two(b, 0.72, 0.8, 1.7, 0.6, 1.2, 0.8, sand)
		two(b, 0.72, 0.2, 1.5, 0.7, 0.4, 1, WHITE)
		one(b, 0, 2.2, 2.7, 0.3, 0.3, 1.2, sand, 40)
		one(b, 0, 2.75, 3.25, 0.6, 0.7, 0.6, WHITE)
		wings(b, 0.8, 2.7, 0.5, 5, 3.1, 8, 14, YELLOW, GOLD, WHITE)
		b.look.height = 4.8
	end

	function MAKE.eggcerberus(b: any)
		local fur, dark, light = rgb(196, 28, 34), rgb(126, 14, 24), rgb(230, 62, 54)
		one(b, 0, 2, 0.9, 2.2, 1.7, 3, fur)
		one(b, 0, 2.2, -0.5, 2.6, 2, 1.2, fur)
		one(b, 0, 2.95, 0.9, 1.2, 0.3, 2.8, dark)
		two(b, 0.85, 0.85, -0.6, 0.75, 1.5, 0.8, fur)
		two(b, 0.85, 0.22, -0.8, 0.9, 0.44, 1.1, dark)
		two(b, 0.8, 0.9, 1.9, 0.75, 1.5, 0.95, fur)
		two(b, 0.8, 0.22, 1.7, 0.9, 0.44, 1.1, dark)
		one(b, 0, 2.6, 2.7, 0.4, 0.4, 1.3, dark, 34)
		one(b, 0, 3.15, 3.25, 0.36, 0.36, 0.6, ORANGE, 34)
		local function head(x: number, y: number, z: number, s: number, turn: number)
			local place = CFrame.new(x, y, z) * CFrame.Angles(0, math.rad(turn), 0)
			local function piece(px: number, py: number, pz: number, w: number, h: number, d: number, color: Color3, tz: number?)
				local at = (place * CFrame.new(px * s, py * s, pz * s)).Position
				one(b, at.X, at.Y, at.Z, w * s, h * s, d * s, color, 0, turn, tz)
			end
			piece(0, -0.9, 0.5, 1, 1.2, 1, fur)
			piece(0, -0.72, 0.42, 1.24, 0.34, 1.24, BLACK) -- the collar, with spikes
			for i = -1, 1 do
				piece(i * 0.42, -0.72, -0.28, 0.2, 0.2, 0.3, WHITE)
			end
			piece(0, 0, 0, 1.5, 1.3, 1.3, fur)
			piece(0, 0.68, 0.05, 1.1, 0.24, 0.9, light)
			piece(0, -0.12, -1, 0.95, 0.5, 0.9, light)
			piece(0, -0.6, -0.85, 0.85, 0.24, 0.8, dark)
			piece(0, -0.43, -0.92, 0.8, 0.14, 0.8, BLACK)
			piece(0, 0.12, -1.48, 0.44, 0.3, 0.2, BLACK)
			for _, side in { -1, 1 } do
				piece(side * 0.32, -0.4, -1.4, 0.14, 0.34, 0.14, WHITE)
				piece(side * 0.52, 1, 0.1, 0.4, 0.8, 0.34, fur, side * -10)
				piece(side * 0.52, 0.95, -0.08, 0.2, 0.5, 0.1, dark, side * -10)
				piece(side * 0.42, 0.24, -0.68, 0.38, 0.3, 0.12, rgb(255, 206, 50))
				piece(side * 0.38, 0.24, -0.74, 0.14, 0.28, 0.1, BLACK)
				piece(side * 0.42, 0.46, -0.72, 0.5, 0.14, 0.2, dark, side * 18)
			end
		end
		head(0, 4.15, -0.9, 1.06, 0)
		head(-1.45, 3.25, -0.7, 0.86, 24)
		head(1.45, 3.25, -0.7, 0.86, -24)
		b.look.height = 5.4
	end

	function MAKE.eggkraken(b: any)
		local skin, dark, light = rgb(206, 34, 34), rgb(150, 18, 28), rgb(236, 74, 58)
		one(b, 0, 2.9, 0, 2.3, 2, 1.9, skin)
		one(b, 0, 3.6, 0.1, 2.6, 1.3, 2.2, skin)
		one(b, 0, 4.3, 0.1, 2.1, 0.4, 1.8, light)
		two(b, 1.28, 3.5, -0.2, 0.12, 0.5, 0.5, dark)
		one(b, 0, 2.35, -1, 1, 0.14, 0.14, dark)
		stare(b, 0.62, 3.25, -1.04, 0.52, WHITE)
		one(b, 0, 4.65, 0.1, 2, 0.4, 1.7, GOLD) -- the crown
		for i = -2, 2 do
			one(b, i * 0.45, 5.05 + (2 - math.abs(i)) * 0.1, -0.68, 0.34, 0.6 + (2 - math.abs(i)) * 0.2, 0.26, YELLOW)
			one(b, i * 0.45, 5.05, 0.85, 0.34, 0.6, 0.26, GOLD)
		end
		two(b, 0.93, 5.05, 0.1, 0.26, 0.6, 0.4, YELLOW)
		one(b, 0, 4.68, -0.8, 0.34, 0.34, 0.16, rgb(60, 200, 120))
		two(b, 0.62, 4.68, -0.8, 0.26, 0.26, 0.16, RED)
		-- the arms it stands on, each with a gold ring
		for i = 0, 5 do
			local a = math.rad(i * 60 + 30)
			local x, z = math.cos(a), math.sin(a)
			one(b, x * 0.95, 1.6, z * 0.75, 0.75, 1.4, 0.75, skin, 0, i * 30)
			one(b, x * 1.35, 0.85, z * 1.15, 0.7, 0.8, 0.7, if i % 2 == 0 then light else skin)
			one(b, x * 1.45, 0.62, z * 1.25, 0.86, 0.26, 0.86, GOLD)
			one(b, x * 1.75, 0.24, z * 1.6, 0.85, 0.46, 0.85, skin)
		end
		b.group = "armL" -- a trident
		b.look.joints.armL = Vector3.new(-1.2, 2.6, 0)
		one(b, -1.55, 2.5, -0.2, 0.9, 0.5, 0.5, skin, 0, 0, -20)
		one(b, -2.05, 2.8, -0.4, 0.5, 0.7, 0.5, light)
		one(b, -2.05, 2.7, -0.65, 0.22, 4.4, 0.22, GOLD)
		one(b, -2.05, 4.7, -0.65, 1.3, 0.24, 0.24, GOLD)
		for i = -1, 1 do
			one(b, -2.05 + i * 0.54, 5.2 + (1 - math.abs(i)) * 0.15, -0.65, 0.22, 0.95 + (1 - math.abs(i)) * 0.3, 0.22, YELLOW)
		end
		b.group = "armR" -- and a chest full of gold
		b.look.joints.armR = Vector3.new(1.2, 2.6, 0)
		one(b, 1.55, 2.3, -0.2, 0.9, 0.5, 0.5, skin, 0, 0, 14)
		one(b, 2.15, 2.5, -0.6, 1.5, 0.8, 1, rgb(132, 78, 36))
		one(b, 2.15, 2.98, -0.6, 1.3, 0.24, 0.84, YELLOW)
		one(b, 2.15, 3.45, -0.2, 1.5, 0.75, 0.4, rgb(110, 62, 28), 18)
		for i = -1, 1 do
			one(b, 2.15 + i * 0.66, 2.5, -0.62, 0.16, 0.86, 1.06, GOLD)
		end
		one(b, 2.15, 2.62, -1.14, 0.3, 0.36, 0.12, YELLOW)
		b.group = "body"
		b.look.height = 5.8
	end

	function MAKE.eggkitsune(b: any)
		local red, shade = rgb(210, 34, 38), rgb(222, 224, 236)
		one(b, 0, 1.9, 0.8, 1.6, 1.4, 2.6, WHITE)
		one(b, 0, 2.1, -0.4, 1.7, 1.7, 1, WHITE)
		one(b, 0, 2.5, -0.95, 1.1, 0.9, 0.3, shade)
		two(b, 0.84, 1.95, 0.8, 0.1, 0.34, 1.4, red)
		two(b, 0.84, 2.35, 0.6, 0.1, 0.24, 0.8, red)
		for _, z in { -0.55, 1.7 } do
			two(b, 0.55, 0.95, z, 0.56, 1.3, 0.62, WHITE)
			two(b, 0.55, 0.62, z, 0.6, 0.24, 0.66, shade)
			two(b, 0.55, 0.24, z - 0.12, 0.66, 0.48, 0.86, red)
		end
		one(b, 0, 3.7, -0.8, 1.9, 1.5, 1.4, WHITE)
		two(b, 1.02, 3.35, -0.75, 0.3, 0.7, 0.9, WHITE)
		one(b, 0, 3.35, -1.75, 0.8, 0.55, 0.8, WHITE)
		one(b, 0, 3.55, -2.18, 0.34, 0.26, 0.16, BLACK)
		one(b, 0, 4.2, -1.52, 0.24, 0.6, 0.12, red)
		two(b, 0.42, 4.3, -1.52, 0.5, 0.16, 0.12, red, 0, 0, 24)
		two(b, 0.82, 3.3, -1.52, 0.34, 0.16, 0.12, red)
		stare(b, 0.52, 3.8, -1.52, 0.36, rgb(230, 50, 44))
		for i = 0, 2 do -- tall ears
			two(b, 0.66, 4.65 + i * 0.42, -0.7, 0.66 - i * 0.18, 0.46, 0.4, WHITE, 0, 0, -6)
			two(b, 0.66, 4.65 + i * 0.36, -0.92, 0.36 - i * 0.1, 0.4, 0.1, red, 0, 0, -6)
		end
		for i = 0, 4 do -- five tails with red tips
			local a = math.rad(-56 + i * 28)
			for k = 0, 4 do
				local far = 0.5 + k * 0.62
				local wide = ({ 0.5, 0.72, 0.8, 0.7, 0.44 })[k + 1]
				one(b, math.sin(a) * far * 1.05, 2.3 + math.cos(a) * far, 2.1 + k * 0.26 + i % 2 * 0.2, wide, 0.68, wide * 0.8, if k >= 3 then red else WHITE, 0, 0, -math.deg(a))
			end
		end
		b.look.height = 5.7
	end

	function MAKE.eggphoenix(b: any)
		local deep = rgb(196, 30, 24)
		one(b, 0, 2.4, 0.1, 1.5, 1.7, 1.4, RED)
		one(b, 0, 2.2, -0.62, 1.1, 1.3, 0.3, ORANGE)
		one(b, 0, 2, -0.76, 0.7, 0.8, 0.2, YELLOW)
		one(b, 0, 3.6, -0.3, 1.3, 1.2, 1.2, RED)
		one(b, 0, 3.05, -0.25, 1.1, 0.4, 1, ORANGE)
		one(b, 0, 3.5, -1.15, 0.5, 0.42, 0.6, YELLOW)
		one(b, 0, 3.22, -1.32, 0.34, 0.3, 0.26, GOLD)
		stare(b, 0.4, 3.75, -0.94, 0.32, YELLOW)
		for i = -2, 2 do -- the feathers on its head
			local long = 1.5 - math.abs(i) * 0.25
			one(b, i * 0.36, 4.3 + long / 2, 0.05 + math.abs(i) * 0.1, 0.3, long, 0.34, if i % 2 == 0 then deep else ORANGE, 14, 0, i * -13)
			one(b, i * 0.36 + i * long * 0.16, 4.3 + long, 0.2 + math.abs(i) * 0.1, 0.24, 0.4, 0.28, YELLOW, 14, 0, i * -13)
		end
		two(b, 0.42, 1.2, 0, 0.34, 0.9, 0.34, YELLOW)
		two(b, 0.42, 0.6, 0, 0.44, 0.5, 0.44, GOLD)
		for i = -1, 1 do
			two(b, 0.42 + i * 0.2, 0.16, -0.32, 0.18, 0.3, 0.75, YELLOW, 0, i * -18)
			two(b, 0.42 + i * 0.26, 0.12, -0.74, 0.14, 0.22, 0.2, BLACK)
		end
		for i = -2, 2 do -- the tail
			for k = 0, 3 do
				one(b, i * (0.25 + k * 0.2), 1.9 - k * 0.32, 0.9 + k * 0.55, 0.42, 0.26, 0.66, ({ deep, RED, ORANGE, YELLOW })[k + 1], 30, i * 9)
			end
		end
		wings(b, 0.7, 2.8, 0.2, 6, 3.6, 22, 11, deep, ORANGE, YELLOW)
		b.look.height = 5.7
	end

	local function pumpkin(b: any, x: number, y: number, z: number, s: number)
		for i = 0, 2 do
			one(b, x, y, z, 1.6 * s - i % 2 * 0.2 * s, (1.2 + i % 2 * 0.16) * s, 1.6 * s - i % 2 * 0.2 * s, if i == 1 then rgb(255, 160, 50) else ORANGE, 0, i * 45)
		end
		one(b, x, y + 0.78 * s, z, 0.3 * s, 0.4 * s, 0.3 * s, rgb(70, 140, 50))
		for _, side in { -1, 1 } do
			one(b, x + side * 0.36 * s, y + 0.16 * s, z - 0.84 * s, 0.34 * s, 0.3 * s, 0.12 * s, BLACK, 0, 0, side * 20)
		end
		for i = -1, 1 do
			one(b, x + i * 0.3 * s, y - (0.3 - math.abs(i) * 0.1) * s, z - 0.84 * s, 0.32 * s, 0.2 * s, 0.12 * s, BLACK)
		end
	end

	function MAKE.eggrider(b: any)
		local horse, dark, coat, trim = rgb(166, 98, 46), rgb(112, 60, 28), rgb(70, 32, 112), rgb(150, 154, 170)
		one(b, 0, 2.1, 1.1, 1.7, 1.3, 2.8, horse)
		one(b, 0, 2.1, -0.3, 1.6, 1.4, 0.9, horse)
		one(b, 0, 2.83, 1.4, 1.5, 0.16, 1.5, coat) -- his cloak over the back
		two(b, 0.88, 2.35, 1.4, 0.12, 0.9, 1.3, coat)
		for _, z in { -0.35, 2.1 } do
			two(b, 0.52, 1.25, z, 0.52, 0.9, 0.6, horse)
			two(b, 0.52, 0.75, z, 0.44, 0.7, 0.46, dark)
			two(b, 0.52, 0.2, z - 0.06, 0.6, 0.4, 0.68, BLACK)
		end
		for k = 0, 2 do
			one(b, 0, 2.2 - k * 0.45, 2.65 + k * 0.12, 0.5 - k * 0.08, 0.6, 0.4, dark, -14)
		end
		one(b, 0, 3.55, -0.3, 1.7, 1.7, 1, coat)
		one(b, 0, 3.5, -0.84, 0.7, 1.7, 0.12, trim)
		for i = 0, 3 do
			two(b, 0.5, 2.95 + i * 0.4, -0.84, 0.18, 0.18, 0.14, YELLOW)
		end
		one(b, 0, 2.72, -0.3, 1.8, 0.24, 1.1, GOLD)
		two(b, 0.55, 4.6, -0.2, 0.34, 0.7, 0.9, coat, 0, 0, 12) -- the collar, with nobody in it
		one(b, 0, 4.6, 0.2, 1.2, 0.8, 0.24, coat)
		one(b, 0, 4.4, -0.2, 0.7, 0.14, 0.6, BLACK)
		b.group = "armL" -- holds up a pumpkin
		b.look.joints.armL = Vector3.new(-1.05, 4, -0.3)
		one(b, -1.2, 4.1, -0.3, 0.9, 0.6, 0.95, trim, 0, 0, -10)
		one(b, -1.5, 4.55, -0.45, 0.5, 1.1, 0.55, coat, 0, 0, 26)
		one(b, -1.8, 5.1, -0.55, 0.5, 0.4, 0.55, BLACK)
		pumpkin(b, -1.95, 5.95, -0.6, 0.82)
		b.group = "armR"
		b.look.joints.armR = Vector3.new(1.05, 4, -0.3)
		one(b, 1.2, 4.1, -0.3, 0.9, 0.6, 0.95, trim, 0, 0, 10)
		one(b, 1.35, 3.35, -0.35, 0.5, 1.1, 0.55, coat, 0, 0, 8)
		one(b, 1.45, 2.7, -0.4, 0.46, 0.44, 0.5, BLACK)
		b.group = "body"
		b.look.height = 6.9
	end

	-- The egg: purple, with a bit of all six on it
	function MAKE.jingleegg(b: any)
		local purple, light, sucker = rgb(106, 34, 196), rgb(142, 62, 232), rgb(255, 222, 196)
		for i, wide in { 2.5, 3.5, 4.1, 4.4, 4.4, 4.1, 3.5, 2.7, 1.7 } do
			local y = 0.3 + (i - 1) * 0.56
			one(b, 0, y, 0, wide * 0.92, 0.57, wide * 0.62, if i % 2 == 0 then light else purple)
			one(b, 0, y, 0, wide * 0.62, 0.55, wide * 0.92, if i % 2 == 0 then purple else light)
			one(b, 0, y, 0, wide * 0.78, 0.56, wide * 0.78, purple)
		end
		for _, at in { { -0.95, 3.5 }, { 1, 3.2 }, { 0.1, 0.75 }, { -0.2, 4.1 } } do -- yellow crosses
			local z = -2.02 + math.max(0, at[2] - 2.8) * 0.4 + math.max(0, 1.4 - at[2]) * 0.4
			one(b, at[1], at[2], z, 0.52, 0.2, 0.3, YELLOW)
			one(b, at[1], at[2], z, 0.2, 0.52, 0.3, YELLOW)
		end
		-- the belt with gold spikes, and the pumpkin on it
		one(b, 0, 2.45, 0, 4.24, 0.55, 2.9, BLACK)
		one(b, 0, 2.45, 0, 2.9, 0.55, 4.24, BLACK)
		one(b, 0, 2.45, 0, 3.6, 0.55, 3.6, BLACK)
		for i = -2, 2 do
			if i ~= 0 then
				one(b, i * 0.76, 2.45, -2.2 + math.abs(i) * 0.18, 0.34, 0.34, 0.5, GOLD)
			end
		end
		two(b, 2.2, 2.45, -0.6, 0.5, 0.34, 0.34, GOLD)
		one(b, 0, 2.1, -2.2, 0.24, 0.5, 0.2, YELLOW)
		pumpkin(b, 0, 1.45, -2.35, 0.62)
		-- tentacles around its foot
		for _, s in { -1, 1 } do
			for k, at in { { 2.1, 0.35, -1.4, 0.95 }, { 2.75, 0.5, -0.9, 0.85 }, { 3.05, 1.05, -0.6, 0.75 }, { 2.95, 1.65, -0.6, 0.62 }, { 2.5, 1.95, -0.7, 0.5 }, { 1.3, 0.28, -2, 0.8 } } do
				one(b, s * at[1], at[2], at[3], at[4] * 1.1, at[4] * 0.95, at[4], if k % 2 == 0 then rgb(232, 62, 54) else RED)
				one(b, s * at[1], at[2], at[3] - at[4] * 0.52, at[4] * 0.42, at[4] * 0.42, 0.14, sucker)
			end
		end
		wings(b, 1.9, 3, 0.4, 5, 3, 6, 15, YELLOW, GOLD, WHITE)
		for i = -1, 1 do -- three fox tails, with fire between them
			for k = 0, 3 do
				local a = math.rad(i * 34)
				local far = 0.4 + k * 0.62
				local wide = ({ 0.8, 1.05, 0.95, 0.55 })[k + 1]
				one(b, math.sin(a) * (far + 0.8), 4.8 + math.cos(a) * far, 0.5, wide, 0.7, wide * 0.7, if k >= 2 then RED else WHITE, 0, 0, -math.deg(a))
			end
		end
		for k, size in { 1.5, 1.2, 0.8, 0.4 } do
			one(b, (k % 2 - 0.5) * 0.2, 4.7 + k * 0.42, -0.3, size, 0.5, 0.8 * size, ({ RED, ORANGE, ORANGE, YELLOW })[k])
			one(b, (k % 2 - 0.5) * 0.2, 4.55 + k * 0.36, -0.3 - 0.42 * size, size * 0.6, 0.4, 0.16, YELLOW)
		end
		b.look.height = 7.6
	end
end
