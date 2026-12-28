--!strict
-- The small pictures in the menus: little solid models, lit and with an ink
-- edge, so they all look like they belong to the same set. Each is about 2 wide,
-- around the origin, with its front toward +Z.
local rgb = Color3.fromRGB
local WHITE, CREAM, STEEL, SHADE = rgb(250, 248, 244), rgb(250, 230, 196), rgb(206, 216, 232), rgb(134, 146, 172)
local GOLD, AMBER, RUST = rgb(255, 202, 64), rgb(222, 146, 34), rgb(150, 84, 26)
local RED, DEEP_RED, FLAME, PINK = rgb(222, 52, 50), rgb(150, 26, 40), rgb(255, 126, 38), rgb(255, 150, 186)
local BLUE, NAVY, SKY, AQUA = rgb(48, 112, 224), rgb(34, 44, 100), rgb(120, 196, 255), rgb(96, 226, 204)
local GREEN, PURPLE, LILAC = rgb(52, 170, 96), rgb(118, 70, 214), rgb(196, 160, 255)
local WOOD, DARK, INK = rgb(144, 86, 50), rgb(88, 48, 34), rgb(38, 24, 36)
local INK_EDGE = rgb(30, 14, 26)

type Kit = {
	box: (color: Color3, x: number, y: number, z: number, wide: number, tall: number, deep: number, turn: number?, tilt: number?) -> (),
	ball: (color: Color3, x: number, y: number, z: number, wide: number, tall: number, deep: number, turn: number?) -> (),
	disc: (color: Color3, x: number, y: number, z: number, wide: number, deep: number, turn: number?) -> (), -- its face toward you
	drum: (color: Color3, x: number, y: number, z: number, wide: number, tall: number, turn: number?) -> (), -- standing up
	ring: (color: Color3, x: number, y: number, z: number, radius: number, thick: number, pieces: number) -> (),
	spike: (color: Color3, x: number, y: number, z: number, wide: number, tall: number, deep: number, turn: number) -> (), -- ends in a point
}

local MODELS: { [string]: (Kit) -> () } = {}

function MODELS.Coin(k)
	k.disc(AMBER, 0, 0, 0, 1.9, 0.36)
	k.disc(GOLD, 0, 0, 0.12, 1.6, 0.24)
	k.box(RUST, 0, 0.36, 0.26, 0.86, 0.13, 0.08)
	k.box(RUST, 0, 0.02, 0.26, 0.86, 0.13, 0.08)
	k.box(RUST, 0, -0.34, 0.26, 0.6, 0.13, 0.08)
	k.box(RUST, 0, 0, 0.26, 0.13, 0.9, 0.08)
end

function MODELS.Coins(k)
	for i, at in { { -0.55, -0.28, -0.3 }, { 0.6, -0.24, -0.2 }, { 0.02, 0.2, 0.25 } } do
		local wide = if i == 3 then 1.4 else 1.15
		k.disc(AMBER, at[1], at[2], at[3], wide, 0.3)
		k.disc(GOLD, at[1], at[2], at[3] + 0.08, wide * 0.8, 0.24)
		k.box(RUST, at[1], at[2] + wide * 0.13, at[3] + 0.2, wide * 0.42, 0.1, 0.06)
		k.box(RUST, at[1], at[2] - wide * 0.1, at[3] + 0.2, wide * 0.42, 0.1, 0.06)
	end
end

function MODELS.Pile(k)
	for i, at in { { -0.5, -0.8, 0.1 }, { 0.5, -0.8, 0.05 }, { 0, -0.76, 0.55 }, { -0.5, -0.5, 0.05 }, { 0.48, -0.5, 0.1 }, { -0.44, -0.2, 0 }, { 0.5, -0.2, 0.05 }, { -0.48, 0.1, 0.05 }, { 0.02, -0.46, 0.5 }, { -0.44, 0.4, 0 } } do
		k.drum(if i % 2 == 0 then AMBER else GOLD, at[1], at[2], at[3], 0.98, 0.26, (i % 3 - 1) * 3)
	end
	k.disc(AMBER, 0.52, 0.5, 0.15, 1, 0.24, 12)
	k.disc(GOLD, 0.52, 0.5, 0.24, 0.78, 0.18, 12)
end

