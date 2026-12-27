--!strict
-- The small islands and what you can do on them. Positions match
-- scripts/build_map.py, which builds everything you see there.
local Islets = {}

Islets.Chest = Vector3.new(70, 0, -30)
Islets.Range = Vector3.new(66, 26, 64)
Islets.Shrine = Vector3.new(-66, 26, -38)

Islets.RingCount = 8
Islets.RingRadius = 6

-- The small islands far out in the sky, where only flyers go
Islets.Sky = {
	Vector3.new(-305, 22, 86),
	Vector3.new(-175, 62, 40),
	Vector3.new(300, 40, 110),
	Vector3.new(240, 66, -60),
	Vector3.new(128, 74, -290),
	Vector3.new(-122, 38, -292),
	Vector3.new(-230, 12, 190),
	Vector3.new(215, 14, 215),
	Vector3.new(-262, 30, -184),
	Vector3.new(262, 34, -196),
	Vector3.new(-60, 18, -330),
}
Islets.SkyReach = 22 -- close enough to an island's middle to be on it

-- What each island's lost scroll says
Islets.Scrolls = {
	"Before the sky, there was one land, and one tree. Nobody was ever far from home.",
	"The tree's roots held the ground. Its light held the dark. We called that light aura.",
	"One night the birds stopped singing. Then the rivers went quiet. That was the Hush.",
	"The Hush isn't a monster. It's an emptiness. It only knows how to drink.",
	"The tree broke the land into islands, to carry us out of its reach.",
	"It hid its light in four Heartseeds: fire, water, wind and lightning.",
	"The Hush sent four sleepers to swallow them. They still wake up hungry.",
	"A champion climbed the tower to end it. They were brave, and all alone.",
	"The champion lost. The tree gave its last petal to bring them home.",
	"That champion wears a teal scarf now, and teaches others so they won't be alone.",
	"If you can read this, you flew here by yourself. The tree was right about you.",
}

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
