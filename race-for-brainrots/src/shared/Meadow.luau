--!strict
-- The brainrots on the grass in front of the safe zone, as in Barath's picture. You see them before you
-- run, and the same ones stand there when your race starts: both sides work them out from this list.
local Config = require(script.Parent.Config)
local Economy = require(script.Parent.Economy)

export type Spot = { d: number, x: number, kind: string }

local Meadow = {}
-- How far away (studs), and how far from the middle
local SPOTS = { { 62, -34 }, { 70, 36 }, { 84, -6 }, { 98, -42 }, { 118, 20 }, { 140, -22 }, { 164, 46 }, { 196, 4 }, { 232, -38 }, { 268, 28 } }
Meadow.Ends = 288 -- the rest of the track is filled from here
Meadow.Count = #SPOTS

function Meadow.list(user: number, races: number): { Spot }
	local random = Random.new(math.abs(user) % 1000003 + races * 7919 + 1)
	local out = {}
	for _, spot in SPOTS do
		table.insert(out, { d = spot[1], x = spot[2], kind = Economy.find(spot[1] / Config.StudsPerMeter, 0, function()
			return random:NextNumber()
		end) })
	end
	return out
end

return Meadow
