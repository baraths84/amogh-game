--!strict
-- Where every base stands, and where the slots and pads are inside one. The
-- server builds from this and the screens draw from it.
-- Inside a base: -Z is the open front, and the stairs are on the -X side.

local Plots = {
	Width = 44,
	Depth = 56,
	FloorHeight = 14,
	FloorTop = 0, -- how high floor 1 is
	SlotX = 15.5,
	PadX = 8.6,
	PadSize = 5.4,
	CollectZone = Vector3.new(0, 0, -34), -- the middle of it
	CollectSize = Vector3.new(16, 8, 11),
}

Plots.Count = 4 -- this many stand there, also when nobody lives in them. It's the size of a server too.
local PLACES = { -33, 33, -94, 94 } -- side by side along the far wall. The middle ones are given away first.
-- They all look at the race. If a server is ever bigger than it should be, the rest go behind the wall.
function Plots.place(index: number): CFrame
	local row = (index - 1) // Plots.Count
	return CFrame.new(PLACES[(index - 1) % Plots.Count + 1], 0, 126 + row * 140)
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

-- Two rounded paths leave an aisle for the hatching eggs. Distance follows arc length.
function Plots.roam(index: number, count: number, now: number): CFrame
	local side = if index % 2 == 1 then 1 else -1
	local n = if side > 0 then math.ceil(count/2) else math.floor(count/2)
	local radius, half = 5.15, 15
	local arc = math.pi * radius
	local length = 4*half + 2*arc
	local t = now * (if side > 0 then 3.45 else 3.07)
	local u = (t + math.sin(t*0.22)*1.65 + math.floor((index-1)/2)*length/n) % length
	local x, z, dx, dz = 0,0,0,0
	if u < 2*half then
		x,z,dz = radius,u-half,1
	elseif u < 2*half+arc then
		local a = (u-2*half)/radius
		x,z,dx,dz = radius*math.cos(a),half+radius*math.sin(a),-math.sin(a),math.cos(a)
	elseif u < 4*half+arc then
		x,z,dz = -radius,3*half+arc-u,-1
	else
		local a = (u-4*half-arc)/radius
		x,z,dx,dz = -radius*math.cos(a),-half-radius*math.sin(a),math.sin(a),-math.cos(a)
	end
	local at = Vector3.new(side*(12.25+x), Plots.FloorTop, z)
	return CFrame.lookAt(at, at+Vector3.new(side*dx,0,dz))
end

return Plots
