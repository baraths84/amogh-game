--!strict
-- The trucks on the roads between the valleys. Where each one is follows from the clock,
-- so the server and every screen always agree without telling each other.
local Config = require(script.Parent:WaitForChild("Config"))
local Zones = require(script.Parent:WaitForChild("Zones"))

local Trucks = {
	Count = #Zones.List - 1, -- one road before every valley but the first
	Speed = 78, -- studs a second
	Long = 22, Wide = 10,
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

-- Where across the track the truck of this road is and which way it drives, or nil
function Trucks.at(n: number, now: number): (number?, number)
	local period = 7 + n * 37 % 5
	local clock = now + n * 3.7
	local x = -EDGE + clock % period * Trucks.Speed
	local way = if clock // period % 2 == 0 then 1 else -1
	return if x > EDGE then nil else x * way, way
end

-- True if it's better to wait before the road just ahead
function Trucks.wait(d: number, way: number, now: number): boolean
	local n = Trucks.nearest(d)
	local ahead = (Trucks.road(n) - d) * way
	return ahead > 8 and ahead < 14 and Trucks.at(n, now) ~= nil
end

return Trucks
