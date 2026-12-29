--!strict
-- The trucks on the roads between the valleys. Where each one is follows from the clock,
-- so the server and every screen always agree without telling each other.
local Config = require(script.Parent:WaitForChild("Config"))
local Zones = require(script.Parent:WaitForChild("Zones"))

local Trucks = {
	Count = #Zones.List - 1, -- one road before every valley but the first
	Speed = 78, -- studs a second
	Long = 22, Wide = 10,
	Lane = 5.2, -- each road has two: from the left on the near side, from the right on the far side
	Warn = 1.1, -- seconds its lights can be seen in the tunnel before it comes out
	Back = { 9, 20 }, -- meters you're flung back
}
local VALLEY = 100 * Config.StudsPerMeter -- studs
local EDGE = 92 -- where one drives in, behind the wall

-- How many studs past the start the middle of a road is
function Trucks.road(n: number): number
	return n * VALLEY - 20
end

function Trucks.nearest(d: number): number
	return math.clamp(math.floor((d + 20) / VALLEY + 0.5), 1, Trucks.Count)
end

export type Truck = { x: number, way: number, lane: number }

-- They keep coming, but after every three there's a gap.
local function clock(n: number, lane: number, now: number): (number, number, number)
	local period = 3.3 + n * 37 % 5 * 0.25
	local at = now + n * 3.7 + lane * period / 2
	return period, at % period, at // period
end
local function skips(n: number, lane: number, turn: number): boolean
	return (turn + n + lane * 2) % 4 == 0
end

-- The truck on this lane (1 or 2) right now, if there is one
function Trucks.on(n: number, lane: number, now: number): Truck?
	local _, time, turn = clock(n, lane, now)
	local x = -EDGE + time * Trucks.Speed
	if x > EDGE or skips(n, lane, turn) then
		return nil
	end
	local way = if lane == 1 then 1 else -1
	return { x = x * way, way = way, lane = lane }
end

-- How bright the lights in the tunnel are: 0 is nothing, 1 is right now
function Trucks.warning(n: number, lane: number, now: number): number
	local period, time, turn = clock(n, lane, now)
	return if skips(n, lane, turn + 1) then 0 else math.clamp(1 - (period - time) / Trucks.Warn, 0, 1)
end

-- How far past the start the middle of a lane is
function Trucks.lane(n: number, lane: number): number
	return Trucks.road(n) + (if lane == 1 then -1 else 1) * Trucks.Lane
end

-- Will no truck come by at x in the next seconds?
function Trucks.clear(n: number, x: number, now: number, seconds: number): boolean
	for lane = 1, 2 do
		for later = 0, seconds, 0.12 do
			local truck = Trucks.on(n, lane, now + later)
			if truck and math.abs(truck.x - x) < Trucks.Long / 2 + 6 then
				return false
			end
		end
	end
	return true
end

-- True if someone at x with this speed had better wait before the road just ahead
function Trucks.wait(d: number, x: number, way: number, speed: number, now: number): boolean
	local n = Trucks.nearest(d)
	local ahead = (Trucks.road(n) - d) * way
	return ahead > 11 and ahead < 17 and not Trucks.clear(n, x, now, 30 / math.max(speed, 14))
end

return Trucks
