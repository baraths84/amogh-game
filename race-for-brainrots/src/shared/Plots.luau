--!strict
-- Where every base stands, and where the slots and pads are inside one. The
-- server builds from this and the screens draw from it.
-- Inside a base: -Z is the open front, and the stairs are on the -X side.

local Plots = {
	Middle = Vector3.new(0, 0, 10), -- what the half circle goes around
	Width = 44,
	Depth = 56,
	FloorHeight = 14,
	FloorTop = 1, -- how high floor 1 is
	SlotX = 15.5,
	PadX = 8.6,
	PadSize = 5.4,
	CollectZone = Vector3.new(0, 0, -34), -- the middle of it
	CollectSize = Vector3.new(16, 8, 11),
}

local FIRST_RING = 8
Plots.Count = FIRST_RING -- this many always stand there, also when nobody lives in them
local ORDER = { 4, 5, 3, 6, 2, 7, 1, 8 } -- the middle ones are given away first
local ROWS = { -20, -10, 0, 10, 20 }
-- On the upper floors, the side with the door has room for three
local DOOR_ROWS = { { -20, 10, 20 }, { -20, -10, 0 } }

-- The first eight stand in a half circle. If a server is bigger, the rest go behind.
function Plots.place(index: number): CFrame
	local radius, angle = 178, 11 + ((ORDER[index] or 1) - 1) * 158 / (FIRST_RING - 1)
	if index > FIRST_RING then
		local spot = (index - FIRST_RING - 1) % 12
		radius = 262 + math.floor((index - FIRST_RING - 1) / 12) * 80
		angle = 12 + spot * 156 / 11
	end
	local turn = math.rad(angle)
	local at = Plots.Middle + Vector3.new(math.cos(turn) * radius, 0, math.sin(turn) * radius)
	return CFrame.lookAt(at, Plots.Middle)
end

-- The basketball court in front of a base, beside the way in. -Z points at the race. The second
-- answer is 1 or -1: the side of the base it's on, always the one away from the shops.
Plots.Court = 6 -- from its middle to its edge
Plots.Hoop = Vector3.new(2.2, 9.1, 0) -- the ring, seen from the middle of the court
function Plots.court(index: number): (CFrame, number)
	local frame = Plots.place(index)
	local side = if frame.Position.X > 0 then -1 else 1
	-- Turned, not mirrored: X always points at the hoop, and they all look the same
	return frame * CFrame.new(14 * side, 0, -57) * CFrame.Angles(0, if side < 0 then math.pi else 0, 0), side
end

export type Spot = { floor: number, side: number, z: number, slot: Vector3, pad: Vector3 }

local spots: { Spot } = {}
local floors = 1
local function add(floor: number, side: number, z: number)
	local y = Plots.FloorTop + (floor - 1) * Plots.FloorHeight
	table.insert(spots, { floor = floor, side = side, z = z, slot = Vector3.new(side * Plots.SlotX, y, z), pad = Vector3.new(side * Plots.PadX, y, z) })
end
for _, side in { 1, -1 } do
	for _, z in ROWS do
		add(1, side, z)
	end
end

-- Where slot 1, 2, 3... is. Slot 1 is the first to open. There is always another floor.
function Plots.spot(index: number): Spot
	while #spots < index do
		floors += 1
		for _, z in ROWS do
			add(floors, 1, z)
		end
		for _, z in DOOR_ROWS[floors % 2 + 1] do
			add(floors, -1, z)
		end
	end
	return spots[index]
end

-- Where the door of an upper floor is
function Plots.door(floor: number): number
	return if floor % 2 == 0 then -10 else 16
end

return Plots