function MODELS.Key(k)
	k.ring(GOLD, -0.45, 0.45, 0, 0.42, 0.26, 12)
	k.ball(RED, -0.45, 0.45, 0.02, 0.36, 0.36, 0.3)
	k.box(GOLD, 0.28, -0.28, 0, 1.36, 0.24, 0.24, -45)
	k.box(AMBER, 0.42, -0.72, 0, 0.44, 0.2, 0.22, 45)
	k.box(AMBER, 0.68, -0.98, 0, 0.36, 0.2, 0.22, 45)
end

function MODELS.Bolt(k)
	k.spike(GOLD, 0.26, 0.5, 0, 0.62, 1.1, 0.34, 22)
	k.box(GOLD, 0, 0.04, 0, 0.96, 0.34, 0.36, 14)
	k.spike(AMBER, -0.24, -0.5, 0, 0.56, 1.15, 0.32, 202)
end

function MODELS.Gift(k)
	k.box(RED, 0, -0.32, 0, 1.5, 1.05, 1.3)
	k.box(rgb(240, 82, 70), 0, 0.28, 0, 1.7, 0.36, 1.5)
	k.box(GOLD, 0, -0.32, 0.02, 0.32, 1.07, 1.34)
	k.box(GOLD, 0, 0.28, 0.02, 0.34, 0.38, 1.54)
	k.box(GOLD, 0, -0.32, 0, 1.54, 1.07, 0.3)
	for side = -1, 1, 2 do
		k.ball(GOLD, side * 0.36, 0.66, 0.1, 0.72, 0.42, 0.34, side * 24)
		k.ball(AMBER, side * 0.38, 0.66, 0.24, 0.36, 0.2, 0.14, side * 24)
	end
	k.ball(CREAM, 0, 0.58, 0.18, 0.3, 0.3, 0.3)
end

-- For the bundles in the shop, so nothing shares a picture
function MODELS.Bundle(k)
	k.box(WOOD, 0, -0.5, 0, 1.7, 0.8, 1.2)
	for _, y in { -0.3, -0.68 } do
		k.box(DARK, 0, y, 0.6, 1.74, 0.1, 0.06)
	end
	k.drum(RED, -0.5, 0.14, 0.1, 0.5, 0.7)
	k.drum(CREAM, -0.5, 0.54, 0.1, 0.26, 0.24)
	k.ball(AQUA, 0.08, 0.2, 0.25, 0.6, 0.76, 0.6)
	k.disc(GOLD, 0.6, 0.26, 0.2, 0.72, 0.18, 10)
	k.spike(LILAC, 0.2, 0.6, -0.25, 0.3, 0.8, 0.3, -10)
end

function MODELS.Jar(k)
	k.ball(SKY, 0, -0.24, 0, 1.6, 1.5, 1.4)
	k.ball(AQUA, 0, -0.42, 0.2, 1.3, 1, 1.2)
	k.ball(WHITE, -0.42, 0.06, 0.52, 0.22, 0.42, 0.14, -20)
	k.drum(STEEL, 0, 0.52, 0, 0.96, 0.26)
	k.drum(WOOD, 0, 0.78, 0, 0.8, 0.34)
	k.ball(WHITE, -0.22, -0.34, 0.78, 0.14, 0.2, 0.1)
	k.ball(WHITE, 0.22, -0.34, 0.78, 0.14, 0.2, 0.1)
end

function MODELS.Egg(k)
	k.ball(CREAM, 0, 0, 0, 1.4, 1.84, 1.4)
	k.ball(PINK, -0.3, 0.3, 0.5, 0.4, 0.4, 0.2)
	k.ball(AQUA, 0.36, 0.1, 0.52, 0.34, 0.34, 0.2)
	k.ball(LILAC, -0.1, -0.4, 0.58, 0.44, 0.4, 0.2)
end

function MODELS.Lantern(k)
	k.drum(DARK, 0, 0.82, 0, 0.72, 0.2)
	k.ball(RED, 0, 0, 0, 1.6, 1.56, 1.6)
	k.ball(FLAME, 0, 0, 0.32, 1.02, 1.2, 1.06)
	for _, y in { -0.36, 0, 0.36 } do
		k.drum(DEEP_RED, 0, y, 0, if y == 0 then 1.63 else 1.45, 0.05)
	end
	k.drum(DARK, 0, -0.8, 0, 0.66, 0.2)
	k.box(GOLD, 0, -1, 0, 0.1, 0.3, 0.1)
end

