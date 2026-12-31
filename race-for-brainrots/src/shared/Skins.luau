--!strict
-- The looks a base can have: colors, materials, and everything that stands on it.
-- The best one you own sets how much more your base earns. Which one you see is up to you.
-- Inside a base -Z is the open front. See Plots.luau for the sizes.
local Plots = require(script.Parent:WaitForChild("Plots"))

export type Piece = { shape: string, place: CFrame, size: Vector3, color: Color3, material: string, clear: number }
export type Skin = {
	id: string, name: string, bonus: number, price: number, needs: number?, limited: boolean?,
	wall: Color3, floor: Color3, trim: Color3, carpet: Color3, sign: Color3, glass: Color3,
	wallMade: string, trimMade: string, floorMade: string,
}

local function rgb(r: number, g: number, b: number): Color3
	return Color3.fromRGB(r, g, b)
end

local Skins = {}
-- needs is how many meters someone must have run. limited ones come from the item shop or the 7-day prizes.
Skins.List = {
	{ id = "classic", name = "Classic", bonus = 1, price = 0, wall = rgb(158, 166, 184), floor = rgb(176, 180, 192), trim = rgb(44, 65, 82), carpet = rgb(240, 62, 48), sign = rgb(224, 162, 118), glass = rgb(214, 226, 236), wallMade = "Plastic", trimMade = "SmoothPlastic", floorMade = "Plastic" },
	{ id = "candy", name = "Candy", bonus = 1.25, price = 1e6, wall = rgb(255, 150, 204), floor = rgb(255, 232, 244), trim = rgb(255, 196, 226), carpet = rgb(126, 220, 255), sign = rgb(255, 84, 160), glass = rgb(255, 206, 236), wallMade = "SmoothPlastic", trimMade = "SmoothPlastic", floorMade = "SmoothPlastic" },
	{ id = "ice", name = "Ice", bonus = 1.6, price = 1.2e8, wall = rgb(150, 218, 255), floor = rgb(224, 244, 255), trim = rgb(196, 236, 255), carpet = rgb(42, 124, 226), sign = rgb(36, 132, 226), glass = rgb(170, 230, 255), wallMade = "Ice", trimMade = "Ice", floorMade = "SmoothPlastic" },
	{ id = "lava", name = "Lava", bonus = 2, price = 2.4e10, wall = rgb(58, 48, 54), floor = rgb(96, 82, 86), trim = rgb(78, 62, 66), carpet = rgb(255, 122, 26), sign = rgb(206, 52, 20), glass = rgb(255, 150, 70), wallMade = "Basalt", trimMade = "Basalt", floorMade = "SmoothPlastic" },
	{ id = "gold", name = "Gold", bonus = 2.4, price = 4e11, wall = rgb(255, 196, 40), floor = rgb(255, 246, 220), trim = rgb(255, 250, 238), carpet = rgb(178, 20, 40), sign = rgb(214, 142, 14), glass = rgb(255, 236, 160), wallMade = "Metal", trimMade = "Marble", floorMade = "Marble" },
	{ id = "galaxy", name = "Galaxy", bonus = 3, price = 5e12, wall = rgb(58, 34, 132), floor = rgb(88, 66, 176), trim = rgb(38, 24, 92), carpet = rgb(255, 86, 206), sign = rgb(96, 52, 214), glass = rgb(150, 110, 255), wallMade = "SmoothPlastic", trimMade = "SmoothPlastic", floorMade = "SmoothPlastic" },
	{ id = "husatron", name = "Husatron", bonus = 4, price = 2e17, needs = 2600, wall = rgb(140, 88, 48), floor = rgb(214, 168, 112), trim = rgb(170, 112, 64), carpet = rgb(86, 50, 28), sign = rgb(112, 66, 34), glass = rgb(255, 226, 170), wallMade = "Wood", trimMade = "WoodPlanks", floorMade = "WoodPlanks" },
	{ id = "rainbow", name = "Rainbow", bonus = 1, price = 0, limited = true, wall = rgb(255, 255, 255), floor = rgb(255, 250, 236), trim = rgb(255, 255, 255), carpet = rgb(160, 84, 236), sign = rgb(255, 92, 130), glass = rgb(220, 240, 255), wallMade = "SmoothPlastic", trimMade = "SmoothPlastic", floorMade = "SmoothPlastic" },
	{ id = "party", name = "Party", bonus = 2, price = 0, limited = true, wall = rgb(104, 196, 255), floor = rgb(255, 250, 240), trim = rgb(255, 255, 255), carpet = rgb(255, 92, 158), sign = rgb(140, 84, 236), glass = rgb(255, 240, 180), wallMade = "Plastic", trimMade = "SmoothPlastic", floorMade = "SmoothPlastic" },
	{ id="stealth", name="Stealth", bonus=1, price=0, wall=rgb(30,38,51), floor=rgb(49,58,66), trim=rgb(90,245,166), carpet=rgb(55,200,142), sign=rgb(20,29,38), glass=rgb(78,95,105), wallMade="Metal",trimMade="Metal",floorMade="Plastic" },
} :: { Skin }
Skins.ById = {} :: { [string]: Skin }
for _, skin in Skins.List do
	Skins.ById[skin.id] = skin
