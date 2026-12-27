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

-- A runner who has picked someone to bump: they lean in, lunge at the spot, then
-- drift back to their lane. x and z are how far off their line they go.
export type Lunge = { at: number, x: number, z: number }
Track.Tell, Track.Dive = 0.6, 0.35 -- seconds of warning, then of lunging
local BACK = 0.9
local lunges: { [number]: Lunge } = {}

function Track.lunge(index: number, at: number, x: number, z: number)
	lunges[index] = { at = at, x = x, z = z }
end

-- 0 when they're just running, up to 1 at the end of a lunge. The second number
-- is how far through the warning they are.
function Track.lunging(index: number, time: number): (number, number)
	local one = lunges[index]
	local age = if one then time - one.at else -1
	if age < 0 or age > Track.Tell + Track.Dive + BACK then
		return 0, 0
	elseif age < Track.Tell then
		return 0, age / Track.Tell
	elseif age < Track.Tell + Track.Dive then
		return math.sin((age - Track.Tell) / Track.Dive * math.pi / 2), 0
	end
	local back = (age - Track.Tell - Track.Dive) / BACK
	return 1 - back * back * (3 - 2 * back), 0
end

-- Half the runners go each way, so you always have some coming at them.
function Track.runner(index: number, time: number): (number, number, number, number)
	local way = if index % 2 == 0 then 1 else -1
	local x, z, dx, dz = along(index / TRACK.runners * LENGTH + way * TRACK.speed * time)
	local side = math.sin(time * 0.9 + index * 2.1) * TRACK.weave
	local pull = Track.lunging(index, time)
	local lunge = lunges[index]
	local offX, offZ = if lunge then lunge.x * pull else 0, if lunge then lunge.z * pull else 0
	return x - dz * side + offX, z + dx * side + offZ, dx * way, dz * way
end

return Track