function MODELS.Scroll(k)
	k.box(CREAM, 0, 0, 0, 1.3, 1.4, 0.12)
	for _, y in { 0.76, -0.76 } do
		k.box(CREAM, 0, y, 0.06, 1.3, 0.34, 0.34)
		k.box(RED, 0, y, 0.06, 1.62, 0.2, 0.2)
		k.ball(GOLD, -0.84, y, 0.06, 0.26, 0.3, 0.3)
		k.ball(GOLD, 0.84, y, 0.06, 0.26, 0.3, 0.3)
	end
	for i, wide in { 0.84, 0.6, 0.76 } do
		k.box(RUST, (wide - 0.84) / 2, 0.54 - i * 0.26, 0.08, wide, 0.09, 0.06)
	end
	k.disc(RED, 0.34, -0.42, 0.1, 0.36, 0.08)
end

function MODELS.Gear(k)
	for i = 0, 3 do
		k.box(SHADE, 0, 0, 0, 0.42, 1.94, 0.4, i * 45)
	end
	k.disc(STEEL, 0, 0, 0, 1.46, 0.5)
	k.disc(SHADE, 0, 0, 0.06, 0.98, 0.46)
	k.disc(INK, 0, 0, 0.1, 0.62, 0.46)
end

function MODELS.Shoe(k)
	k.box(WHITE, 0, -0.66, 0, 1.9, 0.26, 0.72)
	k.box(GREEN, -0.42, -0.12, 0, 0.98, 0.9, 0.62)
	k.ball(GREEN, 0.42, -0.34, 0, 1.14, 0.66, 0.68)
	k.box(DARK, -0.42, 0.36, 0, 0.8, 0.12, 0.5)
	for i = 0, 2 do
		k.box(WHITE, 0.06 + i * 0.2, 0.02 - i * 0.1, 0.2, 0.09, 0.4, 0.34, 34)
	end
	k.box(GOLD, -0.36, -0.2, 0.32, 0.6, 0.14, 0.06, -24)
end

function MODELS.Wind(k)
	for i, row in { { 0.5, 1.2, WHITE }, { 0.02, 1.6, SKY }, { -0.46, 1.1, WHITE } } do
		local y, wide = row[1] :: number, row[2] :: number
		k.ball(row[3] :: Color3, -0.16, y, 0, wide, 0.26, 0.3)
		k.ball(row[3] :: Color3, wide / 2 - 0.12, y + (if i == 3 then -0.14 else 0.16), 0, 0.46, 0.46, 0.3)
	end
end

function MODELS.Flame(k)
	k.ball(RED, 0, -0.36, 0, 1.4, 1.2, 1)
	k.spike(RED, 0.04, 0.42, 0, 0.9, 1.2, 0.7, -4)
	k.spike(RED, -0.54, 0.06, 0, 0.5, 0.96, 0.5, 14)
	k.spike(RED, 0.56, 0.02, 0, 0.48, 0.86, 0.5, -16)
	k.ball(FLAME, 0, -0.44, 0.28, 1.04, 0.9, 0.7)
	k.spike(FLAME, 0.02, 0.18, 0.28, 0.6, 0.9, 0.5, 4)
	k.ball(GOLD, 0, -0.54, 0.5, 0.62, 0.6, 0.5)
	k.spike(GOLD, 0, -0.16, 0.5, 0.36, 0.56, 0.36, -4)
end

function MODELS.Drop(k)
	k.ball(BLUE, 0, -0.3, 0, 1.4, 1.36, 1.2)
	k.spike(BLUE, 0, 0.52, 0, 1, 1.1, 0.8, 0)
	k.ball(SKY, -0.34, -0.3, 0.46, 0.3, 0.6, 0.2, 14)
	k.ball(WHITE, -0.32, -0.08, 0.56, 0.16, 0.24, 0.12, 14)
end

function MODELS.Swirl(k)
	for i, row in { { 0.72, 1.7 }, { 0.38, 1.36 }, { 0.06, 1.02 }, { -0.26, 0.72 }, { -0.56, 0.46 }, { -0.84, 0.24 } } do
		k.drum(if i % 2 == 0 then WHITE else AQUA, (i % 2 - 0.5) * 0.14, row[1], 0, row[2], 0.28, (i % 2 - 0.5) * 10)
	end
end

function MODELS.Wing(k)
	for i = 0, 4 do
		k.ball(if i % 2 == 0 then WHITE else SKY, 0.14 - i * 0.05, 0.5 - i * 0.3, i * 0.06, 1.7 - i * 0.24, 0.42, 0.24, 32 - i * 9)
	end
	k.ball(WHITE, -0.6, -0.1, 0.24, 0.56, 1.24, 0.4, 14)
	k.ball(GOLD, -0.66, -0.28, 0.42, 0.3, 0.3, 0.24)