end

-- How much more a base earns with these
function Skins.best(owned: { [string]: boolean }): number
	local best = 1
	for id in owned do
		local skin = Skins.ById[id]
		best = math.max(best, if skin then skin.bonus else 1)
	end
	return best
end

local WHITE = rgb(255, 255, 255)
local RAINBOW = { rgb(255, 74, 82), rgb(255, 150, 44), rgb(255, 222, 60), rgb(84, 214, 96), rgb(64, 160, 255), rgb(160, 92, 240) }

type Put = (string, number, number, number, number, number, number, Color3, { tx: number?, ty: number?, tz: number?, made: string?, clear: number? }?) -> ()
local DECOR: { [string]: (Put, number) -> () } = {}
-- A standing pillar: its middle, how tall and how wide
local function post(put: Put, x: number, y: number, z: number, tall: number, wide: number, color: Color3, made: string?)
	put("Cylinder", x, y, z, tall, wide, wide, color, { tz = 90, made = made })
end
-- A round plate facing the front
local function disc(put: Put, x: number, y: number, z: number, wide: number, thick: number, color: Color3, made: string?)
	put("Cylinder", x, y, z, thick, wide, wide, color, { ty = 90, made = made })
end

-- r is the top of the roof
function DECOR.classic(put, r) -- white frames around the windows, and nothing else
	for floor = 0, math.floor((r - 1) / Plots.FloorHeight + 0.5) - 1 do
		local y = Plots.FloorTop + floor * Plots.FloorHeight
		for _, side in { -1, 1 } do
			for _, up in { 3.3, Plots.FloorHeight - 3.3 } do
				put("Block", side * 21.2, y + up, 0, 1.5, 0.6, 50.4, WHITE)
			end
		end
		for _, up in { 3.3, Plots.FloorHeight - 3.3 } do
			put("Block", 0, y + up, 27.2, 38.4, 0.6, 1.5, WHITE)
		end
	end
end
function DECOR.candy(put, r)
	for _, side in { -1, 1 } do -- candy canes for front pillars
		post(put, side * 20.8, 7.3, -26.8, 12.6, 3.4, WHITE)
		for i = 0, 4 do
			put("Cylinder", side * 20.8, 2.6 + i * 2.5, -26.8, 1.1, 3.6, 3.6, rgb(240, 52, 74), { tz = 90 + side * 14 })
		end
		-- lollipops on the roof
		post(put, side * 13, r + 4, -20, 8, 0.8, WHITE)
		disc(put, side * 13, r + 10, -20, 8, 1.4, if side < 0 then rgb(255, 84, 160) else rgb(98, 206, 255))
		disc(put, side * 13, r + 10, -20, 5.4, 1.7, WHITE)
		disc(put, side * 13, r + 10, -20, 2.8, 2, if side < 0 then rgb(255, 84, 160) else rgb(98, 206, 255))
	end
	put("Block", 0, r + 0.3, 0, 47, 1.2, 59, WHITE) -- icing that drips over the edge
	for i = 0, 9 do
		put("Ball", -21.6 + i * 4.8, r - 0.6 - (i * 7 % 3) * 0.7, -29.6, 5, 3 + (i * 7 % 3) * 1.3, 2, WHITE)
	end
	for i, color in RAINBOW do -- gumdrops
		put("Ball", -20 + i * 5.7, r + 1.4, 2 + (i % 2) * 9, 5, 5, 5, color)
	end
	put("Ball", 0, r + 3.6, -14, 11, 8, 11, rgb(255, 170, 214)) -- a scoop with a cherry on top
	put("Ball", 0, r + 8.6, -14, 3.4, 3.4, 3.4, rgb(226, 30, 56))
	put("Block", 0.5, r + 11, -14, 0.3, 2.6, 0.3, rgb(84, 170, 70), { tz = -14 })
