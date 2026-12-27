--!strict
-- What the spirit pets are made from: round pieces of fur, and the ears, tails,
-- wings and ruffs that several animals share. Forward is -Z.
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local List = require(Shared:WaitForChild("Pets"))
local Glow = require(script.Parent.Glow)

-- swing is how a leg moves while the pet runs. Opposite legs use 1 and -1.
export type Piece = { part: BasePart, offset: CFrame, wiggle: number, swing: number, orbit: boolean? }
export type Body = {
	folder: Folder,
	pet: List.Pet,
	stage: number,
	radiant: boolean,
	pieces: { Piece },
	eyes: { { part: BasePart, size: Vector3 } },
	at: Vector3,
	yaw: number,
	seed: number,
	hopAt: number,
	gains: number,
	pace: number, -- 0 is still, 1 is running
}

export type Coat = {
	belly: Color3, -- also the cheeks and muzzle
	paws: Color3,
	eyes: Color3,
	bird: boolean?,
	extras: (Body, Color3, Color3) -> (),
}

local v, tilt = Vector3.new, CFrame.Angles

local Fur = {}

function Fur.add(body: Body, size: Vector3, color: Color3, offset: CFrame, wiggle: number?, neon: boolean?): BasePart
	local part = Glow.solid("Spirit", size, color, body.folder, true)
	if neon then
		part.Material = Enum.Material.Neon
	end
	table.insert(body.pieces, { part = part, offset = offset, wiggle = wiggle or 0, swing = 0 })
	return part
end

-- The parts most animals share. Forward is -Z, and the head sits above the front.
Fur.Head = CFrame.new(0, 0.78, -0.42)

function Fur.ear(body: Body, side: number, wide: number, tall: number, lean: number, outer: Color3, inner: Color3, high: number?)
	local at = Fur.Head * CFrame.new(side * 0.5, high or 0.62, 0.08) * tilt(0.05, side * -0.25, side * -lean) * CFrame.new(0, tall * 0.32, 0)
	Fur.add(body, v(wide, tall, wide * 0.42), outer, at, 0.05)
	Fur.add(body, v(wide * 0.62, tall * 0.76, wide * 0.3), inner, at * CFrame.new(0, -tall * 0.05, -wide * 0.1), 0.05)
end

-- A bushy tail that curls up behind, with a different color at the end
function Fur.brush(body: Body, side: number, size: number, color: Color3, tip: Color3, neonTip: boolean?)
	local at = CFrame.new(side * 0.2, -0.45, 0.6) * tilt(0, side * -0.55, 0)
	for i, step in { { 0.02, 0.3, 0.5 }, { 0.22, 0.68, 0.72 }, { 0.62, 0.9, 0.84 }, { 1.06, 0.9, 0.7 }, { 1.4, 0.72, 0.46 }, { 1.62, 0.5, 0.26 } } do
		local wide = step[3] * size
		Fur.add(body, v(wide, wide * 1.15, wide), if i >= 4 then tip else color, at * CFrame.new(0, step[1] * size, step[2] * size), 0.05 + i * 0.015, neonTip and i >= 5)
	end
end

-- A thick ruff of fur around the neck
function Fur.ruff(body: Body, color: Color3, size: number)
	for i = -2, 2 do
		Fur.add(body, v(0.42, 0.66, 0.34) * size, color, CFrame.new(i * 0.24 * size, 0.2 - (2 - math.abs(i)) * 0.09, -0.56 + math.abs(i) * 0.13) * tilt(-0.25, 0, i * 0.3), 0.03)
	end
	Fur.add(body, v(0.62, 0.72, 0.4) * size, color, CFrame.new(0, 0.02, -0.52), 0.02)
end

function Fur.wings(body: Body, color: Color3, edge: Color3, feathers: number, long: number, neon: boolean?)
	for _, side in { -1, 1 } do
		for i = 1, feathers do
			local rise = 1.05 - i * 0.42
			local length = long * (1.1 - i * 0.1)
			Fur.add(body, v(length, 0.32, 0.12), if i == 1 then edge else color, CFrame.new(side * 0.3, 0.25, 0.3) * tilt(0, side * -0.35, side * rise) * CFrame.new(side * length * 0.5, 0, 0), 0.22, neon and i == 1)
		end
	end
end

-- A long tail of shrinking pieces that rises toward the end
function Fur.tail(body: Body, color: Color3, tip: Color3, count: number, thick: number, neonTip: boolean?)
	for i = 1, count do
		local wide = thick * (1 - i / (count + 2))
		Fur.add(body, v(wide, wide, 0.5), if i > count - 2 then tip else color, CFrame.new(0, -0.66 + i * i * 0.2 / count, 0.5 + i * 0.28) * tilt(-i * 0.1, 0, 0), 0.04 + i * 0.02, neonTip and i > count - 2)
	end
end

-- A pair of horns, each a chain of pieces that bends by curl
function Fur.horns(body: Body, color: Color3, tip: Color3, count: number, thick: number, start: Vector3, lean: number, curl: CFrame)
	for _, side in { -1, 1 } do
		local at = Fur.Head * CFrame.new(side * start.X, start.Y, start.Z) * tilt(0, 0, side * -lean)
		local x, y, z = curl:ToEulerAnglesXYZ()
		for i = 1, count do
			local wide = thick * (1 - (i - 1) / count * 0.7)
			Fur.add(body, v(wide, 0.34, wide), if i > count * 0.6 then tip else color, at * CFrame.new(0, 0.12, 0))
			at = at * CFrame.new(0, 0.22, 0) * tilt(x, side * y, side * z)
		end
	end
end

function Fur.beak(body: Body, color: Color3, long: number, thick: number)
	Fur.add(body, v(thick, thick * 0.8, long), color, Fur.Head * CFrame.new(0, -0.1, -0.56 - long * 0.38) * tilt(-0.1, 0, 0))
end

-- Hair down the back of the neck
function Fur.mane(body: Body, color: Color3, other: Color3, tall: number, neon: boolean?)
	for i = 0, 5 do
		Fur.add(body, v(0.24, tall, 0.34), if i % 2 == 0 then color else other, Fur.Head * CFrame.new(0, 0.62 - i * 0.24, 0.12 + i * 0.13) * tilt(0.5 + i * 0.12, 0, (i % 2 - 0.5) * 0.4), 0.06, neon and i % 2 == 1)
	end
end

-- Bands across the back and head
function Fur.stripes(body: Body, color: Color3, neon: boolean?)
	for _, side in { -1, 1 } do
		for i = 0, 2 do
			Fur.add(body, v(0.09, 0.44 - i * 0.05, 0.12), color, CFrame.new(side * (0.5 + i * 0.025), 0.08 - i * 0.18, 0.06 + i * 0.2) * tilt(0.35, 0, side * 0.2), 0, neon)
		end
		Fur.add(body, v(0.3, 0.09, 0.1), color, Fur.Head * CFrame.new(side * 0.5, 0.08, -0.32) * tilt(0, side * 0.6, side * 0.3), 0, neon)
		Fur.add(body, v(0.12, 0.3, 0.1), color, Fur.Head * CFrame.new(side * 0.17, 0.47, -0.42) * tilt(-0.6, 0, side * 0.4), 0, neon)
	end
end

return Fur