end

function MODELS.Warp(k)
	k.ring(PURPLE, 0, 0, 0, 0.8, 0.3, 14)
	k.disc(NAVY, 0, 0, -0.1, 1.4, 0.1)
	k.disc(PURPLE, 0, 0, -0.02, 1.04, 0.1)
	k.disc(LILAC, 0, 0, 0.06, 0.68, 0.1)
	k.disc(WHITE, 0, 0, 0.14, 0.32, 0.1)
	k.ball(GOLD, -0.82, 0.68, 0.2, 0.26, 0.26, 0.26)
	k.ball(GOLD, 0.84, -0.6, 0.2, 0.32, 0.32, 0.32)
end

function MODELS.Slam(k)
	k.box(SHADE, 0, -0.84, 0, 1.9, 0.26, 1)
	k.spike(STEEL, -0.8, -0.46, 0.1, 0.34, 0.7, 0.4, 24)
	k.spike(STEEL, 0.8, -0.46, 0.1, 0.34, 0.7, 0.4, -24)
	k.box(CREAM, 0, -0.26, 0.1, 0.98, 0.82, 0.8)
	for i = 0, 3 do
		k.ball(CREAM, -0.36 + i * 0.24, -0.62, 0.36, 0.27, 0.36, 0.5)
	end
	k.ball(CREAM, 0.46, -0.24, 0.42, 0.34, 0.6, 0.36, 20)
	k.box(RED, 0, 0.26, 0.05, 0.9, 0.26, 0.74)
	k.box(WHITE, 0, 0.62, 0, 0.74, 0.5, 0.6)
end

function MODELS.Twins(k)
	for i, at in { { 0.42, 0.06, -0.3 }, { -0.34, -0.06, 0.25 } } do
		local skin, cloth = if i == 1 then AQUA else CREAM, if i == 1 then rgb(60, 180, 180) else NAVY
		k.ball(cloth, at[1], at[2] - 0.62, at[3], 1.04, 0.8, 0.6)
		k.ball(skin, at[1], at[2] + 0.2, at[3], 0.8, 0.84, 0.74)
		k.box(if i == 1 then WHITE else RED, at[1], at[2] + 0.36, at[3] + 0.06, 0.84, 0.16, 0.74)
		k.ball(INK, at[1] - 0.16, at[2] + 0.12, at[3] + 0.36, 0.1, 0.18, 0.06)
		k.ball(INK, at[1] + 0.16, at[2] + 0.12, at[3] + 0.36, 0.1, 0.18, 0.06)
	end
end

function MODELS.Friends(k)
	for i, at in { { 0.44, 0.06, -0.3 }, { -0.34, -0.06, 0.25 } } do
		k.ball(if i == 1 then PURPLE else BLUE, at[1], at[2] - 0.66, at[3], 1.1, 0.8, 0.6)
		k.ball(CREAM, at[1], at[2] + 0.16, at[3], 0.8, 0.84, 0.74)
		k.ball(if i == 1 then RUST else DARK, at[1], at[2] + 0.42, at[3] - 0.06, 0.9, 0.56, 0.8)
		k.ball(INK, at[1] - 0.16, at[2] + 0.06, at[3] + 0.36, 0.1, 0.18, 0.06)
		k.ball(INK, at[1] + 0.16, at[2] + 0.06, at[3] + 0.36, 0.1, 0.18, 0.06)
	end
end

function MODELS.Jump(k)
	for i, y in { 0.44, -0.3 } do
		for side = -1, 1, 2 do
			k.box(if i == 1 then AQUA else WHITE, side * 0.36, y, 0, 1.02, 0.36, 0.4, -side * 42)
		end
	end
end

function MODELS.Crown(k)
	k.drum(GOLD, 0, -0.52, 0, 1.6, 0.44)
	k.drum(AMBER, 0, -0.74, 0, 1.68, 0.14)
	for i = -2, 2 do
		local far = math.abs(i)
		k.spike(GOLD, i * 0.36, 0.1 - far * 0.06, 0.62 - far * 0.24, 0.42, 1.1 - far * 0.12, 0.2, -i * 7)
		k.ball(if i % 2 == 0 then RED else AQUA, i * 0.43, 0.74 - far * 0.13, 0.62 - far * 0.24, 0.24, 0.24, 0.24)
	end
	k.ball(RED, 0, -0.52, 0.78, 0.3, 0.3, 0.14)
	k.ball(WHITE, -0.44, -0.52, 0.66, 0.18, 0.18, 0.12)
	k.ball(WHITE, 0.44, -0.52, 0.66, 0.18, 0.18, 0.12)