end
function DECOR.ice(put, r)
	local pale, deep = rgb(214, 244, 255), rgb(92, 190, 255)
	put("Block", 0, r + 0.4, 0, 48, 1.4, 60, WHITE)
	for i = 0, 11 do -- snow over the edge, and icicles
		put("Ball", -22 + i * 4, r, -29.8, 5, 2.6, 2.4, WHITE)
		local long = 2 + (i * 5 % 4) * 0.8
		if math.abs(-22 + i * 4) > 14.5 or i % 11 == 0 then
			post(put, -22 + i * 4, r - 1.8 - long / 2, -29.8, long, 0.9, pale)
			post(put, -22 + i * 4, r - 2.4 - long, -29.8, 1.6, 0.4, pale)
		end
	end
	for _, one in { { -15, -16, 13, 14 }, { -10.5, -19, 8, -12 }, { -18.6, -13, 7, 26 }, { 15, -16, 13, -14 }, { 10.5, -19, 8, 12 }, { 18.6, -13, 7, -26 }, { 0, 6, 17, 4 }, { 5, 8, 11, -18 }, { -5, 8, 11, 18 } } do
		-- crystals: a tall block standing on its corner
		put("Block", one[1], r + one[3] / 2 - 0.5, one[2], 3, one[3], 3, deep, { ty = 45, tz = one[4], made = "Glass", clear = 0.15 })
		put("Block", one[1], r + one[3] / 2 - 0.5, one[2], 1.4, one[3] + 1.6, 1.4, WHITE, { ty = 45, tz = one[4] })
	end
	for _, side in { -1, 1 } do
		put("Ball", side * 20.8, 1.6, -28.6, 5, 2.6, 4, WHITE)
	end
	-- A big snowflake over the sign
	for i = 0, 2 do
		put("Block", 0, r + 6, -28, 0.9, 11, 0.6, WHITE, { tz = i * 60 })
	end
	disc(put, 0, r + 6, -28, 3, 0.9, deep)
end
function DECOR.lava(put, r)
	local rock, hot, glow = rgb(52, 42, 48), rgb(255, 110, 20), rgb(255, 196, 40)
	for _, side in { -1, 1 } do
		for i = 0, 3 do -- cracks that glow in the front pillars
			put("Block", side * 20.8 + (i % 2) * 0.8 - 0.4, 2.6 + i * 3, -28.05, 0.5, 3.4, 0.3, hot, { tz = if i % 2 == 0 then 22 else -22, made = "Neon" })
		end
		-- lava running down beside the sign
		put("Block", side * 17.6, r - 3, -30, 3, 8, 0.7, hot, { made = "Neon" })
		put("Block", side * 17.6, r - 2, -30.2, 1.1, 6, 0.7, glow, { made = "Neon" })
		put("Ball", side * 17.6, r - 7, -30, 3.2, 2.4, 1.2, hot, { made = "Neon" })
		put("Ball", side * 19, r + 1.4, -24, 8, 6, 8, rock)
		put("Ball", side * 19.6, r + 1, 18, 7, 5, 9, rock)
	end
	-- A volcano on the roof
	for i = 0, 5 do
		post(put, 0, r + 1.4 + i * 2.6, -8, 2.8, 30 - i * 4.2, if i % 2 == 0 then rock else rgb(66, 52, 56))
	end
	post(put, 0, r + 15.6, -8, 1.4, 7.4, hot, "Neon")
	for i, one in { { -1.2, -12.6, 5 }, { 2.4, -15, 3 }, { -4, -13, 3.4 } } do
		for k = 0, 3 do
			put("Ball", one[1] + k * (i - 2) * 1.4, r + 13.4 - k * 3.2, one[2] - k * 2.5, one[3], 4.6, 2, if k % 2 == 0 then hot else glow, { made = "Neon" })
		end
	end
	for i, one in { { -3, 20, 3.4 }, { 3.4, 21.6, 2.6 }, { 0.4, 24.6, 2 } } do
		put("Ball", one[1], r + one[2], -8, one[3], one[3], one[3], if i % 2 == 0 then glow else hot, { made = "Neon" })
	end
