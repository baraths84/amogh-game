--!strict
-- Fifty more brainrots, drawn with the same pen as the ones in Looks.luau and in the
-- order of the valleys they live in. b is the builder from Looks.luau.
local Auras = require(script.Parent:WaitForChild("Auras"))

return function(MAKE: { [string]: (any) -> () })
	local function rgb(r: number, g: number, b: number): Color3
		return Color3.fromRGB(r, g, b)
	end
	local WHITE, BLACK, PINK = rgb(255, 255, 255), rgb(24, 22, 28), rgb(255, 140, 165)
	local GREY, STEEL, GOLD, WOOD = rgb(120, 124, 136), rgb(196, 204, 216), rgb(255, 200, 48), rgb(150, 98, 56)
	local RED, ORANGE, YELLOW, GREEN = rgb(236, 62, 56), rgb(255, 146, 44), rgb(255, 220, 66), rgb(82, 190, 84)
	local BLUE, SKY, PURPLE, BROWN = rgb(52, 112, 232), rgb(128, 214, 255), rgb(150, 84, 224), rgb(120, 76, 46)

	-- Two pieces that are the same on the left and the right
	local function both(draw: (number) -> ())
		draw(-1)
		draw(1)
	end
	-- Something held in the right hand, or worn on an arm, moves with it
	local function onArm(b: any, side: number, draw: () -> ())
		local before = b.group
		b.group = if side < 0 then "armL" else "armR"
		draw()
		b.group = before
	end
	local function star(b: any, x: number, y: number, z: number, size: number, color: Color3)
		for k = 0, 2 do
			b:box(x, y, z, size, size * 0.42, size * 0.3, color, 0, 0, k * 60 + 30)
		end
	end

	-- DESERT: a camel with an hourglass for a hump
	function MAKE.camel(b)
		local fur = rgb(226, 176, 108)
		b:legs(1.6, 1.4, 0.4, fur, RED)
		b:ball(0, 2.3, 0.3, 2.1, 1.7, 3, fur)
		b:post(0, 3.05, 0.5, 1.5, 0.22, WOOD)
		b:ball(0, 3.55, 0.5, 1.2, 1, 1.2, SKY)
		b:ball(0, 4.45, 0.5, 1.2, 1, 1.2, SKY)
		b:ball(0, 3.4, 0.5, 1.24, 0.6, 1.24, YELLOW)
		b:post(0, 4.95, 0.5, 1.5, 0.22, WOOD)
		b:post(0, 3.2, -1.3, 0.8, 2, fur, 24)
		b:ball(0, 4.2, -1.8, 1.3, 1.2, 1.5, fur)
		b:ball(0, 3.9, -2.5, 1, 0.8, 0.9, rgb(244, 208, 156))
		b:eyes(4.5, -2.2, 0.8, 0.62)
		both(function(s) b:ball(s * 0.65, 4.8, -1.6, 0.35, 0.55, 0.2, fur) end)
		b.look.height = 5.2
	end

	-- GALAXY: a star that lost its way and carries a map
	function MAKE.star(b)
		b:legs(1.2, 1, 0.34, YELLOW, PURPLE)
		b:ball(0, 2.7, 0, 2.2, 2.2, 1.1, YELLOW)
		for k = 0, 4 do
			local a = math.rad(90 + k * 72)
			b:ball(math.cos(a) * 1.25, 2.7 + math.sin(a) * 1.25, 0, 1.9, 0.95, 0.8, YELLOW, 0, 0, 90 + k * 72 - 90 + 90)
		end
		b:eyes(3, -0.5, 0.85, 0.75)
		b:grin(2.25, -0.55, 0.9)
		both(function(s) b:ball(s * 0.85, 2.45, -0.5, 0.4, 0.25, 0.15, PINK) end)
		b:arms(2.6, 2.6, 0.25, 0.9, YELLOW, WHITE, 60)
		onArm(b, 1, function()
			b:box(2.3, 2.5, -0.5, 1.2, 0.9, 0.08, rgb(250, 236, 200), 0, 10, 6)
			b:box(2.3, 2.5, -0.56, 0.7, 0.1, 0.08, RED, 0, 10, 30)
		end)
		b.look.height = 5
	end

	-- GLITCH: a game pad with thumbs, and a TV wearing slippers
	function MAKE.gamepad(b)
		local shell = rgb(64, 66, 92)
		b:legs(1.3, 1.4, 0.36, STEEL, GREEN)
		b:box(0, 2.6, 0, 2.6, 1.6, 0.9, shell)
		both(function(s) b:ball(s * 1.4, 2.3, 0, 1.5, 2.2, 1, shell, 0, 0, s * -14) end)
		b:eyes(2.95, -0.5, 0.95, 0.75)
		b:grin(2.1, -0.5, 0.8)
		b:box(-1.5, 2.6, -0.52, 0.7, 0.22, 0.16, WHITE)
		b:box(-1.5, 2.6, -0.52, 0.22, 0.7, 0.16, WHITE)
		for k, color in { RED, BLUE, GREEN, YELLOW } do
			local a = math.rad(k * 90)
			b:disc(1.5 + math.cos(a) * 0.28, 2.6 + math.sin(a) * 0.28, -0.52, 0.26, 0.16, color)
		end
		both(function(s)
			b:post(s * 0.7, 3.6, 0, 0.28, 0.5, GREY)
			b:ball(s * 0.7, 3.95, 0, 0.75, 0.4, 0.75, BLACK)
		end)
		b:arms(2.2, 3.4, 0.25, 0.8, shell, WHITE, 40)
		b.look.height = 4.3
	end
	function MAKE.tv(b)
		b:legs(1.1, 1.3, 0.34, WOOD, PINK)
		b:box(0, 2.6, 0.1, 3.2, 2.5, 1.7, ORANGE)
		b:box(-0.25, 2.65, -0.78, 2.3, 1.9, 0.12, rgb(40, 58, 74))
		b:box(-0.25, 3.3, -0.86, 2.2, 0.26, 0.06, SKY)
		b:box(-0.25, 1.95, -0.86, 2.2, 0.2, 0.06, PINK)
		b.group = "body"
		b:eyes(2.85, -0.9, 0.9, 0.8)
		b:grin(2.15, -0.95, 0.8)
		b:disc(1.25, 3.2, -0.8, 0.4, 0.2, WHITE)
		b:disc(1.25, 2.6, -0.8, 0.4, 0.2, WHITE)
		both(function(s)
			b:post(s * 0.5, 4.5, 0.1, 0.1, 1.4, STEEL, 0, s * -24)
			b:ball(s * 0.8, 5.15, 0.1, 0.3, 0.3, 0.3, RED)
		end)
		b:arms(2.6, 3.2, 0.25, 0.9, WOOD, WHITE, 40)
		b.look.height = 5.2
	end

	-- SECRET: a gold piggy bank, and a gift box nobody should open
	function MAKE.piggy(b)
		b:legs(0.9, 1.3, 0.5, GOLD, PINK)
		b:ball(0, 2.2, 0.1, 2.9, 2.5, 3.1, GOLD)
		b:box(0, 3.42, 0.2, 1, 0.12, 0.24, BLACK)
		b:joint("spin", 0, 4.1, 0.2)
		b:disc(0, 4.1, 0.2, 1.1, 0.2, YELLOW)
		b:disc(0, 4.1, 0.2, 0.7, 0.26, ORANGE)
		b:joint("body", 0, 1.6, 0)
		b:ball(0, 2, -1.5, 1.1, 0.8, 0.6, PINK)
		both(function(s)
			b:ball(s * 0.22, 2, -1.82, 0.2, 0.3, 0.1, rgb(150, 40, 70))
			b:box(s * 0.85, 3.3, -0.7, 0.6, 0.6, 0.25, GOLD, 0, 0, s * 30)
		end)
		b:eyes(2.8, -1.25, 1, 0.7)
		b:ball(0, 2.5, 1.7, 0.35, 0.35, 0.6, PINK)
		b.look.height = 4.6
	end
	function MAKE.mystery(b)
		b:legs(1.1, 1.2, 0.36, BLACK, GOLD)
		b:box(0, 2.3, 0, 2.6, 2.1, 2.4, PURPLE)
		b:box(0, 2.3, 0, 0.5, 2.14, 2.44, GOLD)
		b:joint("head", 0, 3.4, 1.2)
		b:box(0, 3.75, -0.1, 2.9, 0.6, 2.7, rgb(176, 110, 244), -16)
		b:box(0, 3.77, -0.1, 0.54, 0.64, 2.74, GOLD, -16)
		both(function(s) b:ball(s * 0.55, 4.3, 0, 1, 0.6, 0.5, GOLD, 0, 0, s * 24) end)
		b:joint("body", 0, 1.6, 0)
		b:box(0, 3.4, -0.5, 2.3, 0.3, 1.3, BLACK)
		both(function(s) b:ball(s * 0.45, 3.42, -1.05, 0.46, 0.3, 0.3, YELLOW, 0, 0, 0, "Neon") end)
		b:grin(2.2, -1.24, 1.1)
		b:arms(2.6, 2.6, 0.26, 1, BLACK, WHITE, 50)
		b.look.height = 4.8
	end

	-- ICE: a yeti in earmuffs, and an ice lolly that is always cold
	function MAKE.yeti(b)
		local fur = rgb(236, 246, 255)
		b:legs(1.1, 1.4, 0.7, fur, SKY)
		b:ball(0, 2.8, 0, 3, 3.2, 2.4, fur)
		b:ball(0, 3.2, -0.75, 2.1, 1.6, 1.2, rgb(150, 206, 240))
		b:eyes(3.5, -1.25, 0.9, 0.72)
		b:grin(2.75, -1.32, 1)
		both(function(s)
			b:post(s * 0.8, 4.5, 0, 0.3, 0.7, WOOD, 0, s * -20)
			b:wheel(s * 1.55, 3.5, 0, 1.1, 0.5, RED)
		end)
		b:ball(0, 4.45, 0, 1.2, 0.8, 1, fur)
		b:arms(3.1, 2.8, 0.7, 1.5, fur, SKY, 34)
		onArm(b, 1, function() -- a snow cone
			b:post(2.4, 2.3, -0.5, 0.5, 0.8, ORANGE)
			b:ball(2.4, 2.9, -0.5, 0.9, 0.8, 0.9, PINK)
		end)
		b.look.height = 5
	end
	function MAKE.popsicle(b)
		b:legs(1, 0.9, 0.3, rgb(240, 214, 160), BLUE)
		b:box(0, 1.3, 0, 0.5, 1, 0.3, rgb(240, 214, 160))
		b:box(0, 2.9, 0, 1.9, 2.2, 1, RED)
		b:box(0, 3.35, 0, 1.94, 0.75, 1.04, WHITE)
		b:box(0, 4.05, 0, 1.9, 0.7, 1, SKY)
		b:ball(0, 4.4, 0, 1.9, 1.2, 1, SKY)
		b:eyes(3.5, -0.52, 0.8, 0.7)
		b:grin(2.7, -0.52, 0.8)
		b:post(0, 1.95, 0, 0.5, 0.3, RED)
		for k = -2, 2 do -- a scarf, because it's cold
			b:ball(k * 0.45, 2.3, -0.4, 0.55, 0.45, 0.6, YELLOW)
		end
		b:box(0.75, 1.8, -0.65, 0.4, 1, 0.2, YELLOW, 0, 0, 10)
		b:arms(2.8, 1.9, 0.24, 1, SKY, WHITE, 46)
		b.look.height = 5
	end

	-- OCEAN: a shark in a rubber ring, and a jellyfish that is really a lamp shade
	function MAKE.shark(b)
		local skin = rgb(98, 132, 170)
		b:ball(0, 2.6, 0, 1.9, 3.6, 1.8, skin)
		b:ball(0, 2.4, -0.35, 1.4, 2.9, 1.5, WHITE)
		b:box(0, 3, 1, 0.3, 1.4, 1.1, skin, 30)
		b:eyes(3.6, -0.75, 0.9, 0.6)
		b:ball(0, 2.95, -0.98, 1.1, 0.5, 0.3, BLACK)
		for k = -1, 1 do
			b:box(k * 0.3, 3.08, -1.12, 0.22, 0.22, 0.1, WHITE, 0, 0, 45)
		end
		for k = 0, 11 do -- the ring, red and white
			local a = math.rad(k * 30)
			b:ball(math.cos(a) * 1.25, 1.7, math.sin(a) * 1.2, 0.9, 0.75, 0.9, if k % 2 == 0 then RED else WHITE)
		end
		both(function(s) b:box(s * 0.5, 0.5, 0.3, 0.9, 0.2, 1, skin, 0, s * 20, s * 14) end)
		b:arms(2.9, 1.8, 0.4, 1, skin, skin, 60)
		b.look.height = 4.5
	end
	function MAKE.jellyfish(b)
		local pink = rgb(255, 150, 214)
		b:ball(0, 3.5, 0, 3, 2.2, 3, pink)
		b:post(0, 3.1, 0, 3.1, 0.35, WHITE)
		b:eyes(3.75, -1.25, 0.95, 0.75)
		b:grin(2.95, -1.5, 0.7)
		b:joint("spin", 0, 1.8, 0)
		for k = 0, 5 do
			local a = math.rad(k * 60)
			b:post(math.cos(a) * 0.95, 1.9, math.sin(a) * 0.95, 0.24, 2.3, if k % 2 == 0 then pink else PURPLE)
			b:ball(math.cos(a) * 0.95, 0.7, math.sin(a) * 0.95, 0.45, 0.45, 0.45, YELLOW, 0, 0, 0, "Neon")
		end
		b:joint("body", 0, 1.6, 0)
		b:ball(0, 4.7, 0, 0.5, 0.5, 0.5, GOLD)
		b.look.height = 5
	end

	-- PUMPKIN: a pumpkin on roller skates, a crow in a scarecrow's hat, a candy with fangs
	function MAKE.pumpkin(b)
		b:legs(1, 1.2, 0.34, GREEN, PURPLE)
		both(function(s)
			b.group = if s < 0 then "legL" else "legR"
			b:wheel(s * 0.6, 0.12, -0.7, 0.3, 0.6, YELLOW)
			b:wheel(s * 0.6, 0.12, 0.25, 0.3, 0.6, YELLOW)
		end)
		b.group = "body"
		b:ball(0, 2.4, 0, 2.3, 2.3, 2.6, ORANGE)
		both(function(s) b:ball(s * 0.8, 2.4, 0, 1.8, 2.15, 2.3, rgb(244, 128, 30)) end)
		b:post(0, 3.7, 0, 0.4, 0.7, GREEN, 0, 14)
		b:ball(0.6, 3.75, 0, 1, 0.2, 0.6, GREEN)
		b:eyes(2.8, -1.2, 1, 0.8)
		b:grin(1.95, -1.3, 1.3)
		b:arms(2.6, 3, 0.24, 1, GREEN, WHITE, 60)
		b.look.height = 4.2
	end
	function MAKE.crow(b)
		local dark = rgb(56, 54, 78)
		b:legs(1, 0.8, 0.2, ORANGE, ORANGE)
		b:ball(0, 2.2, 0.1, 1.9, 2.2, 2, dark)
		b:ball(0, 3.5, -0.2, 1.7, 1.6, 1.6, dark)
		b:ball(0, 3.3, -1.2, 0.5, 0.45, 1.1, ORANGE)
		b:eyes(3.75, -0.85, 0.85, 0.7)
		b:post(0, 4.2, -0.1, 2.8, 0.14, YELLOW)
		b:post(0, 4.6, -0.1, 1.5, 0.8, YELLOW)
		b:post(0, 4.35, -0.1, 1.56, 0.25, RED)
		b:box(0, 1.9, 1.4, 1, 0.2, 1.3, dark, -20)
		b:arms(2.8, 1.8, 0.4, 1.3, dark, dark, 50)
		b.look.height = 5.1
	end
	function MAKE.candy(b)
		b:legs(1.2, 0.8, 0.28, WHITE, BLACK)
		b:ball(0, 2.6, 0, 2.3, 2.1, 1.9, PURPLE)
		b:ball(0, 2.6, 0, 0.8, 2.16, 1.96, GREEN)
		both(function(s)
			b:box(s * 1.45, 2.6, 0, 0.9, 1, 0.2, PURPLE, 0, 0, 45)
			b:box(s * 1.7, 2.6, 0, 0.7, 0.7, 0.22, GREEN, 0, 0, 45)
		end)
		b:eyes(2.95, -0.88, 0.9, 0.75)
		b:ball(0, 2.15, -0.95, 1, 0.42, 0.2, BLACK)
		both(function(s) b:box(s * 0.28, 2.15, -1.06, 0.16, 0.36, 0.1, WHITE, 0, 0, s * 8) end)
		b:box(0, 2.7, 1.05, 2, 2.4, 0.14, RED, -10) -- a cape
		b.look.height = 3.9
	end

	-- CHEESE: a cheese DJ, a cow with a carton body, and a pot of melted cheese
	function MAKE.cheese(b)
		b:legs(1, 1.2, 0.34, YELLOW, RED)
		b:add("Wedge", 0, 2.6, 0, 2.4, 2.2, 3, YELLOW)
		b:box(0, 1.5, 0, 2.44, 0.5, 3.04, ORANGE)
		for _, hole in { { -1.2, 1.9, 0.6, 0.6 }, { 1.2, 2.3, 0.8, 0.75 }, { 1.2, 1.8, -0.4, 0.5 } } do
			b:wheel(hole[1], hole[2], hole[3], hole[4], 0.12, ORANGE)
		end
		b:eyes(3.05, -0.35, 0.95, 0.8)
		b:grin(2.1, -1.3, 0.8)
		b:box(0, 3.7, 0.9, 2.7, 0.2, 0.4, BLACK)
		both(function(s) b:wheel(s * 1.4, 3, 0.9, 1.2, 0.4, BLUE) end)
		b:arms(2.2, 2.4, 0.24, 1, YELLOW, WHITE, 60)
		b.look.height = 4.1
	end
	function MAKE.cow(b)
		b:legs(1, 1.2, 0.4, WHITE, BLACK)
		b:box(0, 2.4, 0, 2.1, 2.6, 2, WHITE)
		b:add("Wedge", 0, 4.1, -0.5, 2.1, 0.8, 1, WHITE)
		b:add("Wedge", 0, 4.1, 0.5, 2.1, 0.8, 1, WHITE, 0, 180, 0)
		b:box(0, 4.65, 0, 2.1, 0.5, 0.2, SKY)
		b:ball(-1.02, 2.8, 0.3, 0.2, 1.1, 0.9, BLACK)
		b:ball(1.02, 2, -0.2, 0.2, 1, 1.1, BLACK)
		b:ball(0.6, 3.1, -1, 0.9, 0.9, 0.14, BLACK)
		b:ball(0, 2.1, -1.15, 1.5, 0.9, 0.6, PINK)
		both(function(s)
			b:ball(s * 0.35, 2.2, -1.44, 0.2, 0.28, 0.1, rgb(150, 40, 70))
			b:ball(s * 1.35, 3.5, 0, 0.8, 0.4, 0.3, WHITE, 0, 0, s * 14)
			b:post(s * 0.8, 4.3, 0, 0.22, 0.6, YELLOW, 0, s * -30)
		end)
		b:eyes(3.1, -1.05, 1, 0.72)
		b:post(0, 1.05, -0.95, 0.4, 0.4, GOLD)
		b.look.height = 4.9
	end
	function MAKE.fondue(b)
		b:legs(1.2, 1.2, 0.3, BLACK, ORANGE)
		b:ball(0, 2.2, 0, 3, 2.2, 2.8, RED)
		b:post(0, 2.8, 0, 3.1, 0.4, rgb(196, 40, 40))
		b:post(0, 3, 0, 2.7, 0.2, YELLOW)
		both(function(s) b:ball(s * 1, 2.3, -1.15, 0.5, 1.2, 0.35, YELLOW) end)
		b:eyes(2.4, -1.35, 0.95, 0.72)
		b:grin(1.7, -1.35, 0.9)
		b:post(0.7, 3.9, 0.2, 0.14, 2, STEEL, 0, -20)
		b:box(0.4, 3.15, 0.2, 0.7, 0.7, 0.7, rgb(240, 206, 146), 0, 20, 20)
		b:post(-0.7, 3.9, 0.3, 0.14, 2, STEEL, 0, 24)
		b:ball(-1.1, 4.85, 0.3, 0.35, 0.35, 0.35, GREEN)
		b:ball(1.05, 4.85, 0.2, 0.35, 0.35, 0.35, BLUE)
		b:arms(2.4, 3, 0.24, 0.9, BLACK, WHITE, 50)
		b.look.height = 5
	end

	-- TOY: a wooden train, a yo-yo doing its own trick, a jack-in-the-box
	function MAKE.train(b)
		for _, z in { -1, 0.2, 1.4 } do
			b:wheel(-0.95, 0.5, z, 1, 0.3, RED)
			b:wheel(0.95, 0.5, z, 1, 0.3, RED)
		end
		b:box(0, 0.95, 0.2, 1.7, 0.4, 3.8, WOOD)
		b:add("Cylinder", 0, 2, -0.5, 2.4, 1.9, 1.9, BLUE, 0, 90, 0)
		b:box(0, 2.3, 1.3, 1.9, 2.5, 1.3, GREEN)
		b:box(0, 3.7, 1.3, 2.3, 0.3, 1.7, RED)
		b:post(0, 3.3, -1, 0.5, 1, YELLOW)
		b:post(0, 3.9, -1, 0.8, 0.3, YELLOW)
		b:ball(0, 4.5, -0.9, 0.8, 0.7, 0.8, WHITE)
		b:ball(0.3, 5.1, -0.6, 0.6, 0.5, 0.6, WHITE)
		b:eyes(2.35, -1.75, 0.85, 0.72)
		b:grin(1.6, -1.75, 0.9)
		b.look.height = 5.2
	end
	function MAKE.yoyo(b)
		b:legs(1, 0.9, 0.3, WHITE, YELLOW)
		both(function(s) b:add("Cylinder", 0, 2.6, s * 0.45, 0.6, 2.8, 2.8, if s < 0 then PINK else PURPLE, 0, 90, 0) end)
		b:add("Cylinder", 0, 2.6, 0, 0.5, 1.2, 1.2, WHITE, 0, 90, 0)
		b:eyes(2.95, -0.8, 0.95, 0.8)
		b:grin(2, -0.82, 1)
		b:arms(2.6, 2.7, 0.24, 1, PURPLE, WHITE, 130)
		onArm(b, 1, function()
			b:post(2.1, 4.2, 0, 0.08, 2, WHITE)
			b:ball(2.1, 5.2, 0, 0.4, 0.4, 0.4, WHITE)
		end)
		b.look.height = 4.8
	end
	function MAKE.jackbox(b)
		b:box(0, 1.1, 0, 2.6, 2, 2.6, RED)
		b:box(0, 1.1, 0, 2.64, 0.5, 2.64, YELLOW)
		b:box(0, 2.4, 1.4, 2.6, 0.2, 1.6, BLUE, 60)
		both(function(s) star(b, s * 0.7, 1.1, -1.34, 0.5, WHITE) end)
		b:joint("head", 0, 2.1, 0)
		for k = 0, 3 do
			b:post(0, 2.3 + k * 0.42, 0, 1 - k * 0.06, 0.2, if k % 2 == 0 then STEEL else WHITE, 8, 4)
		end
		b:ball(0, 4.5, 0, 1.9, 1.8, 1.7, rgb(255, 224, 190))
		b:eyes(4.7, -0.75, 0.85, 0.72)
		b:ball(0, 4.35, -0.95, 0.45, 0.45, 0.45, RED)
		b:grin(3.95, -0.78, 0.9)
		both(function(s)
			b:ball(s * 0.9, 5.3, 0, 0.7, 1.4, 0.7, if s < 0 then PURPLE else GREEN, 0, 0, s * -46)
			b:ball(s * 1.5, 5.75, 0, 0.4, 0.4, 0.4, GOLD)
		end)
		b.look.height = 6
	end

	-- MUSIC: a guitar that plays itself
	function MAKE.guitar(b)
		b:legs(1, 1, 0.32, BLACK, PINK)
		b:ball(0, 1.95, 0, 2.7, 2.1, 0.9, ORANGE)
		b:ball(0, 3.1, 0, 2.1, 1.7, 0.86, ORANGE)
		b:box(0, 4.6, 0, 0.5, 2.6, 0.4, WOOD)
		b:box(0, 6, 0, 0.8, 0.8, 0.4, BROWN)
		both(function(s)
			b:ball(s * 0.55, 6.15, 0, 0.3, 0.24, 0.24, WHITE)
			b:ball(s * 0.55, 5.8, 0, 0.3, 0.24, 0.24, WHITE)
			b:box(s * 0.1, 4.2, -0.24, 0.05, 3.2, 0.05, WHITE)
		end)
		b:eyes(3.2, -0.45, 0.85, 0.75)
		b:grin(2.1, -0.5, 1)
		b:arms(3, 2.1, 0.26, 1.2, BLACK, WHITE, 40)
		b.look.height = 6.4
	end

	-- GEM: a diamond in a tie, a mole with a lamp, a ring that is proud of its stone
	function MAKE.diamond(b)
		b:legs(1.3, 0.8, 0.28, BLACK, BLACK)
		for k = 0, 5 do -- a pointed stone out of ever wider slices
			b:post(0, 1.35 + k * 0.32, 0, 0.7 + k * 0.42, 0.34, if k % 2 == 0 then SKY else rgb(170, 240, 255))
		end
		b:post(0, 3.35, 0, 2.5, 0.4, rgb(170, 240, 255))
		b:post(0, 3.65, 0, 1.9, 0.3, WHITE)
		b:eyes(3.05, -1.2, 0.95, 0.75)
		b:grin(2.35, -0.95, 0.8)
		b:box(0, 1.75, -1, 0.5, 0.3, 0.3, RED, 0, 0, 45)
		b:box(0, 1.3, -1, 0.36, 0.8, 0.14, RED)
		both(function(s) star(b, s * 1.4, 4.1, 0, 0.5, WHITE) end)
		b:arms(2.6, 2.3, 0.22, 1, BLACK, WHITE, 40)
		b.look.height = 4.4
	end
	function MAKE.mole(b)
		local fur = rgb(120, 92, 84)
		b:legs(0.7, 1.3, 0.5, fur, ORANGE)
		b:ball(0, 2.1, 0, 2.6, 2.9, 2.3, fur)
		b:ball(0, 1.7, -0.5, 1.8, 1.9, 1.5, rgb(206, 170, 146))
		b:ball(0, 2.5, -1.3, 0.8, 0.6, 0.9, PINK)
		b:eyes(3, -0.95, 1, 0.6)
		b:ball(0, 3.4, 0, 2.2, 1.3, 2.2, YELLOW)
		b:post(0, 3.2, 0, 2.6, 0.18, YELLOW)
		b:disc(0, 3.7, -1.05, 0.7, 0.3, WHITE, "Neon")
		b:arms(2.2, 2.5, 0.5, 1, fur, PINK, 50)
		onArm(b, 1, function() -- a pickaxe
			b:post(2.4, 2.2, -0.4, 0.18, 2.6, WOOD, 0, -10)
			b:box(2.6, 3.45, -0.4, 1.8, 0.3, 0.3, STEEL, 0, 0, -10)
		end)
		b.look.height = 4.3
	end
	function MAKE.ring(b)
		b:legs(0.9, 0.9, 0.28, GOLD, PURPLE)
		for k = 0, 13 do
			local a = math.rad(k * 360 / 14)
			b:ball(math.cos(a) * 1.2, 2.3 + math.sin(a) * 1.2, 0, 0.8, 0.8, 0.8, GOLD)
		end
		b:eyes(2.6, -0.3, 0.9, 0.85)
		b:grin(1.75, -0.2, 0.9)
		b:post(0, 3.75, 0, 1.1, 0.4, STEEL)
		b:box(0, 4.35, 0, 1, 1, 1, RED, 0, 20, 45, "Neon")
		b:box(0, 4.35, 0, 1.1, 1.1, 0.8, rgb(255, 120, 130), 0, 50, 45)
		b:arms(2.4, 2.9, 0.22, 0.9, GOLD, WHITE, 60)
		b.look.height = 5.1
	end

	-- MUSHROOM: a gnome who is mostly hat, and a ladybug with a tiny umbrella hat
	function MAKE.gnome(b)
		b:legs(0.7, 1, 0.44, BLUE, BROWN)
		b:post(0, 1.4, 0, 1.9, 1.3, BLUE)
		b:post(0, 1.3, 0, 1.96, 0.3, BLACK)
		b:disc(0, 1.3, -0.98, 0.5, 0.12, GOLD)
		b:ball(0, 2.5, 0, 1.7, 1.4, 1.5, rgb(255, 214, 178))
		b:ball(0, 1.9, -0.55, 1.7, 1.7, 0.8, WHITE)
		b:ball(0, 2.45, -0.95, 0.6, 0.5, 0.5, PINK)
		b:eyes(2.85, -0.7, 0.8, 0.6)
		for k, wide in { 2.3, 1.9, 1.5, 1.1, 0.7, 0.4 } do
			b:post(math.max(0, k - 3) * 0.14, 2.95 + k * 0.42, 0, wide, 0.5, RED, 0, math.max(0, k - 3) * -10)
		end
		b:arms(1.9, 1.9, 0.34, 0.9, BLUE, rgb(255, 214, 178), 36)
		b.look.height = 5.8
	end
	function MAKE.ladybug(b)
		both(function(s)
			for k = -1, 1 do
				b:post(s * 1.2, 0.5, k * 0.8, 0.2, 1.1, BLACK, 0, s * 24)
			end
		end)
		b:ball(0, 1.7, 0.3, 3, 2.2, 3.2, RED)
		b:box(0, 2.75, 0.5, 0.1, 0.12, 2.6, BLACK)
		for _, at in { { 0.8, 2.45, 0 }, { -0.8, 2.45, 0 }, { 0.9, 2.2, 1.1 }, { -0.9, 2.2, 1.1 } } do
			b:ball(at[1], at[2], at[3], 0.7, 0.4, 0.7, BLACK)
		end
		b:ball(0, 1.7, -1.4, 1.7, 1.5, 1.2, BLACK)
		b:eyes(2, -1.85, 0.85, 0.72)
		b:grin(1.35, -1.95, 0.7)
		both(function(s)
			b:post(s * 0.4, 2.8, -1.4, 0.1, 0.9, BLACK, 0, s * -20)
			b:ball(s * 0.56, 3.25, -1.4, 0.3, 0.3, 0.3, YELLOW)
		end)
		b.look.height = 3.7
	end

	-- GEAR: an alarm clock that is late, and a light bulb with an idea
	function MAKE.clock(b)
		b:legs(1, 1.2, 0.3, STEEL, RED)
		b:disc(0, 2.6, 0, 3, 1.1, RED)
		b:disc(0, 2.6, -0.1, 2.5, 1.1, WHITE)
		for k = 0, 3 do
			local a = math.rad(k * 90)
			b:box(math.cos(a) * 1.05, 2.6 + math.sin(a) * 1.05, -0.68, 0.16, 0.16, 0.06, BLACK)
		end
		b:eyes(2.95, -0.7, 0.9, 0.75)
		b:box(-0.35, 2.3, -0.72, 0.9, 0.12, 0.06, BLACK, 0, 0, 20) -- the hands make a moustache
		b:box(0.35, 2.3, -0.72, 0.9, 0.12, 0.06, BLACK, 0, 0, -20)
		both(function(s) b:ball(s * 0.9, 4.2, 0, 1.2, 0.9, 1.1, GOLD, 0, 0, s * -30) end)
		b:post(0, 4.3, 0, 0.16, 0.9, STEEL)
		b:ball(0, 4.8, 0, 0.5, 0.4, 0.5, STEEL)
		b:arms(2.6, 2.9, 0.22, 1, STEEL, WHITE, 60)
		b.look.height = 5
	end
	function MAKE.bulb(b)
		b:legs(0.9, 0.9, 0.28, GREY, GREEN)
		b:post(0, 1.3, 0, 1.1, 0.9, STEEL)
		b:post(0, 1.15, 0, 1.2, 0.14, GREY)
		b:post(0, 1.5, 0, 1.2, 0.14, GREY)
		b:ball(0, 3.1, 0, 2.7, 2.9, 2.6, rgb(255, 240, 150))
		b:eyes(3.3, -1.2, 0.95, 0.8)
		b:grin(2.45, -1.2, 0.9)
		b:joint("spin", 0, 4.9, 0)
		for k = 0, 5 do
			local a = math.rad(k * 60)
			b:box(math.cos(a) * 1.3, 4.7, math.sin(a) * 1.3, 0.5, 0.14, 0.14, YELLOW, 0, -k * 60, 30, "Neon")
		end
		b:joint("body", 0, 1.6, 0)
		b:arms(2.4, 2.4, 0.22, 1, GREY, WHITE, 60)
		b.look.height = 4.9
	end

	-- DINO: a dodo with a surfboard, and a mammoth who just washed his hair
	function MAKE.dodo(b)
		local down = rgb(150, 170, 200)
		b:legs(1, 1, 0.3, YELLOW, YELLOW)
		b:ball(0, 2.2, 0.2, 2.4, 2.1, 2.7, down)
		b:ball(0, 2, -0.3, 1.9, 1.7, 1.9, WHITE)
		b:post(0, 3.2, -0.7, 0.8, 1.4, down, 14)
		b:ball(0, 4.1, -0.9, 1.4, 1.3, 1.4, down)
		b:ball(0, 3.85, -1.8, 0.6, 0.55, 1.2, YELLOW)
		b:ball(0, 3.65, -2.3, 0.5, 0.6, 0.4, ORANGE)
		b:eyes(4.4, -1.4, 0.8, 0.62)
		for k = -1, 1 do
			b:ball(k * 0.25, 4.9, -0.8, 0.3, 0.8, 0.3, PINK, 0, 0, k * -24)
			b:ball(k * 0.4, 2.8, 1.5, 0.5, 1, 0.5, WHITE, 30, 0, k * -20)
		end
		b:arms(2.6, 2.2, 0.4, 0.8, down, down, 40)
		onArm(b, 1, function()
			b:ball(1.95, 2.6, 0.2, 0.3, 4.2, 1.1, ORANGE)
			b:ball(1.98, 2.6, 0.2, 0.3, 4, 0.4, WHITE)
		end)
		b.look.height = 5.2
	end
	function MAKE.mammoth(b)
		local fur = rgb(140, 84, 52)
		b:legs(1.1, 1.7, 0.8, fur, GREY)
		b:ball(0, 2.4, 0.4, 3.2, 2.7, 3.2, fur)
		b:ball(0, 3.6, -0.8, 2.3, 2.2, 2, fur)
		b:ball(0, 2.7, -1.8, 0.8, 1.2, 0.8, fur)
		b:ball(0, 1.9, -2.1, 0.65, 1.2, 0.65, fur, -20)
		both(function(s)
			b:ball(s * 0.65, 2.4, -1.9, 0.35, 0.4, 1.2, WHITE, 30)
			b:ball(s * 1.35, 3.6, -0.5, 0.35, 1.2, 0.9, rgb(166, 104, 66), 0, 0, s * 14)
		end)
		b:eyes(3.8, -1.65, 1, 0.7)
		b:ball(0, 4.85, -0.7, 2, 1, 1.7, WHITE) -- foam
		b:ball(0.6, 5.25, -0.6, 0.9, 0.7, 0.8, WHITE)
		b:ball(-0.6, 5.2, -0.8, 0.8, 0.7, 0.8, WHITE)
		b:ball(1.2, 5.6, -0.4, 0.4, 0.4, 0.4, SKY)
		b:ball(0, 5.65, -0.9, 0.6, 0.34, 0.5, YELLOW) -- and a rubber duck
		b:ball(0, 5.95, -1.05, 0.36, 0.34, 0.34, YELLOW)
		b.look.height = 6.1
	end

	-- CLOUD: a cloud in rain boots, and a balloon dog
	function MAKE.cloud(b)
		b:legs(1.2, 1.2, 0.34, SKY, YELLOW)
		b:ball(0, 2.6, 0, 2.7, 2.1, 2, WHITE)
		both(function(s) b:ball(s * 1.25, 2.4, 0.1, 1.7, 1.5, 1.6, rgb(232, 242, 255)) end)
		b:ball(-0.5, 3.6, 0, 1.6, 1.4, 1.5, WHITE)
		b:ball(0.7, 3.4, 0.1, 1.3, 1.2, 1.3, rgb(232, 242, 255))
		b:eyes(2.95, -0.95, 1, 0.78)
		b:grin(2.1, -0.98, 0.9)
		both(function(s) b:ball(s * 1, 2.4, -0.95, 0.5, 0.3, 0.2, PINK) end)
		b:box(0, 4.35, 0, 1.3, 0.16, 0.5, RED, 0, 0, 0) -- a small rainbow for a hat
		b:box(0, 4.5, 0, 1, 0.16, 0.5, YELLOW)
		b:box(0, 4.65, 0, 0.7, 0.16, 0.5, BLUE)
		b:arms(2.4, 3.6, 0.24, 0.8, SKY, WHITE, 60)
		b.look.height = 4.8
	end
	function MAKE.balloon(b)
		local red = rgb(255, 84, 110)
		for _, z in { -0.8, 1.2 } do
			both(function(s)
				b:joint((if z < 0 then "arm" else "leg") .. (if s < 0 then "L" else "R"), s * 0.45, 1.8, z)
				b:ball(s * 0.45, 1, z, 0.75, 1.9, 0.75, red)
			end)
		end
		b:joint("body", 0, 1.8, 0)
		b:ball(0, 2.2, 0.2, 0.95, 0.95, 2.4, red)
		b:ball(0, 2.9, -1, 0.8, 1.6, 0.8, red, 14)
		b:ball(0, 3.7, -1.9, 0.85, 0.85, 1.6, red)
		b:ball(0, 3.7, -2.75, 0.3, 0.3, 0.3, BLACK)
		both(function(s) b:ball(s * 0.4, 4.4, -1.1, 0.6, 1.5, 0.6, red, 0, 0, s * -14) end)
		b:ball(0, 3, 1.5, 0.5, 1.7, 0.5, red, -20)
		b:ball(0, 3.95, 1.8, 0.35, 0.35, 0.35, WHITE)
		b:eyes(4.1, -1.75, 0.7, 0.6)
		b:ball(0.25, 3.95, -2.2, 0.16, 0.16, 0.5, WHITE)
		b.look.height = 5.1
	end

	-- CITY: a taxi that stands up to see farther
	function MAKE.taxi(b)
		b:legs(1.1, 1.3, 0.36, BLACK, WHITE)
		b:box(0, 2.6, 0, 2.5, 3, 1.3, YELLOW)
		b:box(0, 3.4, -0.68, 2, 0.95, 0.12, rgb(70, 90, 120))
		for k = -3, 3 do
			b:box(k * 0.34, 2.5, -0.68, 0.34, 0.3, 0.1, if k % 2 == 0 then BLACK else WHITE)
		end
		both(function(s)
			b:disc(s * 0.9, 1.75, -0.7, 0.55, 0.16, WHITE, "Neon")
			b:wheel(s * 1.35, 3.4, 0.1, 1, 0.3, BLACK)
			b:wheel(s * 1.35, 1.7, 0.1, 1, 0.3, BLACK)
		end)
		b:eyes(3.45, -0.78, 0.95, 0.78)
		b:grin(1.9, -0.72, 0.9)
		b:box(0, 4.4, 0, 1.4, 0.6, 0.7, WHITE)
		b:box(0, 4.4, -0.38, 1.1, 0.26, 0.06, BLACK)
		b:arms(2.6, 2.6, 0.26, 1, BLACK, WHITE, 50)
		b.look.height = 4.8
	end

	-- PIRATE: a chest that eats coins, a one-eyed parrot, a cannon, an anchor on holiday
	function MAKE.chest(b)
		b:legs(0.9, 1.4, 0.4, WOOD, BLACK)
		b:box(0, 1.7, 0, 2.9, 1.5, 2, WOOD)
		b:box(0, 2.48, 0, 2.6, 0.2, 1.8, GOLD, 0, 0, 0, "Foil")
		b:ball(-0.6, 2.6, -0.4, 0.6, 0.5, 0.6, YELLOW)
		b:ball(0.7, 2.6, -0.3, 0.5, 0.4, 0.5, RED)
		b:joint("head", 0, 2.5, 1)
		b:add("Cylinder", 0, 3.2, 0.35, 2.9, 1.9, 1.9, BROWN, -24, 0, 0)
		both(function(s) b:add("Cylinder", s * 1, 3.2, 0.35, 0.35, 2, 2, GOLD, -24, 0, 0) end)
		b:eyes(3.6, -0.6, 1.1, 0.85)
		for k = -2, 2 do
			b:box(k * 0.5, 2.75, -0.62, 0.28, 0.4, 0.2, WHITE, 0, 0, 0)
		end
		b:joint("body", 0, 1.6, 0)
		b:box(0, 1.9, -1.05, 0.6, 0.7, 0.2, GOLD)
		b:arms(1.9, 2.9, 0.3, 0.9, WOOD, WHITE, 50)
		b.look.height = 4.4
	end
	function MAKE.parrot(b)
		b:legs(1, 0.7, 0.24, GREY, WOOD)
		b:ball(0, 2.4, 0, 1.9, 2.5, 1.7, GREEN)
		b:ball(0, 2.2, -0.4, 1.3, 1.8, 1.2, YELLOW)
		b:ball(0, 3.8, -0.1, 1.7, 1.6, 1.6, RED)
		b:ball(0, 3.6, -1, 0.7, 0.9, 0.7, YELLOW)
		b:eyes(3.95, -0.7, 0.9, 0.68)
		b:ball(-0.45, 3.95, -1, 0.72, 0.72, 0.3, BLACK) -- the patch
		b:box(0, 4.2, -0.78, 1.5, 0.1, 0.3, BLACK, 0, 0, -12)
		b:box(0, 4.7, -0.1, 2.5, 0.7, 0.4, BLACK)
		b:box(0, 5, -0.1, 1.4, 0.5, 0.42, BLACK)
		b:ball(0, 4.8, -0.36, 0.45, 0.4, 0.12, WHITE)
		b:box(0, 1.2, 1.1, 0.7, 0.2, 1.8, BLUE, 30)
		b:arms(3, 1.8, 0.4, 1.2, GREEN, BLUE, 40)
		b.look.height = 5.4
	end
	function MAKE.cannon(b)
		both(function(s)
			b:wheel(s * 1.2, 0.9, 0.3, 1.8, 0.3, WOOD)
			b:wheel(s * 1.25, 0.9, 0.3, 0.5, 0.36, GOLD)
		end)
		b:box(0, 1, 0.5, 1.9, 0.5, 2.6, BROWN)
		b:add("Cylinder", 0, 2.1, -0.2, 3.6, 1.9, 1.9, rgb(62, 64, 84), 0, 90, 16)
		b:add("Cylinder", 0, 2.55, -1.9, 0.5, 2.2, 2.2, GOLD, 0, 90, 16)
		b:ball(0, 2.6, -2.1, 1.7, 1.7, 0.5, BLACK)
		both(function(s) b:ball(s * 0.36, 2.75, -2.35, 0.55, 0.65, 0.2, YELLOW, 0, 0, 0, "Neon") end)
		b:eyes(3.5, -0.9, 0.9, 0.7)
		b:joint("flame", 0, 2.6, 1.7)
		b:post(0, 2.8, 1.6, 0.12, 0.8, WHITE, -20)
		b:ball(0, 3.3, 1.5, 0.45, 0.6, 0.45, ORANGE, 0, 0, 0, "Neon")
		b.look.height = 4
	end
	function MAKE.anchor(b)
		b:legs(0.9, 0.9, 0.3, STEEL, ORANGE)
		b:post(0, 2.7, 0, 0.8, 3, rgb(84, 104, 136))
		b:box(0, 3.6, 0, 2.6, 0.5, 0.6, rgb(84, 104, 136))
		for k = 0, 8 do
			local a = math.rad(200 + k * 17.5)
			b:ball(math.cos(a) * 1.7, 2.7 + math.sin(a) * 1.5, 0, 0.85, 0.85, 0.7, rgb(84, 104, 136))
		end
		for k = 0, 7 do
			local a = math.rad(k * 45)
			b:ball(math.cos(a) * 0.5, 4.75 + math.sin(a) * 0.5, 0, 0.4, 0.4, 0.4, GOLD)
		end
		b:ball(0, 2.9, -0.1, 1.5, 1.4, 1, rgb(84, 104, 136))
		both(function(s) b:box(s * 0.42, 3.05, -0.66, 0.75, 0.5, 0.14, BLACK) end) -- sunglasses
		b:box(0, 3.18, -0.66, 1.6, 0.14, 0.12, BLACK)
		b:grin(2.35, -0.55, 0.9)
		b:ball(0, 1.9, 0, 1.4, 0.3, 1.4, GREEN)
		b.look.height = 5.5
	end

	-- PIZZA: fries with a hairdo
	function MAKE.fries(b)
		b:legs(1, 1.1, 0.34, YELLOW, WHITE)
		b:box(0, 2.1, 0, 2.3, 2, 1.3, RED)
		b:box(0, 1.5, -0.02, 2.34, 0.35, 1.34, WHITE)
		for k = -3, 3 do
			b:box(k * 0.32, 3.6 + (k % 3) * 0.25, if k % 2 == 0 then 0.25 else -0.2, 0.3, 1.7, 0.3, if k % 2 == 0 then YELLOW else rgb(255, 204, 40), 0, 0, k * -4)
		end
		b:eyes(2.6, -0.7, 0.95, 0.8)
		b:grin(1.95, -0.7, 0.9)
		b:arms(2.2, 2.3, 0.28, 1, YELLOW, WHITE, 50)
		onArm(b, 1, function() -- ketchup
			b:post(2.1, 1.7, -0.4, 0.6, 0.9, RED)
			b:post(2.1, 2.3, -0.4, 0.22, 0.4, WHITE)
		end)
		b.look.height = 5
	end

	-- SAKURA: a sushi samurai, a koi in a bowl, a lantern on tiptoe
	function MAKE.sushi(b)
		b:legs(0.9, 1.2, 0.34, WHITE, WOOD)
		b:ball(0, 1.9, 0, 2.9, 1.8, 2.2, WHITE)
		b:ball(0, 2.75, 0, 3.3, 1, 2.4, rgb(255, 128, 92))
		for k = -1, 1 do
			b:box(k * 0.85, 3.05, -0.1, 0.16, 0.5, 2, rgb(255, 200, 176), 0, 0, 24)
		end
		b:box(0, 2.3, 0, 0.7, 2.06, 2.5, rgb(34, 56, 46))
		b:eyes(2.05, -1.05, 1, 0.75)
		b:grin(1.4, -1.05, 0.8)
		b:box(0, 3.5, 0, 0.9, 0.5, 0.9, BLACK) -- a top knot
		b:ball(0, 3.95, 0.1, 0.7, 0.6, 0.7, BLACK)
		b:arms(1.9, 2.8, 0.28, 0.9, WHITE, WHITE, 50)
		onArm(b, 1, function() -- a chopstick for a sword
			b:post(2.2, 2.6, -0.5, 0.16, 3.2, WOOD, 20, -14)
			b:box(2.05, 1.6, -0.2, 0.6, 0.12, 0.4, GOLD)
		end)
		b.look.height = 4.4
	end
	function MAKE.koi(b)
		b:legs(0.9, 1.3, 0.4, BLUE, PINK)
		b:post(0, 1.7, 0, 2.9, 1.7, WHITE)
		b:post(0, 1.7, 0, 2.96, 0.5, BLUE)
		b:post(0, 2.6, 0, 3.1, 0.24, BLUE)
		b:post(0, 2.62, 0, 2.7, 0.24, SKY)
		b:ball(0, 3.6, -0.1, 1.7, 2.3, 1.6, WHITE)
		b:ball(0.2, 4.2, -0.1, 1.5, 1.3, 1.5, ORANGE)
		b:ball(-0.6, 3.2, 0.1, 0.8, 0.9, 1.2, RED)
		b:eyes(4.1, -0.8, 0.95, 0.7)
		b:ball(0, 3.5, -0.95, 0.6, 0.4, 0.4, PINK)
		both(function(s)
			b:post(s * 0.5, 3.2, -0.95, 0.1, 0.6, ORANGE, 0, s * 26)
			b:ball(s * 1, 3.5, 0, 0.9, 0.2, 0.7, ORANGE, 0, 0, s * -24)
		end)
		b:ball(1.2, 3, -0.7, 0.4, 0.5, 0.4, SKY)
		b.look.height = 4.9
	end
	function MAKE.lantern(b)
		b:legs(1.3, 0.7, 0.2, BLACK, RED)
		b:ball(0, 2.8, 0, 2.5, 2.5, 2.5, RED)
		b:post(0, 1.6, 0, 1.4, 0.3, BLACK)
		b:post(0, 4.05, 0, 1.4, 0.3, BLACK)
		for _, y in { 2.2, 3.4 } do
			b:post(0, y, 0, 2.36, 0.12, GOLD)
		end
		b:eyes(3.05, -1.12, 0.95, 0.78)
		b:grin(2.35, -1.16, 0.9)
		b:post(0, 4.5, 0, 0.1, 0.7, GOLD)
		both(function(s) b:post(s * 0.4, 1.2, 0, 0.16, 0.7, GOLD) end)
		b:arms(2.8, 2.5, 0.2, 1, BLACK, WHITE, 60)
		onArm(b, -1, function() -- a paper fan
			b:ball(-2.4, 2.6, -0.2, 1.5, 1.2, 0.12, PINK, 0, 0, 20)
		end)
		b.look.height = 5
	end

	-- ROBOT: a vacuum cleaner with a nose, and a battery that never sits still
	function MAKE.vacuum(b)
		both(function(s) b:wheel(s * 1.1, 0.6, 0.8, 1.2, 0.3, BLACK) end)
		b:wheel(0, 0.3, -0.9, 0.6, 0.5, BLACK)
		b:ball(0, 1.7, 0.2, 2.5, 2.3, 3, PURPLE)
		b:ball(0, 2.2, 0.8, 2, 1.7, 1.7, SKY)
		b:eyes(2.7, -0.75, 1, 0.8)
		for k = 0, 6 do -- the hose is his nose
			b:ball(0, 1.8 - k * 0.19, -1.35 - k * 0.22, 0.55, 0.55, 0.5, if k % 2 == 0 then GREY else STEEL)
		end
		b:box(0, 0.5, -2.9, 1.8, 0.4, 0.8, RED)
		b:joint("spin", 0, 3.4, 0.6)
		b:box(0, 3.4, 0.6, 1.5, 0.12, 0.3, YELLOW)
		b:joint("body", 0, 1.6, 0)
		b:post(0, 3.2, 0.6, 0.2, 0.5, GREY)
		b.look.height = 3.8
	end
	function MAKE.battery(b)
		b:legs(1, 0.9, 0.32, STEEL, YELLOW)
		b:post(0, 1.8, 0, 1.9, 1.5, BLACK)
		b:post(0, 3.1, 0, 1.9, 1.4, GREEN)
		b:post(0, 3.95, 0, 1.5, 0.3, STEEL)
		b:post(0, 4.25, 0, 0.8, 0.4, STEEL)
		b:eyes(3.3, -0.85, 0.9, 0.75)
		b:grin(2.5, -0.95, 0.9)
		b:box(0.12, 1.85, -0.96, 0.35, 0.7, 0.1, YELLOW, 0, 0, -26, "Neon")
		b:box(-0.12, 1.45, -0.96, 0.35, 0.7, 0.1, YELLOW, 0, 0, -26, "Neon")
		b:arms(2.6, 1.9, 0.26, 1.2, STEEL, WHITE, 100)
		both(function(s)
			onArm(b, s, function()
				b:box(s * 2.4, 3.1, 0, 0.16, 0.7, 0.16, YELLOW, 0, 0, s * 30, "Neon")
			end)
		end)
		b.look.height = 4.6
	end

	-- HONEY: a pot of honey with a bee for a hat
	function MAKE.honeypot(b)
		b:legs(0.9, 1.1, 0.34, BROWN, YELLOW)
		b:ball(0, 2.1, 0, 2.8, 2.4, 2.6, rgb(214, 124, 60))
		b:post(0, 3.15, 0, 2.2, 0.5, rgb(190, 104, 46))
		b:post(0, 3.45, 0, 2, 0.2, GOLD)
		for _, drip in { { -0.7, 1.2 }, { 0.1, 0.8 }, { 0.75, 1.4 } } do
			b:ball(drip[1], 3.1, -0.95, 0.5, drip[2], 0.4, GOLD)
		end
		b:eyes(2.35, -1.2, 0.95, 0.75)
		b:grin(1.6, -1.2, 0.9)
		b:joint("spin", 0, 4.4, 0)
		b:ball(0, 4.4, 0, 0.9, 0.8, 1.2, YELLOW)
		b:ball(0, 4.4, 0.1, 0.94, 0.84, 0.3, BLACK)
		both(function(s) b:ball(s * 0.6, 4.8, 0, 0.9, 0.1, 0.5, WHITE, 0, 0, s * 20) end)
		b:joint("body", 0, 1.6, 0)
		b:arms(2.1, 2.7, 0.26, 0.9, BROWN, WHITE, 50)
		onArm(b, 1, function() -- a honey spoon
			b:post(2.2, 2.2, -0.3, 0.16, 1.8, WOOD, 0, -10)
			b:ball(2.35, 3.2, -0.3, 0.7, 0.9, 0.7, WOOD)
		end)
		b.look.height = 5
	end

	-- MAGIC: a wizard lizard, a potion with bubbles, a rabbit who pulls out the magician
	function MAKE.wizard(b)
		local skin = rgb(96, 200, 150)
		b:legs(0.8, 1, 0.36, skin, PURPLE)
		b:post(0, 1.6, 0, 2.1, 1.8, PURPLE)
		b:post(0, 0.95, 0, 2.4, 0.5, PURPLE)
		b:ball(0, 3.1, -0.1, 1.9, 1.5, 1.8, skin)
		b:ball(0, 2.8, -0.9, 1.4, 0.8, 0.9, skin)
		b:eyes(3.55, -0.65, 1.1, 0.75)
		b:grin(2.7, -1.32, 0.8)
		b:post(0, 3.85, 0, 2.9, 0.16, BLUE)
		for k, wide in { 1.7, 1.35, 1, 0.65, 0.35 } do
			b:post(k * 0.05, 3.75 + k * 0.42, 0, wide, 0.5, BLUE, 0, k * -4)
		end
		star(b, 0, 4.4, -0.85, 0.6, YELLOW)
		b:ball(0, 0.9, 1.6, 0.6, 0.5, 2, skin)
		b:arms(2.2, 2.1, 0.36, 1, PURPLE, skin, 50)
		onArm(b, 1, function()
			b:post(2.1, 2.2, -0.4, 0.18, 3, WOOD)
			b:ball(2.1, 3.9, -0.4, 0.8, 0.8, 0.8, PINK, 0, 0, 0, "Neon")
		end)
		b.look.height = 6
	end
	function MAKE.potion(b)
		b:legs(0.9, 1.1, 0.3, GREEN, PURPLE)
		b:ball(0, 2.3, 0, 2.8, 2.6, 2.6, rgb(120, 232, 150))
		b:ball(0, 2, 0, 2.84, 1.9, 2.64, rgb(64, 206, 110))
		b:post(0, 3.8, 0, 1, 1, rgb(190, 246, 210))
		b:post(0, 4.3, 0, 1.3, 0.24, rgb(190, 246, 210))
		b:post(0, 4.65, 0, 0.9, 0.5, WOOD)
		b:eyes(2.6, -1.2, 0.95, 0.78)
		b:grin(1.8, -1.24, 0.9)
		for _, at in { { 0.9, 5, 0, 0.45 }, { -0.7, 5.3, 0.2, 0.6 }, { 0.2, 5.7, 0, 0.35 } } do
			b:ball(at[1], at[2], at[3], at[4], at[4], at[4], rgb(190, 246, 210))
		end
		b:arms(2.2, 2.7, 0.24, 1, GREEN, WHITE, 60)
		b.look.height = 5.8
	end
	function MAKE.rabbit(b)
		b:post(0, 0.2, 0, 3, 0.2, BLACK)
		b:post(0, 1.2, 0, 2.1, 2, BLACK)
		b:post(0, 0.55, 0, 2.16, 0.45, RED)
		b:post(0, 2.2, 0, 2.3, 0.2, rgb(60, 58, 76))
		b:ball(0, 2.7, 0, 1.6, 1.8, 1.4, WHITE)
		b:ball(0, 3.8, -0.1, 1.7, 1.5, 1.5, WHITE)
		b:eyes(4, -0.75, 0.85, 0.68)
		b:ball(0, 3.65, -0.9, 0.3, 0.24, 0.2, PINK)
		b:box(0, 3.3, -0.82, 0.36, 0.34, 0.1, WHITE)
		both(function(s)
			b:ball(s * 0.45, 5.3, 0, 0.55, 2.1, 0.4, WHITE, 0, 0, s * -10)
			b:ball(s * 0.45, 5.3, -0.12, 0.3, 1.6, 0.3, PINK, 0, 0, s * -10)
		end)
		b:box(0, 2.95, -0.75, 1, 0.4, 0.2, RED)
		b:arms(2.8, 1.5, 0.34, 1, WHITE, WHITE, 60)
		onArm(b, 1, function()
			b:post(1.7, 2.9, -0.4, 0.14, 1.7, BLACK, 0, -30)
			b:ball(2.1, 3.65, -0.4, 0.26, 0.26, 0.26, WHITE)
		end)
		b.look.height = 6.3
	end

	-- STORM: a tornado in a tutu of wind, and an eel that charges your phone
	function MAKE.tornado(b)
		b:joint("spin", 0, 2, 0)
		for k, wide in { 0.7, 1.1, 1.5, 2, 2.5, 3 } do
			b:post(math.sin(k * 1.3) * 0.16, k * 0.62 - 0.2, math.cos(k * 1.3) * 0.16, wide, 0.5, if k % 2 == 0 then rgb(170, 186, 210) else rgb(210, 222, 240))
			b:box(wide * 0.5, k * 0.62 - 0.2, 0, 0.5, 0.2, 0.2, WHITE)
		end
		b:joint("body", 0, 1.6, 0)
		b:ball(0, 4.3, 0, 3.4, 1.4, 3.2, rgb(210, 222, 240))
		b:eyes(3.6, -1.4, 1, 0.85)
		b:grin(2.75, -1.2, 0.9)
		b:box(1.5, 4.9, 0.3, 0.7, 0.9, 0.7, RED, 20, 10, 30) -- it took a house and a tree
		b:add("Wedge", 1.6, 5.5, 0.3, 0.8, 0.5, 0.8, BROWN, 0, 30, 20)
		b:post(-1.3, 5.1, 0, 0.24, 0.8, WOOD, 0, 30)
		b:ball(-1.6, 5.6, 0, 0.9, 0.9, 0.9, GREEN)
		b.look.height = 6
	end
	function MAKE.eel(b)
		local skin = rgb(70, 90, 190)
		for k = 0, 8 do
			b:ball(math.sin(k * 0.9) * 0.7, 0.5 + math.max(0, k - 4) * 0.75, 1.8 - math.min(k, 5) * 0.4, 1.3, 1.2, 1.2, if k % 3 == 0 then YELLOW else skin)
		end
		b:ball(0.5, 4.2, -0.4, 1.8, 1.5, 1.8, skin)
		b:eyes(4.5, -1.1, 1, 0.75)
		b:grin(3.8, -1.25, 1)
		b:box(0.5, 5.1, -0.2, 0.2, 0.9, 1.2, YELLOW, -14)
		both(function(s)
			b:box(0.5 + s * 1.4, 4.9, 0, 0.3, 0.8, 0.14, YELLOW, 0, 0, s * -26, "Neon")
			b:box(0.5 + s * 1.65, 4.3, 0, 0.3, 0.8, 0.14, YELLOW, 0, 0, s * -26, "Neon")
		end)
		b:box(1.3, 0.12, -0.9, 0.8, 0.2, 1.4, BLACK, 0, 20) -- the phone
		b:box(1.3, 0.24, -0.9, 0.65, 0.05, 1.2, SKY, 0, 20, 0, "Neon")
		b.look.height = 5.6
	end

	-- HUSATRON: his drummer, and his golden bat with a crown
	function MAKE.drummer(b)
		b:legs(0.9, 1, 0.4, WOOD, RED)
		b:post(0, 2.7, 0, 1.7, 3, rgb(196, 140, 84))
		b:post(0, 4.25, 0, 1.76, 0.2, rgb(244, 214, 164))
		b:eyes(3.6, -0.78, 0.8, 0.75)
		b:grin(2.95, -0.84, 0.8)
		b:post(0, 1.7, -1.4, 1.8, 1, RED)
		b:post(0, 2.2, -1.4, 1.9, 0.14, GOLD)
		b:post(0, 1.25, -1.4, 1.9, 0.14, GOLD)
		b:post(0, 2.3, -1.4, 1.7, 0.1, WHITE)
		b:arms(3, 1.7, 0.3, 1.1, WOOD, WOOD, 60)
		both(function(s)
			onArm(b, s, function()
				b:post(s * 1.5, 2.7, -0.8, 0.14, 1.7, rgb(244, 214, 164), 60, s * 10)
				b:ball(s * 1.4, 2.95, -1.55, 0.3, 0.3, 0.3, WHITE)
			end)
		end)
		for k = -1, 1 do -- three leaves
			b:ball(k * 0.4, 4.75, 0, 0.4, 0.9, 0.3, GREEN, 0, 0, k * -30)
		end
		b.look.height = 5.2
	end
	function MAKE.goldbat(b)
		b:legs(0.9, 0.8, 0.28, GOLD, RED)
		b:post(0, 1.3, 0, 0.7, 1, ORANGE)
		b:post(0, 2.2, 0, 1.1, 1.2, GOLD, 0, 0, "Foil")
		b:post(0, 3.6, 0, 1.6, 2, GOLD, 0, 0, "Foil")
		b:ball(0, 4.6, 0, 1.6, 1.1, 1.6, GOLD, 0, 0, 0, "Foil")
		b:eyes(3.9, -0.75, 0.8, 0.76)
		b:grin(3.1, -0.8, 0.8)
		b:post(0, 5.2, 0, 1.3, 0.4, YELLOW)
		for k = 0, 4 do
			local a = math.rad(k * 72 + 54)
			b:box(math.cos(a) * 0.55, 5.6, math.sin(a) * 0.55, 0.3, 0.6, 0.3, YELLOW)
			b:ball(math.cos(a) * 0.55, 6, math.sin(a) * 0.55, 0.26, 0.26, 0.26, if k % 2 == 0 then RED else SKY)
		end
		b:box(0, 2.9, 0.95, 2.2, 3, 0.16, RED, -8) -- a royal cape
		b:box(0, 4.35, 0.8, 2.1, 0.4, 0.4, WHITE)
		b:arms(2.7, 1.3, 0.28, 1.2, GOLD, WHITE, 60)
		b.look.height = 6.2
	end
	-- The limited one: a purple crystal in pieces, held together by a chain
	function MAKE.supremo(b)
		local VIOLET, DARK, LILAC, GLOW = rgb(150, 60, 235), rgb(44, 26, 66), rgb(238, 160, 255), rgb(255, 130, 250)
		both(function(s)
			b.group = if s < 0 then "legL" else "legR"
			b.look.joints[b.group] = Vector3.new(s * 0.55, 1.5, 0)
			b:box(s * 0.55, 0.95, 0, 0.5, 1.1, 0.5, VIOLET, 0, 45, 0)
			b:box(s * 0.6, 0.3, -0.2, 0.9, 0.6, 1.3, DARK)
			b.group = "body"
			for k = 0, 2 do -- shards sticking out behind
				b:box(s * (1.15 + k * 0.2), 2.6 + k * 0.95, 0.45, 0.5, 1.7, 0.4, if k == 1 then DARK else LILAC, 0, 20, s * (-58 + k * 22))
			end
			b:box(s * 0.75, 5.6, 0.1, 0.4, 1.2, 0.4, LILAC, 0, 45, s * -20)
		end)
		b:box(0, 2.1, 0, 1.3, 1.2, 1.3, VIOLET, 0, 45, 0)
		b:box(0, 3.7, 0, 1.9, 2.3, 1.9, VIOLET, 0, 45, 0)
		b:box(0, 3.7, 0, 1.96, 0.24, 1.96, GLOW, 0, 45, 0, "Neon")
		b:box(0, 5.1, 0, 1.4, 0.8, 1.4, LILAC, 0, 45, 0)
		b:box(0, 6, 0, 0.7, 1.4, 0.7, GLOW, 0, 45, 0, "Neon")
		for k = -2, 2 do -- the chain across its chest
			b:ball(k * 0.42, 2.75 - math.abs(k) * -0.12, -1.02, 0.4, 0.3, 0.24, DARK)
		end
		b:eyes(4.15, -1.15, 1, 0.86)
		b:grin(3.25, -1.32, 0.9)
		b:arms(3.2, 2.5, 0.3, 1.2, DARK, LILAC, 44)
		b.look.height = 6.7
	end
	-- What crosses the road between two valleys. It drives toward -X.
	function MAKE.lorry(b)
		b:box(0.62, 1.32, 0, 2.7, 1.75, 1.7, WHITE)
		b:box(0.62, 1.32, 0, 2.76, 0.42, 1.76, RED)
		b:box(0.62, 2.26, 0, 2.74, 0.14, 1.74, rgb(208, 212, 222))
		b:box(-1.4, 1.05, 0, 1.15, 1.3, 1.6, RED)
		b:box(-1.66, 1.38, 0, 0.7, 0.5, 1.64, rgb(70, 90, 120))
		b:box(-2, 0.62, 0, 0.12, 0.26, 1.64, STEEL)
		b:box(0, 0.42, 0, 3.9, 0.22, 1.5, rgb(46, 50, 62))
		for _, z in { -0.6, 0.6 } do
			b:box(-1.99, 0.88, z, 0.1, 0.24, 0.28, YELLOW, 0, 0, 0, "Neon")
		end
		for _, x in { -1.35, 0.7, 1.5 } do
			for _, z in { -0.78, 0.78 } do
				b:disc(x, 0.36, z, 0.72, 0.22, BLACK)
				b:disc(x, 0.36, z * 1.06, 0.34, 0.22, STEEL)
			end
		end
		b.look.height = 2.4
	end
	-- The V.I.P pass
	function MAKE.vip(b)
		b:box(0, 1, 0, 3, 0.9, 0.7, GOLD)
		for k = -1, 1 do
			b:box(k * 1.1, 1.9, 0, 0.75, 1.3, 0.6, GOLD, 0, 0, k * -9)
			b:ball(k * 1.24, 2.75, 0, 0.6, 0.6, 0.6, if k == 0 then RED else SKY)
		end
		b:ball(0, 1, -0.4, 0.55, 0.55, 0.3, PURPLE)
		b.look.height = 3.1
	end
	-- The first visit: a dark egg of bricks with energy in it, and who lives inside
	local ROCK, ROCK2, ROCK3 = rgb(52, 48, 78), rgb(66, 60, 98), rgb(38, 35, 60)
	local ICE, GLOW, VIOLET = rgb(196, 250, 255), rgb(44, 200, 255), rgb(150, 92, 255)
	local CREAM, SAND = rgb(255, 240, 206), rgb(255, 196, 72)
	-- A flame of glowing bricks, each smaller than the one below, leaning over
	local function flame(b, x, y, z, wide, tall, lean, deep)
		local steps = 4
		for i = 0, steps - 1 do
			local t = i / steps
			local w = wide * (1 - t * 0.78)
			b:add("Block", x + lean * t * t * tall, y + tall * (t + 0.5 / steps), z, w, tall / steps + 0.05, deep * (1 - t * 0.6), if i == 0 then VIOLET elseif i == 1 then GLOW else ICE, 0, 0, -lean * t * 38, "Neon")
		end
	end
	-- A crack that zigzags: points are { across, up }
	local function crack(b, points: { { number } }, z: number, thick: number, color: Color3)
		for i = 2, #points do
			local a, c = points[i - 1], points[i]
			local dx, dy = c[1] - a[1], c[2] - a[2]
			local long = math.sqrt(dx * dx + dy * dy)
			b:add("Block", (a[1] + c[1]) / 2, (a[2] + c[2]) / 2, z, long + thick * 0.6, thick * (1.25 - i * 0.12), 0.16, color, 0, 0, math.deg(math.atan2(dy, dx)), "Neon")
		end
	end
	function MAKE.firstegg(b)
		local ROWS = { 2.7, 3.9, 4.6, 4.9, 4.8, 4.4, 3.7, 2.8, 1.7 }
		local H = 0.74
		for i, wide in ROWS do
			local y = (i - 0.5) * H
			local color = if i % 3 == 0 then ROCK2 elseif i % 3 == 1 then ROCK else ROCK3
			b:add("Block", 0, y, 0, wide, H, wide * 0.72, color)
			b:add("Block", 0, y, 0, wide * 0.72, H, wide, color)
			b:add("Block", 0, y, 0, wide * 0.88, H, wide * 0.88, color)
			-- Studs on every ledge
			local above = ROWS[i + 1] or 0
			if above < wide then
				local r = (wide + above) / 4 + 0.02
				local count = math.floor(r * 5.4)
				for k = 0, count - 1 do
					local a = (k + 0.5) / count * math.pi * 2
					local out = r / math.max(math.abs(math.cos(a)), math.abs(math.sin(a)), (math.abs(math.cos(a)) + math.abs(math.sin(a))) * 0.62)
					b:post(math.cos(a) * out, y + H / 2 + 0.05, math.sin(a) * out, 0.27, 0.12, color:Lerp(WHITE, 0.09))
				end
			end
		end
		-- Bricks that stick out a bit
		for _, one: any in { { -1.5, 1.6, -2.32, 1, 0.6 }, { 1.45, 3.2, -2.36, 0.9, 0.7 }, { -1.2, 4.25, -2.15, 0.8, 0.5 }, { 0.9, 0.95, -2, 0.8, 0.5 } } do
			b:add("Block", one[1], one[2], one[3], one[4], one[5], 0.4, ROCK2:Lerp(WHITE, 0.07))
		end
		-- Always there: one big crack in front, and one on every other side
		crack(b, { { -0.5, 5.2 }, { 0.35, 4.3 }, { -0.35, 3.5 }, { 0.6, 2.5 }, { 0, 1.7 } }, -2.47, 0.3, GLOW)
		crack(b, { { 0.35, 4.3 }, { 1.05, 4.6 } }, -2.44, 0.22, ICE)
		crack(b, { { -0.35, 3.5 }, { -1.1, 3.1 }, { -1.3, 2.4 } }, -2.44, 0.22, ICE)
		for side = -1, 1, 2 do
			for i, one: any in { { 3.9, 0.5, 50 }, { 3.1, -0.3, -48 }, { 2.3, 0.3, 52 } } do
				b:add("Block", side * 2.46, one[1], one[2], 0.16, 1.15, 0.24, if i == 2 then ICE else GLOW, one[3], 0, 0, "Neon")
			end
		end
		crack(b, { { 0.6, 4.9 }, { -0.4, 3.9 }, { 0.5, 3 }, { -0.3, 1.9 } }, 2.47, 0.28, GLOW)
		-- The flames on top
		flame(b, 0, 6.3, 0, 1.25, 3.1, 0, 0.9)
		both(function(s)
			flame(b, s * 0.95, 5.9, 0, 0.95, 2.3, s * 0.35, 0.75)
			flame(b, s * 1.7, 5.1, 0, 0.75, 1.6, s * 0.6, 0.6)
		end)
		flame(b, 0, 5.9, 0.95, 0.8, 1.9, 0, 0.7)
		-- Little wings that flap
		for side = -1, 1, 2 do
			b:joint(if side < 0 then "armL" else "armR", side * 2.2, 3.7, 0.3)
			for k, feather: any in { { 0.55, 1.1, 1.3 }, { 1.15, 1.5, 1.9 }, { 1.75, 1.75, 1.7 }, { 2.35, 1.85, 1.2 } } do
				local x, top, long = side * (2.2 + feather[1]), 3.2 + feather[2], feather[3]
				b:add("Block", x, top - 0.25, 0.3, 0.62, 0.5, 0.5, SAND)
				b:add("Block", x, top - 0.5 - long / 2, 0.3, 0.56, long, 0.4, if k % 2 == 0 then CREAM else CREAM:Lerp(SAND, 0.25))
				b:add("Block", x, top - 0.5 - long - 0.1, 0.3, 0.42, 0.24, 0.34, GLOW, 0, 0, 0, "Neon")
				b:post(x, top + 0.05, 0.3, 0.27, 0.12, SAND:Lerp(WHITE, 0.25))
			end
		end
		-- More cracks, pushed out from inside while you're hatching it
		b:joint("crack", 0, 3, 0)
		crack(b, { { 0.6, 2.5 }, { 1.3, 2.1 }, { 1.2, 1.2 }, { 1.7, 0.9 } }, -2.52, 0.3, ICE)
		crack(b, { { -0.5, 5.2 }, { -1.3, 4.9 }, { -1.5, 4.1 }, { -2, 3.7 } }, -2.5, 0.28, ICE)
		crack(b, { { 0, 1.7 }, { -0.8, 1.2 }, { -0.7, 0.5 } }, -2.5, 0.28, ICE)
		crack(b, { { 1.05, 4.6 }, { 1.5, 3.9 }, { 2, 3.8 } }, -2.5, 0.26, ICE)
		-- The tail it draws through the sky
		b:joint("comet", 0, 3, 0)
		for i = 0, 5 do
			b:add("Block", 0, 8.6 + i * 2.6, 0, 3.4 - i * 0.55, 2.7, 3.4 - i * 0.55, if i < 2 then GLOW elseif i < 4 then VIOLET else VIOLET:Lerp(WHITE, 0.3), 0, i * 20, 0, "Neon", 0.25 + i * 0.1)
		end
		b.look.height = 7.2
		b.group = "body"
	end
	-- Who comes out of it: Jinglini Monkini, after Barath's own picture. He glows, and he juggles.
	function MAKE.jester(b)
		local FUR, FUR2 = rgb(206, 198, 196), rgb(232, 226, 222)
		local SKIN, TEAL, CORAL = rgb(66, 62, 112), rgb(122, 50, 222), rgb(240, 190, 40)
		local DEEP, RUBY, EYE, EYE2 = rgb(86, 32, 170), rgb(226, 34, 52), rgb(255, 150, 20), rgb(255, 214, 70)
		local function bell(x: number, y: number, z: number, size: number)
			b:ball(x, y, z, size, size, size, GOLD)
			b:post(x, y, z, size * 1.07, size * 0.14, rgb(226, 160, 30))
			b:ball(x, y - size * 0.3, z - size * 0.33, size * 0.24, size * 0.24, size * 0.2, BLACK)
		end
		-- Legs: puffy shorts, fur, a golden cuff with stones, and big feet with toes
		for side = -1, 1, 2 do
			b:joint(if side < 0 then "legL" else "legR", side * 0.72, 2, 0)
			b:post(side * 0.78, 1.1, 0.02, 0.62, 1.3, FUR2)
			for k = 0, 2 do -- tufts
				b:add("Block", side * (1.06 + k % 2 * 0.03), 1.45 - k * 0.32, -0.12, 0.2, 0.3, 0.42, FUR, 0, 0, side * 16)
			end
			b:post(side * 0.78, 0.58, 0.02, 0.92, 0.3, GOLD)
			for k = 0, 3 do
				local a = math.rad(k * 60 - 180)
				b:add("Block", side * 0.78 + math.cos(a) * 0.45, 0.58, math.sin(a) * 0.45, 0.17, 0.17, 0.17, TEAL, 0, 0, 45)
			end
			b:ball(side * 0.86, 0.24, -0.3, 0.95, 0.5, 1.5, SKIN)
			for k = -1, 1 do
				b:ball(side * 0.86 + k * 0.29, 0.2, -1, 0.32, 0.34, 0.46, SKIN)
			end
			b:ball(side * 0.82, 1.98, 0, 1.25, 1.2, 1.3, TEAL)
		end
		b.group = "body"
		-- The suit: one half of each color, diamonds down the middle, and a skirt of points with bells
		both(function(s)
			b:ball(s * 0.42, 2.85, 0, 1.6, 2.1, 1.55, TEAL)
			for k, y in { 3.35, 2.75, 2.15 } do
				b:add("Block", s * 0.62, y, -0.7 + math.abs(k - 2) * 0.07, 0.34, 0.34, 0.12, CORAL, 0, s * -28, 45)
			end
		end)
		for k = 0, 9 do
			local a = math.rad(k * 36 + 18)
			local x, z = math.cos(a), math.sin(a)
			b:add("Block", x * 0.95, 1.86, z * 0.88, 0.74, 0.74, 0.14, CORAL, 0, 90 - math.deg(a), 45)
			b:add("Block", x * 0.97, 1.92, z * 0.9, 0.62, 0.62, 0.16, if k % 2 == 0 then TEAL else DEEP, 0, 90 - math.deg(a), 45)
			b:add("Block", x * 1.04, 1.86, z * 0.97, 0.2, 0.2, 0.12, CORAL, 0, 90 - math.deg(a), 45)
			if k % 2 == 0 then
				bell(x * 1.06, 1.42, z * 1, 0.26)
			end
		end
		b:post(0, 2.22, 0, 1.98, 0.22, GOLD)
		b:disc(0, 2.22, -0.98, 0.5, 0.14, GOLD)
		b:add("Block", 0, 2.22, -1.06, 0.24, 0.24, 0.1, RUBY, 0, 0, 45)
		for k = 0, 2 do
			b:ball(0, 2.68 + k * 0.36, -0.86 + k * 0.04, 0.2, 0.2, 0.14, GOLD)
		end
		-- The ruffled collar, in two layers
		for layer = 0, 1 do
			for k = 0, 13 do
				local a = math.rad(k * 360 / 14 + layer * 13)
				local r = 1.22 - layer * 0.26
				b:ball(math.cos(a) * r, 3.78 + layer * 0.17 + (k % 2) * 0.07, math.sin(a) * r * 0.92, 0.58, 0.24, 0.5, if (k + layer) % 2 == 0 then WHITE else FUR2)
			end
		end
		-- Arms: striped puffs, fur, golden cuffs, and hands held out for the next ball
		for side = -1, 1, 2 do
			b:joint(if side < 0 then "armL" else "armR", side * 1.15, 3.4, 0)
			b:ball(side * 1.5, 3.2, 0, 1.3, 1.35, 1.3, TEAL)
			for k = -1, 1 do -- golden stripes
				b:add("Cylinder", side * (1.5 + k * 0.36), 3.2, 0, 0.17, 1.37 - math.abs(k) * 0.2, 1.37 - math.abs(k) * 0.2, CORAL)
			end
			b:post(side * 1.86, 2.6, -0.2, 0.5, 0.9, FUR2, 20, side * 18)
			b:ball(side * 1.95, 2.22, -0.32, 0.6, 0.6, 0.6, FUR2)
			b:add("Cylinder", side * 1.85, 2.3, -0.78, 1, 0.5, 0.5, FUR2, 0, 90, 0)
			b:add("Cylinder", side * 1.82, 2.32, -1.1, 0.28, 0.76, 0.76, GOLD, 0, 90, 0)
			for k = 0, 3 do
				local a = math.rad(k * 60)
				b:add("Block", side * 1.82 + math.cos(a) * 0.37, 2.32 + math.sin(a) * 0.37, -1.1, 0.15, 0.15, 0.15, TEAL, 0, 0, 45)
			end
			b:ball(side * 1.76, 2.36, -1.5, 0.62, 0.3, 0.62, SKIN)
			for k = -1, 1 do
				b:ball(side * 1.72 + k * 0.2, 2.44, -1.86, 0.18, 0.22, 0.42, SKIN, -20)
			end
			b:ball(side * 1.38, 2.48, -1.5, 0.36, 0.22, 0.2, SKIN, 0, 0, side * -30)
		end
		-- The tail curls up behind, with a bell on it
		b.group = "body"
		for k = 0, 11 do
			local a = math.rad(-95 + k * 25)
			local r = 1.05 - k * 0.035
			b:ball(0.9 + math.cos(a) * r, 2.5 + math.sin(a) * r, 1.15, 0.42, 0.42, 0.38, if k % 3 == 2 then FUR2 else FUR)
		end
		-- The head
		b:joint("nod", 0, 3.9, 0)
		b:ball(0, 5.05, 0, 2.5, 2.3, 2.1, FUR)
		for k = 0, 7 do -- a mane of tufts along the cheeks
			local a = math.rad(200 + k * 20)
			b:add("Block", math.cos(a) * 1.22, 5 + math.sin(a) * 1.1, -0.28, 0.36, 0.46, 0.34, if k % 2 == 0 then FUR2 else FUR, 0, 0, math.deg(a) + 45)
		end
		both(function(s)
			b:ball(s * 1.36, 5.2, 0.05, 0.86, 1.02, 0.4, FUR2)
			b:ball(s * 1.38, 5.2, -0.1, 0.56, 0.7, 0.3, SKIN)
			b:ball(s * 0.46, 5.38, -0.78, 1.1, 1.1, 0.66, SKIN)
			-- Eyes that glow like the egg did
			b:ball(s * 0.48, 5.38, -1.05, 0.82, 0.88, 0.34, rgb(40, 34, 70))
			b:ball(s * 0.48, 5.38, -1.13, 0.66, 0.72, 0.3, EYE, 0, 0, 0, "Neon")
			b:ball(s * 0.48, 5.38, -1.22, 0.44, 0.5, 0.2, EYE2, 0, 0, 0, "Neon")
			b:ball(s * 0.44, 5.36, -1.3, 0.2, 0.3, 0.12, BLACK)
			b:ball(s * 0.48 + 0.12, 5.52, -1.33, 0.12, 0.12, 0.06, WHITE)
			b:add("Block", s * 0.56, 5.88, -1.05, 0.72, 0.2, 0.34, FUR2, 0, 0, s * -7)
		end)
		b:ball(0, 4.68, -0.88, 1.6, 1.1, 0.9, SKIN)
		both(function(s)
			b:ball(s * 0.12, 4.98, -1.32, 0.13, 0.1, 0.08, BLACK)
		end)
		b:ball(0, 4.56, -1.22, 1, 0.7, 0.34, BLACK) -- a big happy mouth
		b:ball(0, 4.38, -1.31, 0.6, 0.32, 0.2, PINK)
		for k = -1, 1 do
			b:add("Block", k * 0.2, 4.8 - math.abs(k) * 0.03, -1.36 + math.abs(k) * 0.02, 0.18, 0.13, 0.08, WHITE)
		end
		-- The hat: a golden band with a stone, and two long horns that hang over with a bell each
		b:post(0, 6.02, -0.02, 2.02, 0.36, GOLD)
		b:post(0, 5.85, -0.02, 2.14, 0.12, rgb(226, 160, 30))
		b:add("Block", 0, 6.12, -1.02, 0.56, 0.56, 0.18, RUBY, 0, 0, 45)
		b:add("Block", 0, 6.12, -1.1, 0.26, 0.26, 0.14, rgb(255, 90, 100), 0, 0, 45)
		for k = 1, 4 do
			for s = -1, 1, 2 do
				local a = math.rad(-90 + s * k * 24)
				b:ball(math.cos(a) * 1.02, 6.02, math.sin(a) * 1.02, 0.18, 0.18, 0.18, if k % 2 == 0 then TEAL else RUBY)
			end
		end
		both(function(s)
			local x, y, a = 0.42, 6.3, 62
			for k = 0, 10 do
				local w = 1.24 - k * 0.075
				b:ball(s * x, y, 0, w, w, w, if k % 2 == 0 then TEAL else TEAL:Lerp(DEEP, 0.35))
				x += math.cos(math.rad(a)) * 0.29
				y += math.sin(math.rad(a)) * 0.29
				a -= 17
			end
			bell(s * (x + 0.02), y - 0.22, 0, 0.62)
		end)
		-- Three balls of the egg's energy, always in the air
		for k = 1, 3 do
			b:joint("jug" .. k, 0, 2.9, -1.95)
			b:ball((k - 2) * 1.3, 3.1 + (if k == 2 then 0.9 else 0), -1.95, 0.5, 0.5, 0.5, if k == 1 then EYE elseif k == 2 then VIOLET else EYE2, 0, 0, 0, "Neon")
		end
		b.look.glow = rgb(190, 120, 255)
		b.look.height = 7.3
		b.group = "body"
	end
	-- The little cloud from the games on the court
	local RAINBOW = { rgb(255, 84, 84), rgb(255, 160, 50), rgb(255, 224, 70), rgb(96, 214, 96), rgb(80, 170, 255), rgb(176, 100, 240) }
	function MAKE.rainbow(b)
		local SOFT = rgb(214, 232, 250)
		b:legs(0.9, 1.3, 0.3, SKY, RAINBOW[6])
		b:ball(0, 2, 0, 3, 2.3, 2, WHITE) -- the cloud
		both(function(s)
			b:ball(s * 1.3, 1.85, 0, 1.7, 1.5, 1.6, WHITE)
			b:ball(s * 0.7, 2.75, 0.1, 1.5, 1.4, 1.5, WHITE)
			b:ball(s * 1.05, 1.95, -0.88, 0.5, 0.3, 0.2, PINK)
		end)
		b:ball(0, 1.2, 0.1, 2.6, 0.7, 1.6, SOFT)
		b:eyes(2.4, -0.98, 0.95, 0.8)
		b:grin(1.62, -1, 0.8)
		for i, color in RAINBOW do -- the rainbow over its head
			local r = 2.75 - i * 0.24
			for k = 0, 8 do
				local a = math.rad(k * 22.5)
				b:box(math.cos(a) * r, 2.9 + math.sin(a) * r, 0.25, r * 0.42, 0.27, 0.7, color, 0, 0, k * 22.5 + 90)
			end
		end
		b:arms(2.2, 3.6, 0.24, 0.9, WHITE, WHITE, 50)
		b.look.height = 5.5
	end
	-- Signs for the menus, for as long as the drawn pictures have no numbers yet (Pictures.luau)
	function MAKE.sign_lock(b)
		local METAL = rgb(196, 204, 216)
		both(function(s)
			b:post(s * 0.95, 3.2, 0, 0.55, 1.8, METAL)
		end)
		b:box(0, 4.2, 0, 2.45, 0.55, 0.55, METAL)
		b:box(0, 1.5, 0, 3.4, 2.8, 1.4, rgb(255, 200, 48))
		b:disc(0, 1.7, -0.75, 0.8, 0.2, BLACK)
		b:box(0, 1.15, -0.75, 0.36, 0.9, 0.2, BLACK)
		b.look.height = 4.6
	end
	function MAKE.sign_check(b)
		b:box(-1.05, 1.5, 0, 0.95, 2.4, 0.9, rgb(110, 236, 90), 0, 0, 45)
		b:box(0.75, 2.2, 0, 0.95, 4.4, 0.9, rgb(110, 236, 90), 0, 0, -40)
		b.look.height = 4.4
	end
	function MAKE.sign_soaked(b) -- a drop
		b:ball(0, 1.5, 0, 3, 3, 2.4, rgb(70, 160, 255))
		for i = 0, 4 do
			b:post(0, 2.2 + i * 0.5, 0, 2.5 - i * 0.52, 0.52, rgb(70, 160, 255))
		end
		b:ball(-0.7, 1.7, -1.1, 0.5, 0.9, 0.3, WHITE)
		b.look.height = 4.7
	end
	function MAKE.sign_windy(b) -- a whirlwind
		for i = 0, 5 do
			b:post(math.sin(i * 1.7) * 0.4, 0.4 + i * 0.75, 0, 0.8 + i * 0.62, 0.56, if i % 2 == 0 then rgb(214, 226, 236) else rgb(150, 176, 196))
		end
		b.look.height = 4.7
	end
	function MAKE.sign_frozen(b) -- a snowflake
		for i = 0, 2 do
			b:box(0, 2.3, 0, 0.5, 4.5, 0.5, rgb(214, 244, 255), 0, 0, i * 60)
		end
		for i = 0, 5 do
			local a = math.rad(i * 60 + 90)
			for _, s in { -1, 1 } do
				b:box(math.cos(a) * 1.65 - math.sin(a) * s * 0.4, 2.3 + math.sin(a) * 1.65 + math.cos(a) * s * 0.4, 0, 0.36, 1.05, 0.4, rgb(150, 220, 255), 0, 0, i * 60 + s * -45)
			end
		end
		b.look.height = 4.6
	end
	function MAKE.sign_lava(b) -- a volcano
		for i = 0, 5 do
			b:post(0, 0.3 + i * 0.5, 0, 4.2 - i * 0.5, 0.52, rgb(98, 62, 60))
		end
		b:post(0, 3.3, 0, 1.5, 0.3, rgb(255, 120, 30))
		b:box(-0.5, 2.6, -0.95, 0.4, 1.4, 0.3, rgb(255, 120, 30), -24)
		for i, at: any in { { 0, 4.2, 0.9 }, { -0.8, 3.9, 0.6 }, { 0.8, 4, 0.7 } } do
			b:ball(at[1], at[2], 0, at[3], at[3], at[3], if i == 1 then rgb(255, 205, 56) else rgb(255, 90, 40))
		end
		b.look.height = 4.7
	end
	function MAKE.sign_cosmic(b) -- a shooting star
		b:ball(-0.6, 1.5, 0, 2.4, 2.4, 2.2, rgb(150, 84, 224))
		b:ball(-1, 1.9, -0.9, 0.6, 0.6, 0.4, rgb(98, 50, 160))
		b:ball(-0.2, 1, -0.95, 0.5, 0.5, 0.4, rgb(98, 50, 160))
		for i, color in { rgb(255, 150, 60), rgb(255, 205, 80), rgb(255, 236, 170) } do
			b:box(0.35 + i * 0.52, 2.35 + i * 0.52, 0.2, 1.7 - i * 0.42, 1.1, 0.7, color, 0, 0, 45)
		end
		b.look.height = 4.6
	end
	function MAKE.sign_sandy(b) -- a cactus in the sand
		b:ball(0, 0.3, 0, 4.6, 1.4, 2.4, rgb(240, 204, 128))
		b:post(0, 2.2, 0, 1.1, 3.4, rgb(94, 176, 84))
		b:ball(0, 3.9, 0, 1.1, 1.1, 1.1, rgb(94, 176, 84))
		for _, s in { -1, 1 } do
			b:post(s * 0.95, 2 + s * 0.3, 0, 0.7, 1.1, rgb(94, 176, 84), 0, 90)
			b:post(s * 1.4, 2.6 + s * 0.3, 0, 0.7, 1.3, rgb(94, 176, 84))
			b:ball(s * 1.4, 3.25 + s * 0.3, 0, 0.7, 0.7, 0.7, rgb(94, 176, 84))
		end
		b.look.height = 4.6
	end
	function MAKE.sign_foggy(b) -- clouds on the ground
		for i, at: any in { { -1, 1.2, 2.2 }, { 1, 1.2, 2.2 }, { 0, 2.2, 2.6 }, { 0.2, 0.9, 2 } } do
			b:ball(at[1], at[2] + 0.4, 0, at[3], at[3] * 0.8, 1.8, if i % 2 == 0 then rgb(236, 241, 250) else rgb(206, 216, 232))
		end
		for i = 0, 1 do
			b:box(if i == 0 then -0.3 else 0.4, 0.3 - i * 0.5 + 0.5, -1, 3.4, 0.3, 0.3, rgb(170, 184, 206))
		end
		b.look.height = 3.8
	end
	function MAKE.sign_slimy(b) -- a drop of slime with eyes
		b:ball(0, 1.5, 0, 3.4, 3, 2.4, rgb(112, 220, 60))
		for i = 0, 3 do
			b:post(0, 2.5 + i * 0.5, 0, 2.3 - i * 0.6, 0.52, rgb(112, 220, 60))
		end
		b:eyes(1.8, -1.15, 1.3, 0.8)
		b.look.height = 4.5
	end
	function MAKE.sign_bubbly(b) -- bubbles
		for _, at: any in { { -0.6, 1.6, 2.8 }, { 1.4, 3, 1.6 }, { -1.4, 3.8, 1.1 }, { 1.3, 1, 1 } } do
			b:ball(at[1], at[2], 0, at[3], at[3], at[3], rgb(150, 226, 255))
			b:ball(at[1] - at[3] * 0.18, at[2] + at[3] * 0.2, -at[3] * 0.44, at[3] * 0.3, at[3] * 0.24, at[3] * 0.12, WHITE)
		end
		b.look.height = 4.5
	end
	function MAKE.sign_sugary(b) -- a wrapped candy
		b:ball(0, 2.3, 0, 2.6, 2.6, 2.4, rgb(255, 92, 150))
		b:box(0, 2.3, -0.2, 0.5, 2.55, 2.3, WHITE, 0, 0, 24)
		for _, s in { -1, 1 } do
			for i = -1, 1 do
				b:box(s * 1.8, 2.3 + i * 0.5, 0, 1.3, 0.55, 0.4, if i == 0 then WHITE else rgb(255, 150, 190), 0, 0, s * i * 32)
			end
		end
		b.look.height = 4.4
	end
	function MAKE.sign_blossom(b) -- a flower
		for i = 0, 4 do
			local a = i * math.pi * 0.4 + 0.3
			b:ball(math.cos(a) * 1.25, 2.3 + math.sin(a) * 1.25, 0, 1.9, 1.9, 0.9, rgb(255, 150, 196))
		end
		b:ball(0, 2.3, -0.4, 1.4, 1.4, 0.8, rgb(255, 220, 90))
		b.look.height = 4.6
	end
	function MAKE.sign_charged(b) -- a bolt under a cloud
		for i, at: any in { { -1, 3.4, 2 }, { 1, 3.4, 2 }, { 0, 3.9, 2.4 } } do
			b:ball(at[1], at[2], 0.2, at[3], at[3] * 0.8, 1.6, if i == 3 then rgb(120, 134, 164) else rgb(98, 112, 142))
		end
		b:box(0.35, 2.4, -0.6, 0.7, 1.7, 0.5, rgb(255, 226, 60), 0, 0, -24)
		b:box(0, 1.6, -0.6, 1.5, 0.5, 0.5, rgb(255, 226, 60), 0, 0, 14)
		b:box(-0.35, 0.8, -0.6, 0.55, 1.7, 0.5, rgb(255, 226, 60), 0, 0, -24)
		b.look.height = 4.8
	end
	function MAKE.sign_prisma(b) -- a rainbow
		for i, color in { rgb(255, 92, 92), rgb(255, 176, 62), rgb(255, 230, 84), rgb(110, 224, 100), rgb(90, 176, 255) } do
			for k = 0, 10 do
				local a, out = math.rad(k * 18), 2.6 - i * 0.36
				b:box(math.cos(a) * out, 1 + math.sin(a) * out, 0, 0.38, out * 0.36, 0.7, color, 0, 0, k * 18)
			end
		end
		for _, s in { -1, 1 } do
			b:ball(s * 1.8, 0.9, -0.3, 1.8, 1.3, 1.3, WHITE)
		end
		b.look.height = 3.9
	end
	function MAKE.sign_golden(b) -- a pile of coins
		for i, at: any in { { -1, 0.5 }, { 1, 0.5 }, { -1, 1.1 }, { 1, 1.1 }, { 1, 1.7 } } do
			b:post(at[1], at[2], 0, 1.9, 0.5, if i % 2 == 0 then rgb(255, 224, 104) else rgb(246, 186, 40))
		end
		b:disc(-0.4, 3, -0.3, 2.5, 0.5, rgb(255, 206, 60))
		b:disc(-0.4, 3, -0.45, 1.8, 0.4, rgb(255, 234, 140))
		b.look.height = 4.4
	end
	function MAKE.sign_shadow(b) -- the moon in front of the sun
		b:disc(0, 2.3, 0.3, 4.4, 0.4, rgb(255, 204, 110))
		b:disc(0, 2.3, 0, 3.6, 0.6, rgb(48, 38, 74))
		b.look.height = 4.6
	end
	function MAKE.sign_aurora(b) -- waves of light
		for i = 0, 6 do
			b:box((i - 3) * 0.66, 2.5 + math.sin(i * 0.95) * 0.5, 0, 0.7, 2.9, 0.4, rgb(90, 250, 190):Lerp(rgb(170, 110, 255), i / 6))
		end
		b.look.height = 4.6
	end
	function MAKE.sign_ghostly(b) -- a ghost
		b:ball(0, 2.9, 0, 3, 3, 2.2, WHITE)
		b:add("Cylinder", 0, 1.8, 0.35, 2.2, 2.95, 2.2, WHITE, 0, 0, 90)
		for i = -1, 1 do
			b:ball(i, 0.7, 0, 1, 1, 1.4, WHITE)
		end
		b:eyes(2.9, -1.05, 1.2, 0.7)
		b.look.height = 4.5
	end
	function MAKE.sign_void(b) -- a black hole
		b:ball(0, 2.3, 0, 2.6, 2.6, 2.6, rgb(20, 10, 36))
		for i = 0, 17 do
			local a = i * 0.349
			b:ball(math.cos(a) * 2.2, 2.3 + math.sin(a) * 0.6 + math.cos(a) * 0.5, math.sin(a) * -2, 0.62, 0.36, 0.62, if i % 3 == 0 then rgb(255, 200, 250) else rgb(190, 90, 255))
		end
		b.look.height = 4.4
	end
	-- The pictures of the aura sparks: a bolt with pieces around it, or something of its own
	local DRAWN = {}
	local function done(b: any, height: number, wide: number)
		b.look.height, b.look.wide = height, wide
	end
	function DRAWN.frost(b: any, aura) -- a snowflake
		for i = 0, 2 do
			b:box(0, 2.6, 0, 0.5, 5, 0.4, aura.light, 0, 0, i * 60, "Neon")
		end
		for i = 0, 5 do
			local a = i * math.pi / 3
			for side = -1, 1, 2 do
				b:box(-math.sin(a) * 1.75 + math.cos(a) * side * 0.4, 2.6 + math.cos(a) * 1.75 + math.sin(a) * side * 0.4, 0, 0.34, 1.2, 0.36, aura.main, 0, 0, i * 60 - side * 45, "Neon")
			end
		end
		done(b, 5.2, 5)
	end
	function DRAWN.wave(b: any, aura) -- a wave that rolls over
		for i = 0, 12 do
			local a = -0.5 + i * 0.3
			local size = 1.9 - i * 0.11
			b:ball(1.1 - math.cos(a) * 1.9 + (if i < 3 then 0.5 else 0), 2.3 + math.sin(a) * 1.9, 0, size, size, 1.3, if i % 2 == 0 then aura.main else aura.main:Lerp(aura.dark, 0.3))
		end
		for i = 0, 5 do
			b:ball(1.4 + i * 0.28, 4.35 - i * i * 0.075, -0.4, 0.8, 0.8, 0.8, aura.light)
		end
		b:box(0.5, 0.8, 0, 4.8, 1.2, 1.3, aura.dark)
		done(b, 5, 5)
	end
	function DRAWN.petals(b: any, aura) -- a blossom
		for i = 0, 4 do
			local a = i * math.pi * 2 / 5
			b:add("Ball", math.sin(a) * 1.35, 2.6 + math.cos(a) * 1.35, 0, 1.75, 2.3, 0.6, if i % 2 == 0 then aura.main else aura.main:Lerp(aura.light, 0.4), 0, 0, -math.deg(a))
			b:add("Ball", math.sin(a) * 0.75, 2.6 + math.cos(a) * 0.75, -0.3, 0.4, 1.1, 0.2, aura.dark, 0, 0, -math.deg(a))
		end
		b:ball(0, 2.6, -0.35, 1.1, 1.1, 0.6, rgb(255, 226, 90))
		done(b, 5.2, 5)
	end
	function DRAWN.coins(b: any, aura) -- three coins
		for i, one in { { -1.15, 1.7, 0.4 }, { 1.2, 2.1, 0.2 }, { 0, 3.5, -0.3 } } do
			b:add("Cylinder", one[1], one[2], one[3], 0.4, 2.5, 2.5, aura.main, 0, 90, 0)
			b:add("Cylinder", one[1], one[2], one[3] - 0.08, 0.4, 1.9, 1.9, aura.dark, 0, 90, 0)
			b:box(one[1], one[2], one[3] - 0.3, 0.36, 1.1, 0.1, aura.light, 0, 0, i * 10 - 20)
		end
		done(b, 5, 5)
	end
	function DRAWN.comet(b: any)
		for n, color in { rgb(255, 70, 80), rgb(255, 210, 50), rgb(70, 220, 100), rgb(60, 160, 255), rgb(180, 90, 255) } do
			local y = 4.5 - (n - 1) * 0.92
			for i = 0, 5 do
				local size = 0.95 - i * 0.14
				b:ball(1.8 - i * 0.62 - math.abs(n - 3) * 0.35, y, 0, size, size, size, color:Lerp(rgb(255, 255, 255), if i == 0 then 0.6 else 0))
			end
		end
		done(b, 5, 5)
	end
	function DRAWN.dragon(b: any, aura) -- it curls up
		for i = 0, 15 do
			local a = 0.4 + i * 0.36
			local far, size = 1.9 - i * 0.035, 1.15 - i * 0.055
			b:box(math.cos(a) * far, 2.3 + math.sin(a) * far, i * 0.05, size, size, size, if i % 2 == 0 then aura.main else aura.main:Lerp(aura.dark, 0.45), 0, 0, math.deg(a))
		end
		b:box(1.5, 3.4, -0.6, 1.9, 1.4, 1.5, aura.main)
		b:box(1.5, 3.1, -1.5, 1.3, 0.7, 0.7, aura.main:Lerp(aura.light, 0.3))
		for side = -1, 1, 2 do
			b:ball(1.5 + side * 0.55, 3.65, -1.35, 0.42, 0.42, 0.3, rgb(255, 60, 40))
			b:box(1.5 + side * 0.6, 4.5, -0.4, 0.3, 1.2, 0.3, aura.light, 0, 0, side * -20)
		end
		done(b, 5, 5)
	end
	function DRAWN.galaxy(b: any, aura) -- a planet with a ring
		b:ball(0, 2.6, 0, 3, 3, 3, rgb(255, 176, 70))
		b:add("Ball", 0, 2.9, -0.06, 2.96, 0.5, 2.96, rgb(255, 214, 140), 0, 0, 14)
		for i = 0, 21 do
			local a = i * math.pi / 11
			b:ball(math.cos(a) * 2.35, 2.6 + math.cos(a) * 0.6 + math.sin(a) * 0.35, -math.sin(a) * 2.2, 0.7, 0.28, 0.7, if i % 2 == 0 then aura.main else aura.light)
		end
		for _, star in { { -1.9, 4.6 }, { 1.9, 0.7 }, { 2, 4.4 } } do
			b:ball(star[1], star[2], 0, 0.4, 0.4, 0.4, aura.light)
		end
		done(b, 5, 5)
	end
	function DRAWN.wings(b: any, aura) -- half angel, half devil
		for i = 1, 5 do
			local turn = 20 + i * 18
			local a = math.rad(turn)
			b:box(-0.3 - math.sin(a) * 1.35, 2 + math.cos(a) * 1.35, i * 0.04, 0.8, 3 - i * 0.22, 0.25, if i % 2 == 0 then rgb(228, 224, 246) else aura.light, 0, 0, turn)
			b:box(0.3 + math.sin(a) * 1.3, 2 + math.cos(a) * 1.3, i * 0.04, 0.95, 2.7 - i * 0.22, 0.2, if i % 2 == 0 then aura.dark else aura.dark:Lerp(rgb(40, 0, 10), 0.4), 0, 0, -turn)
		end
		for i = 0, 11 do
			local a = i * math.pi / 6
			b:ball(math.cos(a) * 0.9, 4.4 + math.sin(a) * 0.25, math.sin(a) * -0.6, 0.38, 0.24, 0.38, aura.main)
		end
		done(b, 5, 5)
	end
	for _, aura in Auras.List do
		MAKE["aura_" .. aura.id] = function(b)
			if aura.style then
				DRAWN[aura.style](b, aura)
				return
			end
			local function bolt(z: number, grow: number, color: Color3)
				b:box(0.35, 3.75, z, 1.1 + grow, 2.3 + grow, 0.5, color, 0, 0, -24, "Neon")
				b:box(0, 2.6, z, 2.3 + grow, 0.75 + grow, 0.5, color, 0, 0, 14, "Neon")
				b:box(-0.35, 1.4, z, 0.9 + grow, 2.4 + grow, 0.5, color, 0, 0, -24, "Neon")
			end
			bolt(0.3, 0.5, aura.main)
			bolt(-0.2, -0.15, aura.light)
			for i = 1, math.max(3, aura.shards) do
				local a = i * math.pi * 2 / math.max(3, aura.shards) + 0.4
				b:box(math.cos(a) * 2.2, 2.6 + math.sin(a) * 2, 0, 0.4, 1, 0.4, if i % 2 == 0 then aura.dark else aura.main, 0, 0, math.deg(a) + 60, "Neon")
			end
			b.look.height, b.look.wide = 5.2, 5
		end
	end
	-- Don Voltino, from Barath's own picture: a small green boss in a suit, all of it studded
	function MAKE.voltino(b)
		local SKIN, PALE, SHADE = rgb(166, 202, 70), rgb(188, 220, 96), rgb(134, 172, 52)
		local CAP, CAPLIT, CAPDARK = rgb(40, 104, 40), rgb(58, 132, 52), rgb(28, 78, 34)
		local SUIT, SUITLIT, SUITDARK = rgb(36, 84, 42), rgb(50, 106, 54), rgb(24, 58, 32)
		local BELT, SHOE, SOLE, COLLAR = rgb(104, 54, 36), rgb(112, 60, 40), rgb(74, 38, 28), rgb(226, 230, 224)
		local PLAIN = "SmoothPlastic"
		-- Square studs in rows on a flat side. way: 0 is the front, 1 and -1 the sides, 2 the back
		local function studs(x: number, y: number, z: number, wide: number, tall: number, across: number, up: number, size: number, color: Color3, way: number)
			for i = 1, across do
				for k = 1, up do
					local along, high = ((i - 0.5) / across - 0.5) * wide, y + ((k - 0.5) / up - 0.5) * tall
					if way == 0 or way == 2 then
						b:box(x + along, high, z, size, size, 0.1, color, 0, 0, 0, PLAIN)
					else
						b:box(x, high, z + along, 0.1, size, size, color, 0, 0, 0, PLAIN)
					end
				end
			end
		end
		both(function(s) -- legs, one a bit in front, and brown shoes
			b:joint(if s < 0 then "legL" else "legR", s * 0.48, 2.4, 0)
			b:box(s * 0.5, 1.45, 0, 0.86, 2.0, 1.0, SUIT, 0, 0, 0, PLAIN)
			b:box(s * 0.52, 0.62, 0, 0.96, 0.4, 1.1, SUITDARK, 0, 0, 0, PLAIN)
			studs(s * 0.5, 1.5, -0.52, 0.8, 1.5, 2, 3, 0.2, SUITLIT, 0)
			studs(s * 0.95, 1.5, 0, 0.9, 1.5, 2, 3, 0.2, SUITLIT, s)
			b:box(s * 0.54, 0.3, -0.2, 0.9, 0.4, 1.5, SHOE, 0, 0, 0, PLAIN)
			b:box(s * 0.54, 0.24, -0.86, 0.78, 0.3, 0.36, SHOE, 0, 0, 0, PLAIN)
			b:box(s * 0.54, 0.07, -0.26, 0.98, 0.14, 1.72, SOLE, 0, 0, 0, PLAIN)
			b:box(s * 0.54, 0.53, -0.62, 0.36, 0.08, 0.34, SOLE, 0, 0, 0, PLAIN)
		end)
		b.group = "body"
		b:box(0, 2.42, 0, 2.02, 0.5, 1.22, SUITDARK, 0, 0, 0, PLAIN)
		b:box(0, 2.72, 0, 2.18, 0.3, 1.36, BELT, 0, 0, 0, PLAIN)
		for _, edge in { { 0, 0.17, 0.52, 0.1 }, { 0, -0.17, 0.52, 0.1 }, { 0.21, 0, 0.1, 0.42 }, { -0.21, 0, 0.1, 0.42 } } do -- the buckle
			b:box(edge[1], 2.72 + edge[2], -0.74, edge[3], edge[4], 0.12, rgb(218, 222, 226), 0, 0, 0, PLAIN)
		end
		b:box(0, 3.78, 0, 2.1, 1.86, 1.24, SUIT, 0, 0, 0, PLAIN)
		b:box(0, 4.42, 0, 2.36, 0.66, 1.3, SUIT, 0, 0, 0, PLAIN) -- broad shoulders
		studs(0, 3.42, -0.64, 2.0, 1.1, 5, 3, 0.2, SUITLIT, 0)
		both(function(s)
			studs(s * 0.86, 4.32, -0.67, 0.5, 0.5, 1, 1, 0.2, SUITLIT, 0)
			studs(s * 1.07, 3.3, 0, 1.0, 0.8, 2, 2, 0.2, SUITLIT, s)
			b:box(s * 0.42, 4.2, -0.68, 0.34, 0.98, 0.12, SUITDARK, 0, 0, s * -24, PLAIN) -- lapel
			b:box(s * 0.29, 4.5, -0.74, 0.3, 0.56, 0.12, COLLAR, 0, 0, s * -30, PLAIN)
		end)
		studs(0, 3.7, 0.64, 2.0, 1.7, 5, 4, 0.2, SUITLIT, 2)
		b:box(0, 4.44, -0.7, 0.44, 0.6, 0.06, COLLAR, 0, 0, 0, PLAIN)
		b:box(0, 4.52, -0.79, 0.27, 0.24, 0.14, CAPDARK, 0, 0, 0, PLAIN) -- the tie
		b:box(0, 4.12, -0.77, 0.23, 0.66, 0.1, CAP, 0, 0, 0, PLAIN)
		b:box(0, 3.76, -0.77, 0.17, 0.17, 0.1, CAP, 0, 0, 45, PLAIN)
		-- The head
		b:box(0, 5.7, 0, 2.06, 1.94, 1.8, SKIN, 0, 0, 0, PLAIN)
		b:box(0, 4.76, 0, 1.0, 0.24, 0.9, SHADE, 0, 0, 0, PLAIN)
		for _, at in { { -0.8, 5.0 }, { -0.4, 4.9 }, { 0.4, 4.9 }, { 0.8, 5.0 }, { -0.82, 5.32 }, { 0.82, 5.32 }, { 0.82, 6.3 }, { -0.82, 6.3 } } do
			b:box(at[1], at[2], -0.92, 0.2, 0.2, 0.1, PALE, 0, 0, 0, PLAIN)
		end
		both(function(s)
			studs(s * 1.05, 5.35, 0.1, 1.4, 1.0, 3, 2, 0.22, PALE, s)
			b:box(s * 1.1, 5.72, 0.1, 0.16, 0.6, 0.42, PALE, 0, 0, 0, PLAIN) -- the ear
			b:box(s * 1.16, 5.72, 0.08, 0.1, 0.3, 0.2, SHADE, 0, 0, 0, PLAIN)
		end)
		studs(0, 5.4, 0.92, 1.9, 1.1, 4, 2, 0.22, PALE, 2)
		b:box(0, 5.52, -1.04, 0.32, 0.72, 0.36, PALE, 0, 0, 0, PLAIN) -- the nose
		b:box(0, 5.26, -1.1, 0.46, 0.26, 0.42, PALE, 0, 0, 0, PLAIN)
		b:box(0, 5.06, -0.94, 0.94, 0.13, 0.12, SHADE, 0, 0, 0, PLAIN) -- the mouth
		b:box(0, 4.95, -0.93, 0.7, 0.1, 0.1, PALE, 0, 0, 0, PLAIN)
		-- Calm eyes in big square glasses
		both(function(s)
			local x, y = s * 0.55, 5.82
			b:box(x, y, -0.93, 0.66, 0.52, 0.08, WHITE, 0, 0, 0, PLAIN)
			b:box(x, y + 0.26, -0.96, 0.68, 0.08, 0.1, SHADE, 0, 0, 0, PLAIN)
			b:box(x - s * 0.04, y - 0.03, -0.98, 0.36, 0.4, 0.06, rgb(96, 128, 52), 0, 0, 0, PLAIN)
			b:box(x - s * 0.04, y - 0.03, -1.02, 0.22, 0.26, 0.06, BLACK, 0, 0, 0, PLAIN)
			b:box(x + 0.05, y + 0.05, -1.06, 0.08, 0.08, 0.05, WHITE, 0, 0, 0, PLAIN)
			b:box(x, y + 0.36, -1.16, 0.92, 0.16, 0.16, BLACK, 0, 0, 0, PLAIN)
			b:box(x, y - 0.36, -1.16, 0.78, 0.14, 0.16, BLACK, 0, 0, 0, PLAIN)
			b:box(x - 0.41, y, -1.16, 0.14, 0.64, 0.16, BLACK, 0, 0, 0, PLAIN)
			b:box(x + 0.41, y, -1.16, 0.14, 0.64, 0.16, BLACK, 0, 0, 0, PLAIN)
			b:box(s * 1.1, y + 0.3, -0.56, 0.12, 0.14, 1.24, BLACK, 0, 0, 0, PLAIN) -- the arm of the glasses
			b:box(s * 1.02, y + 0.36, -1.26, 0.12, 0.08, 0.06, WHITE, 0, 0, 0, PLAIN)
		end)
		b:box(0, 5.98, -1.2, 0.26, 0.14, 0.14, BLACK, 0, 0, 0, PLAIN)
		-- The puffy cap: a ring of pillows, a second one on top, and a knob
		b:box(0, 6.72, 0, 2.44, 0.36, 2.24, CAPDARK, 0, 0, 0, PLAIN)
		for i = 0, 11 do
			local a = i / 12 * math.pi * 2
			b:box(math.sin(a) * 1.28, 6.98, math.cos(a) * 1.18, 0.74, 0.68, 0.56, if i % 2 == 0 then CAP else CAPLIT, 0, math.deg(a), 0, PLAIN)
		end
		for i = 0, 7 do
			local a = (i + 0.5) / 8 * math.pi * 2
			b:box(math.sin(a) * 0.74, 7.32, math.cos(a) * 0.68, 0.7, 0.46, 0.78, if i % 2 == 0 then CAPLIT else CAP, 0, math.deg(a), 0, PLAIN)
		end
		b:box(0, 7.48, 0, 0.96, 0.3, 0.96, CAP, 0, 45, 0, PLAIN)
		b:box(0, 7.68, 0, 0.34, 0.2, 0.34, CAPLIT, 0, 0, 0, PLAIN)
		-- A lightning bolt on the front of it, with a dark edge
		for _, one in { { rgb(120, 70, 10), 0.13, -1.5 }, { rgb(255, 214, 40), 0, -1.56 } } do
			local color, more, z = one[1] :: Color3, one[2] :: number, one[3] :: number
			b:box(0.11, 7.24, z, 0.26 + more, 0.62 + more, 0.1, color, 0, 0, 30, PLAIN)
			b:box(0, 6.98, z, 0.68 + more, 0.18 + more, 0.1, color, 0, 0, 8, PLAIN)
			b:box(-0.11, 6.72, z, 0.19 + more, 0.6 + more, 0.1, color, 0, 0, 30, PLAIN)
		end
		-- Hands on his hips
		both(function(s)
			b:joint(if s < 0 then "armL" else "armR", s * 1.2, 4.45, 0)
			b:box(s * 1.36, 4.4, 0, 0.6, 0.62, 0.96, SUITLIT, 0, 0, s * -14, PLAIN)
			b:box(s * 1.52, 3.86, 0.06, 0.56, 1.1, 0.84, SUIT, 0, 0, s * 16, PLAIN)
			b:box(s * 1.52, 3.24, -0.06, 0.5, 0.84, 0.74, SUIT, 12, 0, s * -34, PLAIN)
			studs(s * 1.62, 3.9, -0.42, 0.3, 0.7, 1, 2, 0.18, SUITLIT, 0)
			studs(s * 1.86, 3.9, 0.06, 0.6, 0.6, 1, 2, 0.2, SUITLIT, s)
			b:box(s * 1.28, 2.96, -0.2, 0.34, 0.46, 0.62, SKIN, 0, 0, s * -20, PLAIN)
			b:box(s * 1.2, 2.9, -0.56, 0.24, 0.5, 0.2, PALE, 0, 0, 0, PLAIN)
		end)
		b.look.height = 7.7
	end
	-- For the week's top 10 in money: a fat stack of cash in a top hat
	function MAKE.topcash(b)
		local CASH, PALE, DARK, GOLD = rgb(70, 178, 92), rgb(196, 240, 190), rgb(36, 110, 60), rgb(255, 205, 56)
		b:legs(1, 1.4, 0.36, DARK, BLACK)
		for i = 0, 2 do -- three bundles, not quite straight
			local x, y, turn = (i - 1) * 0.12, 1.7 + i * 1.12, (i - 1) * -5
			b:box(x, y, 0, 3.4, 1.04, 1.9, CASH, 0, turn, 0, "SmoothPlastic")
			b:box(x, y, 0, 3.46, 0.16, 1.96, PALE, 0, turn, 0)
			b:box(x + 1.15, y, 0, 0.5, 1.1, 1.98, GOLD, 0, turn, 0)
		end
		b:post(0, 4.62, 0, 2.5, 0.2, BLACK) -- the hat
		b:post(0, 5.35, 0, 1.7, 1.4, BLACK)
		b:post(0, 4.92, 0, 1.76, 0.34, GOLD)
		b:eyes(3.35, -1.08, 1.05, 0.92)
		b:disc(0.55, 3.35, -1.42, 1.24, 0.06, GOLD) -- a monocle
		b:disc(0.55, 3.35, -1.45, 1.0, 0.06, rgb(214, 244, 255))
		b:ball(0.6, 3.32, -1.5, 0.42, 0.48, 0.12, BLACK)
		b:grin(2.3, -1.04, 1)
		b:arms(2.9, 3.6, 0.34, 1.2, CASH, WHITE, 42)
		b.look.height = 6.1
	end
	-- For bringing home the most brainrots: a trophy that is very proud of itself
	function MAKE.topcup(b)
		local GOLD, DEEP, SHINE = rgb(255, 200, 48), rgb(222, 150, 30), rgb(255, 238, 150)
		b:legs(0.9, 1.3, 0.36, DEEP, RED)
		b:box(0, 1.35, 0, 2.3, 0.8, 1.7, rgb(110, 64, 40)) -- the foot
		b:box(0, 1.35, -0.88, 1.3, 0.46, 0.1, SHINE)
		b:post(0, 1.95, 0, 0.9, 0.5, DEEP)
		for i, wide in { 1.5, 2.3, 2.8, 3.05, 3.2 } do
			b:post(0, 1.95 + i * 0.5, 0, wide, 0.52, GOLD)
		end
		b:post(0, 4.76, 0, 3.5, 0.24, SHINE)
		b:post(0, 4.84, 0, 2.9, 0.16, DEEP)
		both(function(s) -- the handles
			for k = 0, 4 do
				local a = math.rad(-70 + k * 35)
				b:box(s * (1.55 + math.cos(a) * 0.85), 3.6 + math.sin(a) * 0.95, 0, 0.3, 0.72, 0.34, DEEP, 0, 0, s * (-70 + k * 35))
			end
			b:ball(s * 1.05, 3.1, -1.2, 0.5, 0.3, 0.2, PINK)
		end)
		for k = 0, 4 do -- a star on top
			local a = math.rad(90 + k * 72)
			b:box(math.cos(a) * 0.4, 5.75 + math.sin(a) * 0.4, 0, 0.5, 0.85, 0.36, rgb(255, 92, 92), 0, 0, k * 72)
		end
		b:ball(0, 5.75, 0, 0.8, 0.8, 0.44, rgb(255, 92, 92))
		b:eyes(3.85, -1.42, 1.1, 0.95)
		b:grin(2.95, -1.28, 1)
		b:arms(2.7, 2.5, 0.32, 1.3, DEEP, WHITE, 38)
		b.look.height = 6.3
	end
	-- The one on the wheel: a little fairground wheel on legs
	function MAKE.wheely(b)
		local GOLD, RED = rgb(255, 205, 56), rgb(236, 60, 70)
		b:legs(0.9, 1.4, 0.34, RED, GOLD)
		for i, color in RAINBOW do -- six parts around the middle
			local a = math.rad(i * 60)
			for k = -1, 1 do
				b:box(math.cos(a + k * 0.33) * 1.25, 3.4 + math.sin(a + k * 0.33) * 1.25, 0, 1.5, 0.86, 0.9, color, 0, 0, math.deg(a + k * 0.33))
			end
			b:ball(math.cos(a + 0.52) * 2.15, 3.4 + math.sin(a + 0.52) * 2.15, 0, 0.6, 0.6, 0.6, GOLD)
		end
		b:ball(0, 3.4, 0, 2.5, 2.5, 1.5, WHITE)
		b:eyes(3.65, -0.72, 0.9, 0.78)
		b:grin(2.85, -0.7, 0.8)
		b:box(0, 5.9, -0.2, 0.9, 0.9, 0.5, RED, 0, 0, 45)
		b:arms(3.1, 4.4, 0.28, 1, RED, GOLD, 50)
		b.look.height = 6.2
	end
	-- THE BAT: along Y, held at the bottom
	local function bat(b: any, light: Color3, dark: Color3, grip: Color3, shine: Color3)
		b:ball(0, 0.1, 0, 0.62, 0.5, 0.62, dark)
		b:post(0, 0.75, 0, 0.36, 1.3, grip)
		for i = 0, 2 do -- tape around the grip
			b:post(0, 0.4 + i * 0.36, 0, 0.42, 0.12, dark)
		end
		for i = 0, 6 do
			b:post(0, 1.6 + i * 0.44, 0, 0.42 + i * 0.1, 0.48, light)
		end
		b:ball(0, 4.5, 0, 1.04, 0.9, 1.04, light)
		b:post(0, 3.3, 0, 0.96, 0.2, dark)
		b:post(0, 3.65, 0, 1.02, 0.12, shine)
		b.look.height = 5
	end
	function MAKE.woodbat(b)
		bat(b, rgb(236, 184, 116), rgb(140, 84, 42), rgb(52, 46, 58), RED)
	end
	function MAKE.goldenbat(b)
		bat(b, rgb(255, 208, 52), rgb(206, 138, 18), rgb(150, 36, 40), WHITE)
	end

	-- POWER-UPS: a thing in a soft bubble over a ring, so they look like nothing else on the track
	local function bubble(b: any, color: Color3)
		b:add("Ball", 0, 3, 0, 4.7, 4.7, 4.7, color, 0, 0, 0, "SmoothPlastic", 0.72)
		b:post(0, 0.1, 0, 4.2, 0.16, color, 0, 0, "Neon")
		b:post(0, 0.2, 0, 3.2, 0.12, WHITE)
		b.look.height = 5.4
	end
	function MAKE.pow_turbo(b) -- a rocket shoe
		b:box(0, 2.6, 0.1, 1.1, 1, 2.1, ORANGE)
		b:ball(0, 2.4, -0.85, 1.1, 0.95, 1.3, ORANGE)
		b:box(0, 3.2, 0.7, 1, 1, 0.9, ORANGE)
		b:box(0, 1.95, -0.15, 1.24, 0.32, 2.9, WHITE)
		for i = 0, 2 do
			b:box(0, 2.98 + i * 0.12, -0.5 + i * 0.34, 0.9, 0.12, 0.16, WHITE, 24)
		end
		for _, side in { -1, 1 } do
			b:box(side * 0.6, 3, 0.75, 0.1, 0.5, 1.3, YELLOW, 24)
		end
		b:ball(0, 2.5, 1.7, 0.7, 0.7, 1.3, YELLOW, 0, 0, 0, "Neon")
		bubble(b, rgb(255, 146, 44))
	end
	function MAKE.pow_shield(b)
		for i, one in { { 2.5, 2.9, BLUE }, { 2.1, 2.5, WHITE }, { 1.75, 2.1, rgb(70, 175, 255) } } do
			local w, h, z = one[1] :: number, one[2] :: number, -i * 0.12
			b:box(0, 3.35, z, w, h * 0.5, 0.4, one[3] :: Color3)
			b:ball(0, 2.75, z, w, h * 0.78, 0.4, one[3] :: Color3)
		end
		b:box(0, 3, -0.62, 0.32, 1.4, 0.14, WHITE)
		b:box(0, 3.2, -0.62, 1.1, 0.32, 0.14, WHITE)
		bubble(b, rgb(70, 175, 255))
	end
	function MAKE.pow_magnet(b)
		for i = 0, 8 do -- a horseshoe, open at the top
			local a = math.rad(180 + i * 22.5)
			b:box(math.cos(a) * 1, 2.7 + math.sin(a) * 1, 0, 0.75, 0.62, 0.8, RED, 0, 0, i * 22.5)
		end
		for _, side in { -1, 1 } do
			b:box(side, 3.2, 0, 0.75, 1, 0.8, RED)
			b:box(side, 3.95, 0, 0.78, 0.6, 0.83, rgb(226, 232, 240))
			b:box(side * 1.02, 4.7, 0, 0.14, 0.5, 0.14, YELLOW, 0, 0, side * 24, "Neon")
			b:box(side * 0.55, 4.75, 0, 0.14, 0.5, 0.14, YELLOW, 0, 0, side * -10, "Neon")
		end
		bubble(b, rgb(236, 62, 86))
	end
	function MAKE.pow_giant(b)
		for i = 0, 6 do
			b:post(-1.15 + i * 0.36, 1.9 + i * 0.36, 0, 0.4 + i * 0.15, 0.56, if i < 2 then rgb(92, 58, 34) else rgb(236, 184, 116), 0, -45)
		end
		b:ball(1.1, 4.12, 0, 1.36, 1.36, 1.36, rgb(236, 184, 116))
		b:ball(-1.4, 1.64, 0, 0.62, 0.62, 0.62, rgb(92, 58, 34))
		b:post(0.62, 3.67, 0, 1.22, 0.18, rgb(82, 190, 84), 0, -45)
		for i = 0, 2 do
			local a = i * 2.1
			b:box(-0.9 + math.cos(a) * 0.4, 4.1 + math.sin(a) * 0.4, -0.3, 0.34, 0.34, 0.16, YELLOW, 0, 0, i * 30, "Neon")
		end
		bubble(b, rgb(150, 220, 70))
	end
end