end

function MODELS.Dumbbell(k)
	k.box(STEEL, 0, 0, 0, 1.5, 0.22, 0.22, 24)
	for side = -1, 1, 2 do
		for i, size in { 1.16, 0.84 } do
			local out = 0.46 + i * 0.22
			k.box(if i == 1 then RED else DEEP_RED, side * out * math.cos(0.42), side * out * math.sin(0.42), 0, 0.24, size, size * 0.9, 24)
		end
	end
end

function MODELS.Star(k)
	for i = 0, 4 do
		local angle = i * math.pi * 2 / 5
		k.spike(GOLD, -math.sin(angle) * 0.56, math.cos(angle) * 0.56, 0, 0.74, 0.84, 0.4, i * 72)
	end
	k.ball(GOLD, 0, 0, 0.04, 0.96, 0.96, 0.52)
	k.ball(INK, -0.17, 0.04, 0.3, 0.12, 0.24, 0.08)
	k.ball(INK, 0.17, 0.04, 0.3, 0.12, 0.24, 0.08)
end

function MODELS.Spark(k)
	for i = 0, 3 do
		k.spike(GOLD, -math.sin(i * math.pi / 2) * 0.5, math.cos(i * math.pi / 2) * 0.5, 0, 0.5, 1, 0.34, i * 90)
	end
	k.ball(WHITE, 0, 0, 0.12, 0.5, 0.5, 0.4)
	k.ball(AQUA, 0.7, 0.66, 0.1, 0.34, 0.34, 0.3)
	k.ball(PINK, -0.68, -0.68, 0.1, 0.26, 0.26, 0.26)
end

function MODELS.Target(k)
	for i, color in { WHITE, RED, WHITE, RED } do
		k.disc(color, 0, 0, i * 0.07, 2.2 - i * 0.44, 0.2)
	end
	k.box(WOOD, 0.46, 0.46, 0.62, 1, 0.12, 0.12, 45, 30)
	k.box(GREEN, 0.84, 0.84, 0.86, 0.4, 0.32, 0.08, 45)
end

function MODELS.Auto(k) -- the auto trainer
	MODELS.Gear(k)
	k.spike(GREEN, 0.1, 0, 0.42, 0.8, 0.8, 0.3, -90)
end

function MODELS.Rocket(k)
	k.spike(FLAME, -0.62, -0.62, 0, 0.5, 0.86, 0.4, 135)
	k.box(RED, -0.5, 0.06, 0, 0.7, 0.3, 0.2, 80)
	k.box(RED, 0.06, -0.5, 0, 0.7, 0.3, 0.2, 10)
	k.ball(WHITE, 0.08, 0.08, 0, 1.7, 0.78, 0.78, 45)
	k.ball(RED, 0.52, 0.52, 0, 0.66, 0.52, 0.56, 45)
	k.disc(BLUE, 0.16, 0.16, 0.36, 0.36, 0.14)
	k.disc(SKY, 0.16, 0.16, 0.4, 0.22, 0.14)
end

function MODELS.Chest(k)
	k.box(WOOD, 0, -0.42, 0, 1.76, 0.84, 1.1)
	k.box(rgb(172, 104, 60), 0, 0.18, 0, 1.82, 0.42, 1.16)
	k.box(rgb(172, 104, 60), 0, 0.44, 0, 1.82, 0.24, 0.8)
	for side = -1, 1, 2 do
		k.box(GOLD, side * 0.6, -0.42, 0, 0.2, 0.88, 1.16)
		k.box(GOLD, side * 0.6, 0.18, 0, 0.2, 0.46, 1.22)
		k.box(GOLD, side * 0.6, 0.45, 0, 0.2, 0.26, 0.86)
	end
	k.box(DARK, 0, -0.03, 0.02, 1.84, 0.08, 1.16)
	k.box(GOLD, 0, -0.1, 0.58, 0.44, 0.46, 0.16)
	k.box(INK, 0, -0.14, 0.66, 0.12, 0.22, 0.06)
end

function MODELS.Lock(k)
	k.ring(STEEL, 0, 0.3, 0, 0.42, 0.24, 12)
	k.box(GOLD, 0, -0.38, 0, 1.36, 1, 0.6)
	k.box(AMBER, 0, -0.82, 0.02, 1.38, 0.16, 0.6)
	k.disc(INK, 0, -0.26, 0.28, 0.34, 0.08)
	k.box(INK, 0, -0.48, 0.28, 0.14, 0.34, 0.08)
