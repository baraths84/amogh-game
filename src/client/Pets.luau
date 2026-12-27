--!strict
-- Draws the spirit pets, all of them our own animals: the ones following players, and the ones you haven't
-- found yet, waiting at their spots.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local List = require(Shared:WaitForChild("Pets"))
local Glow = require(script.Parent.Glow)

-- swing is how a leg moves while the pet runs. Opposite legs use 1 and -1.
type Piece = { part: BasePart, offset: CFrame, wiggle: number, swing: number, orbit: boolean? }
type Body = {
	folder: Folder,
	pet: List.Pet,
	stage: number,
	pieces: { Piece },
	eyes: { { part: BasePart, size: Vector3 } },
	at: Vector3,
	yaw: number,
	seed: number,
	hopAt: number,
	gains: number,
	pace: number, -- 0 is still, 1 is running
}

local VIEW_DISTANCE = 130
local GROWTH = { 1, 1.12, 1.25, 1.4 } -- how big a pet is at each stage
local INK, WHITE = Color3.fromRGB(30, 26, 48), Color3.new(1, 1, 1)
local CREAM, ROSE = Color3.fromRGB(255, 244, 226), Color3.fromRGB(255, 160, 160)
local rgb, v, tilt = Color3.fromRGB, Vector3.new, CFrame.Angles

local player = Players.LocalPlayer
local Pets = {}
local following: { [Player]: Body } = {}
local waiting: { [string]: Body } = {}

local function add(body: Body, size: Vector3, color: Color3, offset: CFrame, wiggle: number?, neon: boolean?): BasePart
	local part = Glow.solid("Spirit", size, color, body.folder, true)
	if neon then
		part.Material = Enum.Material.Neon
	end
	table.insert(body.pieces, { part = part, offset = offset, wiggle = wiggle or 0, swing = 0 })
	return part
end

-- The parts most animals share. Forward is -Z, and the head sits above the front.
local HEAD = CFrame.new(0, 0.78, -0.42)

local function ear(body: Body, side: number, wide: number, tall: number, lean: number, outer: Color3, inner: Color3, high: number?)
	local at = HEAD * CFrame.new(side * 0.5, high or 0.62, 0.08) * tilt(0.05, side * -0.25, side * -lean) * CFrame.new(0, tall * 0.32, 0)
	add(body, v(wide, tall, wide * 0.42), outer, at, 0.05)
	add(body, v(wide * 0.62, tall * 0.76, wide * 0.3), inner, at * CFrame.new(0, -tall * 0.05, -wide * 0.1), 0.05)
end

-- A bushy tail that curls up behind, with a different color at the end
local function brush(body: Body, side: number, size: number, color: Color3, tip: Color3, neonTip: boolean?)
	local at = CFrame.new(side * 0.2, -0.45, 0.6) * tilt(0, side * -0.55, 0)
	for i, step in { { 0.02, 0.3, 0.5 }, { 0.22, 0.68, 0.72 }, { 0.62, 0.9, 0.84 }, { 1.06, 0.9, 0.7 }, { 1.4, 0.72, 0.46 }, { 1.62, 0.5, 0.26 } } do
		local wide = step[3] * size
		add(body, v(wide, wide * 1.15, wide), if i >= 4 then tip else color, at * CFrame.new(0, step[1] * size, step[2] * size), 0.05 + i * 0.015, neonTip and i >= 5)
	end
end

-- A thick ruff of fur around the neck
local function ruff(body: Body, color: Color3, size: number)
	for i = -2, 2 do
		add(body, v(0.42, 0.66, 0.34) * size, color, CFrame.new(i * 0.24 * size, 0.2 - (2 - math.abs(i)) * 0.09, -0.56 + math.abs(i) * 0.13) * tilt(-0.25, 0, i * 0.3), 0.03)
	end
	add(body, v(0.62, 0.72, 0.4) * size, color, CFrame.new(0, 0.02, -0.52), 0.02)
end

local function wings(body: Body, color: Color3, edge: Color3, feathers: number, long: number, neon: boolean?)
	for _, side in { -1, 1 } do
		for i = 1, feathers do
			local rise = 1.05 - i * 0.42
			local length = long * (1.1 - i * 0.1)
			add(body, v(length, 0.32, 0.12), if i == 1 then edge else color, CFrame.new(side * 0.3, 0.25, 0.3) * tilt(0, side * -0.35, side * rise) * CFrame.new(side * length * 0.5, 0, 0), 0.22, neon and i == 1)
		end
	end
