--!strict
-- A boss's red circles: they show where a blow will land a moment before it does.
-- Shields and quick feet beat them.
local Combat = require(script.Parent.Combat)
local Sessions = require(script.Parent.Sessions)

local SECONDS, RADIUS = 1.4, 7
local strikeRemote = Sessions.remote("TowerStrike") -- places, radius, seconds until they land

local Strikes = {}

-- The first circle is right where they stand, and the rest are near it. All of them
-- stay within half of the middle of the floor.
function Strikes.at(player: Player, me: Combat.Fighter, by: Combat.Fighter, middle: Vector3, half: number, count: number)
	local root = Sessions.rootOf(player)
	if not root then
		return
	end
	local places = {}
	for i = 1, count do
		local off = if i == 1 then Vector3.zero else Vector3.new(math.random(-14, 14), 0, math.random(-14, 14))
		table.insert(places, Vector3.new(
			math.clamp(root.Position.X + off.X, middle.X - half, middle.X + half),
			middle.Y + 0.6,
			math.clamp(root.Position.Z + off.Z, middle.Z - half, middle.Z + half)
		))
	end
	strikeRemote:FireClient(player, places, RADIUS, SECONDS)
	task.delay(SECONDS, function()
		local now = Sessions.rootOf(player)
		if not now or Combat.fighterOf(player) ~= me or by.health <= 0 then
			return
		end
		for _, place in places do
			local gap = now.Position - place
			if Vector3.new(gap.X, 0, gap.Z).Magnitude < RADIUS and gap.Y < 8 then
				Combat.hurt(me, by, by.damage * 1.6)
				return -- one hit, however many circles you're in
			end
		end
	end)
end

return Strikes
