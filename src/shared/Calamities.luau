--!strict
-- Disasters that hit the islands. You have three hearts. Keep one until it's over,
-- and all your training is worth more for a while. Losing them costs nothing.
export type Kind = { id: string, name: string, how: string, color: Color3 }

local rgb = Color3.fromRGB
local Calamities = {}

Calamities.List = {
	{ id = "Stars", name = "STAR FALL", how = "Step out of the red circles before the stars land", color = rgb(255, 150, 90) },
	{ id = "Wind", name = "WHIRLWIND", how = "Keep moving! Don't let the whirlwind catch you", color = rgb(170, 230, 220) },
	{ id = "Tide", name = "DARK TIDE", how = "Run into the light before the dark closes in", color = rgb(170, 140, 255) },
} :: { Kind }

Calamities.Hearts = 3
Calamities.Reward = 150 -- Ryo
Calamities.StarSeconds, Calamities.StarRadius = 1.7, 7
Calamities.LightSeconds, Calamities.LightRadius = 5, 8
Calamities.WindRadius = 8

-- What surviving a number of them gives you
Calamities.Prizes = {
	[1] = { pet = "flurry" },
	[4] = { style = "starfall" },
	[8] = { pet = "comet" },
	[14] = { style = "cyclone" },
	[20] = { pet = "brolly" },
	[30] = { style = "rainbow" },
} :: { [number]: { pet: string?, style: string? } }

function Calamities.find(id: string?): Kind?
	for _, kind in Calamities.List do
		if kind.id == id then
			return kind
		end
	end
	return nil
end

return Calamities