end

type Coat = {
	belly: Color3, -- also the cheeks and muzzle
	paws: Color3,
	eyes: Color3,
	bird: boolean?,
	extras: (Body, Color3, Color3) -> (),
}

local COATS: { [string]: Coat } = {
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
}

-- What a pet gains at levels 5, 10 and 20: a gem, circling lights, then a crown
local function grown(body: Body, stage: number)
	local accent = body.pet.accent
	if stage >= 2 then
		add(body, v(0.24, 0.32, 0.14), accent:Lerp(WHITE, 0.25), HEAD * CFrame.new(0, 0.4, -0.58) * tilt(0.5, 0, 0), 0, true)
	end
	if stage >= 3 then
		for i = 1, 3 do
			local angle = i / 3 * math.pi * 2
			add(body, v(0.24, 0.24, 0.24), accent:Lerp(WHITE, 0.3), CFrame.new(math.cos(angle) * 1.5, 0, math.sin(angle) * 1.5), 0, true)
			body.pieces[#body.pieces].orbit = true
		end
	end
	if stage >= 4 then
		local gold = rgb(255, 208, 84)
		for i = 1, 6 do
			local around = HEAD * CFrame.new(0, 0.72, 0) * tilt(0, i / 6 * math.pi * 2, 0)
			add(body, v(0.34, 0.14, 0.1), gold, around * CFrame.new(0, 0, -0.32))
			add(body, v(0.13, 0.4, 0.1), gold, around * CFrame.new(0, 0.18, -0.32))
			add(body, v(0.12, 0.12, 0.12), accent, around * CFrame.new(0, 0.4, -0.32), 0, true)
		end
	end
	local size = GROWTH[stage]
	for _, piece in body.pieces do
		piece.part.Size *= size
		piece.offset = piece.offset - piece.offset.Position * (1 - size)
	end
	for _, eye in body.eyes do
		eye.size *= size
	end
end

local function build(pet: List.Pet, stage: number, at: Vector3, near: boolean): Body
	local folder = Instance.new("Folder")
	folder.Name = "Pet_" .. pet.id
	local body: Body = { folder = folder, pet = pet, stage = stage, pieces = {}, eyes = {}, at = at, yaw = 0, seed = math.random() * 6, hopAt = -10, gains = 0, pace = 0 }
	local coat = COATS[pet.id]
	local dark = pet.side == "Shadow"
	local color = pet.color
	-- Body, sitting up
	local main = add(body, v(1.06, 1.3, 1.02), color, CFrame.new(0, -0.18, 0.02) * tilt(0.3, 0, 0))
	add(body, v(1.16, 0.96, 1.1), color, CFrame.new(0, -0.5, 0.36))
	add(body, v(0.7, 0.96, 0.4), coat.belly, CFrame.new(0, -0.3, -0.36) * tilt(0.15, 0, 0))
	for _, side in { -1, 1 } do
		if not coat.bird then
			add(body, v(0.36, 0.98, 0.38), color, CFrame.new(side * 0.25, -0.62, -0.42)).Name = "Leg"
			body.pieces[#body.pieces].swing = side
			add(body, v(0.38, 0.28, 0.46), coat.paws, CFrame.new(side * 0.25, -1.06, -0.5)).Name = "Paw"
			body.pieces[#body.pieces].swing = side
			add(body, v(0.52, 0.74, 0.8), color, CFrame.new(side * 0.44, -0.66, 0.3))
			body.pieces[#body.pieces].swing = -side
		else
			add(body, v(0.14, 0.5, 0.14), coat.paws, CFrame.new(side * 0.25, -0.92, 0.04))
		end
		add(body, v(0.36, 0.26, 0.56), coat.paws, CFrame.new(side * (if coat.bird then 0.25 else 0.48), -1.06, if coat.bird then -0.1 else 0.04))
		body.pieces[#body.pieces].swing = -side
	end
	-- A big head with a soft face
	add(body, v(1.56, 1.34, 1.32), color, HEAD)
	add(body, v(1.28, 0.7, 0.72), coat.belly, HEAD * CFrame.new(0, -0.3, -0.36))
	if not coat.bird then
		add(body, v(0.62, 0.42, 0.5), coat.belly, HEAD * CFrame.new(0, -0.24, -0.58))
		add(body, v(0.17, 0.12, 0.1), INK, HEAD * CFrame.new(0, -0.12, -0.83))
		add(body, v(0.16, 0.04, 0.06), INK, HEAD * CFrame.new(0, -0.32, -0.81))
	end
	for _, side in { -1, 1 } do
		add(body, v(0.42, 0.34, 0.4), color:Lerp(coat.belly, 0.4), HEAD * CFrame.new(side * 0.62, -0.24, -0.14) * tilt(0, 0, side * -0.4))
		local socket = HEAD * CFrame.new(side * 0.4, 0.04, -0.535) * tilt(0, side * -0.42, if dark then side * 0.3 else 0)
		local function eye(size: Vector3, tint: Color3, x: number, y: number, z: number, neon: boolean?)
			local part = add(body, size, tint, socket * CFrame.new(x, y, z), 0, neon)
			table.insert(body.eyes, { part = part, size = size })
		end
		eye(if dark then v(0.36, 0.34, 0.14) else v(0.34, 0.5, 0.14), INK, 0, 0, 0)
		eye(if dark then v(0.29, 0.25, 0.12) else v(0.27, 0.32, 0.12), coat.eyes, 0, if dark then -0.01 else -0.07, -0.035, dark)
		eye(if dark then v(0.07, 0.24, 0.08) else v(0.13, 0.2, 0.09), INK, 0, if dark then 0 else -0.04, -0.075)
		eye(v(0.1, 0.13, 0.06), WHITE, 0.06, 0.1, -0.09)
		if dark then -- a heavy, angry brow
			add(body, v(0.46, 0.14, 0.2), color:Lerp(INK, 0.4), socket * CFrame.new(0, 0.2, -0.02))
		else
			add(body, v(0.22, 0.12, 0.08), ROSE, HEAD * CFrame.new(side * 0.55, -0.22, -0.5) * tilt(0, side * -0.6, 0))
			add(body, v(0.2, 0.06, 0.08), coat.belly, HEAD * CFrame.new(side * 0.32, 0.42, -0.52))
		end
	end
	coat.extras(body, color, pet.accent)
	grown(body, stage)
	if near then
		if dark then
			Glow.mist(main, pet.accent:Lerp(INK, 0.35), 3 + stage * 2, 1.5)
		else
			Glow.motes(main, pet.color:Lerp(WHITE, 0.5), stage * 4)
		end
	end
	folder.Parent = Workspace
	return body
end

local function place(body: Body, at: Vector3, yaw: number, parts: { BasePart }, places: { CFrame })
	local now = os.clock() + body.seed
	local hop = math.clamp((os.clock() - body.hopAt) / 0.5, 0, 1)
	local lift = math.sin(now * 2.4) * 0.18 + math.sin(hop * math.pi) * 1.3 + math.abs(math.sin(now * 7)) * 0.35 * body.pace
	local base = CFrame.new(at + Vector3.new(0, lift, 0))
		* tilt(0, yaw + (if hop < 1 then hop * math.pi * 2 else 0), 0)
		* tilt(math.sin(now * 1.7) * 0.04 - body.pace * 0.18, 0, math.sin(now * 1.3) * 0.05)
	for i, piece in body.pieces do
		table.insert(parts, piece.part)
		local spot = base * piece.offset
		if piece.orbit then
			spot = base * tilt(0, now * 1.6, 0) * piece.offset * CFrame.new(0, math.sin(now * 2 + i) * 0.3, 0)
		elseif piece.wiggle ~= 0 then
			spot *= tilt(0, 0, math.sin(now * 4 + i) * piece.wiggle)
		elseif piece.swing ~= 0 then
			spot = base * CFrame.new(0, 0, math.sin(now * 14) * piece.swing * 0.28 * body.pace) * piece.offset
		end
		table.insert(places, spot)
	end
	local shut = now % 3.4 < 0.13
	for _, eye in body.eyes do
		eye.part.Size = if shut then Vector3.new(eye.size.X, 0.05, eye.size.Z) else eye.size
	end
end

local function update(elapsed: number)
	local camera = Workspace.CurrentCamera
	if not camera then
		return
	end
	local parts: { BasePart }, places: { CFrame } = {}, {}
	for _, who in Players:GetPlayers() do
		local pet = List.find(who:GetAttribute("Pet") :: string? or "")
		local root = who.Character and who.Character:FindFirstChild("HumanoidRootPart")
		local body = following[who]
		local wanted = pet ~= nil
			and root ~= nil
			and root:IsA("BasePart")
			and who:GetAttribute("Station") == nil -- out of the way of the workout screen
			and (camera.CFrame.Position - root.Position).Magnitude < VIEW_DISTANCE
		local stage = List.stage(who:GetAttribute("PetLevel") :: number? or 1)
		if body and (not wanted or body.pet ~= pet or body.stage ~= stage) then
			if wanted and body.pet == pet and stage > body.stage then
				Glow.sparks(body.at, body.pet.accent, 40, 22) -- grown up
			end
			body.folder:Destroy()
			following[who] = nil
			body = nil
		end
		if wanted and pet and root and root:IsA("BasePart") then
			local goal = (root.CFrame * CFrame.new(2.8, 1.3, 2.4)).Position
			local mine = body or build(pet, stage, goal, who == player)
			following[who] = mine
			if (mine.at - goal).Magnitude > 40 then
				mine.at = goal
			end
			local step = (goal - mine.at) * math.min(1, elapsed * 5)
			mine.at += step
			mine.pace += (math.clamp(step.Magnitude / math.max(elapsed, 0.001) / 12, 0, 1) - mine.pace) * math.min(1, elapsed * 8)
			-- It looks where it's going, or the way you face.
			local look = if step.Magnitude > elapsed * 3 then step else root.CFrame.LookVector
			local turn = (math.atan2(-look.X, -look.Z) - mine.yaw + math.pi) % (2 * math.pi) - math.pi
			mine.yaw += turn * math.min(1, elapsed * 7)
			local gains = math.floor(who:GetAttribute("Aura") :: number? or 0) + (who:GetAttribute("Knockouts") :: number? or 0)
			if gains > mine.gains and os.clock() - mine.hopAt > 3 then
				mine.hopAt = os.clock() -- a happy little spin
			end
			mine.gains = gains
			place(mine, mine.at, mine.yaw, parts, places)
		end
	end
	local owned = "," .. (player:GetAttribute("Owned") :: string? or "") .. ","
	for _, pet in List.List do
		local at = pet.at
		local body = waiting[pet.id]
		local wanted = at ~= nil
			and player:GetAttribute("Loaded") == true
			and not string.find(owned, "," .. List.key(pet) .. ",", 1, true)
			and (camera.CFrame.Position - at).Magnitude < VIEW_DISTANCE
		if body and not wanted then
			Glow.sparks(body.at, pet.color, 24, 18)
			body.folder:Destroy()
			waiting[pet.id] = nil
		elseif wanted and at then
			local mine = body or build(pet, 1, at, true)
			waiting[pet.id] = mine
			local toward = camera.CFrame.Position - at
			place(mine, at, math.atan2(-toward.X, -toward.Z), parts, places)
		end
	end
	if #parts > 0 then
		Workspace:BulkMoveTo(parts, places, Enum.BulkMoveMode.FireCFrameChanged)
	end
end

-- A picture of a pet, for the shop
function Pets.picture(pet: List.Pet, stage: number, view: ViewportFrame)
	view:ClearAllChildren()
	local body = build(pet, stage, Vector3.zero, false)
	for _, piece in body.pieces do
		piece.part.CFrame = piece.offset
	end
	body.folder.Parent = view
	local camera = Instance.new("Camera")
	camera.FieldOfView = 30
	camera.CFrame = CFrame.lookAt(Vector3.new(-2.4, 1.1, -6.2) * GROWTH[stage], Vector3.new(0, 0.18, 0) * GROWTH[stage])
	camera.Parent = view
	view.CurrentCamera = camera
end

function Pets.start()
	RunService.PreSimulation:Connect(update)
	Players.PlayerRemoving:Connect(function(who)
		if following[who] then
			following[who].folder:Destroy()
			following[who] = nil
		end
	end)
end

return Pets
