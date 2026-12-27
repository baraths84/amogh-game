--!strict
-- The small islands and what you can do on them. Positions match
-- scripts/build_map.py, which builds everything you see there.
local Islets = {}

Islets.Chest = Vector3.new(70, 0, -30)
Islets.Range = Vector3.new(66, 26, 64)
Islets.Shrine = Vector3.new(-66, 26, -38)

Islets.RingCount = 8
Islets.RingRadius = 6

local COURSE_RADIUS = 38
local COURSE_HEIGHT = 25
local TARGET_COUNT = 9
Islets.TargetCount = TARGET_COUNT

-- The sky rings make a circle over the start island.
function Islets.ring(number: number): Vector3
	local angle = math.rad(22.5 + (number - 1) * 360 / Islets.RingCount)
	return Vector3.new(math.sin(angle) * COURSE_RADIUS, COURSE_HEIGHT + 2 * math.sin(angle * 2), math.cos(angle) * COURSE_RADIUS)
end

-- Which way a ring faces: along the course
function Islets.ringFacing(number: number): Vector3
	local angle = math.rad(22.5 + (number - 1) * 360 / Islets.RingCount)
	return Vector3.new(math.cos(angle), 0, -math.sin(angle))
end

-- Targets float in an arc in front of the range's mat.
function Islets.target(number: number): Vector3
	local column, row = (number - 1) % 3, (number - 1) // 3
	local angle = math.rad(45 + (column - 1) * 32)
	return Islets.Range + Vector3.new(math.sin(angle) * 17, 4 + row * 4, math.cos(angle) * 17)
end

return Islets