end
function DECOR.gold(put, r)
	local gold, deep = rgb(255, 204, 48), rgb(226, 150, 18)
	for _, side in { -1, 1 } do -- round marble columns with golden feet
		post(put, side * 20.8, 7.3, -26.8, 12.6, 3.7, rgb(255, 252, 244), "Marble")
		post(put, side * 20.8, 1.7, -26.8, 1.6, 4.8, gold, "Metal")
		post(put, side * 20.8, 13, -26.8, 1.6, 4.8, gold, "Metal")
		for i = 0, 5 do -- piles of coins
			post(put, side * (15 + (i % 3) * 0.5), r + 0.6 + i, -20, 1, 7 - i * 0.3, if i % 2 == 0 then gold else deep)
		end
		put("Block", side * 14.6, r + 8.6, -20, 3, 3, 3, rgb(90, 226, 255), { tx = 45, tz = 45, made = "Glass", clear = 0.1 })
	end
	put("Block", 0, r + 0.6, -29.4, 48.4, 1.6, 1.4, deep, { made = "Metal" })
	-- A giant crown
	post(put, 0, r + 2.6, -14, 5, 17, gold, "Metal")
	post(put, 0, r + 1, -14, 1.8, 18.4, deep, "Metal")
	for i = 0, 7 do
		local a = i * math.pi / 4 + math.pi / 8
		local x, z = math.cos(a) * 8, -14 + math.sin(a) * 8
		put("Block", x, r + 6.6, z, 4, 7, 1.2, gold, { ty = -math.deg(a) + 90, made = "Metal" })
		put("Ball", x, r + 10.8, z, 2.2, 2.2, 2.2, if i % 2 == 0 then rgb(236, 44, 66) else rgb(64, 140, 255))
	end
	put("Ball", 0, r + 3, -22.2, 3.2, 3.6, 1.6, rgb(236, 44, 66))
end
function DECOR.galaxy(put, r)
	local cyan, pink = rgb(96, 232, 255), rgb(255, 110, 220)
	for _, side in { -1, 1 } do -- lines of light
		put("Block", side * 20.8, 7.3, -28.1, 0.5, 11, 0.3, cyan, { made = "Neon" })
		put("Block", side * 22.3, 13.4, 0, 0.3, 0.4, 50, cyan, { made = "Neon" })
	end
	put("Block", 0, r + 0.2, -30.1, 48, 0.5, 0.3, pink, { made = "Neon" })
	-- A planet with a ring, and two moons
	put("Ball", 0, r + 13, -10, 17, 17, 17, rgb(255, 146, 92))
	put("Ball", 0, r + 15.5, -10, 16.4, 4, 16.4, rgb(255, 196, 130))
	put("Ball", 0, r + 9.6, -10, 15.6, 3.4, 15.6, rgb(226, 100, 110))
	put("Cylinder", 0, r + 13, -10, 0.5, 31, 31, rgb(190, 150, 255), { tz = 72, tx = 14 })
	put("Cylinder", 0, r + 13, -10, 0.7, 25, 25, rgb(120, 84, 226), { tz = 72, tx = 14 })
	put("Ball", -17, r + 6, -20, 6, 6, 6, rgb(206, 214, 236))
	put("Ball", -18.4, r + 7, -22.4, 1.8, 1.8, 1.2, rgb(160, 170, 200))
	put("Ball", 18, r + 17, -16, 4.4, 4.4, 4.4, cyan)
	for i = 0, 13 do -- stars on the roof edge and floating around
		local x, y, z = -22 + i * 3.4, r + 3 + (i * 7 % 5) * 3.6, -24 + (i * 5 % 7) * 6
		put("Block", x, y, z, 0.9, 0.9, 0.9, if i % 3 == 0 then pink else rgb(255, 240, 170), { tx = 45, tz = 45, made = "Neon" })
	end
	for i = 0, 7 do -- and stars in the back wall
		put("Block", -17 + i * 4.8, 4 + (i * 5 % 4) * 2.4, 26.6, 0.7, 0.7, 0.3, rgb(255, 250, 210), { tz = 45, made = "Neon" })
	end
