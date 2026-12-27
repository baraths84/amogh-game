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
}

return Animals
