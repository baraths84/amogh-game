--!strict
-- Worlds beyond the islands. Each has its own map in ServerStorage, which is only
-- put in place once someone goes there. The places here match the script that
-- builds the map, scripts/build_under.py. A new world needs a new entry, a map,
-- and a server module like src/server/Under.luau.
export type World = { id: string, name: string, rebirths: number, start: Vector3, gravity: number, waterline: number }

local X = 3000

local Worlds = {}

-- Under the islands: still black water, and everything that ever fell.
Worlds.Under = {
	id = "Under",
	name = "THE UNDER",
	rebirths = 5,
	start = Vector3.new(X, 5, 128),
	gravity = 78, -- you float a little. The islands have 196
	waterline = 0.6, -- swimmers bob up to about here
} :: World

Worlds.Rift = Vector3.new(0, 0.6, -38.5) -- at the foot of the big sword
Worlds.RiftReach = 9
Worlds.WayBack = Vector3.new(X, 1.4, 136) -- the gate where you arrive
Worlds.Heart = Vector3.new(X, 1.4, 0)
Worlds.HeartReach = 34
Worlds.Lanterns = {
	Vector3.new(X - 98, 1.4, 44),
	Vector3.new(X + 98, 1.4, 44),
	Vector3.new(X - 80, 1.4, -92),
	Vector3.new(X + 80, 1.4, -92),
}
Worlds.Chests = {
	Vector3.new(X - 106, 1.4, 46),
	Vector3.new(X + 105, 1.4, 49),
	Vector3.new(X - 84, 1.4, -100),
	Vector3.new(X + 87, 1.4, -99),
	Vector3.new(X, 1.4, -78),
}

function Worlds.isUnder(position: Vector3): boolean
	return position.X > X - 600
end

-- Nobody hears about it before this
function Worlds.knows(rebirths: number): boolean
	return rebirths >= Worlds.Under.rebirths
end

return Worlds