end
function DECOR.husatron(put, r)
	local wood, light, dark = rgb(150, 94, 52), rgb(226, 178, 118), rgb(92, 54, 28)
	for _, side in { -1, 1 } do -- logs for pillars
		for _, z in { -26.8, 26.8 } do
			post(put, side * 20.8, 7.3, z, 12.6, 4, wood, "Wood")
			post(put, side * 20.8, 2.4, z, 0.6, 4.3, dark)
			post(put, side * 20.8, 12.4, z, 0.6, 4.3, dark)
		end
	end
	-- His head, looking at everyone who walks by
	post(put, 0, r + 10, -12, 20, 22, wood)
	post(put, 0, r + 20.2, -12, 1, 20, light)
	post(put, 0, r + 20.4, -12, 1, 13, wood)
	post(put, 0, r + 20.6, -12, 1, 11, light)
	post(put, 0, r + 20.8, -12, 1, 4, wood)
	for _, side in { -1, 1 } do
		put("Ball", side * 4.6, r + 13, -21.6, 7.6, 8.4, 5, WHITE)
		put("Ball", side * 4 + 0.4, r + 12.6, -23.8, 3.6, 4.2, 2, rgb(20, 18, 24))
		put("Ball", side * 4 - 0.3, r + 13.8, -24.7, 1.2, 1.2, 0.6, WHITE)
		put("Block", side * 4.8, r + 18, -22.6, 7.4, 1.4, 1.6, dark, { tz = side * 14 })
		put("Ball", side * 8.4, r + 8, -19.6, 3.4, 2.2, 1.6, rgb(240, 130, 110))
	end
	put("Ball", 0, r + 9.6, -24, 3, 5, 4, light)
	put("Ball", 0, r + 4.6, -22, 11, 5, 3.4, rgb(66, 20, 26)) -- a big grin
	put("Block", 0, r + 6, -23.6, 7.6, 1.6, 0.8, WHITE)
	put("Ball", 0, r + 3.2, -23, 5.6, 2, 2, rgb(255, 120, 150))
	-- And his bat, over the shoulder
	local function bat(at: number, long: number, wide: number, color: Color3)
		put("Cylinder", 13 + at * 0.62, r + 3 + at * 0.78, -14, long, wide, wide, color, { tz = 51.5 })
	end
	bat(0, 7, 1.7, dark)
	bat(6, 7, 2.4, light)
	bat(12, 7, 3.4, light)
	bat(17, 5, 4.2, light)
	bat(-3.8, 1, 2.8, light)
	bat(9, 0.7, 3.1, rgb(226, 50, 44))
	put("Ball", 13, r + 3, -16, 5, 4.6, 4.6, wood)
