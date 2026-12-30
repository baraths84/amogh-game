--!strict
-- The lucky block, built after Barath's picture: a green studded gift with yellow spots, a red
-- ribbon and bow, two question marks for eyes, a white smile, and white wings that hang down.
-- It looks toward -Z, so what a player sees on the left is on the +X side.
local function rgb(r: number, g: number, b: number): Color3
	return Color3.fromRGB(r, g, b)
end
local GREENS = { rgb(38, 172, 44), rgb(28, 150, 38), rgb(20, 126, 34) }
local RED, DARK_RED, GOLD, WHITE, SHADE, BLACK = rgb(226, 34, 44), rgb(196, 24, 36), rgb(246, 180, 28), rgb(252, 246, 248), rgb(232, 222, 230), rgb(14, 14, 18)
local WIDE, LOW, LAYERS = 4.2, 0.5, 6 -- how wide, where its bottom is, and how many rows of studs
local MARK = { ".###.", "##.##", "...##", "..##.", "..#..", ".....", "..#.." }
local SMILE = { "#.....#.....#", "##...###...##", ".##.##.##.##.", "..###...###.." }

return function(b: any)
	local half, tall = WIDE / 2, WIDE / LAYERS
	local middle, top = LOW + half, LOW + WIDE
	local function box(x: number, y: number, z: number, w: number, h: number, d: number, color: Color3, tx: number?, ty: number?, tz: number?)
		b:add("Block", x, y, z, w, h, d, color, tx, ty, tz)
	end
	-- Pixels on the front, joined where they touch
	local function pixels(rows: { string }, x: number, y: number, size: number, z: number, color: Color3)
		for i, row in rows do
			local from = 1
			while from <= #row do
				local first, last = string.find(row, "#+", from)
				if not first or not last then
					break
				end
				box(x - ((first + last) / 2 - (#row + 1) / 2) * size, y - (i - (#rows + 1) / 2) * size, z, (last - first + 1) * size, size + 0.01, 0.12, color)
				from = last + 1
			end
		end
	end
	for i = 0, LAYERS - 1 do
		box(0, LOW + (i + 0.5) * tall, 0, WIDE, tall, WIDE, GREENS[({ 1, 2, 3, 1, 2, 1 })[i + 1]])
	end
	-- Studs, only where something isn't in front of them
	for i = 0, LAYERS - 1 do
		local y, color = LOW + (i + 0.5) * tall, GREENS[({ 2, 3, 2, 2, 1, 2 })[i + 1]]
		for k = 0, LAYERS - 1 do
			local at = (k + 0.5) * tall - half
			if math.abs(at) > 0.5 then
				if i ~= 1 and i ~= 3 and i ~= 4 then
					box(at, y, -half - 0.03, 0.34, 0.34, 0.1, color)
				end
				box(at, y, half + 0.03, 0.34, 0.34, 0.1, color)
				for _, s in { -1, 1 } do
					box(s * (half + 0.03), y, at, 0.1, 0.34, 0.34, color)
				end
				local z = y - middle
				if math.abs(z) > 0.5 then
					box(at, top + 0.03, z, 0.34, 0.1, 0.34, GREENS[2])
				end
			end
		end
	end
	-- The ribbon goes around both ways
	box(0, middle, 0, 0.92, WIDE + 0.24, WIDE + 0.24, RED)
	box(0, middle, 0, WIDE + 0.22, WIDE + 0.22, 0.92, RED)
	-- Yellow spots, and the golden arch on both sides
	local function spot(x: number, y: number, z: number, flat: string, size: number)
		for k = 0, 1 do
			local w, h = size * (if k == 0 then 1 else 0.62), size * (if k == 0 then 0.62 else 1)
			local thick = 0.2 + k * 0.02
			if flat == "x" then
				box(x, y, z, thick, h, w, GOLD)
			elseif flat == "y" then
				box(x, y, z, w, thick, h, GOLD)
			else
				box(x, y, z, w, h, thick, GOLD)
			end
		end
	end
	for _, s in { -1, 1 } do
		local x = s * half
		box(x, middle + 1.25, 0, 0.32, 0.62, 2.1, GOLD)
		box(x, middle + 1.6, 0, 0.32, 0.36, 1.3, GOLD)
		for _, z in { -1, 1 } do
			box(x, middle + 0.62, z * 0.82, 0.32, 1.3, 0.6, GOLD)
			box(x, middle + 0.75, z * 1.2, 0.3, 0.7, 0.36, GOLD)
			box(x, middle - 1.15, z * 0.62, 0.3, 0.5, 0.36, GOLD)
		end
		spot(x, middle + 1.55, -1.62, "x", 0.62)
		spot(x, middle - 1.5, -1.45, "x", 0.7)
		spot(x, middle - 0.7, 1.6, "x", 0.62)
		spot(x, middle + 1.5, 1.65, "x", 0.7)
		spot(s * 1.4, top, -1.35, "y", 0.72)
		spot(s * 1.45, top, 1.4, "y", 0.72)
		box(s * 0.62, top, -1.25, 0.44, 0.26, 0.9, GOLD)
		spot(s * 1.3, middle + 0.9, half, "z", 0.8)
		spot(s * 1.2, middle - 1.2, half, "z", 0.64)
	end
	-- The eyes and the smile
	for _, s in { -1, 1 } do
		box(s * 1.04, middle + 0.62, -half - 0.12, 1.72, 1.62, 0.2, WHITE)
		box(s * 1.04, middle + 0.62, -half - 0.2, 1.42, 1.32, 0.14, BLACK)
		pixels(MARK, s * 1.04, middle + 0.62, 0.16, -half - 0.26, WHITE)
	end
	pixels(SMILE, 0, middle - 0.98, 0.205, -half - 0.2, WHITE)
	-- The bow: two loops you can look through, and a knot
	for _, s in { -1, 1 } do
		box(s * 0.8, top + 0.28, 0, 1.3, 0.46, 1.3, DARK_RED, 0, 0, s * 8)
		box(s * 0.78, top + 1.12, 0, 1.3, 0.5, 1.3, RED, 0, 0, s * 20)
		box(s * 1.74, top + 0.86, 0, 0.5, 1, 1.3, RED, 0, 0, s * -6)
		box(s * 1.44, top + 1.32, 0, 0.8, 0.44, 1.3, RED, 0, 0, s * -22)
		box(s * 1.52, top + 0.42, 0, 0.6, 0.5, 1.3, DARK_RED, 0, 0, s * 40)
	end
	box(0, top + 0.5, 0, 0.8, 0.9, 1.36, DARK_RED)
	box(0, top + 0.62, 0, 0.62, 0.9, 1.46, RED)
	-- The wings hang down and out, wider where they start, with two tips
	for _, s in { -1, 1 } do
		b.group = if s < 0 then "armL" else "armR"
		b.look.joints[b.group] = Vector3.new(s * (half + 0.1), middle + 0.5, 0)
		local angle = math.rad(-48)
		local function feather(along: number, side: number, long: number, wide: number, deep: number, color: Color3, turn: number?)
			local x = half + 0.1 + math.cos(angle) * along - math.sin(angle) * side
			local y = middle + 0.5 + math.sin(angle) * along + math.cos(angle) * side
			box(s * x, y, 0, long, wide, deep, color, 0, 0, s * (math.deg(angle) + (turn or 0)))
		end
		feather(0.7, 0, 1.5, 1, 0.62, WHITE)
		feather(1.75, -0.08, 1.3, 1.2, 0.56, WHITE)
		feather(2.75, -0.14, 1.2, 1, 0.5, WHITE)
		feather(3.6, 0.16, 1.1, 0.42, 0.44, WHITE, 8)
		feather(3.5, -0.44, 1, 0.44, 0.42, SHADE, -12)
		feather(2.6, -0.72, 0.9, 0.34, 0.4, SHADE, -14)
		feather(1.6, -0.78, 0.8, 0.32, 0.4, SHADE, -14)
		for i = 0, 4 do -- small studs on it
			for _, z in { -1, 1 } do
				local x = half + 0.1 + math.cos(angle) * (0.5 + i * 0.6)
				box(s * (x + (i % 2 * 2 - 1) * 0.18), middle + 0.5 + math.sin(angle) * (0.5 + i * 0.6), z * (0.32 - i * 0.012), 0.3, 0.22, 0.1, SHADE, 0, 0, s * math.deg(angle))
			end
		end
	end
	b.group = "body"
	b.look.height = top + 1.6
end
