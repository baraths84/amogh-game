--!strict
-- Where every base stands, and where the slots and pads are inside one. The
-- server builds from this and the screens draw from it.
-- Inside a base: -Z is the open front, and the stairs are on the -X side.

local Plots = {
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

Plots.Count = 4 -- this many stand there, also when nobody lives in them. It's the size of a server too.
local PLACES = { -34, 48, -116, 130 } -- side by side along the far wall. The middle ones are given away first.
local ROWS = { -20, -10, 0, 10, 20 }
-- On the upper floors, the side with the door has room for three
local DOOR_ROWS = { { -20, 10, 20 }, { -20, -10, 0 } }

-- They all look at the race. If a server is ever bigger than it should be, the rest go behind the wall.
function Plots.place(index: number): CFrame
	local row = (index - 1) // Plots.Count
	return CFrame.new(PLACES[(index - 1) % Plots.Count + 1], 0, 162 + row * 140)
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
