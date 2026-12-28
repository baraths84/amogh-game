--!strict
-- The 27 valleys along the track, what can be found in each, and their light.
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
		name = "Desert Valley", from = 100, to = 200, speed = 25, color = rgb(246, 206, 112),
		odds = { Common = 83.08, Uncommon = 16.08, Legendary = 0.8462 },
		light = { clock = 15.4, bright = 2.8, ambient = rgb(178, 156, 128), tint = rgb(255, 246, 226), haze = rgb(255, 224, 170), density = 0.28 },
	},
	{
		name = "Lava Valley", from = 200, to = 300, speed = 35, color = rgb(98, 74, 82),
		odds = { Common = 76.15, Uncommon = 22.35, Legendary = 1.492 },
		light = { clock = 17.4, bright = 2, ambient = rgb(170, 116, 104), tint = rgb(255, 232, 220), haze = rgb(232, 128, 92), density = 0.32 },
	},
	{
		name = "Jungle Valley", from = 300, to = 400, speed = 45, color = rgb(44, 146, 74),
		odds = { Common = 69.23, Uncommon = 28.63, Legendary = 2.138 },
		light = { clock = 10, bright = 2.1, ambient = rgb(124, 160, 130), tint = rgb(236, 255, 236), haze = rgb(150, 214, 170), density = 0.32 },
	},
	{
		name = "Galaxy Valley", from = 400, to = 500, speed = 65, color = rgb(142, 90, 216),
		odds = { Common = 62.31, Uncommon = 34.91, Legendary = 2.785 },
		light = { clock = 14.6, bright = 2.1, ambient = rgb(156, 138, 214), tint = rgb(244, 236, 255), haze = rgb(120, 150, 240), density = 0.24 },
	},
	{
		name = "Glitch Valley", from = 500, to = 600, speed = 90, color = rgb(38, 196, 190),
		odds = { Common = 55.38, Uncommon = 39, Legendary = 5.538, ["Brainrot God"] = 0.07692 },
		light = { clock = 6.4, bright = 1.8, ambient = rgb(126, 176, 184), tint = rgb(232, 255, 252), haze = rgb(110, 206, 214), density = 0.3 },
	},
	{
		name = "Secret Valley", from = 600, to = 700, speed = 120, color = rgb(255, 214, 92),
		odds = { Common = 48.46, Uncommon = 42, Legendary = 9.346, ["Brainrot God"] = 0.1923 },
		light = { clock = 17.8, bright = 2.3, ambient = rgb(190, 164, 150), tint = rgb(255, 244, 226), haze = rgb(255, 206, 160), density = 0.26 },
	},
	{
		name = "Ice Valley", from = 700, to = 800, speed = 150, color = rgb(191, 230, 250),
		odds = { Common = 41.54, Uncommon = 45, Legendary = 13.15, ["Brainrot God"] = 0.3077 },
		light = { clock = 11, bright = 2.3, ambient = rgb(167, 177, 186), tint = rgb(251, 253, 255), haze = rgb(190, 224, 250), density = 0.25 },
	},
	{
		name = "Ocean Valley", from = 800, to = 900, speed = 180, color = rgb(240, 220, 160),
		odds = { Common = 34.62, Uncommon = 48, Legendary = 16.96, ["Brainrot God"] = 0.4231 },
		light = { clock = 13, bright = 2.3, ambient = rgb(178, 175, 166), tint = rgb(254, 253, 248), haze = rgb(208, 220, 218), density = 0.25 },
	},
	{
		name = "Pumpkin Valley", from = 900, to = 1000, speed = 220, color = rgb(200, 154, 76),
		odds = { Common = 28.77, Uncommon = 50.15, Legendary = 20.31, ["Brainrot God"] = 0.7538, Secret = 0.01538 },
		light = { clock = 16.8, bright = 2.3, ambient = rgb(169, 160, 148), tint = rgb(251, 248, 242), haze = rgb(194, 197, 189), density = 0.25 },
	},
	{
		name = "Cheese Valley", from = 1000, to = 1100, speed = 280, color = rgb(255, 216, 74),
		odds = { Common = 25.08, Uncommon = 50.62, Legendary = 22.73, ["Brainrot God"] = 1.515, Secret = 0.06154 },
		light = { clock = 14, bright = 2.3, ambient = rgb(181, 174, 147), tint = rgb(255, 252, 242), haze = rgb(213, 219, 188), density = 0.25 },
	},
	{
		name = "Toy Valley", from = 1100, to = 1200, speed = 350, color = rgb(106, 204, 122),
		odds = { Common = 21.38, Uncommon = 51.08, Legendary = 25.15, ["Brainrot God"] = 2.277, Secret = 0.1077 },
		light = { clock = 12, bright = 2.3, ambient = rgb(148, 171, 158), tint = rgb(245, 251, 246), haze = rgb(161, 214, 205), density = 0.25 },
	},
	{
		name = "Music Valley", from = 1200, to = 1300, speed = 430, color = rgb(90, 60, 140),
		odds = { Common = 17.69, Uncommon = 51.54, Legendary = 27.58, ["Brainrot God"] = 3.038, Secret = 0.1538 },
		light = { clock = 15, bright = 2.3, ambient = rgb(145, 140, 162), tint = rgb(243, 241, 247), haze = rgb(155, 164, 212), density = 0.25 },
	},
	{
		name = "Gem Valley", from = 1300, to = 1400, speed = 520, color = rgb(92, 100, 120),
		odds = { Common = 14, Uncommon = 52, Legendary = 30, ["Brainrot God"] = 3.8, Secret = 0.2 },
		light = { clock = 10.5, bright = 2.3, ambient = rgb(145, 148, 157), tint = rgb(244, 244, 246), haze = rgb(156, 178, 204), density = 0.25 },
	},
	{
		name = "Mushroom Valley", from = 1400, to = 1500, speed = 620, color = rgb(122, 184, 90),
		odds = { Common = 10.77, Uncommon = 48.31, Legendary = 34.62, ["Brainrot God"] = 5.923, Secret = 0.3731, Fantastic = 0.01154 },
		light = { clock = 14, bright = 2.3, ambient = rgb(152, 167, 151), tint = rgb(246, 250, 243), haze = rgb(166, 207, 194), density = 0.25 },
	},
	{
		name = "Gear Valley", from = 1500, to = 1600, speed = 740, color = rgb(168, 124, 84),
		odds = { Common = 7.538, Uncommon = 44.62, Legendary = 39.23, ["Brainrot God"] = 8.046, Secret = 0.5462, Fantastic = 0.02308 },
		light = { clock = 16.4, bright = 2.3, ambient = rgb(162, 154, 150), tint = rgb(249, 246, 243), haze = rgb(182, 186, 192), density = 0.25 },
	},
	{
		name = "Dino Valley", from = 1600, to = 1700, speed = 880, color = rgb(140, 176, 74),
		odds = { Common = 4.308, Uncommon = 40.92, Legendary = 43.85, ["Brainrot God"] = 10.17, Secret = 0.7192, Fantastic = 0.03462 },
		light = { clock = 11, bright = 2.3, ambient = rgb(156, 165, 147), tint = rgb(247, 249, 242), haze = rgb(172, 205, 188), density = 0.25 },
	},
	{
		name = "Cloud Valley", from = 1700, to = 1800, speed = 1050, color = rgb(220, 235, 255),
		odds = { Common = 1.077, Uncommon = 37.23, Legendary = 48.46, ["Brainrot God"] = 12.29, Secret = 0.8923, Fantastic = 0.04615 },
		light = { clock = 13, bright = 2.3, ambient = rgb(173, 178, 187), tint = rgb(253, 254, 255), haze = rgb(200, 225, 252), density = 0.25 },
	},
	{
		name = "City Valley", from = 1800, to = 1900, speed = 1250, color = rgb(90, 96, 112),
		odds = { Uncommon = 32.92, Legendary = 50.31, ["Brainrot God"] = 15.31, Secret = 1.373, Fantastic = 0.08846 },
		light = { clock = 15.5, bright = 2.3, ambient = rgb(145, 147, 156), tint = rgb(243, 244, 245), haze = rgb(155, 177, 202), density = 0.25 },
	},
	{
		name = "Pirate Valley", from = 1900, to = 2000, speed = 1500, color = rgb(242, 212, 140),
		odds = { Uncommon = 28.31, Legendary = 50.77, ["Brainrot God"] = 18.77, Secret = 2.008, Fantastic = 0.1462 },
		light = { clock = 14.5, bright = 2.3, ambient = rgb(178, 173, 162), tint = rgb(254, 252, 247), haze = rgb(208, 217, 212), density = 0.25 },
	},
	{
		name = "Pizza Valley", from = 2000, to = 2100, speed = 1750, color = rgb(240, 180, 90),
		odds = { Uncommon = 23.69, Legendary = 51.23, ["Brainrot God"] = 22.23, Secret = 2.642, Fantastic = 0.2038 },
		light = { clock = 16.6, bright = 2.3, ambient = rgb(178, 166, 151), tint = rgb(254, 250, 243), haze = rgb(208, 206, 194), density = 0.25 },
	},
	{
		name = "Sakura Valley", from = 2100, to = 2200, speed = 2050, color = rgb(168, 212, 140),
		odds = { Uncommon = 19.08, Legendary = 51.69, ["Brainrot God"] = 25.69, Secret = 3.277, Fantastic = 0.2615 },
		light = { clock = 9.5, bright = 2.3, ambient = rgb(162, 173, 162), tint = rgb(249, 252, 247), haze = rgb(182, 217, 212), density = 0.25 },
	},
	{
		name = "Robot Valley", from = 2200, to = 2300, speed = 2400, color = rgb(138, 152, 176),
		odds = { Uncommon = 14.77, Legendary = 51, ["Brainrot God"] = 29.54, Secret = 4.262, Fantastic = 0.4308 },
		light = { clock = 12, bright = 2.3, ambient = rgb(155, 160, 170), tint = rgb(247, 248, 249), haze = rgb(172, 196, 224), density = 0.25 },
	},
	{
		name = "Honey Valley", from = 2300, to = 2400, speed = 2800, color = rgb(242, 184, 58),
		odds = { Uncommon = 11.08, Legendary = 48, ["Brainrot God"] = 34.15, Secret = 5.946, Fantastic = 0.8231 },
		light = { clock = 15.4, bright = 2.3, ambient = rgb(178, 167, 144), tint = rgb(254, 250, 241), haze = rgb(208, 207, 183), density = 0.25 },
	},
	{
		name = "Magic Valley", from = 2400, to = 2500, speed = 3300, color = rgb(76, 106, 168),
		odds = { Uncommon = 7.385, Legendary = 45, ["Brainrot God"] = 38.77, Secret = 7.631, Fantastic = 1.215 },
		light = { clock = 16.8, bright = 2.3, ambient = rgb(142, 150, 168), tint = rgb(242, 245, 249), haze = rgb(150, 180, 221), density = 0.25 },
	},
	{
		name = "Storm Valley", from = 2500, to = 2600, speed = 3900, color = rgb(94, 110, 128),
		odds = { Uncommon = 3.692, Legendary = 42, ["Brainrot God"] = 43.38, Secret = 9.315, Fantastic = 1.608 },
		light = { clock = 10, bright = 1.7, ambient = rgb(145, 151, 159), tint = rgb(244, 245, 246), haze = rgb(156, 182, 207), density = 0.32 },
	},
	{
		name = "Husatron Valley", from = 2600, to = 2700, speed = 4600, color = rgb(200, 138, 76),
		odds = { Legendary = 39, ["Brainrot God"] = 48, Secret = 11, Fantastic = 2 },
		light = { clock = 17, bright = 2.3, ambient = rgb(169, 157, 148), tint = rgb(251, 247, 242), haze = rgb(194, 191, 189), density = 0.25 },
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