end

function MODELS.Sound(k)
	k.ball(WHITE, -0.52, -0.62, 0, 0.72, 0.54, 0.5, 14)
	k.ball(WHITE, 0.5, -0.42, 0, 0.72, 0.54, 0.5, 14)
	k.box(WHITE, -0.24, 0.06, 0, 0.18, 1.3, 0.24)
	k.box(WHITE, 0.78, 0.24, 0, 0.18, 1.3, 0.24)
	k.box(SKY, 0.27, 0.78, 0, 1.2, 0.36, 0.3, 10)
end

function MODELS.Talk(k)
	k.ball(WHITE, 0, 0.14, 0, 1.9, 1.3, 0.6)
	k.spike(WHITE, -0.5, -0.6, 0, 0.5, 0.7, 0.3, 160)
	for i = -1, 1 do
		k.ball(BLUE, i * 0.46, 0.14, 0.28, 0.26, 0.26, 0.16)
	end
end

function MODELS.Book(k)
	k.box(BLUE, 0, -0.06, -0.12, 1.96, 1.4, 0.16)
	for side = -1, 1, 2 do
		k.box(CREAM, side * 0.47, 0, 0.06, 0.92, 1.26, 0.2)
		for i = -1, 1 do
			k.box(RUST, side * 0.47, i * 0.28, 0.18, 0.6, 0.08, 0.04)
		end
	end
	k.box(RED, 0.56, 0.3, 0.2, 0.18, 0.8, 0.04)
end

function MODELS.Missions(k)
	k.box(WOOD, 0, 0, 0, 1.5, 1.86, 0.2)
	k.box(CREAM, 0, -0.06, 0.12, 1.24, 1.5, 0.08)
	k.box(STEEL, 0, 0.86, 0.14, 0.7, 0.26, 0.2)
	for i = 0, 2 do
		k.box(if i < 2 then GREEN else SHADE, -0.38, 0.36 - i * 0.44, 0.2, 0.24, 0.24, 0.1)
		k.box(RUST, 0.2, 0.36 - i * 0.44, 0.18, 0.62, 0.1, 0.06)
	end
end

function MODELS.Tower(k)
	k.box(SHADE, 0, -0.9, 0, 1.5, 0.2, 1.3)
	for i = 0, 2 do
		local wide, y = 1 - i * 0.24, -0.58 + i * 0.6
		k.box(if i == 0 then RED else CREAM, 0, y, 0, wide, 0.44, wide)
		k.box(NAVY, 0, y + 0.27, 0, wide + 0.56, 0.13, wide + 0.56)
		k.box(BLUE, 0, y + 0.36, 0, wide + 0.2, 0.1, wide + 0.2)
	end
	k.box(INK, 0, -0.62, 0.5, 0.3, 0.38, 0.06)
	k.box(GOLD, 0, 0.02, 0.38, 0.22, 0.22, 0.06)
	k.spike(GOLD, 0, 1.14, 0, 0.16, 0.4, 0.16, 0)
end

function MODELS.Boss(k)
	for side = -1, 1, 2 do
		k.spike(CREAM, side * 0.72, 0.62, 0, 0.36, 0.9, 0.36, -side * 24)
	end
	k.ball(RED, 0, 0.02, 0, 1.6, 1.4, 1.2)
	k.box(DEEP_RED, 0, 0.32, 0.44, 1.16, 0.18, 0.4)
	for side = -1, 1, 2 do
		k.ball(GOLD, side * 0.34, 0.1, 0.52, 0.38, 0.24, 0.2, side * 16)
		k.ball(INK, side * 0.3, 0.09, 0.62, 0.1, 0.18, 0.08)
		k.spike(WHITE, side * 0.36, -0.36, 0.56, 0.2, 0.4, 0.16, 0)
	end
	k.box(INK, 0, -0.44, 0.44, 0.96, 0.2, 0.3)
	for i = -1, 1 do
		k.box(WHITE, i * 0.2, -0.42, 0.6, 0.15, 0.14, 0.06)
	end
end

-- The five main buttons ----------------------------------------------------------