end
function DECOR.party(put, r) -- a cake with a candle for each of the seven days, and balloons
	local pink, cream = rgb(255, 128, 184), rgb(255, 246, 226)
	post(put, 0, r + 2.4, -10, 4.6, 24, cream)
	post(put, 0, r + 4.9, -10, 1, 24.6, pink)
	post(put, 0, r + 7.2, -10, 4, 16, rgb(255, 214, 92))
	post(put, 0, r + 9.4, -10, 1, 16.6, WHITE)
	for i = 0, 11 do -- icing running down
		local a = i * math.pi / 6
		put("Ball", math.cos(a) * 12, r + 4, -10 + math.sin(a) * 12, 2.6, 3 + i % 3, 2.6, pink)
	end
	for i = 0, 6 do
		local a = i * math.pi * 2 / 7
		local x, z = math.cos(a) * 5.6, -10 + math.sin(a) * 5.6
		post(put, x, r + 11.9, z, 4, 1, RAINBOW[i % #RAINBOW + 1])
		put("Ball", x, r + 14.8, z, 1.1, 1.9, 1.1, rgb(255, 196, 60), { made = "Neon" })
	end
	for _, side in { -1, 1 } do
		post(put, side * 20.8, 7.3, -26.8, 12.6, 3.4, WHITE)
		for i, one in { { 0, 5, 0 }, { 2.6, 7.4, 0.6 }, { -2.6, 7.8, 0.4 }, { 0.2, 9.8, -0.4 } } do -- balloons on strings
			local x, y = side * 19.5 + one[1], r + one[2]
			put("Block", (x + side * 19.5) / 2, r + one[2] / 2, -24, 0.16, one[2], 0.16, WHITE, { tz = -math.deg(math.atan2(one[1], one[2])) })
			put("Ball", x, y, -24 + one[3], 3.6, 4.2, 3.6, RAINBOW[(i + (if side > 0 then 2 else 0)) % #RAINBOW + 1])
		end
	end
	for i = 0, 8 do -- little flags along the front
		put("Block", -20 + i * 5, r - 1, -30.4, 3, 3, 0.4, RAINBOW[i % #RAINBOW + 1], { tz = 45 })
	end
	put("Block", 0, r + 0.6, -29.6, 48, 1, 1.2, WHITE)
end
function DECOR.rainbow(put, r)
	for _, side in { -1, 1 } do
		for i, color in RAINBOW do -- striped pillars
			post(put, side * 20.8, 0.2 + i * 2, -26.8, 2, 3.7, color)
			put("Block", side * 22.6, 2.2 + i * 1.7 - 1, 0, 0.3, 1.5, 44, color, { clear = 0.25 })
		end
		for i, one in { { 0, 0, 7 }, { 3.4, -0.8, 5 }, { -3.4, -0.8, 5 }, { 0.8, 2, 5 } } do -- clouds at its ends
			put("Ball", side * 16 + one[1], r + 2.4 + one[2], -14 - i * 0.3, one[3] * 1.2, one[3], one[3], WHITE)
		end
	end
	for ring, color in RAINBOW do -- the bow
		local wide = 20.5 - ring * 1.5
		for i = 0, 11 do
			local a = (i + 0.5) * math.pi / 12
			put("Block", math.cos(a) * wide, r + 1 + math.sin(a) * wide, -14, wide * 0.29, 1.6, 2.4, color, { tz = math.deg(a) + 90 })
		end
	end
	put("Block", 0, r + 0.4, -29.4, 48, 1, 1.2, RAINBOW[1])
	put("Block", 0, r - 0.6, -29.7, 48, 1, 1.2, RAINBOW[3])
	put("Block", 0, r - 1.6, -30, 48, 1, 1.2, RAINBOW[5])
end

-- Everything extra on a base with this many floors
function Skins.decor(id: string, floors: number): { Piece }
	local out: { Piece } = {}
	local function put(shape: string, x: number, y: number, z: number, w: number, h: number, d: number, color: Color3, more: any)
		local rules = more or {}
		table.insert(out, {
			shape = shape, size = Vector3.new(w, h, d), color = color, material = rules.made or "SmoothPlastic", clear = rules.clear or 0,
			place = CFrame.new(x, y, z) * CFrame.Angles(math.rad(rules.tx or 0), math.rad(rules.ty or 0), math.rad(rules.tz or 0)),
		})
	end
	DECOR[if id=="stealth" then "classic" else id](put, Plots.FloorTop + floors * Plots.FloorHeight + 0.2)
	return out
end

-- Christmas on every base, whatever its look: snow on the roof, lights, a wreath and candy canes
function Skins.christmas(floors: number): { Piece }
	local out: { Piece } = {}
	local function put(x: number, y: number, z: number, w: number, h: number, d: number, color: Color3, tz: number?, made: string?, ty: number?)
		table.insert(out, { shape = "Block", size = Vector3.new(w, h, d), color = color, material = made or "SmoothPlastic", clear = 0, place = CFrame.new(x, y, z) * CFrame.Angles(0, math.rad(ty or 0), math.rad(tz or 0)) })
	end
	local r = Plots.FloorTop + floors * Plots.FloorHeight + 0.2
	local snow, red, green, dark, gold, blue = rgb(238, 246, 251), rgb(216, 40, 58), rgb(53, 168, 60), rgb(35, 138, 49), rgb(246, 215, 58), rgb(77, 184, 255)
	-- Snow around the edge. The middle stays free, because the big egg comes through there.
	for _, s in { -1, 1 } do
		put(s * 17.5, r + 0.7, 0, 14.6, 1.6, 61.6, snow)
		put(0, r + 0.65, s * 21.4, 21, 1.5, 18.8, snow)
		for i = 0, 6 do
			put(s * 24.5, r - 1.1 - i % 3 * 0.8, -26 + i * 8.6, 0.9, 2.6 + i % 3 * 1.6, 5, snow)
		end
	end
	for i = 0, 7 do
		put(-21 + i * 6, r - 0.9 - i % 3 * 0.5, -30.5, 4.4, 2.4 + i % 3, 0.9, snow)
	end
	for i = 0, 16 do -- lights under the edge
		local x = -22.4 + i * 2.8
		put(x, r - 3.4 - math.abs(math.sin(i * math.pi / 4)) * 1.1, -31, 0.8, 1.1, 0.8, ({ red, blue, green, gold, rgb(196, 107, 240) })[i % 5 + 1], nil, "Neon")
	end
	for _, s in { -1, 1 } do
		for i = 0, 7 do -- a candy cane in front of each corner
			put(s * 20.6, 1.6 + i * 1.3, -29.4, 1.5, 1.32, 1.5, if i % 2 == 0 then red else WHITE)
		end
		for i = 0, 5 do
			local a = math.pi - i * math.pi / 5
			put(s * (20.6 - 1.9) - s * math.cos(a) * -1.9, 11.6 + math.sin(a) * 1.9, -29.4, 1.5, 1.4, 1.48, if i % 2 == 0 then red else WHITE, s * (90 + math.deg(a)))
		end
		put(s * 20.6, 7.4, -30.4, 3.2, 1.1, 0.7, green, 18)
		put(s * 20.6, 7.4, -30.5, 3.2, 1.1, 0.7, green, -18)
		-- A tree on the roof, and presents beside the way in
		for i, w in { 8, 6.2, 4.4, 2.6 } do
			for turn = 0, 45, 45 do
				put(s * 17, r + 1.2 + i * 2.3, -20, w, 2.4, w, if turn == 0 then green else dark, nil, nil, turn)
			end
			put(s * 17, r + 2.45 + i * 2.3, -20, w * 0.8, 0.5, w * 0.8, snow, nil, nil, 22)
			put(s * 17 + w * 0.42, r + 1 + i * 2.3, -20 - w * 0.42, 0.9, 0.9, 0.9, ({ red, gold, blue })[i % 3 + 1])
		end
		put(s * 17, r + 12.6, -20, 1.7, 1.7, 0.8, gold, 45)
		put(s * 17, r + 12.6, -20, 1.7, 1.7, 0.82, gold)
		for i, one in { { 12.4, 2.6, red, gold }, { 15.6, 2, blue, WHITE } } :: { any } do
			put(s * one[1], one[2] / 2, -31.6, one[2], one[2], one[2], one[3])
			put(s * one[1], one[2] / 2, -31.6, one[2] * 0.24, one[2] * 1.05, one[2] * 1.05, one[4])
			put(s * one[1], one[2] / 2, -31.6, one[2] * 1.05, one[2] * 1.04, one[2] * 0.24, one[4])
			put(s * one[1], one[2] + 0.3, -31.6, one[2] * 0.6, 0.6, 0.6, one[4], if i == 1 then 12 else -12)
		end
	end
	for i = 0, 11 do -- a wreath over the sign
		local a = i * math.pi / 6
		put(math.cos(a) * 2.6, 17.6 + math.sin(a) * 2.6, -31.6, 1.8, 1.8, 1.2, if i % 2 == 0 then green else dark, i * 30)
		if i % 2 == 0 then
			put(math.cos(a) * 2.6, 17.6 + math.sin(a) * 2.6, -32.3, 0.8, 0.8, 0.6, ({ red, gold, blue })[i // 2 % 3 + 1])
		end
	end
	for _, s in { -1, 1 } do
		put(s * 1, 14.9, -32.3, 1.8, 1.3, 0.8, red, s * 18)
	end
	return out
end

-- The base itself in a few pieces, for a small picture of it
function Skins.small(id: string): { Piece }
	local skin, out = Skins.ById[id], Skins.decor(id, 1)
	local function box(x: number, y: number, z: number, w: number, h: number, d: number, color: Color3, material: string?)
		table.insert(out, { shape = "Block", size = Vector3.new(w, h, d), place = CFrame.new(x, y, z), color = color, material = material or "SmoothPlastic", clear = 0 })
	end
	box(0, 0.5, 0, 44, 1, 56, skin.floor)
	box(0, 1.1, 0, 10, 0.3, 56.4, skin.carpet)
	box(0, 14.5, 0, 48, 1.4, 60, skin.wall)
	box(0, 7.5, 27.4, 40, 13, 1.2, skin.trim)
	box(0, 12.6, -30.6, 28, 5, 0.8, skin.sign)
	for _, side in { -1, 1 } do
		box(side * 21.4, 2.5, 0, 1.2, 3, 52, skin.trim)
		for _, z in { -26.8, 26.8 } do
			box(side * 20.8, 7.5, z, 2.4, 13, 2.4, skin.wall)
		end
	end
	return out
end

return Skins
