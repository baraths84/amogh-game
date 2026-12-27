--!strict
-- Where the lap runners are at any moment. The server and every screen work it
-- out from the same clock, so nothing needs sending over the network.
local Config = require(script.Parent.Config)
local TRACK = Config.Track

local WIDTH, DEPTH = TRACK.halfWidth * 2, TRACK.halfDepth * 2
local LENGTH = 2 * (WIDTH + DEPTH)

local Track = {}

-- x, z and the direction of travel, going round the middle of the road
local function along(distance: number): (number, number, number, number)
	local d = distance % LENGTH
	if d < WIDTH then
		return TRACK.x - TRACK.halfWidth + d, TRACK.z + TRACK.halfDepth, 1, 0
	end
	d -= WIDTH
	if d < DEPTH then
		return TRACK.x + TRACK.halfWidth, TRACK.z + TRACK.halfDepth - d, 0, -1
	end
	d -= DEPTH
	if d < WIDTH then
		return TRACK.x + TRACK.halfWidth - d, TRACK.z - TRACK.halfDepth, -1, 0
	end
	d -= WIDTH
	return TRACK.x - TRACK.halfWidth, TRACK.z - TRACK.halfDepth + d, 0, 1
end

-- Half the runners go each way, so you always have some coming at them.
function Track.runner(index: number, time: number): (number, number, number, number)
	local way = if index % 2 == 0 then 1 else -1
	local x, z, dx, dz = along(index / TRACK.runners * LENGTH + way * TRACK.speed * time)
	local side = math.sin(time * 0.9 + index * 2.1) * TRACK.weave
	return x - dz * side, z + dx * side, dx * way, dz * way
end

return Track