function MODELS.Battle(k) -- two blades crossed over a crest
	k.disc(DEEP_RED, 0, 0.04, -0.3, 1.5, 0.12)
	k.ring(GOLD, 0, 0.04, -0.24, 0.74, 0.12, 16)
	for side = -1, 1, 2 do
		local turn = -side * 42
		local lean, z = math.rad(turn), side * 0.12
		local ux, uy = -math.sin(lean), math.cos(lean) -- up the blade
		k.box(STEEL, ux * 0.24, uy * 0.24 + 0.04, z, 0.2, 1.24, 0.09, turn)
		k.box(WHITE, ux * 0.24 + math.cos(lean) * 0.07, uy * 0.24 + 0.04 + math.sin(lean) * 0.07, z, 0.08, 1.24, 0.11, turn)
		k.spike(WHITE, ux * 0.99, uy * 0.99 + 0.04, z, 0.21, 0.3, 0.1, turn)
		k.box(GOLD, -ux * 0.42, -uy * 0.42 + 0.04, z, 0.46, 0.13, 0.32, turn)
		k.box(NAVY, -ux * 0.8, -uy * 0.8 + 0.04, z, 0.19, 0.66, 0.2, turn)
		for i = 0, 2 do
			k.box(RED, -ux * (0.6 + i * 0.19), -uy * (0.6 + i * 0.19) + 0.04, z, 0.22, 0.07, 0.23, turn)
		end
		k.ball(GOLD, -ux * 1.14, -uy * 1.14 + 0.04, z, 0.24, 0.2, 0.24, turn)
	end
end

function MODELS.Shop(k) -- a market stall
	k.box(WOOD, 0, -0.66, 0.1, 1.7, 0.6, 0.86)
	k.box(rgb(178, 112, 66), 0, -0.34, 0.12, 1.84, 0.12, 1)
	k.box(INK, 0, 0.1, -0.3, 1.5, 0.9, 0.1)
	for side = -1, 1, 2 do
		k.box(DARK, side * 0.82, 0.02, 0.36, 0.11, 0.8, 0.11)
	end
	for i = 0, 5 do
		local color = if i % 2 == 0 then RED else WHITE
		k.box(color, -0.85 + i * 0.34, 0.66, 0.2, 0.34, 0.14, 1.1, 0, 28)
		k.ball(color, -0.85 + i * 0.34, 0.4, 0.68, 0.34, 0.32, 0.14)
	end
	k.ball(AQUA, -0.5, -0.12, 0.2, 0.32, 0.38, 0.32)
	k.drum(PINK, 0.52, -0.12, 0.2, 0.28, 0.34)
	k.disc(AMBER, 0.02, -0.5, 0.66, 0.84, 0.16)
	k.disc(GOLD, 0.02, -0.5, 0.72, 0.64, 0.14)
	k.box(RUST, 0.02, -0.44, 0.8, 0.32, 0.07, 0.04)
	k.box(RUST, 0.02, -0.58, 0.8, 0.32, 0.07, 0.04)
end

function MODELS.Rewards(k) -- an open box with light coming out
	k.box(BLUE, 0, -0.48, 0, 1.44, 0.86, 1.2)
	k.box(GOLD, 0, -0.48, 0.02, 0.28, 0.88, 1.22)
	k.box(rgb(255, 236, 150), 0, 0, 0, 1.3, 0.14, 1.06)
	k.ball(GOLD, -0.36, 0.16, 0.1, 0.5, 0.5, 0.5)
	k.ball(PINK, 0.34, 0.18, 0.16, 0.44, 0.56, 0.44)
	k.spike(AQUA, 0, 0.4, -0.05, 0.4, 0.86, 0.4, 0)
	k.box(BLUE, 0.06, 0.78, -0.62, 1.6, 0.3, 1.2, 0, -62)
	k.box(GOLD, 0.06, 0.78, -0.6, 0.3, 0.32, 1.22, 0, -62)
	k.ball(WHITE, -0.8, 0.64, 0.2, 0.18, 0.18, 0.18)
	k.ball(WHITE, 0.82, 0.42, 0.3, 0.14, 0.14, 0.14)
end

