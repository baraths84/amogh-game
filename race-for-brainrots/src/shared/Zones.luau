--!strict
-- The seven valleys along the track, what can be found in each, and their light.
export type Zone = {
	name: string,
	from: number, -- meters
	to: number,
	speed: number, -- recommended: enough to outrun the Husatron here with two brainrots
	color: Color3,
	odds: { [string]: number }, -- out of 100
	light: { clock: number, bright: number, ambient: Color3, tint: Color3, haze: Color3, density: number },
}

local function rgb(r: number, g: number, b: number): Color3
	return Color3.fromRGB(r, g, b)
end

local Zones = {}

Zones.List = {
	{
		name = "Starter Valley", from = 0, to = 100, speed = 20, color = rgb(104, 208, 82),
		odds = { Common = 90, Uncommon = 9.8, Legendary = 0.2 },
		light = { clock = 14, bright = 2.6, ambient = rgb(150, 160, 170), tint = rgb(255, 255, 255), haze = rgb(200, 226, 255), density = 0.22 },
	},
	{
		name = "Desert Valley", from = 100, to = 250, speed = 25, color = rgb(246, 206, 112),
		odds = { Common = 60, Uncommon = 37, Legendary = 3 },
		light = { clock = 15.4, bright = 2.8, ambient = rgb(178, 156, 128), tint = rgb(255, 246, 226), haze = rgb(255, 224, 170), density = 0.28 },
	},
	{
		name = "Lava Valley", from = 250, to = 500, speed = 35, color = rgb(98, 74, 82),
		odds = { Common = 30, Uncommon = 50, Legendary = 19.5, ["Brainrot God"] = 0.5 },
		light = { clock = 17.4, bright = 2, ambient = rgb(170, 116, 104), tint = rgb(255, 232, 220), haze = rgb(232, 128, 92), density = 0.32 },
	},
	{
		name = "Jungle Valley", from = 500, to = 750, speed = 40, color = rgb(44, 146, 74),
		odds = { Common = 14, Uncommon = 52, Legendary = 30, ["Brainrot God"] = 3.8, Secret = 0.2 },
		light = { clock = 10, bright = 2.1, ambient = rgb(124, 160, 130), tint = rgb(236, 255, 236), haze = rgb(150, 214, 170), density = 0.32 },
	},
	{
		name = "Galaxy Valley", from = 750, to = 1000, speed = 50, color = rgb(142, 90, 216),
		odds = { Uncommon = 36, Legendary = 50, ["Brainrot God"] = 13, Secret = 0.95, Fantastic = 0.05 },
		light = { clock = 14.6, bright = 2.1, ambient = rgb(156, 138, 214), tint = rgb(244, 236, 255), haze = rgb(120, 150, 240), density = 0.24 },
	},
	{
		name = "Glitch Valley", from = 1000, to = 1300, speed = 65, color = rgb(38, 196, 190),
		odds = { Uncommon = 16, Legendary = 52, ["Brainrot God"] = 28, Secret = 3.7, Fantastic = 0.3 },
		light = { clock = 6.4, bright = 1.8, ambient = rgb(126, 176, 184), tint = rgb(232, 255, 252), haze = rgb(110, 206, 214), density = 0.3 },
	},
	{
		name = "Secret Valley", from = 1300, to = 1600, speed = 70, color = rgb(255, 214, 92),
		odds = { Legendary = 39, ["Brainrot God"] = 48, Secret = 11, Fantastic = 2 },
		light = { clock = 17.8, bright = 2.3, ambient = rgb(190, 164, 150), tint = rgb(255, 244, 226), haze = rgb(255, 206, 160), density = 0.26 },
	},
} :: { Zone }

function Zones.at(meters: number): (Zone, number)
	for i = #Zones.List, 2, -1 do
		if meters >= Zones.List[i].from then
			return Zones.List[i], i
		end
	end
	return Zones.List[1], 1
end

return Zones
