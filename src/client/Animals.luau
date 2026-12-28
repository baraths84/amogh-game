--!strict
-- What makes each spirit pet its own animal. Every one is our own design, built
-- on the same small body in src/client/Pets.luau.
local Fur = require(script.Parent.Fur)

local INK, WHITE = Color3.fromRGB(30, 26, 48), Color3.new(1, 1, 1)
local CREAM, ROSE = Color3.fromRGB(255, 244, 226), Color3.fromRGB(255, 160, 160)
local rgb, v, tilt = Color3.fromRGB, Vector3.new, CFrame.Angles
local HEAD, add, ear, brush, ruff, wings = Fur.Head, Fur.add, Fur.ear, Fur.brush, Fur.ruff, Fur.wings

local Animals: { [string]: Fur.Coat } = {
	-- Light Spirits
	sprout = { -- a fawn with leafy antlers
		belly = CREAM, paws = rgb(120, 84, 62), eyes = rgb(86, 170, 96),
		extras = function(body, color, accent)
			for _, side in { -1, 1 } do
				ear(body, side, 0.44, 0.86, 1.15, color, ROSE, 0.5)
				local base = HEAD * CFrame.new(side * 0.26, 0.72, -0.05)
				add(body, v(0.13, 0.75, 0.13), rgb(130, 92, 64), base * tilt(0, 0, side * -0.3) * CFrame.new(0, 0.25, 0))
				add(body, v(0.11, 0.5, 0.11), rgb(130, 92, 64), base * CFrame.new(side * 0.3, 0.52, 0) * tilt(0, 0, side * -1))
				for i, leaf in { { 0.24, 0.72 }, { 0.52, 0.66 }, { 0.36, 0.42 } } do
					add(body, v(0.34, 0.16, 0.24), if i % 2 == 0 then accent:Lerp(WHITE, 0.25) else accent, base * CFrame.new(side * leaf[1], leaf[2], 0) * tilt(0.3, 0, side * 0.5), 0.12)
				end
			end
			for i = 1, 6 do -- spots
				local side = if i % 2 == 0 then 1 else -1
				add(body, v(0.08, 0.17, 0.17), CREAM, CFrame.new(side * (0.5 + i % 3 * 0.035), 0.12 - i * 0.07, 0.05 + i * 0.09))
			end
			add(body, v(0.36, 0.42, 0.36), CREAM, CFrame.new(0, -0.1, 0.78), 0.2)
			ruff(body, CREAM, 0.8)
		end,
	},
	puff = { -- a long-eared bunny
		belly = rgb(255, 214, 224), paws = rgb(255, 250, 250), eyes = rgb(230, 110, 150),
		extras = function(body, color, accent)
			ear(body, -1, 0.42, 1.55, 0.18, color, accent)
			ear(body, 1, 0.42, 1.55, 0.7, color, accent) -- one flops over
			add(body, v(0.62, 0.62, 0.62), WHITE, CFrame.new(0, -0.5, 0.86), 0.12)
			ruff(body, WHITE, 1.05)
			for i = 0, 4 do -- a little flower
				local angle = i * math.pi * 2 / 5
				add(body, v(0.17, 0.17, 0.1), accent, HEAD * CFrame.new(-0.46 + math.cos(angle) * 0.13, 0.52 + math.sin(angle) * 0.13, -0.42))
			end
			add(body, v(0.13, 0.13, 0.13), rgb(255, 222, 120), HEAD * CFrame.new(-0.46, 0.52, -0.47))
		end,
	},
	cinder = { -- a two-tailed fox
		belly = CREAM, paws = rgb(112, 72, 70), eyes = rgb(56, 176, 184),
		extras = function(body, color, accent)
			for _, side in { -1, 1 } do
				ear(body, side, 0.74, 1.3, 0.42, color, INK)
				add(body, v(0.3, 0.4, 0.16), ROSE, HEAD * CFrame.new(side * 0.56, 0.66, -0.12) * tilt(0, 0, side * -0.4))
				brush(body, side * 1.6, 0.95, color, CREAM)
			end
			ruff(body, CREAM, 1.12)
			for i = -1, 1 do -- a tuft on top
				add(body, v(0.2, 0.56, 0.2), CREAM, HEAD * CFrame.new(i * 0.13, 0.76, -0.18) * tilt(-0.4, 0, i * -0.45), 0.06)
			end
			add(body, v(0.15, 0.24, 0.1), accent, HEAD * CFrame.new(0, 0.42, -0.6), 0, true)
		end,
	},
	ripple = { -- an otter with a pearl of water
		belly = rgb(232, 246, 255), paws = rgb(52, 84, 140), eyes = rgb(50, 120, 220),
		extras = function(body, color, accent)
			for _, side in { -1, 1 } do
				ear(body, side, 0.36, 0.38, 0.7, color, accent, 0.5)
				for i = -1, 1 do -- whiskers
					add(body, v(0.4, 0.03, 0.03), WHITE, HEAD * CFrame.new(side * 0.56, -0.18 + i * 0.07, -0.5) * tilt(0, 0, side * i * 0.2))
				end
			end
			for i = 1, 6 do -- a long, thick tail
				local wide = 0.62 - i * 0.07
				add(body, v(wide * 1.3, wide * 0.8, 0.6), if i > 4 then accent else color, CFrame.new(0, -0.68 + i * i * 0.028, 0.55 + i * 0.3) * tilt(-i * 0.09, 0, 0), 0.05 + i * 0.02)
			end
			add(body, v(0.5, 0.5, 0.5), color:Lerp(WHITE, 0.45), CFrame.new(0, 0.02, -0.92), 0.05, true)
			for i = -1, 1 do
				add(body, v(0.16, 0.34, 0.14), accent, HEAD * CFrame.new(i * 0.14, 0.7, -0.12) * tilt(-0.5, 0, i * -0.4), 0.05)
			end
		end,
	},
	nova = { -- a winged lion cub with a mane of light
		belly = rgb(255, 250, 236), paws = rgb(255, 252, 240), eyes = rgb(255, 170, 60),
		extras = function(body, color, accent)
			for i = 0, 11 do
				local angle = i * math.pi / 6
				add(body, v(0.58, 0.84, 0.46), if i % 2 == 0 then color else accent:Lerp(color, 0.45), HEAD * CFrame.new(0, 0, 0.18) * tilt(0, 0, angle) * CFrame.new(0, 0.72, 0), 0.04)
			end
			ear(body, -1, 0.42, 0.46, 0.6, WHITE, ROSE, 0.62)
			ear(body, 1, 0.42, 0.46, 0.6, WHITE, ROSE, 0.62)
			wings(body, WHITE, color, 4, 1.6)
			for i = 0, 9 do -- a halo
				local angle = i * math.pi / 5
				add(body, v(0.3, 0.09, 0.12), rgb(255, 236, 150), HEAD * CFrame.new(math.cos(angle) * 0.46, 1.36, math.sin(angle) * 0.46 + 0.1) * tilt(0, -angle + math.pi / 2, 0), 0, true)
			end
			for i = 1, 5 do
				add(body, v(0.2, 0.2, 0.42), WHITE, CFrame.new(0, -0.62 + i * i * 0.05, 0.6 + i * 0.24) * tilt(-i * 0.16, 0, 0), 0.08)
			end
			add(body, v(0.46, 0.56, 0.46), color, CFrame.new(0, 0.86, 1.92), 0.14, true)
		end,
	},
	-- Shadow Spirits
	grim = { -- a hooded raven
		belly = rgb(66, 58, 84), paws = rgb(150, 116, 74), eyes = rgb(255, 64, 64), bird = true,
		extras = function(body, color, accent)
			add(body, v(0.36, 0.34, 0.86), rgb(188, 146, 84), HEAD * CFrame.new(0, -0.1, -0.84) * tilt(-0.16, 0, 0))
			add(body, v(0.26, 0.2, 0.5), rgb(130, 96, 58), HEAD * CFrame.new(0, -0.25, -0.72) * tilt(0.12, 0, 0))
			wings(body, color, color:Lerp(accent, 0.35), 5, 1.9)
			for i = -2, 2 do -- a ragged crest, and tail feathers
				add(body, v(0.2, 0.7 - math.abs(i) * 0.1, 0.16), if i % 2 == 0 then accent else color, HEAD * CFrame.new(i * 0.17, 0.72, 0.2) * tilt(-0.8, 0, i * -0.25), 0.05)
				add(body, v(0.3, 0.12, 1.15), color, CFrame.new(i * 0.17, -0.52, 0.95) * tilt(0.25, i * 0.2, 0), 0.05)
			end
			ruff(body, rgb(58, 50, 78), 1.15)
		end,
	},
	volt = { -- a storm wolf
		belly = rgb(94, 88, 122), paws = rgb(30, 28, 44), eyes = rgb(255, 226, 90),
		extras = function(body, color, accent)
			for _, side in { -1, 1 } do
				ear(body, side, 0.56, 1.1, 0.26, color, rgb(130, 90, 220))
				for i, turn in { 0.8, -0.7, 0.8 } do -- a jagged mark down each side
					add(body, v(0.1, 0.36, 0.09), accent, CFrame.new(side * (0.52 + i % 2 * 0.03), 0.26 - i * 0.2, 0.2 + i * 0.05) * tilt(turn, 0, 0), 0, true)
				end
				add(body, v(0.09, 0.3, 0.08), accent, HEAD * CFrame.new(side * 0.6, -0.05, -0.36) * tilt(0, 0, side * 0.5), 0, true)
				add(body, v(0.08, 0.2, 0.08), WHITE, HEAD * CFrame.new(side * 0.14, -0.42, -0.72)) -- fangs
			end
			ruff(body, rgb(76, 70, 108), 1.25)
			brush(body, 0.4, 1.05, color, rgb(130, 90, 220))
			for i = -2, 2 do -- raised hackles
				add(body, v(0.2, 0.62, 0.2), if i % 2 == 0 then rgb(130, 90, 220) else color, CFrame.new(0, 0.66 - math.abs(i) * 0.05, 0.25 + i * 0.16) * tilt(0.75, 0, i * 0.2), 0.05)
			end
		end,
	},
	luna = { -- a midnight cat
		belly = rgb(58, 46, 92), paws = rgb(20, 16, 36), eyes = rgb(206, 130, 255),
		extras = function(body, color, accent)
			for _, side in { -1, 1 } do
				ear(body, side, 0.6, 0.88, 0.36, color, accent)
				for i = 0, 1 do
					add(body, v(0.46, 0.03, 0.03), rgb(170, 150, 220), HEAD * CFrame.new(side * 0.6, -0.16 - i * 0.1, -0.46) * tilt(0, 0, side * (0.1 - i * 0.2)))
				end
			end
			for i = 1, 8 do -- a tail like a question mark
				local bend = i * 0.36
				add(body, v(0.24, 0.4, 0.24), color, CFrame.new(0, -0.62 + i * 0.27, 0.72 + math.sin(bend) * 0.62) * tilt(math.cos(bend) * 0.8, 0, 0), 0.04 + i * 0.01)
			end
			for i = -2, 2 do -- with a crescent moon at its end
				local angle = i * 0.62
				local thick = 0.2 - math.abs(i) * 0.04
				add(body, v(thick, 0.3, thick), rgb(255, 238, 176), CFrame.new(math.cos(angle) * 0.36 - 0.16, 1.98 + math.sin(angle) * 0.36, 0.9) * tilt(0, 0, angle), 0, true)
				add(body, v(0.12, 0.13, 0.08), accent, HEAD * CFrame.new(i * 0.1, 0.4 + (2 - math.abs(i)) * 0.05, -0.56), 0, true)
			end
			add(body, v(0.86, 0.2, 0.8), accent, CFrame.new(0, 0.26, -0.3)) -- a collar and bell
			add(body, v(0.24, 0.24, 0.24), rgb(255, 214, 110), CFrame.new(0, 0.14, -0.72))
		end,
	},
	umbra = { -- a shadow dragon
		belly = rgb(120, 34, 48), paws = rgb(22, 16, 26), eyes = rgb(255, 88, 40),
		extras = function(body, color, accent)
			for _, side in { -1, 1 } do
				local horn = HEAD * CFrame.new(side * 0.4, 0.55, 0.1) * tilt(-0.5, 0, side * -0.4)
				add(body, v(0.3, 0.62, 0.3), rgb(74, 62, 70), horn * CFrame.new(0, 0.2, 0))
				add(body, v(0.2, 0.6, 0.2), rgb(210, 196, 180), horn * CFrame.new(0, 0.55, 0.1) * tilt(0.5, 0, 0))
				ear(body, side, 0.36, 0.7, 1.3, color, accent, 0.25)
				add(body, v(0.08, 0.2, 0.08), WHITE, HEAD * CFrame.new(side * 0.16, -0.42, -0.74))
				-- Bat wings: one long bone, then skin hanging from it
				local root = CFrame.new(side * 0.3, 0.3, 0.3) * tilt(0, side * -0.4, side * 0.75)
				add(body, v(2, 0.16, 0.18), rgb(74, 62, 70), root * CFrame.new(side * 0.95, 0, 0), 0.24)
				for i = 1, 4 do
					local length = 1.35 - i * 0.16
					add(body, v(0.62, length, 0.08), accent:Lerp(color, 0.35), root * CFrame.new(side * (i * 0.44 - 0.1), -length * 0.42, 0.02) * tilt(0, 0, side * (0.4 - i * 0.24)), 0.24)
				end
			end
			for i = 1, 7 do
				local wide = 0.6 - i * 0.06
				add(body, v(wide, wide, 0.52), color, CFrame.new(0, -0.66 + i * i * 0.026, 0.5 + i * 0.3) * tilt(-i * 0.1, 0, 0), 0.04 + i * 0.02)
				add(body, v(0.12, 0.36, 0.22), accent, CFrame.new(0, -0.66 + i * i * 0.026 + wide * 0.55, 0.5 + i * 0.3) * tilt(-0.4, 0, 0), 0.04 + i * 0.02, true)
			end
			for i = 1, 3 do -- belly plates, and spines on its head
				add(body, v(0.56, 0.2, 0.2), rgb(166, 60, 62), CFrame.new(0, 0.12 - i * 0.2, -0.46 + i * 0.03))
				add(body, v(0.14, 0.42, 0.24), accent, HEAD * CFrame.new(0, 0.72 - i * 0.12, -0.15 + i * 0.26) * tilt(0.6, 0, 0), 0, true)
			end
		end,
	},
	lumi = { -- a dove with moonlit wings
		belly = rgb(255, 252, 244), paws = rgb(255, 176, 140), eyes = rgb(110, 130, 220), bird = true,
		extras = function(body, color, accent)
			Fur.beak(body, rgb(255, 190, 130), 0.42, 0.26)
			wings(body, color, accent, 5, 1.7)
			ruff(body, rgb(255, 250, 236), 1)
			for i = -3, 3 do -- a fan tail
				add(body, v(0.32, 0.1, 1.2), if i % 2 == 0 then color else rgb(214, 222, 255), CFrame.new(i * 0.14, -0.42 + math.abs(i) * -0.02, 0.98) * tilt(0.35, i * 0.2, 0), 0.05)
			end
			for i = -2, 2 do -- a crescent on its brow
				local angle = i * 0.6
				add(body, v(0.14 - math.abs(i) * 0.03, 0.22, 0.1), accent, HEAD * CFrame.new(math.cos(angle) * 0.24 - 0.08, 0.98 + math.sin(angle) * 0.26, -0.12) * tilt(0, 0, angle), 0, true)
			end
		end,
	},
	echo = { -- a round bat with enormous ears
		belly = rgb(116, 88, 140), paws = rgb(48, 34, 62), eyes = rgb(255, 130, 200),
		extras = function(body, color, accent)
			for _, side in { -1, 1 } do
				ear(body, side, 0.86, 1.5, 0.5, color, accent)
				add(body, v(0.08, 0.2, 0.08), WHITE, HEAD * CFrame.new(side * 0.13, -0.42, -0.72))
				local root = CFrame.new(side * 0.36, 0.25, 0.2) * tilt(0, side * -0.3, side * 0.6)
				add(body, v(1.7, 0.13, 0.14), rgb(58, 42, 76), root * CFrame.new(side * 0.8, 0, 0), 0.26)
				for i = 1, 4 do
					local long = 1.2 - i * 0.14
					add(body, v(0.52, long, 0.07), accent:Lerp(color, 0.6), root * CFrame.new(side * (i * 0.38 - 0.1), -long * 0.42, 0.02) * tilt(0, 0, side * (0.36 - i * 0.22)), 0.26)
				end
			end
			ruff(body, rgb(142, 112, 166), 1.1)
			add(body, v(0.3, 0.2, 0.16), accent, HEAD * CFrame.new(0, -0.1, -0.72))
		end,
	},
	-- Fire
	kiln = { -- a red panda
		belly = rgb(88, 48, 44), paws = rgb(66, 38, 38), eyes = rgb(80, 50, 40),
		extras = function(body, color, accent)
			for _, side in { -1, 1 } do
				ear(body, side, 0.52, 0.6, 0.75, CREAM, color, 0.54)
				add(body, v(0.34, 0.3, 0.16), CREAM, HEAD * CFrame.new(side * 0.36, 0.3, -0.48))
				add(body, v(0.3, 0.36, 0.16), CREAM, HEAD * CFrame.new(side * 0.5, -0.24, -0.4))
			end
			for i = 1, 8 do -- a ringed tail
				local wide = 0.68 - math.abs(i - 4) * 0.05
				add(body, v(wide, wide, 0.36), if i % 2 == 0 then rgb(255, 206, 150) else color, CFrame.new(0, -0.62 + i * i * 0.022, 0.55 + i * 0.2) * tilt(-i * 0.12, 0, 0), 0.04 + i * 0.015)
			end
			add(body, v(0.2, 0.3, 0.12), accent, HEAD * CFrame.new(0, 0.46, -0.52) * tilt(-0.4, 0, 0), 0, true)
		end,
	},
	singe = { -- a newt with a burning tail
		belly = rgb(255, 226, 160), paws = rgb(222, 92, 56), eyes = rgb(255, 176, 60),
		extras = function(body, color, accent)
			Fur.tail(body, color, accent, 8, 0.7, true)
			for i = 0, 5 do -- a crest from head to back
				add(body, v(0.12, 0.44 - i * 0.03, 0.3), if i % 2 == 0 then accent else rgb(230, 80, 50), if i < 3 then HEAD * CFrame.new(0, 0.66 - i * 0.1, -0.1 + i * 0.22) else CFrame.new(0, 0.62 - (i - 3) * 0.24, 0.3 + (i - 3) * 0.16), 0.03, i % 2 == 0)
			end
			for _, side in { -1, 1 } do
				for i = 0, 2 do
					add(body, v(0.16, 0.16, 0.1), rgb(196, 60, 44), CFrame.new(side * (0.5 + i * 0.03), 0.16 - i * 0.2, 0.08 + i * 0.18))
				end
				add(body, v(0.44, 0.2, 0.14), accent, HEAD * CFrame.new(side * 0.7, 0.05, 0.1) * tilt(0, side * -0.4, side * 0.4), 0.12, true)
			end
		end,
	},
	magmo = { -- a bull of cooling lava
		belly = rgb(112, 62, 54), paws = rgb(40, 28, 32), eyes = rgb(255, 170, 60),
		extras = function(body, color, accent)
			Fur.horns(body, rgb(70, 52, 54), rgb(255, 176, 90), 6, 0.34, v(0.5, 0.42, 0), 1.35, tilt(0, 0, 0.32))
			ear(body, -1, 0.34, 0.6, 1.5, color, accent, 0.2)
			ear(body, 1, 0.34, 0.6, 1.5, color, accent, 0.2)
			add(body, v(0.6, 0.4, 0.4), rgb(150, 88, 72), HEAD * CFrame.new(0, -0.22, -0.62))
			for i = 0, 7 do -- a gold ring in its nose
				local angle = i * math.pi / 4
				add(body, v(0.09, 0.09, 0.07), rgb(255, 208, 84), HEAD * CFrame.new(math.cos(angle) * 0.13, -0.42 + math.sin(angle) * 0.13, -0.84))
			end
			for _, side in { -1, 1 } do
				for i, turn in { 0.7, -0.6, 0.5 } do
					add(body, v(0.08, 0.42, 0.09), accent, CFrame.new(side * (0.55 + i % 2 * 0.02), 0.24 - i * 0.2, 0.02 + i * 0.12) * tilt(turn, 0, 0), 0, true)
				end
			end
			for i = -1, 1 do -- a burning tuft
				add(body, v(0.24, 0.52, 0.24), if i == 0 then accent else rgb(255, 170, 70), HEAD * CFrame.new(i * 0.18, 0.74, -0.14) * tilt(-0.3, 0, i * -0.4), 0.07, true)
			end
			Fur.tail(body, color, accent, 5, 0.34, true)
		end,
	},
	solara = { -- a bird of sunrise, with a tail of long feathers
		belly = rgb(255, 224, 140), paws = rgb(206, 110, 50), eyes = rgb(255, 110, 50), bird = true,
		extras = function(body, color, accent)
			Fur.beak(body, rgb(255, 208, 96), 0.56, 0.3)
			wings(body, color, accent, 6, 2.1, true)
			ruff(body, rgb(255, 196, 96), 1.15)
			for i = -2, 2 do
				add(body, v(0.16, 0.8 - math.abs(i) * 0.12, 0.16), if i % 2 == 0 then accent else rgb(255, 96, 70), HEAD * CFrame.new(i * 0.13, 0.82, 0.05) * tilt(-0.45, 0, i * -0.32), 0.06, i % 2 == 0)
				for step = 1, 3 do
					add(body, v(0.34 - step * 0.03, 0.12, 0.95), if step == 3 then accent elseif step == 2 then color else rgb(255, 96, 70), CFrame.new(i * 0.16 * step, -0.4 - step * 0.05, 0.5 + step * 0.62) * tilt(0.12, i * 0.2, 0), 0.05 + step * 0.03, step == 3)
				end
			end
			for i = 0, 7 do -- the sun behind its head
				local angle = i * math.pi / 4
				add(body, v(0.14, 0.34, 0.08), rgb(255, 232, 130), HEAD * CFrame.new(0, 0.1, 0.62) * tilt(0, 0, angle) * CFrame.new(0, 1.05, 0), 0, true)
			end
		end,
	},
	-- Water
	pip = { -- a penguin in a scarf
		belly = WHITE, paws = rgb(255, 164, 72), eyes = rgb(60, 110, 200), bird = true,
		extras = function(body, color, accent)
			Fur.beak(body, accent, 0.4, 0.3)
			for _, side in { -1, 1 } do
				add(body, v(0.2, 1, 0.5), color, CFrame.new(side * 0.68, -0.16, 0.06) * tilt(0, 0, side * 0.42), 0.16)
				add(body, v(0.34, 0.42, 0.14), WHITE, HEAD * CFrame.new(side * 0.26, -0.02, -0.52))
				add(body, v(0.16, 0.1, 0.1), rgb(255, 170, 170), HEAD * CFrame.new(side * 0.44, -0.24, -0.5))
			end
			for i = 0, 7 do
				local angle = i * math.pi / 4
				add(body, v(0.46, 0.26, 0.26), rgb(232, 74, 84), CFrame.new(math.cos(angle) * 0.48, 0.32, math.sin(angle) * 0.44 - 0.16) * tilt(0, -angle + math.pi / 2, 0))
			end
			add(body, v(0.26, 0.7, 0.14), rgb(232, 74, 84), CFrame.new(0.34, -0.06, -0.62) * tilt(0.1, 0, 0.15), 0.08)
			add(body, v(0.4, 0.2, 0.4), color, CFrame.new(0, -0.72, 0.86))
		end,
	},
	frill = { -- an axolotl
		belly = rgb(255, 230, 236), paws = rgb(255, 170, 190), eyes = rgb(70, 50, 80),
		extras = function(body, color, accent)
			for _, side in { -1, 1 } do
				for i = -1, 1 do -- three feathery gills on each side
					local gill = HEAD * CFrame.new(side * 0.6, 0.18, 0.12) * tilt(0, side * -0.3, side * (i * 0.55 + 0.2))
					add(body, v(0.95, 0.14, 0.14), accent, gill * CFrame.new(side * 0.36, 0, 0), 0.1)
					for n = 1, 3 do
						add(body, v(0.12, 0.34, 0.1), accent:Lerp(WHITE, 0.25), gill * CFrame.new(side * (0.12 + n * 0.22), 0, 0.03), 0.12)
					end
				end
			end
			Fur.tail(body, color, accent:Lerp(color, 0.4), 6, 0.62)
			add(body, v(0.08, 0.66, 1.3), accent:Lerp(WHITE, 0.45), CFrame.new(0, -0.2, 1.35) * tilt(-0.5, 0, 0), 0.08)
			add(body, v(0.42, 0.07, 0.08), rgb(230, 110, 140), HEAD * CFrame.new(0, -0.3, -0.72)) -- a wide smile
		end,
	},
	mossback = { -- a turtle with a tiny island on its shell
		belly = rgb(238, 226, 170), paws = rgb(82, 160, 138), eyes = rgb(60, 90, 70),
		extras = function(body, color, accent)
			add(body, v(1.7, 1.15, 1.75), accent, CFrame.new(0, -0.05, 0.42) * tilt(0.35, 0, 0))
			add(body, v(1.84, 0.4, 1.9), rgb(214, 190, 130), CFrame.new(0, -0.24, 0.36) * tilt(0.35, 0, 0))
			for i = 0, 5 do
				local angle = i * math.pi / 3
				add(body, v(0.44, 0.16, 0.44), accent:Lerp(WHITE, 0.25), CFrame.new(math.cos(angle) * 0.5, 0.3 - math.sin(angle) * 0.16, 0.52 + math.sin(angle) * 0.46) * tilt(0.35, 0, 0))
			end
			add(body, v(0.9, 0.24, 0.9), rgb(112, 186, 92), CFrame.new(0, 0.5, 0.62) * tilt(0.3, 0, 0))
			add(body, v(0.12, 0.62, 0.12), rgb(130, 92, 64), CFrame.new(0.06, 0.84, 0.66))
			for i = -1, 1 do
				add(body, v(0.5, 0.38, 0.5), rgb(255, 176, 200), CFrame.new(0.06 + i * 0.22, 1.18 + (1 - math.abs(i)) * 0.16, 0.66), 0.05)
			end
			add(body, v(0.24, 0.24, 0.4), color, CFrame.new(0, -0.7, 1.28))
		end,
	},
	abyss = { -- a serpent of the deep sea
		belly = rgb(150, 226, 236), paws = rgb(20, 48, 92), eyes = rgb(120, 250, 255),
		extras = function(body, color, accent)
			Fur.horns(body, rgb(40, 100, 150), accent, 5, 0.26, v(0.36, 0.56, 0.1), 0.5, tilt(0.24, 0, 0.12))
			for _, side in { -1, 1 } do
				for i = -1, 1 do -- fins beside its head
					add(body, v(0.86, 0.3, 0.08), if i == 0 then accent else accent:Lerp(color, 0.5), HEAD * CFrame.new(side * 0.56, 0, 0.14) * tilt(0, side * -0.4, side * i * 0.45) * CFrame.new(side * 0.34, 0, 0), 0.14, i == 0)
				end
				add(body, v(0.08, 0.24, 0.08), WHITE, HEAD * CFrame.new(side * 0.16, -0.42, -0.74))
			end
			for i = 1, 11 do -- a long, coiling body
				local wide = 0.82 - i * 0.055
				local bend = i * 0.62
				local at = CFrame.new(math.sin(bend) * 0.5, -0.5 + i * 0.045, 0.45 + i * 0.27)
				add(body, v(wide, wide, 0.56), color, at, 0.03 + i * 0.012)
				add(body, v(0.1, 0.42, 0.26), accent, at * CFrame.new(0, wide * 0.55, 0) * tilt(-0.4, 0, 0), 0.03 + i * 0.012, true)
			end
			add(body, v(0.9, 0.1, 0.7), accent, CFrame.new(math.sin(7.4) * 0.5, 0.05, 3.75), 0.2, true)
			for i = 0, 1 do
				add(body, v(0.16, 0.16, 0.12), accent, HEAD * CFrame.new(0, 0.42 + i * 0.2, -0.54 + i * 0.12), 0, true)
			end
		end,
	},
	-- Wind
	gust = { -- a flying squirrel with a leaf cape
		belly = WHITE, paws = rgb(140, 156, 150), eyes = rgb(50, 60, 60),
		extras = function(body, color, accent)
			ear(body, -1, 0.42, 0.62, 0.5, color, ROSE)
			ear(body, 1, 0.42, 0.62, 0.5, color, ROSE)
			for _, side in { -1, 1 } do -- skin between its legs
				add(body, v(1, 0.95, 0.12), color:Lerp(WHITE, 0.35), CFrame.new(side * 0.74, -0.32, 0.06) * tilt(0, side * 0.25, side * 0.3), 0.14)
				add(body, v(0.09, 1, 0.16), color, CFrame.new(side * 1.12, -0.24, 0.1) * tilt(0, 0, side * 0.4), 0.14)
			end
			brush(body, 0, 1.12, color, WHITE)
			ruff(body, accent, 0.95)
			add(body, v(0.34, 0.12, 0.56), accent, HEAD * CFrame.new(0.1, 0.62, -0.1) * tilt(0.3, 0.5, 0.2), 0.1)
		end,
	},
	reed = { -- a crane with a red crown
		belly = WHITE, paws = rgb(60, 62, 74), eyes = rgb(180, 60, 60), bird = true,
		extras = function(body, color, accent)
			Fur.beak(body, rgb(84, 88, 98), 1, 0.17)
			add(body, v(0.56, 0.24, 0.6), accent, HEAD * CFrame.new(0, 0.5, -0.12))
			wings(body, color, rgb(52, 54, 68), 5, 1.9)
			for i = 0, 3 do -- a long black-and-white throat
				add(body, v(0.42 - i * 0.03, 0.34, 0.3), if i % 2 == 0 then rgb(52, 54, 68) else WHITE, CFrame.new(0, 0.38 - i * 0.2, -0.44 - i * 0.02))
			end
			for i = -2, 2 do
				add(body, v(0.28, 0.1, 1.1), if math.abs(i) == 2 then WHITE else rgb(52, 54, 68), CFrame.new(i * 0.16, -0.46, 0.94) * tilt(0.5, i * 0.16, 0), 0.05)
			end
		end,
	},
	gale = { -- a ram wrapped in storm clouds
		belly = rgb(200, 224, 220), paws = rgb(48, 62, 70), eyes = rgb(180, 255, 224),
		extras = function(body, color, accent)
			Fur.horns(body, rgb(206, 196, 170), accent, 9, 0.38, v(0.44, 0.44, 0.08), 1.1, tilt(0.42, 0.08, 0.22))
			ear(body, -1, 0.3, 0.52, 1.5, color, accent, 0.1)
			ear(body, 1, 0.3, 0.52, 1.5, color, accent, 0.1)
			for i = 0, 15 do -- woolly cloud
				local angle = i * 2.4
				local up = i / 15
				add(body, v(0.62, 0.56, 0.62), if i % 3 == 0 then accent:Lerp(WHITE, 0.5) else rgb(222, 236, 234), CFrame.new(math.cos(angle) * 0.52, -0.62 + up * 1.05, 0.26 + math.sin(angle) * 0.46), 0.04)
			end
			for i = -1, 1 do
				add(body, v(0.4, 0.38, 0.4), rgb(236, 246, 244), HEAD * CFrame.new(i * 0.24, 0.6, 0) , 0.04)
			end
		end,
	},
	cirrus = { -- a winged horse with a mane of wind
		belly = WHITE, paws = rgb(236, 206, 120), eyes = rgb(60, 170, 170),
		extras = function(body, color, accent)
			ear(body, -1, 0.3, 0.66, 0.2, color, ROSE)
			ear(body, 1, 0.3, 0.66, 0.2, color, ROSE)
			add(body, v(0.56, 0.5, 0.62), color, HEAD * CFrame.new(0, -0.2, -0.62))
			Fur.mane(body, accent, rgb(190, 246, 255), 0.76, true)
			wings(body, WHITE, accent, 6, 2.2)
			for i = 1, 6 do
				add(body, v(0.42, 0.62, 0.4), if i % 2 == 0 then accent else rgb(190, 246, 255), CFrame.new(math.sin(i) * 0.14, -0.3 - i * i * 0.012, 0.66 + i * 0.24) * tilt(-0.9, 0, math.sin(i * 2) * 0.3), 0.08 + i * 0.015, i > 4)
			end
			for i = 0, 3 do -- one small spiral horn
				add(body, v(0.2 - i * 0.04, 0.24, 0.2 - i * 0.04), rgb(255, 222, 130), HEAD * CFrame.new(0, 0.62 + i * 0.18, -0.4 - i * 0.08) * tilt(-0.4, 0, 0), 0, i > 1)
			end
		end,
	},
	-- Lightning
	fizz = { -- a hedgehog whose spines spark
		belly = rgb(255, 238, 206), paws = rgb(196, 156, 116), eyes = rgb(50, 40, 70),
		extras = function(body, color, accent)
			ear(body, -1, 0.34, 0.38, 0.8, color, ROSE, 0.44)
			ear(body, 1, 0.34, 0.38, 0.8, color, ROSE, 0.44)
			for ring = 0, 3 do
				for i = -3, 3 do
					local turn = CFrame.new(0, 0.1 - ring * 0.12, 0.2) * tilt(0.55 + ring * 0.42, 0, 0) * tilt(0, 0, i * 0.38)
					add(body, v(0.17, 0.74, 0.17), if (i + ring) % 3 == 0 then rgb(255, 232, 110) else accent, turn * CFrame.new(0, 0.86, 0), 0.03, (i + ring) % 3 == 0)
				end
			end
			for i = -2, 2 do
				add(body, v(0.17, 0.52, 0.17), if i % 2 == 0 then accent else rgb(255, 232, 110), HEAD * CFrame.new(i * 0.16, 0.6, 0.1) * tilt(0.5, 0, i * -0.25), 0.03, i % 2 ~= 0)
			end
		end,
	},
	zapra = { -- a zebra foal
		belly = WHITE, paws = rgb(60, 54, 110), eyes = rgb(110, 90, 230),
		extras = function(body, color, accent)
			ear(body, -1, 0.4, 0.8, 0.35, color, accent)
			ear(body, 1, 0.4, 0.8, 0.35, color, accent)
			Fur.stripes(body, accent)
			add(body, v(0.52, 0.42, 0.44), rgb(94, 84, 140), HEAD * CFrame.new(0, -0.2, -0.6))
			Fur.mane(body, accent, rgb(255, 232, 110), 0.56, true)
			for i, turn in { 0.7, -0.6, 0.7 } do -- a tail like a lightning bolt
				add(body, v(0.16, 0.56, 0.16), if i == 3 then rgb(255, 232, 110) else accent, CFrame.new(0, -0.36 + i * 0.3, 0.8 + i * 0.2) * tilt(turn, 0, 0), 0.08, i == 3)
			end
		end,
	},
	rumble = { -- a boar with thunder in its bristles
		belly = rgb(98, 88, 128), paws = rgb(34, 30, 50), eyes = rgb(255, 214, 70),
		extras = function(body, color, accent)
			ear(body, -1, 0.44, 0.6, 0.8, color, rgb(150, 110, 150))
			ear(body, 1, 0.44, 0.6, 0.8, color, rgb(150, 110, 150))
			add(body, v(0.6, 0.48, 0.5), rgb(150, 116, 150), HEAD * CFrame.new(0, -0.18, -0.66))
			for _, side in { -1, 1 } do
				add(body, v(0.1, 0.14, 0.06), INK, HEAD * CFrame.new(side * 0.13, -0.16, -0.92))
				for i = 0, 2 do -- tusks
					add(body, v(0.17 - i * 0.03, 0.26, 0.17 - i * 0.03), CREAM, HEAD * CFrame.new(side * (0.34 + i * 0.04), -0.3 + i * 0.17, -0.74 - i * 0.04) * tilt(-0.2, 0, side * -0.25))
				end
			end
			for i = 0, 6 do
				add(body, v(0.2, 0.7 - math.abs(i - 2) * 0.07, 0.24), if i % 2 == 0 then accent else rgb(48, 42, 70), if i < 3 then HEAD * CFrame.new(0, 0.7 - i * 0.12, -0.1 + i * 0.24) * tilt(0.3, 0, 0) else CFrame.new(0, 0.62 - (i - 3) * 0.26, 0.42 + (i - 3) * 0.15) * tilt(0.8, 0, 0), 0.05, i % 2 == 0)
			end
			add(body, v(0.13, 0.5, 0.13), color, CFrame.new(0, -0.2, 1) * tilt(-0.6, 0, 0.3), 0.15)
		end,
	},
	tempest = { -- a white tiger with storm stripes
		belly = WHITE, paws = rgb(214, 216, 240), eyes = rgb(110, 150, 255),
		extras = function(body, color, accent)
			ear(body, -1, 0.5, 0.54, 0.6, color, INK, 0.6)
			ear(body, 1, 0.5, 0.54, 0.6, color, INK, 0.6)
			Fur.stripes(body, accent, true)
			ruff(body, WHITE, 1.3)
			for _, side in { -1, 1 } do
				add(body, v(0.1, 0.34, 0.1), WHITE, HEAD * CFrame.new(side * 0.17, -0.46, -0.72))
				add(body, v(0.34, 0.5, 0.26), WHITE, HEAD * CFrame.new(side * 0.56, -0.2, -0.2) * tilt(0, 0, side * 0.5), 0.03)
				for i, turn in { 0.8, -0.7, 0.8 } do -- bolts rising from its shoulders
					add(body, v(0.13, 0.52, 0.13), rgb(255, 236, 130), CFrame.new(side * (0.5 + i * 0.14), 0.2 + i * 0.32, 0.3) * tilt(0, 0, side * -turn), 0.06, true)
				end
			end
			for i = 1, 7 do
				add(body, v(0.34, 0.34, 0.36), if i % 2 == 0 then accent else color, CFrame.new(0, -0.62 + i * i * 0.032, 0.6 + i * 0.24) * tilt(-i * 0.14, 0, 0), 0.04 + i * 0.015, i % 2 == 0)
			end
		end,
	},
	-- Wild
	mochi = { -- a raccoon with its lunch
		belly = rgb(236, 224, 212), paws = rgb(64, 54, 60), eyes = rgb(120, 84, 60),
		extras = function(body, color, accent)
			local mask = rgb(64, 54, 60)
			for _, side in { -1, 1 } do
				ear(body, side, 0.46, 0.52, 0.55, color, CREAM, 0.6)
				add(body, v(0.44, 0.3, 0.2), mask, HEAD * CFrame.new(side * 0.32, 0, -0.44) * tilt(0, side * 0.35, side * -0.35))
				add(body, v(0.36, 0.1, 0.12), CREAM, HEAD * CFrame.new(side * 0.32, 0.24, -0.48) * tilt(0, side * 0.35, side * -0.3))
				add(body, v(0.34, 0.3, 0.3), CREAM, HEAD * CFrame.new(side * 0.5, -0.22, -0.2) * tilt(0, 0, side * 0.5), 0.03)
			end
			ruff(body, rgb(206, 194, 186), 0.95)
			for i = 1, 7 do -- a fat ringed tail
				local wide = 0.66 - math.abs(i - 4) * 0.08
				add(body, v(wide, wide, 0.42), if i % 2 == 0 then mask else color, CFrame.new(0.12 * i, -0.6 + i * i * 0.034, 0.52 + i * 0.22) * tilt(-i * 0.16, 0.2, 0), 0.04 + i * 0.015)
			end
			for i = 0, 2 do -- three dumplings on a stick
				add(body, v(0.25, 0.25, 0.25), if i == 0 then rgb(255, 176, 196) elseif i == 1 then WHITE else rgb(164, 210, 130), CFrame.new(0, -0.42 + i * 0.22, -0.86))
			end
			add(body, v(0.06, 1, 0.06), rgb(196, 148, 92), CFrame.new(0, -0.38, -0.86))
			add(body, v(0.3, 0.12, 0.26), accent, HEAD * CFrame.new(0, 0.6, -0.12) * tilt(0, 0.4, 0.2)) -- a leaf hat
		end,
	},
	lily = { -- a frog under a lily pad
		belly = rgb(236, 248, 196), paws = rgb(96, 168, 84), eyes = rgb(214, 150, 40),
		extras = function(body, color, accent)
			for _, side in { -1, 1 } do
				add(body, v(0.46, 0.46, 0.46), color, HEAD * CFrame.new(side * 0.36, 0.5, -0.14))
				add(body, v(0.34, 0.34, 0.2), WHITE, HEAD * CFrame.new(side * 0.36, 0.54, -0.32))
				add(body, v(0.2, 0.26, 0.1), INK, HEAD * CFrame.new(side * 0.35, 0.54, -0.42))
				add(body, v(0.2, 0.14, 0.1), accent, HEAD * CFrame.new(side * 0.46, -0.16, -0.46))
				add(body, v(0.62, 0.5, 0.96), color:Lerp(rgb(60, 130, 70), 0.3), CFrame.new(side * 0.62, -0.72, 0.3) * tilt(0, side * -0.3, 0))
				for i = -1, 1 do -- long toes
					add(body, v(0.13, 0.1, 0.4), rgb(96, 168, 84), CFrame.new(side * 0.62 + i * 0.15, -1.1, -0.4) * tilt(0, i * -0.35, 0))
				end
			end
			for i, spot in { { -0.3, 0.3 }, { 0.26, 0.42 }, { 0.02, 0.62 } } do
				add(body, v(0.26, 0.1, 0.24), rgb(74, 146, 76), CFrame.new(spot[1], 0.34 - i * 0.12, spot[2]) * tilt(0.7, 0, 0))
			end
			add(body, v(1.5, 0.09, 1.4), rgb(70, 156, 92), HEAD * CFrame.new(0, 0.86, 0.06) * tilt(0.06, 0, 0.08), 0.04)
			for ring = 0, 1 do -- a flower on the pad
				for i = 0, 5 do
					local angle = i * math.pi / 3 + ring * 0.5
					add(body, v(0.17, 0.3, 0.1), if ring == 0 then accent else accent:Lerp(WHITE, 0.55), HEAD * CFrame.new(0.2, 0.98, 0.04) * tilt(0, angle, 0) * CFrame.new(0, 0.06 + ring * 0.05, -0.2 + ring * 0.08) * tilt(-0.9 + ring * 0.4, 0, 0), 0.04)
				end
			end
			add(body, v(0.16, 0.16, 0.16), rgb(255, 224, 120), HEAD * CFrame.new(0.2, 1.1, 0.04), 0.04, true)
		end,
	},
	umber = { -- a bear cub with a honey pot
		belly = rgb(226, 186, 136), paws = rgb(96, 60, 42), eyes = rgb(110, 66, 40),
		extras = function(body, color, accent)
			ear(body, -1, 0.5, 0.5, 0.6, color, rgb(226, 186, 136), 0.6)
			ear(body, 1, 0.5, 0.5, 0.6, color, rgb(226, 186, 136), 0.6)
			add(body, v(0.56, 0.44, 0.42), rgb(226, 186, 136), HEAD * CFrame.new(0, -0.18, -0.54))
			add(body, v(0.24, 0.16, 0.14), INK, HEAD * CFrame.new(0, -0.06, -0.76))
			ruff(body, color:Lerp(CREAM, 0.25), 1.2)
			add(body, v(0.36, 0.36, 0.36), color, CFrame.new(0, -0.5, 0.92), 0.06)
			for i = -1, 1 do
				add(body, v(0.2, 0.44, 0.2), color, HEAD * CFrame.new(i * 0.14, 0.64, -0.1) * tilt(-0.3, 0, i * -0.5), 0.05)
			end
			local pot = CFrame.new(0, -0.6, -0.92)
			add(body, v(0.62, 0.58, 0.56), rgb(204, 116, 74), pot)
			add(body, v(0.52, 0.14, 0.48), rgb(238, 160, 104), pot * CFrame.new(0, 0.28, 0))
			add(body, v(0.44, 0.12, 0.4), accent, pot * CFrame.new(0, 0.35, 0), 0, true)
			for i, drip in { { -0.16, 0.3 }, { 0.02, 0.42 }, { 0.18, 0.24 } } do
				add(body, v(0.12, drip[2], 0.1), accent, pot * CFrame.new(drip[1], 0.24 - drip[2] * 0.4, -0.27), 0, i == 2)
			end
			for i = 1, 3 do -- bees that never leave it alone
				local angle = i * math.pi * 2 / 3
				add(body, v(0.16, 0.13, 0.2), if i % 2 == 0 then INK else accent, CFrame.new(math.cos(angle) * 1.4, 0.7 + i * 0.12, math.sin(angle) * 1.4), 0, i % 2 == 1)
				body.pieces[#body.pieces].orbit = true
			end
		end,
	},
	saffron = { -- a monkey behind a festival mask
		belly = rgb(236, 196, 160), paws = rgb(236, 196, 160), eyes = rgb(255, 190, 60),
		extras = function(body, color, accent)
			for _, side in { -1, 1 } do
				add(body, v(0.2, 0.46, 0.42), rgb(236, 196, 160), HEAD * CFrame.new(side * 0.68, 0.02, 0.02))
				for i = 0, 2 do -- a mane like flames
					add(body, v(0.24, 0.62 - i * 0.08, 0.24), if i == 1 then rgb(255, 214, 110) else accent, HEAD * CFrame.new(side * (0.5 + i * 0.05), 0.42 - i * 0.36, 0.2) * tilt(0.2, 0, side * (-0.8 - i * 0.45)), 0.05)
				end
			end
			for i = -1, 1 do
				add(body, v(0.24, 0.72, 0.24), if i == 0 then rgb(255, 214, 110) else accent, HEAD * CFrame.new(i * 0.2, 0.72, 0.1) * tilt(0.2, 0, i * -0.35), 0.05)
			end
			-- the mask, pushed up on its forehead
			local mask = HEAD * CFrame.new(0.2, 0.5, -0.46) * tilt(0.6, 0, -0.3)
			add(body, v(0.62, 0.58, 0.14), rgb(206, 44, 48), mask)
			for _, side in { -1, 1 } do
				add(body, v(0.17, 0.08, 0.1), rgb(255, 226, 120), mask * CFrame.new(side * 0.15, 0.06, -0.06) * tilt(0, 0, side * 0.35), 0, true)
				add(body, v(0.09, 0.26, 0.09), CREAM, mask * CFrame.new(side * 0.2, 0.34, 0) * tilt(0, 0, side * -0.3))
			end
			add(body, v(0.12, 0.12, 0.36), rgb(166, 30, 40), mask * CFrame.new(0, -0.06, -0.2))
			add(body, v(0.4, 0.1, 0.1), CREAM, mask * CFrame.new(0, -0.2, -0.05))
			ruff(body, accent, 0.9)
			for i = 1, 9 do -- a long curling tail
				local along = i * 0.42
				add(body, v(0.2, 0.2, 0.36), if i > 7 then accent else color, CFrame.new(math.sin(along) * 0.35, -0.62 + i * 0.2, 0.62 + math.sin(along * 0.8) * 0.8) * tilt(-0.9, along * 0.2, 0), 0.04 + i * 0.012)
			end
		end,
	},
	-- Quest
	glim = { -- a jellyfish that glows like a lantern
		belly = rgb(226, 240, 255), paws = rgb(255, 190, 232), eyes = rgb(110, 90, 210), bird = true,
		extras = function(body, color, accent)
			for ring = 0, 2 do -- the bell over its head
				for i = 0, 9 do
					local angle = i * math.pi / 5 + ring * 0.3
					local out = 0.86 - ring * 0.26
					add(body, v(0.62, 0.2, 0.42), if (i + ring) % 2 == 0 then color else color:Lerp(accent, 0.35), HEAD * CFrame.new(math.cos(angle) * out, 0.42 + ring * 0.24, math.sin(angle) * out) * tilt(0, -angle + math.pi / 2, 0) * tilt(0.7 - ring * 0.25, 0, 0), 0.03)
				end
			end
			add(body, v(0.6, 0.3, 0.6), accent, HEAD * CFrame.new(0, 1.04, 0), 0.02, true)
			for i = 0, 7 do -- ribbons that trail and sway
				local angle = i * math.pi / 4
				for step = 1, 4 do
					add(body, v(0.13 - step * 0.015, 0.46, 0.1), if i % 2 == 0 then accent else color, CFrame.new(math.cos(angle) * (0.78 + step * 0.05), 0.72 - step * 0.42, math.sin(angle) * (0.78 + step * 0.05)) * tilt(math.sin(step + i) * 0.3, 0, math.cos(step + i) * 0.3), 0.05 + step * 0.04, step == 4)
				end
			end
			for i = 0, 5 do
				local angle = i * math.pi / 3
				add(body, v(0.12, 0.12, 0.12), WHITE, CFrame.new(math.cos(angle) * 1.4, math.sin(i * 2) * 0.6, math.sin(angle) * 1.4), 0, true)
				body.pieces[#body.pieces].orbit = true
			end
		end,
	},
	thorn = { -- a scorpion made of rose and thorn
		belly = rgb(120, 60, 84), paws = rgb(38, 22, 34), eyes = rgb(255, 90, 110),
		extras = function(body, color, accent)
			local shell = rgb(38, 22, 34)
			for i = 0, 3 do -- plates down its back
				add(body, v(1 - i * 0.1, 0.26, 0.4), if i % 2 == 0 then shell else color, CFrame.new(0, 0.42 - i * 0.24, 0.3 + i * 0.2) * tilt(0.7, 0, 0))
				add(body, v(0.13, 0.3, 0.13), accent, CFrame.new(0, 0.58 - i * 0.24, 0.42 + i * 0.2) * tilt(0.5, 0, 0), 0, true)
			end
			for _, side in { -1, 1 } do
				for i = 1, 3 do -- legs
					add(body, v(0.7, 0.13, 0.13), shell, CFrame.new(side * 0.76, -0.62, -0.2 + i * 0.28) * tilt(0, side * (0.3 - i * 0.2), side * 0.5), 0.03)
					add(body, v(0.12, 0.6, 0.12), color, CFrame.new(side * 1.08, -0.72, -0.2 + i * 0.3) * tilt(0, 0, side * 0.25), 0.03)
				end
				local arm = CFrame.new(side * 0.78, -0.3, -0.62) * tilt(0, side * 0.5, 0)
				add(body, v(0.3, 0.3, 0.74), color, arm)
				add(body, v(0.42, 0.42, 0.5), shell, arm * CFrame.new(0, 0, -0.52))
				add(body, v(0.16, 0.24, 0.62), accent:Lerp(shell, 0.35), arm * CFrame.new(-0.15, 0, -0.92) * tilt(0, -0.35, 0), 0.04)
				add(body, v(0.16, 0.24, 0.62), accent:Lerp(shell, 0.35), arm * CFrame.new(0.15, 0, -0.92) * tilt(0, 0.35, 0), 0.04)
				Fur.add(body, v(0.13, 0.44, 0.13), accent, HEAD * CFrame.new(side * 0.32, 0.62, -0.16) * tilt(-0.4, 0, side * -0.4), 0.03, true)
			end
			for i = 1, 8 do -- the tail curls right over its head
				local angle = i * 0.34
				add(body, v(0.42 - i * 0.02, 0.42 - i * 0.02, 0.44), if i % 2 == 0 then shell else color, CFrame.new(0, -0.5 + (1 - math.cos(angle)) * 1.45, 0.62 + math.sin(angle) * 0.95) * tilt(-angle, 0, 0), 0.02 + i * 0.006)
			end
			local rose = CFrame.new(0, 2.32, 0.62)
			for ring = 0, 1 do -- and ends in a rose with a sting
				for i = 0, 4 do
					add(body, v(0.34, 0.3, 0.16), if ring == 0 then accent else accent:Lerp(WHITE, 0.3), rose * tilt(-0.9, 0, 0) * tilt(0, 0, i * math.pi * 0.4 + ring * 0.6) * CFrame.new(0, 0.24 - ring * 0.1, -ring * 0.08), 0.06)
				end
			end
			add(body, v(0.13, 0.13, 0.56), rgb(255, 226, 140), rose * CFrame.new(0, -0.16, -0.3) * tilt(-0.5, 0, 0), 0.06, true)
		end,
	},
	aurelia = { -- a peacock with an open fan
		belly = rgb(92, 196, 206), paws = rgb(196, 156, 96), eyes = rgb(30, 70, 120), bird = true,
		extras = function(body, color, accent)
			Fur.beak(body, rgb(255, 206, 110), 0.34, 0.22)
			for _, side in { -1, 1 } do
				add(body, v(0.34, 0.14, 0.12), WHITE, HEAD * CFrame.new(side * 0.32, 0.24, -0.48) * tilt(0, side * 0.3, side * -0.3))
			end
			for row = 0, 1 do -- the fan, two rows deep
				local count = if row == 0 then 6 else 5
				for i = -count, count do
					local long = if row == 0 then 2.5 else 1.75
					local at = CFrame.new(0, -0.35, 0.62 + row * -0.1) * tilt(0.16, 0, i * (if row == 0 then 0.24 else 0.27))
					add(body, v(0.34, long, 0.07), if (i + row) % 2 == 0 then color:Lerp(accent, 0.4) else accent:Lerp(rgb(40, 130, 110), 0.4), at * CFrame.new(0, long / 2, 0), 0.03)
					add(body, v(0.42, 0.52, 0.09), rgb(255, 206, 96), at * CFrame.new(0, long - 0.14, -0.02), 0.03)
					add(body, v(0.28, 0.34, 0.11), accent, at * CFrame.new(0, long - 0.12, -0.04), 0.03, true)
					add(body, v(0.15, 0.18, 0.13), rgb(34, 40, 120), at * CFrame.new(0, long - 0.1, -0.06), 0.03)
				end
			end
			for i = -1, 1 do -- a little crown of feathers
				add(body, v(0.05, 0.5, 0.05), color, HEAD * CFrame.new(i * 0.14, 0.76, 0) * tilt(0, 0, i * -0.35), 0.05)
				add(body, v(0.17, 0.17, 0.1), rgb(255, 206, 96), HEAD * CFrame.new(i * 0.25, 1.02, 0), 0.05, true)
			end
			wings(body, color:Lerp(WHITE, 0.1), rgb(255, 206, 96), 3, 1.05)
			ruff(body, accent:Lerp(color, 0.4), 1)
		end,
	},
	astra = { -- a stag with a galaxy in its antlers
		belly = WHITE, paws = rgb(120, 130, 190), eyes = rgb(96, 120, 230),
		extras = function(body, color, accent)
			local night = rgb(92, 96, 190)
			for _, side in { -1, 1 } do
				ear(body, side, 0.36, 0.76, 1.15, color, rgb(200, 206, 255), 0.42)
				local base = HEAD * CFrame.new(side * 0.24, 0.6, 0) * tilt(-0.2, 0, side * -0.55)
				for i = 0, 4 do -- the beam curves up and in
					local at = base * CFrame.new(side * math.sin(i * 0.55) * 0.42, 0.2 + i * 0.4, 0) * tilt(0, 0, side * (0.3 - i * 0.16))
					add(body, v(0.17 - i * 0.012, 0.5, 0.17 - i * 0.012), accent, at)
					if i > 0 then
						add(body, v(0.11, 0.52 - i * 0.04, 0.11), accent, at * CFrame.new(side * 0.2, 0.14, -0.1) * tilt(0.3, 0, side * -0.9))
						add(body, v(0.17, 0.17, 0.17), rgb(255, 250, 220), at * CFrame.new(side * 0.42, 0.3, -0.18), 0, true)
					end
				end
			end
			for i = 0, 11 do -- stars turning between them
				local angle = i * math.pi / 6
				add(body, v(0.1 + i % 3 * 0.04, 0.1 + i % 3 * 0.04, 0.06), if i % 2 == 0 then rgb(255, 236, 170) else rgb(170, 190, 255), HEAD * CFrame.new(math.cos(angle) * 0.62, 1.86 + math.sin(angle) * 0.62, 0) * tilt(0, 0, angle), 0.02, true)
			end
			add(body, v(0.36, 0.36, 0.2), rgb(200, 210, 255), HEAD * CFrame.new(0, 1.86, 0) * tilt(0, 0, math.pi / 4), 0.02, true)
			Fur.mane(body, night, rgb(160, 176, 255), 0.66, true)
			ruff(body, WHITE, 1.25)
			for i = 1, 8 do -- a cloak of night sky with stars in it
				local side = if i % 2 == 0 then 1 else -1
				add(body, v(0.09, 0.4, 0.36), night:Lerp(color, (i // 2) * 0.18), CFrame.new(side * (0.52 + i // 3 * 0.02), 0.16 - i // 2 * 0.16, 0.02 + i // 2 * 0.14))
				add(body, v(0.08, 0.1, 0.1), rgb(255, 246, 200), CFrame.new(side * (0.58 + i // 3 * 0.02), 0.2 - i // 2 * 0.17, i // 2 * 0.15), 0, true)
			end
			for i = 1, 6 do
				add(body, v(0.3 - i * 0.025, 0.3 - i * 0.025, 0.4), if i % 2 == 0 then night else rgb(160, 176, 255), CFrame.new(math.sin(i) * 0.12, -0.5 + i * 0.1, 0.76 + i * 0.2) * tilt(-i * 0.12, 0, 0), 0.05 + i * 0.02, i > 4)
			end
		end,
	},
	-- Twilight
	dusk = { -- a soft moth
		belly = rgb(250, 232, 250), paws = rgb(150, 118, 176), eyes = rgb(80, 56, 120),
		extras = function(body, color, accent)
			for _, side in { -1, 1 } do
				for i, wing in { { 1.5, 1.15, 0.6 }, { 1.15, 0.95, -0.35 } } do
					local root = CFrame.new(side * 0.25, 0.3 - i * 0.2, 0.38) * tilt(0, side * -0.4, side * wing[3])
					add(body, v(wing[1], wing[2], 0.09), if i == 1 then color else accent:Lerp(color, 0.4), root * CFrame.new(side * wing[1] * 0.52, 0, 0), 0.2)
					add(body, v(0.42, 0.42, 0.1), accent, root * CFrame.new(side * wing[1] * 0.68, 0, -0.03), 0.2, true)
					add(body, v(0.2, 0.2, 0.12), rgb(80, 56, 120), root * CFrame.new(side * wing[1] * 0.68, 0, -0.05), 0.2)
				end
				for i = 1, 4 do -- feathery feelers
					add(body, v(0.34 - i * 0.04, 0.1, 0.1), rgb(250, 232, 250), HEAD * CFrame.new(side * (0.18 + i * 0.09), 0.5 + i * 0.17, -0.18) * tilt(0, 0, side * 0.5), 0.08)
				end
			end
			ruff(body, WHITE, 1.35)
		end,
	},
	mirage = { -- a jackal dressed for the desert at night
		belly = rgb(214, 180, 190), paws = rgb(70, 48, 92), eyes = rgb(255, 206, 110),
		extras = function(body, color, accent)
			ear(body, -1, 0.56, 1.55, 0.2, color, accent)
			ear(body, 1, 0.56, 1.55, 0.2, color, accent)
			add(body, v(0.38, 0.32, 0.66), color, HEAD * CFrame.new(0, -0.18, -0.68))
			brush(body, 0.3, 0.95, color, accent, true)
			for i = 0, 9 do -- a collar of gold and turquoise
				local angle = i * math.pi / 5
				add(body, v(0.36, 0.22, 0.2), if i % 2 == 0 then rgb(255, 206, 96) else rgb(80, 200, 196), CFrame.new(math.cos(angle) * 0.52, 0.26, math.sin(angle) * 0.48 - 0.16) * tilt(0, -angle + math.pi / 2, 0))
			end
			for _, side in { -1, 1 } do
				add(body, v(0.3, 0.06, 0.08), accent, HEAD * CFrame.new(side * 0.52, 0, -0.42) * tilt(0, side * 0.5, side * -0.3), 0, true)
			end
			add(body, v(0.2, 0.2, 0.12), accent, HEAD * CFrame.new(0, 0.4, -0.56) * tilt(0, 0, math.pi / 4), 0, true)
		end,
	},
	eclipse = { -- a panther with the sun hidden behind it
		belly = rgb(66, 54, 100), paws = rgb(24, 18, 44), eyes = rgb(255, 178, 80),
		extras = function(body, color, accent)
			ear(body, -1, 0.5, 0.56, 0.55, color, accent, 0.6)
			ear(body, 1, 0.5, 0.56, 0.55, color, accent, 0.6)
			for i = 0, 13 do -- a burning ring behind its head
				local angle = i * math.pi / 7
				add(body, v(0.5, 0.15, 0.12), if i % 2 == 0 then accent else rgb(255, 224, 150), HEAD * CFrame.new(math.cos(angle) * 1.02, math.sin(angle) * 1.02 + 0.1, 0.55) * tilt(0, 0, angle + math.pi / 2), 0, true)
			end
			add(body, v(1.9, 1.9, 0.06), rgb(22, 16, 38), HEAD * CFrame.new(0, 0.1, 0.62))
			for _, side in { -1, 1 } do
				add(body, v(0.09, 0.26, 0.09), WHITE, HEAD * CFrame.new(side * 0.15, -0.44, -0.74))
				for i = 0, 2 do -- rosettes
					add(body, v(0.07, 0.2, 0.2), accent, CFrame.new(side * (0.52 + i * 0.03), 0.14 - i * 0.2, 0.06 + i * 0.19), 0, true)
				end
			end
			for i = 1, 8 do
				add(body, v(0.26, 0.26, 0.4), if i > 6 then accent else color, CFrame.new(math.sin(i * 0.6) * 0.2, -0.62 + i * i * 0.03, 0.6 + i * 0.24) * tilt(-i * 0.14, 0, 0), 0.04 + i * 0.015, i > 6)
			end
		end,
	},
	solstice = { -- an owl that keeps the time
		belly = rgb(232, 216, 250), paws = rgb(206, 160, 90), eyes = rgb(255, 196, 80), bird = true,
		extras = function(body, color, accent)
			Fur.beak(body, rgb(255, 200, 110), 0.32, 0.24)
			for _, side in { -1, 1 } do
				ear(body, side, 0.34, 0.82, 0.62, color, accent, 0.56)
				for i = 0, 7 do -- rings round its eyes
					local angle = i * math.pi / 4
					add(body, v(0.2, 0.2, 0.1), WHITE, HEAD * CFrame.new(side * 0.29 + math.cos(angle) * 0.25, 0.04 + math.sin(angle) * 0.29, -0.52))
				end
			end
			wings(body, color, accent, 5, 1.7)
			for row = 0, 2 do -- layered chest feathers
				for i = -1, 1 do
					add(body, v(0.26, 0.24, 0.12), if (row + i) % 2 == 0 then accent:Lerp(WHITE, 0.4) else color, CFrame.new(i * 0.21, 0.04 - row * 0.24, -0.54 + row * 0.03))
				end
			end
			for i = 0, 11 do -- a slow clock of light
				local angle = i * math.pi / 6
				add(body, v(0.13, 0.13, 0.13), if i % 3 == 0 then accent else WHITE, CFrame.new(math.cos(angle) * 1.35, 0.1, math.sin(angle) * 1.35), 0, true)
				body.pieces[#body.pieces].orbit = true
			end
			for i = -1, 1 do
				add(body, v(0.32, 0.12, 0.9), color, CFrame.new(i * 0.2, -0.56, 0.86) * tilt(0.3, i * 0.18, 0), 0.05)
			end
		end,
	},
	zenith = { -- a dragon made of the night sky
		belly = rgb(255, 208, 236), paws = rgb(44, 34, 90), eyes = rgb(255, 236, 160),
		extras = function(body, color, accent)
			Fur.horns(body, rgb(236, 206, 140), rgb(255, 246, 210), 7, 0.28, v(0.36, 0.56, 0.12), 0.45, tilt(0.22, 0, 0.16))
			ear(body, -1, 0.34, 0.76, 1.2, color, accent, 0.28)
			ear(body, 1, 0.34, 0.76, 1.2, color, accent, 0.28)
			Fur.mane(body, accent, rgb(150, 210, 255), 0.7, true)
			for _, side in { -1, 1 } do
				for i = 1, 4 do -- long whiskers
					add(body, v(0.3, 0.06, 0.06), rgb(255, 222, 150), HEAD * CFrame.new(side * (0.24 + i * 0.22), -0.18 + math.sin(i * 1.4) * 0.12, -0.72 + i * 0.05) * tilt(0, 0, side * math.cos(i * 1.4) * 0.5), 0.1, true)
				end
				local root = CFrame.new(side * 0.3, 0.32, 0.3) * tilt(0, side * -0.4, side * 0.8)
				add(body, v(2.3, 0.16, 0.18), rgb(236, 206, 140), root * CFrame.new(side * 1.08, 0, 0), 0.24)
				for i = 1, 5 do
					local long = 1.6 - i * 0.17
					add(body, v(0.6, long, 0.08), if i % 2 == 0 then accent else color:Lerp(rgb(120, 130, 240), 0.5), root * CFrame.new(side * (i * 0.44 - 0.1), -long * 0.42, 0.02) * tilt(0, 0, side * (0.4 - i * 0.22)), 0.24)
				end
			end
			for i = 1, 9 do
				local wide = 0.68 - i * 0.055
				local at = CFrame.new(math.sin(i * 0.7) * 0.3, -0.62 + i * i * 0.022, 0.5 + i * 0.28) * tilt(-i * 0.1, 0, 0)
				add(body, v(wide, wide, 0.5), color, at, 0.04 + i * 0.015)
				add(body, v(0.12, 0.38, 0.22), if i % 2 == 0 then accent else rgb(150, 210, 255), at * CFrame.new(0, wide * 0.55, 0) * tilt(-0.4, 0, 0), 0.04 + i * 0.015, true)
			end
			for i = 1, 8 do -- stars across its body
				local side = if i % 2 == 0 then 1 else -1
				add(body, v(0.09, 0.09, 0.09), rgb(255, 246, 210), CFrame.new(side * (0.52 + i % 3 * 0.03), 0.3 - i * 0.1, -0.05 + i % 4 * 0.16), 0, true)
			end
		end,
	},

	-- Spirits from the Under
	gloam = { -- a round deep-sea fish that brings its own lamp
		belly = rgb(96, 108, 150), paws = rgb(36, 42, 74), eyes = rgb(190, 255, 232),
		extras = function(body, color, accent)
			for i = 0, 5 do -- the stalk of its lamp bends over its face
				add(body, v(0.12 - i * 0.008, 0.3, 0.12 - i * 0.008), rgb(74, 82, 124), HEAD * CFrame.new(0, 0.62 + math.sin(i * 0.42) * 0.72, -0.1 - (1 - math.cos(i * 0.42)) * 0.85) * tilt(-i * 0.36, 0, 0), 0.06)
			end
			add(body, v(0.4, 0.4, 0.4), accent, HEAD * CFrame.new(0, 0.94, -1.12), 0.06, true)
			for i = -3, 3 do -- crooked teeth
				local long = if i % 2 == 0 then 0.24 else 0.16
				add(body, v(0.08, long, 0.07), WHITE, HEAD * CFrame.new(i * 0.115, -0.3 + math.abs(i) * 0.02, -0.56 + math.abs(i) * 0.03) * tilt(0, 0, i * 0.08))
			end
			for _, side in { -1, 1 } do
				for i = 0, 2 do -- fins
					add(body, v(0.7 - i * 0.12, 0.1, 0.3), if i == 1 then accent:Lerp(color, 0.5) else color, CFrame.new(side * 0.72, -0.05 - i * 0.14, 0.12 + i * 0.12) * tilt(0, side * -0.5, side * (0.35 - i * 0.3)), 0.2)
				end
				for i = 1, 4 do -- lights down its side
					add(body, v(0.09, 0.11, 0.11), accent, CFrame.new(side * (0.54 + math.sin(i) * 0.03), 0.18 - i * 0.07, -0.3 + i * 0.22), 0, true)
				end
			end
			for i = 0, 4 do -- the back fin
				add(body, v(0.09, 0.66 - math.abs(i - 1.5) * 0.12, 0.24), if i % 2 == 0 then color else accent:Lerp(color, 0.6), CFrame.new(0, 0.58 - i * 0.06, -0.05 + i * 0.2) * tilt(0.5, 0, 0), 0.05)
			end
			for i = -2, 2 do -- a fan of a tail
				add(body, v(0.1, 0.24, 0.8), if i % 2 == 0 then color else accent:Lerp(color, 0.4), CFrame.new(0, 0.05 + i * 0.16, 1.05) * tilt(i * -0.34, 0, 0), 0.16)
			end
		end,
	},
	wick = { -- a mole with a candle stuck to its head
		belly = rgb(226, 196, 176), paws = rgb(246, 178, 168), eyes = rgb(255, 210, 130),
		extras = function(body, color, accent)
			add(body, v(0.34, 0.28, 0.3), rgb(255, 150, 156), HEAD * CFrame.new(0, -0.02, -0.72))
			for i = 0, 7 do -- a star of a nose
				local angle = i * math.pi / 4
				add(body, v(0.11, 0.24, 0.1), rgb(255, 170, 170), HEAD * CFrame.new(math.cos(angle) * 0.18, -0.02 + math.sin(angle) * 0.18, -0.8) * tilt(0, 0, angle - math.pi / 2), 0.04)
			end
			add(body, v(0.6, 0.12, 0.6), rgb(238, 224, 200), HEAD * CFrame.new(0, 0.58, 0.02)) -- melted wax
			add(body, v(0.34, 0.62, 0.34), rgb(250, 240, 220), HEAD * CFrame.new(0, 0.86, 0.02))
			for i, drip in { 0.3, 0.44, 0.24, 0.36 } do
				local angle = i * math.pi / 2 + 0.5
				add(body, v(0.11, drip, 0.11), rgb(250, 240, 220), HEAD * CFrame.new(math.cos(angle) * 0.19, 1.08 - drip / 2, 0.02 + math.sin(angle) * 0.19))
			end
			add(body, v(0.05, 0.16, 0.05), INK, HEAD * CFrame.new(0, 1.22, 0.02))
			add(body, v(0.24, 0.42, 0.24), accent, HEAD * CFrame.new(0, 1.42, 0.02), 0.1, true)
			add(body, v(0.12, 0.2, 0.12), WHITE, HEAD * CFrame.new(0, 1.36, 0.02), 0.1, true)
			for _, side in { -1, 1 } do
				ear(body, side, 0.3, 0.32, 0.9, color, rgb(255, 178, 168), 0.36)
				for i = -1, 1 do -- digging claws
					add(body, v(0.11, 0.12, 0.36), rgb(255, 236, 214), CFrame.new(side * 0.36 + i * 0.13, -0.8, -0.72) * tilt(0.25, i * -0.2, 0))
				end
			end
			ruff(body, color:Lerp(WHITE, 0.2), 0.95)
			add(body, v(0.16, 0.16, 0.5), rgb(246, 178, 168), CFrame.new(0, -0.4, 0.86) * tilt(-0.4, 0, 0), 0.1)
		end,
	},
	murmur = { -- a pale salamander that has never seen the sun
		belly = rgb(255, 238, 240), paws = rgb(250, 206, 214), eyes = rgb(140, 110, 230),
		extras = function(body, color, accent)
			for _, side in { -1, 1 } do
				for i = 0, 2 do -- feathery gills
					local root = HEAD * CFrame.new(side * 0.5, 0.3 - i * 0.24, 0.12) * tilt(0, side * -0.4, side * (0.7 - i * 0.55))
					add(body, v(0.86, 0.1, 0.1), accent, root * CFrame.new(side * 0.4, 0, 0), 0.12)
					for tuft = 1, 4 do
						add(body, v(0.07, 0.36 - tuft * 0.04, 0.07), accent:Lerp(WHITE, 0.35), root * CFrame.new(side * tuft * 0.2, 0.05, 0) * tilt(0, 0, side * -0.4), 0.14, tuft == 4)
					end
				end
				for i = 1, 5 do -- glowing freckles
					add(body, v(0.08, 0.1, 0.1), accent, CFrame.new(side * 0.53, 0.2 - i % 2 * 0.16, -0.3 + i * 0.17), 0, true)
				end
			end
			for i = 1, 8 do -- a long flat tail with a fin on it
				local wide = 0.66 - i * 0.065
				local at = CFrame.new(math.sin(i * 0.6) * 0.22, -0.58 + i * i * 0.012, 0.46 + i * 0.28) * tilt(-i * 0.05, 0, 0)
				add(body, v(wide * 0.7, wide, 0.46), color, at, 0.04 + i * 0.018)
				add(body, v(0.07, 0.4, 0.36), accent:Lerp(WHITE, 0.45), at * CFrame.new(0, wide * 0.52, 0), 0.04 + i * 0.018)
			end
			for i = 0, 3 do
				add(body, v(0.08, 0.3, 0.3), accent:Lerp(WHITE, 0.45), CFrame.new(0, 0.62 - i * 0.05, -0.1 + i * 0.22), 0.04)
			end
		end,
	},
	rattle = { -- a fox that lost everything but its bones, and doesn't mind
		belly = rgb(72, 66, 92), paws = rgb(230, 226, 212), eyes = rgb(150, 255, 236),
		extras = function(body, color, accent)
			local BONE = rgb(238, 232, 214)
			add(body, v(1.06, 0.56, 0.72), BONE, HEAD * CFrame.new(0, 0.4, -0.27)) -- a skull for a mask
			add(body, v(0.42, 0.3, 0.52), BONE, HEAD * CFrame.new(0, -0.14, -0.66))
			add(body, v(0.16, 0.12, 0.1), INK, HEAD * CFrame.new(0, -0.08, -0.94))
			for _, side in { -1, 1 } do
				ear(body, side, 0.62, 1.2, 0.4, BONE, INK)
				add(body, v(0.14, 0.44, 0.14), BONE, HEAD * CFrame.new(side * 0.5, -0.08, -0.36) * tilt(0, 0, side * 0.3))
				for i = -1, 1 do
					add(body, v(0.07, 0.13, 0.07), WHITE, HEAD * CFrame.new(side * (0.08 + math.abs(i) * 0.03), -0.33, -0.72 + i * 0.11))
				end
				for i = 0, 3 do -- ribs
					add(body, v(0.13, 0.56 - i * 0.05, 0.12), BONE, CFrame.new(side * 0.52, -0.06, -0.24 + i * 0.22) * tilt(0.12, 0, side * 0.24), 0.01)
				end
			end
			add(body, v(0.46, 0.46, 0.46), accent, CFrame.new(0, -0.02, -0.52), 0.04, true) -- what keeps it going
			for i = 0, 4 do -- a spine, all the way to the tail
				add(body, v(0.24, 0.2, 0.16), BONE, CFrame.new(0, 0.54 - i * 0.05, -0.2 + i * 0.22) * tilt(0.2, 0, 0))
			end
			for i = 1, 8 do
				local wide = 0.32 - i * 0.022
				add(body, v(wide, wide, 0.2), BONE, CFrame.new(0, -0.3 + i * i * 0.024, 0.66 + i * 0.22 - i * i * 0.008) * tilt(-i * 0.14, 0, 0), 0.05 + i * 0.02)
			end
			for i = 0, 3 do -- a cold flame where the tail should end
				local size = 0.62 - i * 0.13
				add(body, v(size, size * 1.3, size), if i == 3 then WHITE else accent, CFrame.new(0, 1.36 + i * 0.3, 1.94 - i * 0.05), 0.2 + i * 0.03, true)
			end
		end,
	},
	veil = { -- a manta ray that swims through the air
		belly = rgb(206, 230, 255), paws = rgb(34, 50, 96), eyes = rgb(220, 244, 255),
		extras = function(body, color, accent)
			for _, side in { -1, 1 } do
				local at = CFrame.new(side * 0.4, 0.16, 0.1)
				for i = 1, 7 do -- wide wings that taper to a tip
					local deep = 1.7 - i * 0.2
					local place = at * CFrame.new(side * i * 0.33, math.sin(i * 0.5) * 0.24, i * 0.09)
					add(body, v(0.4, 0.2 - i * 0.015, deep), if i == 7 then accent else color, place * tilt(0, 0, side * (0.35 - i * 0.12)), 0.06 + i * 0.035)
					add(body, v(0.38, 0.08, deep * 0.86), rgb(206, 230, 255), place * CFrame.new(0, -0.1, 0) * tilt(0, 0, side * (0.35 - i * 0.12)), 0.06 + i * 0.035)
					if i % 2 == 0 then
						add(body, v(0.16, 0.08, 0.16), accent, place * CFrame.new(0, 0.11, -0.1), 0.06 + i * 0.035, true)
						add(body, v(0.1, 0.08, 0.1), accent, place * CFrame.new(0, 0.1, 0.24), 0.06 + i * 0.035, true)
					end
				end
				for i = 0, 2 do -- the two curled fins by its mouth
					add(body, v(0.16, 0.3, 0.3), if i == 2 then accent else color, HEAD * CFrame.new(side * (0.42 - i * 0.05), -0.1 - i * 0.12, -0.6 - i * 0.18) * tilt(0.4, 0, 0), 0.05)
				end
			end
			for i = 1, 11 do
				local wide = 0.24 - i * 0.015
				add(body, v(wide, wide, 0.4), if i > 8 then accent else color, CFrame.new(math.sin(i * 0.5) * 0.18, -0.2 + i * 0.03, 0.5 + i * 0.3), 0.03 + i * 0.02, i > 8)
			end
			for i = 0, 8 do -- a ring of drifting lights
				local angle = i * math.pi * 2 / 9
				add(body, v(0.11, 0.11, 0.11), if i % 3 == 0 then WHITE else accent, CFrame.new(math.cos(angle) * 1.7, 0.7 + math.sin(i * 2) * 0.3, math.sin(angle) * 1.7), 0, true)
				body.pieces[#body.pieces].orbit = true
			end
		end,
	},
	whisper = { -- a scrap of the Hush that decided to be nice
		belly = rgb(46, 40, 76), paws = rgb(18, 16, 34), eyes = rgb(236, 226, 255),
		extras = function(body, color, accent)
			for i = 0, 8 do -- a hood of torn cloth
				local angle = (i - 4) * 0.36
				add(body, v(0.34, 0.92 - math.abs(i - 4) * 0.07, 0.16), if i % 2 == 0 then color else rgb(40, 36, 68), HEAD * CFrame.new(math.sin(angle) * 0.66, 0.36 + math.cos(angle) * 0.18, 0.06 + math.cos(angle) * 0.14) * tilt(-0.2, 0, -angle * 0.9), 0.07)
			end
			for i = 0, 10 do -- and a cloak that never quite touches the ground
				local angle = i * math.pi * 2 / 11
				local long = 0.86 + (i % 3) * 0.2
				add(body, v(0.36, long, 0.12), if i % 2 == 0 then color else rgb(40, 36, 68), CFrame.new(math.sin(angle) * 0.62, -0.36 - (i % 3) * 0.06, math.cos(angle) * 0.66 + 0.1) * tilt(math.cos(angle) * 0.25, 0, math.sin(angle) * 0.25) * tilt(0, angle, 0), 0.12)
			end
			for _, side in { -1, 1 } do
				for i = 1, 5 do -- long horns of moonlight
					add(body, v(0.17 - i * 0.02, 0.36, 0.17 - i * 0.02), if i > 2 then accent else rgb(110, 92, 170), HEAD * CFrame.new(side * (0.34 + math.sin(i * 0.5) * 0.34), 0.62 + i * 0.24, 0.12) * tilt(0, 0, side * (-0.6 + i * 0.24)), 0.03, i > 2)
				end
				for i = 0, 3 do -- sleeves with nobody in them
					add(body, v(0.32 - i * 0.05, 0.3, 0.3), if i == 3 then accent else color, CFrame.new(side * (0.66 + i * 0.18), 0.12 - i * 0.12, -0.3 - i * 0.1), 0.14 + i * 0.04, i == 3)
				end
			end
			add(body, v(0.3, 0.42, 0.1), accent, CFrame.new(0, 0.06, -0.72), 0.03, true) -- the heartseed it keeps
			add(body, v(0.15, 0.22, 0.12), WHITE, CFrame.new(0, 0.04, -0.75), 0.03, true)
			for i = 0, 9 do -- its own small, quiet moon and stars
				local angle = i * math.pi / 5
				local size = if i == 0 then 0.36 else 0.09 + i % 3 * 0.03
				add(body, v(size, size, size), if i % 2 == 0 then WHITE else accent, CFrame.new(math.cos(angle) * 1.5, 1 + math.sin(i * 1.7) * 0.5, math.sin(angle) * 1.5), 0, true)
				body.pieces[#body.pieces].orbit = true
			end
		end,
	},
	-- More wild spirits
	pickle = { -- a gator pup with a lily pad hat
		belly = rgb(236, 226, 160), paws = rgb(84, 134, 72), eyes = rgb(255, 196, 70),
		extras = function(body, color, accent)
			add(body, v(0.62, 0.3, 1), color, HEAD * CFrame.new(0, -0.1, -0.82)) -- a long snout
			add(body, v(0.54, 0.18, 0.92), accent, HEAD * CFrame.new(0, -0.31, -0.76) * tilt(-0.12, 0, 0))
			for _, side in { -1, 1 } do
				add(body, v(0.12, 0.12, 0.12), rgb(70, 110, 62), HEAD * CFrame.new(side * 0.15, 0.06, -1.26))
				for i = 0, 3 do -- a toothy grin
					add(body, v(0.07, 0.14, 0.07), WHITE, HEAD * CFrame.new(side * 0.25, -0.25, -0.62 - i * 0.18))
				end
			end
			for i = 1, 8 do -- a heavy tail with two rows of ridges
				local wide = 0.66 - i * 0.062
				local at = CFrame.new(math.sin(i * 0.5) * 0.16, -0.62 + i * i * 0.006, 0.46 + i * 0.28)
				add(body, v(wide, wide * 0.84, 0.46), color, at, 0.03 + i * 0.018)
				for _, side in { -1, 1 } do
					add(body, v(0.1, 0.24, 0.2), rgb(80, 128, 70), at * CFrame.new(side * wide * 0.26, wide * 0.42, 0), 0.03 + i * 0.018)
				end
			end
			for i = 0, 3 do
				add(body, v(0.4, 0.2, 0.18), rgb(80, 128, 70), CFrame.new(0, 0.5 - i * 0.1, i * 0.2))
			end
			add(body, v(0.9, 0.09, 0.86), rgb(78, 156, 84), HEAD * CFrame.new(0.1, 0.62, 0) * tilt(0.1, 0, -0.14))
			for i = 0, 4 do
				local angle = i * math.pi * 2 / 5
				add(body, v(0.18, 0.2, 0.12), rgb(255, 190, 214), HEAD * CFrame.new(0.2 + math.cos(angle) * 0.12, 0.76, math.sin(angle) * 0.12))
			end
		end,
	},
	nutmeg = { -- a sloth that brought its own branch
		belly = rgb(238, 220, 190), paws = rgb(120, 92, 72), eyes = rgb(70, 50, 44),
		extras = function(body, color, accent)
			add(body, v(1.02, 0.86, 0.36), rgb(246, 230, 200), HEAD * CFrame.new(0, 0.02, -0.4)) -- a pale round face
			for _, side in { -1, 1 } do
				add(body, v(0.42, 0.24, 0.12), rgb(104, 76, 62), HEAD * CFrame.new(side * 0.36, 0.02, -0.55) * tilt(0, 0, side * -0.45))
				add(body, v(0.13, 0.13, 0.08), INK, HEAD * CFrame.new(side * 0.28, 0.06, -0.62))
				for i = -1, 1 do -- long hooked claws
					add(body, v(0.09, 0.1, 0.42), rgb(248, 236, 214), CFrame.new(side * 0.34 + i * 0.13, -0.84, -0.8) * tilt(0.3, 0, 0))
				end
				for i = 0, 3 do -- shaggy sides
					add(body, v(0.24, 0.74, 0.3), color:Lerp(INK, i % 2 * 0.12), CFrame.new(side * 0.56, -0.22, -0.18 + i * 0.24) * tilt(0, 0, side * 0.18), 0.05)
				end
			end
			add(body, v(0.2, 0.14, 0.12), INK, HEAD * CFrame.new(0, -0.12, -0.62))
			for i = -2, 2 do -- messy hair
				add(body, v(0.22, 0.56, 0.24), color, HEAD * CFrame.new(i * 0.18, 0.56, 0.02) * tilt(-0.4, 0, i * -0.32), 0.05)
			end
			add(body, v(2.5, 0.2, 0.2), rgb(118, 84, 60), CFrame.new(0, 0.62, 0.42) * tilt(0, 0, 0.1), 0.03)
			for i = 0, 5 do
				local side = if i % 2 == 0 then 1 else -1
				add(body, v(0.42, 0.1, 0.26), accent:Lerp(WHITE, i % 3 * 0.12), CFrame.new(side * (0.7 + i * 0.1), 0.74 + side * 0.08, 0.42 + i % 3 * 0.12) * tilt(0.2, i, side * 0.3), 0.08)
			end
		end,
	},
	clover = { -- a highland calf you can't see the eyes of
		belly = rgb(240, 200, 160), paws = rgb(92, 62, 48), eyes = rgb(80, 50, 40),
		extras = function(body, color, accent)
			for _, side in { -1, 1 } do -- wide horns that turn up at the ends
				for i, bend in { { 0.6, 0.36, 0.1 }, { 0.92, 0.4, 0.25 }, { 1.2, 0.54, 0.7 }, { 1.36, 0.8, 1.2 } } do
					add(body, v(0.42 - i * 0.03, 0.26 - i * 0.04, 0.26 - i * 0.04), if i == 4 then rgb(90, 70, 60) else rgb(246, 230, 200), HEAD * CFrame.new(side * bend[1], bend[2], 0.06) * tilt(0, 0, side * bend[3]))
				end
				ear(body, side, 0.36, 0.62, 1.45, color, ROSE, 0.2)
			end
			add(body, v(0.66, 0.42, 0.4), rgb(250, 206, 184), HEAD * CFrame.new(0, -0.26, -0.58))
			for _, side in { -1, 1 } do
				add(body, v(0.1, 0.12, 0.06), rgb(150, 90, 84), HEAD * CFrame.new(side * 0.15, -0.24, -0.78))
			end
			for i = -3, 3 do -- a long fringe
				add(body, v(0.2, 0.74 - math.abs(i) * 0.05, 0.16), if i % 2 == 0 then color else color:Lerp(WHITE, 0.18), HEAD * CFrame.new(i * 0.15, 0.24, -0.56 + math.abs(i) * 0.05) * tilt(-0.12, 0, i * 0.1), 0.05)
			end
			for i = 0, 11 do -- a coat that reaches the ground
				local angle = i * math.pi / 6
				add(body, v(0.34, 0.86, 0.26), if i % 2 == 0 then color else color:Lerp(INK, 0.14), CFrame.new(math.cos(angle) * 0.54, -0.42, 0.12 + math.sin(angle) * 0.6) * tilt(0, -angle + math.pi / 2, 0), 0.03)
			end
			for i = 0, 3 do -- a four-leaf clover
				local angle = i * math.pi / 2 + 0.78
				add(body, v(0.26, 0.26, 0.1), accent, HEAD * CFrame.new(0.42 + math.cos(angle) * 0.15, 0.62 + math.sin(angle) * 0.15, -0.44), 0.04)
			end
			Fur.tail(body, color, rgb(92, 62, 48), 5, 0.24)
		end,
	},
	dapple = { -- a giraffe calf, all neck
		belly = CREAM, paws = rgb(120, 78, 56), eyes = rgb(74, 50, 40),
		extras = function(body, color, accent)
			for _, side in { -1, 1 } do
				ear(body, side, 0.32, 0.66, 1.2, color, ROSE, 0.42)
				add(body, v(0.14, 0.52, 0.14), color, HEAD * CFrame.new(side * 0.2, 0.74, 0)) -- little horns
				add(body, v(0.24, 0.2, 0.24), accent, HEAD * CFrame.new(side * 0.2, 1.02, 0))
				for i = 0, 7 do -- patches
					add(body, v(0.09, 0.28, 0.26), accent, CFrame.new(side * (0.53 + i % 2 * 0.02), 0.26 - i // 2 * 0.2, -0.22 + i % 2 * 0.36 + i // 2 * 0.08) * tilt(i, 0, 0))
				end
			end
			add(body, v(0.5, 0.42, 0.62), CREAM, HEAD * CFrame.new(0, -0.18, -0.6))
			for i = 0, 3 do -- a thick neck, and a scarf round it
				add(body, v(0.7 - i * 0.05, 0.36, 0.62 - i * 0.04), color, CFrame.new(0, 0.16 + i * 0.13, -0.22 - i * 0.05))
			end
			for i = 0, 8 do
				local angle = i * math.pi * 2 / 9
				add(body, v(0.32, 0.24, 0.2), if i % 2 == 0 then rgb(74, 150, 170) else WHITE, CFrame.new(math.cos(angle) * 0.46, 0.26, -0.24 + math.sin(angle) * 0.42) * tilt(0, -angle + math.pi / 2, 0))
			end
			Fur.mane(body, accent, rgb(120, 70, 44), 0.42)
			Fur.tail(body, color, accent, 5, 0.22)
		end,
	},
	-- The people of the Under's spirits
	of_mira = { -- a mountain goat hung with bells
		belly = WHITE, paws = rgb(84, 72, 76), eyes = rgb(200, 140, 60),
		extras = function(body, color, accent)
			Fur.horns(body, rgb(120, 100, 96), rgb(170, 146, 130), 8, 0.32, v(0.3, 0.6, 0.02), 0.25, tilt(0.34, 0, 0.05))
			ear(body, -1, 0.26, 0.66, 1.6, color, ROSE, 0.2)
			ear(body, 1, 0.26, 0.66, 1.6, color, ROSE, 0.2)
			for i = 0, 3 do -- a beard
				add(body, v(0.3 - i * 0.06, 0.24, 0.2), WHITE, HEAD * CFrame.new(0, -0.5 - i * 0.16, -0.5 + i * 0.03), 0.05)
			end
			ruff(body, WHITE, 1.1)
			for i = -1, 1 do -- three bronze bells on a red cord
				local at = CFrame.new(i * 0.36, -0.04 - (1 - math.abs(i)) * 0.14, -0.82 + math.abs(i) * 0.14)
				add(body, v(0.3, 0.3, 0.3), accent, at, 0.08)
				add(body, v(0.38, 0.1, 0.38), rgb(250, 206, 120), at * CFrame.new(0, -0.14, 0), 0.08)
				add(body, v(0.1, 0.12, 0.1), rgb(110, 70, 40), at * CFrame.new(0, -0.22, 0), 0.1)
			end
			for i = 0, 7 do
				local angle = i * math.pi / 4
				add(body, v(0.42, 0.1, 0.12), rgb(200, 54, 54), CFrame.new(math.cos(angle) * 0.56, 0.2, math.sin(angle) * 0.5 - 0.22) * tilt(0, -angle + math.pi / 2, 0))
			end
			add(body, v(0.34, 0.44, 0.3), WHITE, CFrame.new(0, -0.2, 0.84) * tilt(-0.6, 0, 0), 0.12)
		end,
	},
	of_taro = { -- a lemur with a ringed tail taller than it is
		belly = WHITE, paws = rgb(52, 50, 60), eyes = rgb(255, 170, 40),
		extras = function(body, color, accent)
			for _, side in { -1, 1 } do
				ear(body, side, 0.5, 0.62, 0.7, WHITE, rgb(60, 56, 66), 0.5)
				add(body, v(0.42, 0.48, 0.14), rgb(50, 48, 58), HEAD * CFrame.new(side * 0.3, 0.04, -0.5) * tilt(0, 0, side * 0.3))
			end
			add(body, v(0.32, 0.26, 0.4), rgb(50, 48, 58), HEAD * CFrame.new(0, -0.2, -0.66))
			for i = 0, 12 do -- up, over and curled at the top
				local bend = math.min(i, 9) * 0.17 + math.max(0, i - 9) * 0.6
				add(body, v(0.44, 0.44, 0.36), if i % 2 == 0 then rgb(50, 48, 58) else WHITE, CFrame.new(0, -0.5 + i * 0.25 - math.max(0, i - 9) * 0.2, 0.62 + math.sin(bend) * 0.72) * tilt(1.2 - bend * 0.3, 0, 0), 0.02 + i * 0.012)
			end
			for i = -1, 1, 2 do -- a coil of rope over its shoulder
				for n = 0, 6 do
					local angle = n * math.pi / 6
					add(body, v(0.34, 0.13, 0.13), rgb(214, 180, 120), CFrame.new(math.cos(angle) * 0.62, 0.2 + i * 0.07 - math.cos(angle) * 0.3, -math.sin(angle) * 0.62) * tilt(0, angle + math.pi / 2, 0.4))
				end
			end
			add(body, v(0.16, 0.34, 0.12), accent, HEAD * CFrame.new(0, 0.5, -0.46) * tilt(-0.5, 0, 0), 0.03, true)
		end,
	},
	of_oren = { -- an armadillo in a dojo guard's armor
		belly = rgb(226, 190, 160), paws = rgb(90, 58, 54), eyes = rgb(255, 120, 90),
		extras = function(body, color, accent)
			for i = 0, 5 do -- plates over its back
				local swell = math.sin((i + 0.6) / 6.4 * math.pi)
				add(body, v(0.8 + swell * 0.56, 0.7 + swell * 0.5, 0.3), if i % 2 == 0 then color else color:Lerp(INK, 0.25), CFrame.new(0, -0.02 + swell * 0.1, -0.28 + i * 0.25) * tilt(0.2, 0, 0))
				add(body, v(0.86 + swell * 0.56, 0.09, 0.1), accent, CFrame.new(0, 0.2 + swell * 0.24, -0.18 + i * 0.25))
			end
			ear(body, -1, 0.28, 0.7, 0.45, rgb(226, 190, 160), ROSE)
			ear(body, 1, 0.28, 0.7, 0.45, rgb(226, 190, 160), ROSE)
			add(body, v(0.36, 0.28, 0.6), rgb(226, 190, 160), HEAD * CFrame.new(0, -0.2, -0.7))
			add(body, v(0.8, 0.2, 0.5), color, HEAD * CFrame.new(0, 0.5, -0.24) * tilt(0.2, 0, 0))
			for i = 0, 8 do -- a red headband
				local angle = i * math.pi * 2 / 9
				add(body, v(0.48, 0.15, 0.12), rgb(206, 60, 56), HEAD * CFrame.new(math.cos(angle) * 0.64, 0.3, math.sin(angle) * 0.56) * tilt(0, -angle + math.pi / 2, 0))
			end
			for i = 0, 2 do
				add(body, v(0.14, 0.12, 0.44), rgb(206, 60, 56), HEAD * CFrame.new(0.14, 0.24 - i * 0.07, 0.76 + i * 0.32) * tilt(0.2, 0.2, 0), 0.12 + i * 0.05)
			end
			add(body, v(0.13, 2.1, 0.13), rgb(196, 150, 96), CFrame.new(0.2, 0.42, 0.72) * tilt(0, 0, 0.9)) -- a wooden sword
			add(body, v(0.28, 0.08, 0.28), INK, CFrame.new(0.66, 0.06, 0.72) * tilt(0, 0, 0.9))
			Fur.tail(body, color, accent, 6, 0.32)
		end,
	},
	of_ines = { -- a seahorse that carries a diver's light
		belly = rgb(255, 240, 210), paws = rgb(82, 138, 190), eyes = rgb(50, 70, 120),
		extras = function(body, color, accent)
			add(body, v(0.28, 0.26, 0.86), color, HEAD * CFrame.new(0, -0.14, -0.84)) -- a tube of a nose
			add(body, v(0.36, 0.34, 0.16), accent, HEAD * CFrame.new(0, -0.14, -1.24))
			for i = 0, 5 do -- a crest like a crown of coral
				add(body, v(0.13, 0.56 - math.abs(i - 1.5) * 0.09, 0.22), if i % 2 == 0 then accent else color, HEAD * CFrame.new(0, 0.7 - i * 0.12, -0.24 + i * 0.18) * tilt(0.3 + i * 0.16, 0, 0), 0.05)
			end
			for _, side in { -1, 1 } do
				for i = 0, 2 do -- small fast fins
					add(body, v(0.6 - i * 0.12, 0.24, 0.07), accent:Lerp(WHITE, 0.3), CFrame.new(side * 0.72, 0.1 - i * 0.18, 0.2) * tilt(0, side * -0.5, side * (0.4 - i * 0.35)), 0.3)
				end
			end
			for i = 0, 2 do -- ridges on its belly
				add(body, v(0.72, 0.1, 0.2), rgb(250, 214, 150), CFrame.new(0, 0.1 - i * 0.2, -0.46 + i * 0.03))
			end
			for i = 0, 11 do -- a tail in a spiral
				local turn, out = 0.6 + i * 0.52, 0.86 - i * 0.055
				local wide = 0.5 - i * 0.03
				add(body, v(wide * 0.8, wide, wide), if i % 2 == 0 then color else color:Lerp(accent, 0.35), CFrame.new(0, -0.35 - math.sin(turn) * out * 0.7, 1.15 - math.cos(turn) * out), 0.03)
			end
			add(body, v(0.34, 0.42, 0.34), rgb(120, 96, 60), CFrame.new(0.62, -0.3, -0.5), 0.1)
			add(body, v(0.26, 0.3, 0.38), rgb(255, 230, 150), CFrame.new(0.62, -0.3, -0.52), 0.1, true)
		end,
	},
	inkling = { -- an octopus with a letter to deliver
		belly = rgb(180, 146, 206), paws = rgb(120, 86, 150), eyes = rgb(255, 226, 150),
		extras = function(body, color, accent)
			add(body, v(1.36, 1.24, 1.3), color, HEAD * CFrame.new(0, 0.5, 0.34) * tilt(0.4, 0, 0)) -- a big soft head
			for i = 0, 5 do
				add(body, v(0.18, 0.12, 0.18), rgb(196, 160, 222), HEAD * CFrame.new(math.cos(i * 2.2) * 0.5, 0.82 + i % 3 * 0.12, 0.2 + math.sin(i * 2.2) * 0.42))
			end
			for arm = 0, 5 do
				local angle = arm * math.pi / 3 + 0.5
				for i = 0, 4 do
					local out = 0.5 + i * 0.26
					local wide = 0.36 - i * 0.05
					local at = CFrame.new(math.cos(angle) * out, -0.66 - math.sin(i * 0.9) * 0.16 + i * i * 0.035, 0.1 + math.sin(angle) * out)
					add(body, v(wide, wide, wide), color:Lerp(rgb(180, 146, 206), i * 0.12), at, 0.05 + i * 0.03)
					add(body, v(wide * 0.5, 0.08, wide * 0.5), rgb(255, 206, 220), at * CFrame.new(0, -wide * 0.42, 0), 0.05 + i * 0.03)
				end
			end
			add(body, v(0.86, 0.58, 0.07), accent, CFrame.new(0, -0.26, -0.96) * tilt(-0.2, 0, 0.08), 0.04) -- the envelope
			for _, side in { -1, 1 } do
				add(body, v(0.48, 0.05, 0.03), rgb(196, 160, 130), CFrame.new(side * 0.2, -0.14, -1.02) * tilt(-0.2, 0, side * 0.5), 0.04)
			end
			add(body, v(0.18, 0.18, 0.08), rgb(200, 50, 60), CFrame.new(0, -0.24, -1.02), 0.04)
			add(body, v(0.9, 0.5, 0.7), rgb(46, 40, 80), HEAD * CFrame.new(0, 1.18, 0.4) * tilt(0.3, 0, 0)) -- a postman's cap
			add(body, v(0.86, 0.09, 0.5), rgb(30, 26, 54), HEAD * CFrame.new(0, 0.96, -0.2) * tilt(0.2, 0, 0))
			add(body, v(0.18, 0.18, 0.08), rgb(255, 214, 110), HEAD * CFrame.new(0, 1.16, -0.02), 0, true)
		end,
	},
	vow = { -- a black swan with gold mended into its feathers
		belly = rgb(66, 62, 88), paws = rgb(200, 90, 70), eyes = rgb(255, 214, 150), bird = true,
		extras = function(body, color, accent)
			Fur.beak(body, rgb(230, 74, 62), 0.5, 0.26)
			add(body, v(0.2, 0.18, 0.14), WHITE, HEAD * CFrame.new(0, -0.06, -0.94))
			for i = 0, 5 do -- a long curved throat
				local bend = i / 5 * math.pi
				add(body, v(0.46, 0.4, 0.46), color, CFrame.new(0, -0.16 + i * 0.2, -0.5 - math.sin(bend) * 0.24))
			end
			for _, side in { -1, 1 } do -- wings held up like a boat's sails
				for row = 0, 2 do
					for i = 0, 3 do
						local at = CFrame.new(side * (0.56 + row * 0.1), 0.1 + row * 0.32, 0.02 + i * 0.3) * tilt(0.55 + i * 0.12, 0, side * (0.25 + row * 0.14))
						add(body, v(0.14, 0.86, 0.4), if (row + i) % 2 == 0 then color else rgb(66, 62, 88), at, 0.06 + row * 0.03)
						if (row + i) % 3 == 1 then
							add(body, v(0.16, 0.62, 0.06), accent, at, 0.06 + row * 0.03, true)
						end
					end
				end
			end
			for i = -2, 2 do
				add(body, v(0.24, 0.12, 0.9), color, CFrame.new(i * 0.16, -0.2, 0.98) * tilt(-0.5, i * 0.16, 0), 0.05)
			end
			for i = 0, 6 do -- a small crown
				local angle = i * math.pi * 2 / 7
				add(body, v(0.09, 0.26 + i % 2 * 0.12, 0.09), accent, HEAD * CFrame.new(math.cos(angle) * 0.26, 0.72, math.sin(angle) * 0.26), 0, true)
			end
		end,
	},
	-- Summit: friends you meet by rebirthing
	tumble = { -- a pangolin, ready to roll
		belly = rgb(246, 214, 180), paws = rgb(128, 90, 66), eyes = rgb(60, 40, 36),
		extras = function(body, color, accent)
			for row = 0, 6 do -- overlapping scales from head to tail
				local wide = math.sin((row + 1.4) / 8.6 * math.pi)
				for i = -2, 2 do
					add(body, v(0.42, 0.13, 0.5), if (row + i) % 2 == 0 then color else accent:Lerp(color, 0.4), CFrame.new(i * 0.26 * wide, 0.56 - math.abs(i) * 0.15 - row * 0.03, -0.24 + row * 0.22) * tilt(0.42, 0, i * -0.42), 0.02)
				end
			end
			for i = 1, 8 do
				local wide = 0.8 - i * 0.075
				local at = CFrame.new(0, -0.42 - i * 0.02 + i * i * 0.012, 0.86 + i * 0.24)
				add(body, v(wide, 0.34, 0.42), if i % 2 == 0 then color else accent, at * tilt(0.3, 0, 0), 0.03 + i * 0.015)
				for _, side in { -1, 1 } do
					add(body, v(0.24, 0.12, 0.3), color, at * CFrame.new(side * wide * 0.45, 0, 0.06) * tilt(0, side * 0.4, 0), 0.03 + i * 0.015)
				end
			end
			for i = -1, 1 do
				for n = 0, 1 do
					add(body, v(0.4, 0.13, 0.42), if (i + n) % 2 == 0 then color else accent, HEAD * CFrame.new(i * 0.28, 0.52 - math.abs(i) * 0.08, -0.14 + n * 0.32) * tilt(0.35, 0, i * -0.3))
				end
			end
			add(body, v(0.32, 0.26, 0.66), rgb(246, 214, 180), HEAD * CFrame.new(0, -0.2, -0.74))
			add(body, v(0.16, 0.13, 0.1), INK, HEAD * CFrame.new(0, -0.14, -1.08))
			ear(body, -1, 0.26, 0.3, 0.9, rgb(246, 214, 180), ROSE, 0.2)
			ear(body, 1, 0.26, 0.3, 0.9, rgb(246, 214, 180), ROSE, 0.2)
		end,
	},
	truffle = { -- a tapir that eats bad dreams
		belly = rgb(250, 246, 252), paws = rgb(44, 40, 60), eyes = rgb(170, 140, 240),
		extras = function(body, color, accent)
			add(body, v(1.24, 1.16, 0.92), accent, CFrame.new(0, -0.1, 0.42)) -- a white blanket
			for i = 0, 3 do -- a bendy nose
				add(body, v(0.42 - i * 0.05, 0.38 - i * 0.04, 0.3), if i == 3 then rgb(255, 176, 190) else color, HEAD * CFrame.new(0, -0.14 - i * i * 0.06, -0.62 - i * 0.18) * tilt(i * 0.25, 0, 0), 0.03 + i * 0.03)
			end
			ear(body, -1, 0.36, 0.54, 0.6, color, accent, 0.54)
			ear(body, 1, 0.36, 0.54, 0.6, color, accent, 0.54)
			for i = 0, 6 do -- a crescent moon asleep on its back
				local angle = -1.3 + i * 0.43
				local thick = 0.12 + math.sin(i / 6 * math.pi) * 0.2
				add(body, v(thick, 0.26, 0.2), rgb(255, 232, 150), CFrame.new(-0.1 + math.cos(angle) * 0.4, 1.02 + math.sin(angle) * 0.4, 0.5) * tilt(0, 0, angle), 0.03, true)
			end
			for i = 0, 5 do -- dream bubbles
				local angle = i * math.pi / 3
				local wide = 0.16 + i % 3 * 0.07
				add(body, v(wide, wide, wide), if i % 2 == 0 then rgb(200, 180, 255) else rgb(255, 200, 230), CFrame.new(math.cos(angle) * 1.4, 0.3 + math.sin(i * 2) * 0.4, math.sin(angle) * 1.4), 0, true)
				body.pieces[#body.pieces].orbit = true
			end
			add(body, v(0.2, 0.24, 0.2), accent, CFrame.new(0, -0.1, 0.94))
		end,
	},
	marble = { -- a snow leopard with a tail like a scarf
		belly = WHITE, paws = rgb(214, 220, 232), eyes = rgb(80, 190, 210),
		extras = function(body, color, accent)
			ear(body, -1, 0.44, 0.46, 0.62, color, accent, 0.62)
			ear(body, 1, 0.44, 0.46, 0.62, color, accent, 0.62)
			ruff(body, WHITE, 1.15)
			for _, side in { -1, 1 } do
				for i = 0, 4 do -- rosettes: a dark ring and a grey middle
					local at = CFrame.new(side * (0.53 + i % 2 * 0.02), 0.2 - i // 2 * 0.26, -0.1 + i % 2 * 0.36 + i // 2 * 0.1)
					add(body, v(0.08, 0.26, 0.26), accent, at)
					add(body, v(0.1, 0.13, 0.13), rgb(186, 192, 208), at)
				end
				for i = 0, 1 do
					add(body, v(0.13, 0.1, 0.09), accent, HEAD * CFrame.new(side * (0.16 + i * 0.2), 0.42 - i * 0.05, -0.48))
				end
				add(body, v(0.42, 0.03, 0.03), WHITE, HEAD * CFrame.new(side * 0.56, -0.2, -0.5) * tilt(0, 0, side * 0.1))
			end
			for i = 0, 13 do -- it wraps right round in front
				local angle = 1.55 - i * 0.2
				local out = 0.94 + math.sin(i / 13 * math.pi) * 0.14
				add(body, v(0.46, 0.46, 0.42), if i % 3 == 2 then accent else color, CFrame.new(math.cos(angle) * out, -0.52 + math.sin(i * 0.5) * 0.05, math.sin(angle) * out + 0.1) * tilt(0, -angle, 0), 0.02 + i * 0.004)
			end
			for i = -1, 1 do -- frost on its brow
				add(body, v(0.09, 0.34 - math.abs(i) * 0.1, 0.09), rgb(170, 236, 255), HEAD * CFrame.new(i * 0.14, 0.7, -0.24) * tilt(-0.3, 0, i * -0.4), 0, true)
			end
		end,
	},
	sherbet = { -- a chameleon that can't pick a color
		belly = rgb(255, 240, 190), paws = rgb(255, 176, 110), eyes = rgb(255, 214, 110),
		extras = function(body, color, accent)
			local BANDS = { color, rgb(130, 200, 250), rgb(190, 160, 250), accent, rgb(255, 190, 120), rgb(255, 234, 130) }
			for i = 0, 5 do -- a different color every step
				add(body, v(1.13, 1.0 - math.abs(i - 2) * 0.07, 0.24), BANDS[i + 1], CFrame.new(0, -0.02, -0.32 + i * 0.21))
			end
			for i = 0, 4 do -- a tall casque
				add(body, v(0.3, 0.5 + i * 0.07, 0.26), BANDS[i + 1], HEAD * CFrame.new(0, 0.5 + i * 0.09, -0.12 + i * 0.17) * tilt(0.35, 0, 0))
			end
			for _, side in { -1, 1 } do -- eyes on turrets
				add(body, v(0.46, 0.5, 0.46), color, HEAD * CFrame.new(side * 0.52, 0.16, -0.3))
				add(body, v(0.3, 0.3, 0.3), accent, HEAD * CFrame.new(side * 0.66, 0.18, -0.4))
				add(body, v(0.13, 0.13, 0.13), INK, HEAD * CFrame.new(side * 0.76, 0.2, -0.5))
			end
			for i = 0, 3 do -- its tongue is always out
				add(body, v(0.13, 0.1, 0.3), rgb(255, 110, 140), HEAD * CFrame.new(0, -0.3 + i * i * 0.02, -0.72 - i * 0.24), 0.02 + i * 0.03)
			end
			add(body, v(0.24, 0.24, 0.24), rgb(255, 110, 140), HEAD * CFrame.new(0, -0.06, -1.66), 0.12)
			for i = 0, 14 do
				local turn, out = 0.4 + i * 0.5, 0.9 - i * 0.05
				add(body, v(0.34 - i * 0.012, 0.34 - i * 0.012, 0.34), BANDS[i % 6 + 1], CFrame.new(0, 0.02 - math.sin(turn) * out * 0.75, 1.3 - math.cos(turn) * out), 0.03)
			end
		end,
	},
	anvil = { -- a rhino with a hot iron horn
		belly = rgb(140, 146, 158), paws = rgb(66, 70, 84), eyes = rgb(255, 180, 90),
		extras = function(body, color, accent)
			for i = 0, 3 do -- one great horn, still glowing at the tip
				local wide = 0.42 - i * 0.09
				add(body, v(wide, 0.42, wide), if i >= 2 then accent else rgb(70, 74, 88), HEAD * CFrame.new(0, 0.06 + i * 0.27, -0.84 - i * 0.05 + i * i * 0.03) * tilt(-0.24 + i * 0.12, 0, 0), 0, i >= 2)
			end
			add(body, v(0.24, 0.34, 0.24), rgb(70, 74, 88), HEAD * CFrame.new(0, 0.42, -0.5))
			add(body, v(0.66, 0.5, 0.56), color, HEAD * CFrame.new(0, -0.16, -0.62))
			ear(body, -1, 0.26, 0.5, 0.6, color, ROSE, 0.62)
			ear(body, 1, 0.26, 0.5, 0.6, color, ROSE, 0.62)
			for i = 0, 2 do -- riveted plates
				local at = CFrame.new(0, 0.05, -0.2 + i * 0.44)
				add(body, v(1.36 - i * 0.05, 1.12, 0.36), if i == 1 then color:Lerp(WHITE, 0.14) else rgb(86, 92, 106), at)
				for _, side in { -1, 1 } do
					for n = 0, 1 do
						add(body, v(0.13, 0.13, 0.13), rgb(214, 180, 120), at * CFrame.new(side * (0.6 - n * 0.2), 0.16 + n * 0.32, 0.02))
					end
					add(body, v(0.08, 0.5, 0.07), accent, at * CFrame.new(side * 0.66, -0.12, 0.2), 0, true)
				end
			end
			for _, side in { -1, 1 } do -- shoulder guards
				add(body, v(0.5, 0.42, 0.6), rgb(70, 74, 88), CFrame.new(side * 0.6, 0.12, -0.36) * tilt(0, 0, side * -0.4))
			end
			Fur.tail(body, color, rgb(66, 70, 84), 4, 0.2)
		end,
	},
	lotus = { -- an elephant calf dressed for a festival
		belly = rgb(214, 224, 242), paws = rgb(130, 146, 180), eyes = rgb(70, 60, 100),
		extras = function(body, color, accent)
			for _, side in { -1, 1 } do -- ears like fans
				add(body, v(0.98, 1.12, 0.13), color, HEAD * CFrame.new(side * 0.94, 0, 0.18) * tilt(0, side * 0.4, side * -0.12), 0.1)
				add(body, v(0.7, 0.84, 0.13), accent, HEAD * CFrame.new(side * 0.94, 0, 0.12) * tilt(0, side * 0.4, side * -0.12), 0.1)
				for i = 0, 1 do -- tusks
					add(body, v(0.13, 0.13, 0.32), CREAM, HEAD * CFrame.new(side * 0.3, -0.34 + i * 0.06, -0.62 - i * 0.24) * tilt(0.2 + i * 0.3, 0, 0))
				end
			end
			for i = 0, 7 do -- a trunk that curls up
				local bend = i * 0.4
				add(body, v(0.42 - i * 0.03, 0.42 - i * 0.03, 0.34), color, HEAD * CFrame.new(0, -0.2 - math.sin(bend) * 0.4, -0.6 - i * 0.12 - math.sin(bend) * 0.08), 0.02 + i * 0.015)
			end
			for i = 0, 6 do -- it carries a lotus in it
				local angle = i * math.pi * 2 / 7
				add(body, v(0.2, 0.36, 0.13), if i % 2 == 0 then accent else WHITE, HEAD * CFrame.new(math.cos(angle) * 0.2, 0.1, -1.52 + math.sin(angle) * 0.2) * tilt(math.sin(angle) * 0.7, 0, math.cos(angle) * -0.7), 0.13)
			end
			add(body, v(0.18, 0.18, 0.18), rgb(255, 220, 110), HEAD * CFrame.new(0, 0.08, -1.52), 0.13, true)
			add(body, v(1.28, 0.7, 0.98), rgb(190, 50, 70), CFrame.new(0, 0.16, 0.22)) -- a saddle cloth
			for i = -3, 3 do
				for _, side in { -1, 1 } do
					add(body, v(0.09, 0.2, 0.11), rgb(255, 206, 96), CFrame.new(side * 0.64, -0.14, 0.22 + i * 0.13))
				end
			end
			add(body, v(0.6, 0.2, 0.3), rgb(255, 206, 96), HEAD * CFrame.new(0, 0.54, -0.34) * tilt(0.4, 0, 0))
			add(body, v(0.2, 0.2, 0.12), accent, HEAD * CFrame.new(0, 0.5, -0.52), 0, true)
			Fur.tail(body, color, rgb(130, 146, 180), 4, 0.2)
		end,
	},
	cobble = { -- a hermit crab that moved into a shrine
		belly = rgb(255, 196, 160), paws = rgb(206, 78, 62), eyes = rgb(40, 34, 50),
		extras = function(body, color, accent)
			for _, side in { -1, 1 } do
				for i = 0, 1 do -- big claws, one bigger
					local wide = if side == 1 then 0.62 else 0.46
					add(body, v(wide, wide * 0.7, 0.26), color, CFrame.new(side * 0.78, -0.36 + (i - 0.5) * wide * 0.5, -0.94) * tilt((i - 0.5) * 0.7, side * 0.3, 0), 0.08)
				end
				add(body, v(0.28, 0.28, 0.5), color, CFrame.new(side * 0.68, -0.42, -0.56), 0.05)
				for i = 0, 2 do -- more legs than it needs
					add(body, v(0.66, 0.16, 0.18), rgb(206, 78, 62), CFrame.new(side * 0.78, -0.62, -0.06 + i * 0.3) * tilt(0, 0, side * -0.6), 0.1)
				end
				add(body, v(0.11, 0.44, 0.11), color, HEAD * CFrame.new(side * 0.28, 0.66, -0.3), 0.04)
				add(body, v(0.28, 0.28, 0.28), WHITE, HEAD * CFrame.new(side * 0.28, 0.94, -0.32), 0.04)
				add(body, v(0.13, 0.15, 0.1), INK, HEAD * CFrame.new(side * 0.28, 0.95, -0.45), 0.04)
			end
			local home = CFrame.new(0, 0.12, 0.62) -- the shrine: stone, posts and two roofs
			add(body, v(1.5, 0.5, 1.4), accent, home * CFrame.new(0, -0.36, 0))
			add(body, v(1.04, 0.84, 0.96), rgb(246, 236, 214), home * CFrame.new(0, 0.2, 0))
			for x = -1, 1, 2 do
				for z = -1, 1, 2 do
					add(body, v(0.16, 0.9, 0.16), rgb(196, 54, 46), home * CFrame.new(x * 0.5, 0.2, z * 0.46))
				end
			end
			for roof = 0, 1 do
				for x = -1, 1, 2 do
					add(body, v(1.06 - roof * 0.3, 0.17, 1.5 - roof * 0.4), rgb(58, 78, 96), home * CFrame.new(x * (0.44 - roof * 0.12), 0.76 + roof * 0.42, 0) * tilt(0, 0, x * -0.42))
				end
			end
			add(body, v(0.2, 0.44, 0.2), rgb(255, 206, 96), home * CFrame.new(0, 1.5, 0), 0, true)
			add(body, v(0.34, 0.44, 0.08), rgb(255, 220, 140), home * CFrame.new(0, 0.12, 0.5), 0, true)
			for i = 0, 3 do
				add(body, v(0.36, 0.13, 0.3), rgb(110, 160, 84), home * CFrame.new(-0.6 + i * 0.4, -0.12, -0.56 + i % 2 * 1.1))
			end
		end,
	},
	-- Ultimate
	genesis = { -- a kirin whose mane is sunrise
		belly = rgb(255, 236, 190), paws = rgb(255, 206, 96), eyes = rgb(255, 150, 60),
		extras = function(body, color, accent)
			Fur.horns(body, rgb(255, 226, 150), WHITE, 8, 0.24, v(0.22, 0.6, 0), 0.34, tilt(0.2, 0, 0.14))
			for _, side in { -1, 1 } do
				ear(body, side, 0.3, 0.62, 1.1, color, accent, 0.36)
				for i = 1, 5 do -- whiskers that float
					add(body, v(0.28, 0.06, 0.06), accent, HEAD * CFrame.new(side * (0.22 + i * 0.2), -0.24 + math.sin(i * 1.2) * 0.16, -0.72 + i * 0.04) * tilt(0, 0, side * math.cos(i * 1.2) * 0.6), 0.12, true)
				end
				for i = 0, 8 do -- jade scales
					add(body, v(0.08, 0.2, 0.2), if i % 2 == 0 then rgb(130, 210, 190) else rgb(70, 120, 130), CFrame.new(side * (0.52 + i % 3 * 0.02), 0.26 - i // 3 * 0.2, -0.16 + i % 3 * 0.24 + i // 3 * 0.06) * tilt(0.78, 0, 0))
				end
				for i = 0, 2 do -- fire at its heels
					add(body, v(0.16, 0.46 - i * 0.1, 0.16), if i == 1 then WHITE else accent, CFrame.new(side * 0.34, -0.6 + i * 0.08, 0.62 + i * 0.12) * tilt(-0.7, 0, side * 0.2), 0.1, true)
				end
			end
			Fur.mane(body, rgb(255, 120, 80), accent, 0.92, true)
			for i = -2, 2 do
				add(body, v(0.2, 0.7 - math.abs(i) * 0.1, 0.2), if i % 2 == 0 then accent else rgb(255, 120, 80), HEAD * CFrame.new(i * 0.16, 0.66, 0.2) * tilt(0.7, 0, i * -0.3), 0.08, true)
			end
			for i = 1, 7 do
				add(body, v(0.52 - i * 0.03, 0.62, 0.42), if i % 2 == 0 then accent else rgb(255, 120, 80), CFrame.new(math.sin(i * 0.8) * 0.2, -0.36 + i * 0.16, 0.66 + i * 0.22) * tilt(-0.7, 0, math.sin(i) * 0.3), 0.06 + i * 0.02, true)
			end
			add(body, v(0.26, 0.3, 0.14), WHITE, HEAD * CFrame.new(0, 0.38, -0.6) * tilt(0, 0, math.pi / 4), 0, true)
		end,
	},
	paradox = { -- one hound, two opinions
		belly = rgb(90, 66, 78), paws = rgb(26, 20, 32), eyes = rgb(255, 110, 70),
		extras = function(body, color, accent)
			-- The second head looks the other way
			local two = CFrame.new(0.86, 0.6, -0.26) * tilt(0, -0.55, -0.2)
			add(body, v(1.02, 0.94, 0.94), rgb(228, 226, 238), two)
			add(body, v(0.44, 0.34, 0.6), rgb(250, 248, 255), two * CFrame.new(0, -0.16, -0.56))
			add(body, v(0.16, 0.13, 0.1), INK, two * CFrame.new(0, -0.08, -0.88))
			for _, side in { -1, 1 } do
				add(body, v(0.16, 0.24, 0.1), rgb(90, 190, 255), two * CFrame.new(side * 0.25, 0.08, -0.46), 0, true)
				local tip = two * CFrame.new(side * 0.34, 0.56, 0.06) * tilt(0, 0, side * -0.3)
				add(body, v(0.42, 0.86, 0.2), rgb(228, 226, 238), tip, 0.05)
				add(body, v(0.24, 0.6, 0.14), rgb(90, 190, 255), tip * CFrame.new(0, -0.02, -0.05), 0.05)
				ear(body, side, 0.5, 1.05, 0.3, color, accent)
				add(body, v(0.08, 0.2, 0.08), WHITE, HEAD * CFrame.new(side * 0.14, -0.42, -0.74))
			end
			add(body, v(0.4, 0.32, 0.56), color, HEAD * CFrame.new(0, -0.18, -0.64))
			for i = 0, 9 do -- two collars, joined by a chain
				local angle = i * math.pi / 5
				add(body, v(0.34, 0.2, 0.18), if i % 2 == 0 then accent else rgb(110, 104, 122), CFrame.new(math.cos(angle) * 0.6 + 0.1, 0.24, math.sin(angle) * 0.52 - 0.14) * tilt(0, -angle + math.pi / 2, 0), 0, i % 2 == 0)
			end
			for side = -1, 1, 2 do -- a tail of fire and one of frost
				for i = 1, 6 do
					local wide = 0.44 - i * 0.045
					add(body, v(wide, wide * 1.3, wide), if side < 0 then (if i > 3 then rgb(255, 214, 110) else accent) else (if i > 3 then WHITE else rgb(90, 190, 255)), CFrame.new(side * (0.16 + i * 0.12), -0.4 + i * 0.22, 0.6 + i * 0.16) * tilt(-0.5, 0, side * -0.3), 0.06 + i * 0.03, true)
				end
			end
		end,
	},
	orbit = { -- a whale that swims through space, with its moons
		belly = rgb(214, 226, 255), paws = rgb(36, 46, 106), eyes = rgb(255, 240, 190),
		extras = function(body, color, accent)
			add(body, v(1.5, 1.24, 1.9), color, CFrame.new(0, 0.12, 0.2))
			add(body, v(1.3, 0.7, 1.7), rgb(214, 226, 255), CFrame.new(0, -0.3, 0.06))
			for i = -2, 2 do -- grooves
				add(body, v(0.05, 0.42, 1.2), rgb(150, 170, 226), CFrame.new(i * 0.2, -0.46, -0.14))
			end
			for i = 1, 5 do
				local wide = 1.16 - i * 0.17
				add(body, v(wide, wide * 0.84, 0.54), color, CFrame.new(0, 0.1 + i * i * 0.02, 0.94 + i * 0.3), 0.02 + i * 0.02)
			end
			for _, side in { -1, 1 } do
				add(body, v(1, 0.12, 0.54), color, CFrame.new(side * 0.48, 0.66, 2.7) * tilt(0, side * -0.5, side * 0.2), 0.16)
				add(body, v(1.1, 0.14, 0.5), rgb(60, 76, 156), CFrame.new(side * 0.98, -0.26, 0) * tilt(0, side * -0.45, side * -0.35), 0.18)
			end
			for i = 0, 12 do -- stars on its back
				add(body, v(0.1, 0.1, 0.1), if i % 3 == 0 then rgb(255, 240, 190) else accent, CFrame.new(math.cos(i * 2.4) * 0.62, 0.56 + math.sin(i * 1.7) * 0.12, -0.3 + i * 0.12), 0, true)
			end
			for i = 0, 17 do -- a ring like a planet's
				local angle = i * math.pi / 9
				add(body, v(0.46, 0.06, 0.24), if i % 2 == 0 then accent else rgb(255, 210, 170), CFrame.new(math.cos(angle) * 1.55, 0.1 + math.cos(angle) * 0.34, 0.3 + math.sin(angle) * 1.55) * tilt(0, -angle + math.pi / 2, 0), 0, i % 2 == 0)
				body.pieces[#body.pieces].orbit = true
			end
			for i, tint in { rgb(255, 170, 120), rgb(150, 230, 210), WHITE } do
				local angle, wide = i * 2.1, 0.44 - i * 0.08
				add(body, v(wide, wide, wide), tint, CFrame.new(math.cos(angle) * 1.95, 0.7, math.sin(angle) * 1.95))
				body.pieces[#body.pieces].orbit = true
			end
			for i = -1, 1 do -- a spout of stardust
				add(body, v(0.12, 0.6 - math.abs(i) * 0.16, 0.12), accent, CFrame.new(i * 0.16, 1.14, -0.2) * tilt(0, 0, i * -0.5), 0.1, true)
			end
		end,
	},
	eon = { -- a sphinx that remembers the first day
		belly = rgb(250, 226, 176), paws = rgb(206, 164, 98), eyes = rgb(90, 220, 255),
		extras = function(body, color, accent)
			for _, side in { -1, 1 } do -- a striped headdress
				for i = 0, 5 do
					add(body, v(0.42 - i * 0.015, 0.2, 0.5 - i * 0.03), if i % 2 == 0 then accent else rgb(255, 210, 100), HEAD * CFrame.new(side * (0.62 + i * 0.03), 0.36 - i * 0.2, 0.06) * tilt(0, 0, side * 0.14))
				end
			end
			for i = 0, 3 do
				add(body, v(1.16 - i * 0.12, 0.2, 0.92 - i * 0.1), if i % 2 == 0 then rgb(255, 210, 100) else accent, HEAD * CFrame.new(0, 0.42 + i * 0.13, 0.04))
			end
			for i = 0, 2 do -- a golden snake on its brow
				add(body, v(0.16 + (if i == 2 then 0.12 else 0), 0.24, 0.12), rgb(255, 226, 140), HEAD * CFrame.new(0, 0.56 + i * 0.18, -0.5 - math.sin(i * 1.4) * 0.12), 0, i == 2)
			end
			add(body, v(0.2, 0.5, 0.2), accent, HEAD * CFrame.new(0, -0.66, -0.5)) -- the false beard
			for row = 0, 1 do -- a wide jeweled collar
				for i = 0, 10 do
					local angle = math.pi + i * math.pi / 10
					add(body, v(0.24, 0.2, 0.12), if (i + row) % 3 == 0 then accent elseif (i + row) % 3 == 1 then rgb(255, 210, 100) else rgb(214, 80, 70), CFrame.new(math.cos(angle) * (0.6 + row * 0.14), 0.24 - row * 0.17, -0.12 + math.sin(angle) * (0.52 + row * 0.12)) * tilt(0, -angle + math.pi / 2, 0))
				end
			end
			wings(body, rgb(255, 224, 150), accent, 7, 2.5, true)
			for i = 0, 11 do -- an hourglass of sand that never runs out
				local angle = i * math.pi / 6
				add(body, v(0.16, 0.16, 0.16), if i % 2 == 0 then rgb(255, 226, 140) else rgb(90, 220, 255), CFrame.new(math.cos(angle) * 1.8, math.sin(angle * 2) * 0.7 + 0.4, math.sin(angle) * 1.8), 0, true)
				body.pieces[#body.pieces].orbit = true
			end
			Fur.tail(body, color, accent, 7, 0.26, true)
		end,
	},

	lull = { -- a bat blown from glass
		belly = rgb(214, 244, 240), paws = rgb(70, 116, 130), eyes = rgb(160, 255, 232),
		extras = function(body, color, accent)
			for _, side in { -1, 1 } do
				ear(body, side, 0.66, 1.25, 0.34, color, accent)
				for i = 0, 3 do -- wings of thin panes, with lead between them
					local at = CFrame.new(side * 0.42, 0.18, 0.2) * tilt(0, side * -0.3, side * (0.75 - i * 0.42))
					local long = 1.9 - i * 0.24
					add(body, v(long, 0.4, 0.05), if i % 2 == 0 then color:Lerp(WHITE, 0.35) else accent, at * CFrame.new(side * long / 2, -0.12, 0), 0.2).Transparency = 0.3
					add(body, v(long, 0.06, 0.09), rgb(52, 78, 92), at * CFrame.new(side * long / 2, 0.1, 0), 0.2)
				end
				add(body, v(0.09, 0.2, 0.08), WHITE, HEAD * CFrame.new(side * 0.12, -0.42, -0.78))
			end
			for i = 0, 2 do -- a soft light inside
				add(body, v(0.3 - i * 0.05, 0.3 - i * 0.05, 0.12), accent, CFrame.new((i - 1) * 0.2, -0.2 - i % 2 * 0.24, -0.56), 0, true)
			end
			ruff(body, WHITE, 0.8)
		end,
	},
	cairn = { -- a tortoise with a mossy pile of stones for a shell
		belly = rgb(176, 178, 170), paws = rgb(84, 90, 94), eyes = rgb(110, 214, 140),
		extras = function(body, color, accent)
			local STONES = { { 0, 0.02, 0.62, 1.9, 0.66, 1.7 }, { 0.06, 0.46, 0.6, 1.5, 0.5, 1.36 }, { -0.08, 0.82, 0.64, 1.12, 0.42, 1 }, { 0.05, 1.12, 0.6, 0.74, 0.34, 0.68 }, { 0, 1.38, 0.62, 0.42, 0.26, 0.4 } }
			for i, stone in STONES do
				local tint = color:Lerp(if i % 2 == 0 then rgb(82, 90, 98) else rgb(168, 166, 156), 0.5)
				add(body, v(stone[4], stone[5], stone[6]), tint, CFrame.new(stone[1], stone[2], stone[3]) * tilt(0.05 * i, i * 0.8, 0.04 * (i % 3 - 1)))
				for n = 0, 3 do -- moss where they meet
					local angle = n * math.pi / 2 + i
					add(body, v(0.34, 0.13, 0.3), rgb(94, 148, 78), CFrame.new(stone[1] + math.cos(angle) * stone[4] * 0.4, stone[2] + stone[5] * 0.36, stone[3] + math.sin(angle) * stone[6] * 0.4) * tilt(0, angle, 0.2))
				end
			end
			for i = 0, 3 do -- carved signs that glow
				add(body, v(0.08, 0.26, 0.05), accent, CFrame.new(-0.5 + i * 0.34, 0.08 + i % 2 * 0.08, -0.22 + math.abs(i - 1.5) * 0.1) * tilt(0.1, 0, i * 0.7), 0, true)
			end
			for _, side in { -1, 1 } do
				add(body, v(0.34, 0.16, 0.2), rgb(94, 148, 78), HEAD * CFrame.new(side * 0.3, 0.5, -0.4) * tilt(0, 0, side * -0.2))
			end
			add(body, v(0.1, 0.34, 0.1), rgb(94, 148, 78), HEAD * CFrame.new(0.1, 0.8, -0.1) * tilt(0, 0, -0.2), 0.05)
			add(body, v(0.24, 0.13, 0.2), accent, HEAD * CFrame.new(0.2, 0.98, -0.1) * tilt(0, 0, 0.4), 0.06)
		end,
	},
	blot = { -- a hedgehog whose spines are wet brushes
		belly = rgb(236, 226, 208), paws = rgb(28, 24, 40), eyes = rgb(255, 104, 96),
		extras = function(body, color, accent)
			for _, side in { -1, 1 } do
				ear(body, side, 0.36, 0.42, 0.7, color, accent, 0.46)
			end
			for row = 0, 4 do
				for i = -2, 2 do
					local at = CFrame.new(i * 0.24, 0.62 - row * 0.2 - math.abs(i) * 0.07, 0.12 + row * 0.2) * tilt(0.35 + row * 0.3, 0, i * -0.32)
					local long = 0.78 - math.abs(i) * 0.08
					add(body, v(0.1, long, 0.1), rgb(166, 114, 70), at * CFrame.new(0, long * 0.4, 0), 0.02)
					add(body, v(0.17, 0.11, 0.17), accent, at * CFrame.new(0, long * 0.82, 0), 0.02)
					add(body, v(0.19, 0.38, 0.19), if (row + i) % 3 == 0 then rgb(236, 226, 208) else INK, at * CFrame.new(0, long * 0.82 + 0.2, 0), 0.03)
				end
			end
			for i = 0, 5 do -- drops of ink that never land
				local angle = i * math.pi / 3
				add(body, v(0.15, 0.22, 0.15), INK, CFrame.new(math.cos(angle) * 1.4, 0.3 + math.sin(i * 2) * 0.4, math.sin(angle) * 1.4))
				body.pieces[#body.pieces].orbit = true
			end
			add(body, v(0.34, 0.34, 0.06), accent, HEAD * CFrame.new(0, 0.38, -0.62) * tilt(0.5, 0, 0)) -- its seal
			add(body, v(0.05, 0.22, 0.05), WHITE, HEAD * CFrame.new(0, 0.38, -0.66) * tilt(0.5, 0, 0))
		end,
	},
	hark = { -- a lyrebird, with a harp for a tail
		belly = rgb(230, 200, 176), paws = rgb(94, 72, 66), eyes = rgb(255, 188, 84), bird = true,
		extras = function(body, color, accent)
			Fur.beak(body, rgb(82, 66, 70), 0.42, 0.24)
			for _, side in { -1, 1 } do
				local at = CFrame.new(side * 0.3, -0.1, 0.86) * tilt(-0.35, 0, side * -0.5)
				for i = 0, 8 do -- the two long arms
					local last = i > 6
					add(body, v(0.24 + (if last then 0.1 else 0), 0.4, 0.13), if i % 2 == 0 then rgb(196, 112, 70) else rgb(250, 226, 190), at * CFrame.new(0, 0.16, 0), 0.02 + i * 0.012)
					at = at * CFrame.new(0, 0.32, 0) * tilt(0, 0, side * (if i < 4 then 0.12 elseif i < 6 then -0.2 else -0.75))
				end
				add(body, v(0.86, 0.42, 0.56), color:Lerp(INK, 0.25), CFrame.new(side * 0.6, -0.2, 0.16) * tilt(0.5, side * -0.3, side * 0.35), 0.03)
			end
			for i = -3, 3 do -- strings of light
				local tall = 2.3 - math.abs(i) * 0.22
				add(body, v(0.05, tall, 0.05), if i % 2 == 0 then accent else rgb(255, 244, 214), CFrame.new(i * 0.2, 0.1, 0.94) * tilt(-0.35, 0, i * -0.06) * CFrame.new(0, tall / 2, 0), 0.03, true)
			end
			for i = -1, 1 do
				add(body, v(0.1, 0.54, 0.1), if i == 0 then accent else color, HEAD * CFrame.new(i * 0.14, 0.8, 0.02) * tilt(0.4, 0, i * -0.4), 0.05)
			end
			ruff(body, rgb(232, 146, 96), 0.86)
		end,
	},
	flurry = { -- a weasel whose tail is a whirlwind
		belly = WHITE, paws = rgb(134, 150, 150), eyes = rgb(70, 190, 160),
		extras = function(body, color, accent)
			for _, side in { -1, 1 } do
				ear(body, side, 0.4, 0.46, 0.6, color, ROSE, 0.52)
				add(body, v(0.5, 0.12, 0.1), rgb(120, 128, 130), HEAD * CFrame.new(side * 0.42, 0.2, -0.5) * tilt(0, side * 0.6, side * 0.2))
			end
			for ring = 0, 4 do
				local wide = 0.24 + ring * 0.17
				for i = 0, 7 do
					local angle = i * math.pi / 4 + ring * 0.6
					add(body, v(wide * 0.86, 0.13, 0.13), if (i + ring) % 3 == 0 then accent else color:Lerp(WHITE, 0.4), CFrame.new(math.cos(angle) * wide, -0.5 + ring * 0.36, 1.05 + ring * 0.1 + math.sin(angle) * wide) * tilt(0.1, -angle + math.pi / 2, 0), 0.05 + ring * 0.02).Transparency = 0.1
				end
			end
			for i = 0, 3 do -- leaves it picked up
				local angle = i * math.pi / 2
				add(body, v(0.24, 0.06, 0.15), if i % 2 == 0 then rgb(236, 142, 66) else accent, CFrame.new(math.cos(angle) * 1.5, 0.3 * i - 0.3, math.sin(angle) * 1.5) * tilt(0.6, angle, 0.4))
				body.pieces[#body.pieces].orbit = true
			end
			for i = 0, 4 do -- a green scarf, blown back
				add(body, v(0.34, 0.24, 0.12), accent, CFrame.new(0.5 + i * 0.05, 0.28 + i * 0.05, -0.1 + i * 0.28) * tilt(0, math.pi / 2, 0), 0.04 + i * 0.03)
			end
			ruff(body, accent, 0.7)
		end,
	},
	comet = { -- a hare that leaves a trail like a falling star
		belly = rgb(240, 236, 255), paws = rgb(54, 58, 116), eyes = rgb(255, 214, 110),
		extras = function(body, color, accent)
			for _, side in { -1, 1 } do
				ear(body, side, 0.36, 1.75, 0.22, color, accent)
				for i = 0, 2 do -- stars up each ear
					add(body, v(0.09, 0.09, 0.09), WHITE, HEAD * CFrame.new(side * (0.6 + i * 0.09), 0.9 + i * 0.42, -0.08), 0.05, true)
				end
			end
			for i = 0, 7 do -- the tail of the comet
				local wide = 0.62 - i * 0.065
				add(body, v(wide, wide, 0.5), if i < 2 then WHITE elseif i % 2 == 0 then accent else rgb(255, 156, 96), CFrame.new(math.sin(i * 0.7) * 0.12, -0.36 + i * 0.17, 0.84 + i * 0.32) * tilt(-0.45, 0, 0), 0.04 + i * 0.02, i > 0)
			end
			for point = 0, 4 do -- a star on its brow
				add(body, v(0.09, 0.26, 0.07), accent, HEAD * CFrame.new(0, 0.42, -0.62) * tilt(0.4, 0, point * math.pi * 2 / 5) * CFrame.new(0, 0.1, 0), 0, true)
			end
			ruff(body, rgb(240, 236, 255), 0.95)
		end,
	},
	brolly = { -- a frog under a leaf, with rain that follows it about
		belly = rgb(244, 246, 206), paws = rgb(238, 158, 74), eyes = rgb(236, 160, 50),
		extras = function(body, color, accent)
			for _, side in { -1, 1 } do -- eyes that sit on top
				add(body, v(0.52, 0.5, 0.46), color, HEAD * CFrame.new(side * 0.42, 0.56, -0.2))
				add(body, v(0.34, 0.34, 0.14), WHITE, HEAD * CFrame.new(side * 0.42, 0.6, -0.4))
				add(body, v(0.2, 0.24, 0.1), INK, HEAD * CFrame.new(side * 0.42, 0.59, -0.46))
			end
			add(body, v(0.9, 0.06, 0.08), rgb(70, 116, 62), HEAD * CFrame.new(0, -0.3, -0.72))
			local stem = CFrame.new(0.72, 0.3, -0.35) * tilt(0, 0, -0.1)
			add(body, v(0.11, 2.6, 0.11), rgb(94, 150, 74), stem * CFrame.new(0, 0.55, 0), 0.02)
			for i = 0, 8 do -- the leaf
				local angle = i * math.pi * 2 / 9
				add(body, v(1.1, 0.09, 0.66), if i % 2 == 0 then accent else accent:Lerp(rgb(150, 210, 110), 0.35), stem * CFrame.new(-0.3, 1.86, 0.2) * tilt(0, angle, -0.24) * CFrame.new(0.52, 0, 0), 0.02)
			end
			for i = 0, 7 do -- drops off its edge
				local angle = i * math.pi / 4
				add(body, v(0.09, 0.22, 0.09), rgb(150, 214, 255), CFrame.new(0.4 + math.cos(angle) * 1.15, 1.5 - i % 3 * 0.5, -0.1 + math.sin(angle) * 1.15), 0.1, i % 2 == 0)
			end
			for i = 0, 4 do
				add(body, v(0.2, 0.07, 0.2), accent, CFrame.new(math.sin(i * 2.2) * 0.4, 0.22 - i * 0.14, 0.42 + i * 0.13))
			end
		end,
	},
	calico = { -- a festival cat with one paw up, and a bell for every day of the week
		belly = WHITE, paws = WHITE, eyes = rgb(80, 176, 200),
		extras = function(body, color, accent)
			for _, side in { -1, 1 } do
				ear(body, side, 0.58, 0.74, 0.4, if side == 1 then accent else rgb(70, 58, 62), ROSE, 0.6)
				for i = -1, 1 do
					add(body, v(0.42, 0.03, 0.03), INK, HEAD * CFrame.new(side * 0.56, -0.18 + i * 0.08, -0.52) * tilt(0, 0, side * i * 0.2))
				end
			end
			add(body, v(0.72, 0.5, 0.5), accent, HEAD * CFrame.new(0.42, 0.4, -0.12) * tilt(0, 0, -0.4)) -- patches
			add(body, v(0.6, 0.5, 0.5), rgb(70, 58, 62), HEAD * CFrame.new(-0.46, 0.4, 0.06) * tilt(0, 0, 0.4))
			add(body, v(0.5, 0.6, 0.6), accent, CFrame.new(-0.4, -0.3, 0.44))
			add(body, v(0.36, 1, 0.38), WHITE, CFrame.new(0.62, 0.34, -0.36) * tilt(-0.2, 0, -0.3), 0.06) -- the lucky paw
			add(body, v(0.44, 0.4, 0.42), WHITE, CFrame.new(0.76, 0.86, -0.5), 0.06)
			local TINTS = { rgb(236, 78, 70), rgb(140, 220, 130), rgb(240, 128, 60), rgb(255, 206, 80), rgb(90, 170, 240), rgb(130, 110, 210), rgb(255, 160, 200) }
			for i, tint in TINTS do
				local angle = math.pi + (i - 1) * math.pi / 6
				local at = CFrame.new(math.cos(angle) * 0.62, 0.16 + math.abs(i - 4) * 0.04, -0.16 + math.sin(angle) * 0.6)
				add(body, v(0.3, 0.12, 0.14), rgb(200, 46, 52), at * CFrame.new(0, 0.12, 0) * tilt(0, -angle + math.pi / 2, 0))
				add(body, v(0.2, 0.22, 0.2), tint, at * CFrame.new(0, -0.02, 0), 0.04)
			end
			Fur.tail(body, WHITE, accent, 8, 0.36)
		end,
	},
}

return Animals