function MODELS.Teach(k) -- a masked teacher with a bright headband
	k.ball(NAVY, 0, 0.95, -0.1, 0.62, 0.72, 0.6)
	k.ball(NAVY, 0, 0.2, -0.16, 1.9, 1.66, 1.4)
	k.ball(rgb(232, 186, 148), 0, 0, 0.12, 1.6, 1.5, 1.3)
	for side = -1, 1, 2 do -- hair over the ears
		k.spike(NAVY, side * 0.84, -0.1, 0.1, 0.5, 1, 0.5, 180 + side * 12)
		k.ball(WHITE, side * 0.36, 0.02, 0.72, 0.42, 0.3, 0.16)
		k.ball(AQUA, side * 0.33, 0.02, 0.8, 0.24, 0.28, 0.12)
		k.box(INK, side * 0.38, 0.24, 0.76, 0.5, 0.09, 0.1, side * 10)
		k.box(RED, 1.02 + side * 0.06, 0.2 - side * 0.16, -0.1, 0.62, 0.17, 0.12, side * 18 - 14)
	end
	k.ball(BLUE, 0, -0.5, 0.2, 1.5, 0.8, 1.3)
	k.box(RED, 0, 0.42, 0.64, 1.42, 0.27, 0.24)
	k.disc(GOLD, 0, 0.42, 0.79, 0.34, 0.1)
end

function MODELS.Trade(k) -- one there, one back
	for side = -1, 1, 2 do
		local color, y = if side == 1 then GOLD else AQUA, side * 0.4
		k.box(color, -side * 0.22, y, 0, 1.24, 0.34, 0.36)
		k.spike(color, side * 0.66, y, 0, 0.86, 0.6, 0.38, -side * 90)
	end
end

local Props = {}
Props.Edge = INK_EDGE

function Props.has(name: string): boolean
	return MODELS[name] ~= nil
end

local function part(shape: Enum.PartType, color: Color3, size: Vector3, at: CFrame, round: boolean, parent: Instance)
	local new = Instance.new("Part")
	new.Anchored = true
	new.Shape = shape
	new.Material = Enum.Material.SmoothPlastic
	new.Color = color
	new.Size = size
	new.CFrame = at
	if round then -- a ball part can't be stretched, but this can
		local mesh = Instance.new("SpecialMesh")
		mesh.MeshType = Enum.MeshType.Sphere
		mesh.Parent = new
	end
	new.Parent = parent
end

-- Builds one in a folder, ready for a camera
function Props.build(name: string, parent: Instance)
	local make = MODELS[name] or MODELS.Star -- never an empty space
	local BLOCK = Enum.PartType.Block
	local function spin(x: number, y: number, z: number, turn: number?): CFrame
		return CFrame.new(x, y, z) * CFrame.Angles(0, 0, math.rad(turn or 0))
	end
	make({
		box = function(color: Color3, x: number, y: number, z: number, wide: number, tall: number, deep: number, turn: number?, tilt: number?)
			part(BLOCK, color, Vector3.new(wide, tall, deep), spin(x, y, z, turn) * CFrame.Angles(math.rad(tilt or 0), 0, 0), false, parent)
		end,
		ball = function(color: Color3, x: number, y: number, z: number, wide: number, tall: number, deep: number, turn: number?)
			part(BLOCK, color, Vector3.new(wide, tall, deep), spin(x, y, z, turn), true, parent)
		end,
		disc = function(color: Color3, x: number, y: number, z: number, wide: number, deep: number, turn: number?)
			part(Enum.PartType.Cylinder, color, Vector3.new(deep, wide, wide), spin(x, y, z, turn) * CFrame.Angles(0, math.pi / 2, 0), false, parent)
		end,
		drum = function(color: Color3, x: number, y: number, z: number, wide: number, tall: number, turn: number?)
			part(Enum.PartType.Cylinder, color, Vector3.new(tall, wide, wide), spin(x, y, z, turn) * CFrame.Angles(0, 0, math.pi / 2), false, parent)
		end,
		ring = function(color: Color3, x: number, y: number, z: number, radius: number, thick: number, pieces: number)
			local long = 2 * math.pi * radius / pieces * 1.25
			for i = 1, pieces do
				local angle = i / pieces * math.pi * 2
				part(BLOCK, color, Vector3.new(long, thick, thick), CFrame.new(x + math.cos(angle) * radius, y + math.sin(angle) * radius, z) * CFrame.Angles(0, 0, angle + math.pi / 2), false, parent)
			end
		end,
		spike = function(color: Color3, x: number, y: number, z: number, wide: number, tall: number, deep: number, turn: number)
			for side = -1, 1, 2 do -- two wedges, back to back
				local half = spin(x, y, z, turn) * CFrame.new(side * wide / 4, 0, 0) * CFrame.Angles(0, -side * math.pi / 2, 0)
				part(Enum.PartType.Wedge, color, Vector3.new(deep, tall, wide / 2), half, false, parent)
			end
		end,
	} :: Kit)
end

return Props
