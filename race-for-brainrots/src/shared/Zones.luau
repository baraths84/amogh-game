--!strict
-- The 27 valleys along the track, and what can be found in each.
export type Zone = {
	name: string,
	from: number, -- meters
	to: number,
	power: number, -- the same in points, see Config.ShownTimes
	needs: number, -- the speed you need to get in
	speed: number, -- recommended: enough to outrun the Husatron here with two brainrots
	color: Color3,
	odds: { [string]: number }, -- out of 100
}

local function rgb(r: number, g: number, b: number): Color3
	return Color3.fromRGB(r, g, b)
end

local Config = require(script.Parent:WaitForChild("Config"))

local Zones = {}

-- What the screen shows for so many points of speed
function Zones.shown(points: number): number
	return math.max(Config.ShownLeast, (points - Config.BaseSpeed) * Config.ShownTimes)
end

local LIST = {
	{
		name = "Starter Valley", from = 0, to = 100, speed = 100, color = rgb(104, 208, 82),
		odds = { Common = 90, Uncommon = 9.8, Legendary = 0.2 },
	},
	{
		name = "Desert Valley", from = 100, to = 200, speed = 1000, color = rgb(246, 206, 112),
		odds = { Common = 83.08, Uncommon = 16.08, Legendary = 0.8462 },
	},
	{
		name = "Lava Valley", from = 200, to = 300, speed = 3000, color = rgb(98, 74, 82),
		odds = { Common = 76.15, Uncommon = 22.35, Legendary = 1.492 },
	},
	{
		name = "Jungle Valley", from = 300, to = 400, speed = 5000, color = rgb(44, 146, 74),
		odds = { Common = 69.23, Uncommon = 28.63, Legendary = 2.138 },
	},
	{
		name = "Galaxy Valley", from = 400, to = 500, speed = 9000, color = rgb(142, 90, 216),
		odds = { Common = 62.31, Uncommon = 34.91, Legendary = 2.785 },
	},
	{
		name = "Glitch Valley", from = 500, to = 600, speed = 14000, color = rgb(38, 196, 190),
		odds = { Common = 55.38, Uncommon = 39, Legendary = 5.538, ["Brainrot God"] = 0.07692 },
	},
	{
		name = "Secret Valley", from = 600, to = 700, speed = 20000, color = rgb(255, 214, 92),
		odds = { Common = 48.46, Uncommon = 42, Legendary = 9.346, ["Brainrot God"] = 0.1923 },
	},
	{
		name = "Ice Valley", from = 700, to = 800, speed = 26000, color = rgb(191, 230, 250),
		odds = { Common = 41.54, Uncommon = 45, Legendary = 13.15, ["Brainrot God"] = 0.3077 },
	},
	{
		name = "Ocean Valley", from = 800, to = 900, speed = 32000, color = rgb(240, 220, 160),
		odds = { Common = 34.62, Uncommon = 48, Legendary = 16.96, ["Brainrot God"] = 0.4231 },
	},
	{
		name = "Pumpkin Valley", from = 900, to = 1000, speed = 40000, color = rgb(200, 154, 76),
		odds = { Common = 28.77, Uncommon = 50.15, Legendary = 20.31, ["Brainrot God"] = 0.7538, Secret = 0.01538 },
	},
	{
		name = "Cheese Valley", from = 1000, to = 1100, speed = 52000, color = rgb(255, 216, 74),
		odds = { Common = 25.08, Uncommon = 50.62, Legendary = 22.73, ["Brainrot God"] = 1.515, Secret = 0.06154 },
	},
	{
		name = "Toy Valley", from = 1100, to = 1200, speed = 66000, color = rgb(106, 204, 122),
		odds = { Common = 21.38, Uncommon = 51.08, Legendary = 25.15, ["Brainrot God"] = 2.277, Secret = 0.1077 },
	},
	{
		name = "Music Valley", from = 1200, to = 1300, speed = 82000, color = rgb(90, 60, 140),
		odds = { Common = 17.69, Uncommon = 51.54, Legendary = 27.58, ["Brainrot God"] = 3.038, Secret = 0.1538 },
	},
	{
		name = "Gem Valley", from = 1300, to = 1400, speed = 100000, color = rgb(92, 100, 120),
		odds = { Common = 14, Uncommon = 52, Legendary = 30, ["Brainrot God"] = 3.8, Secret = 0.2 },
	},
	{
		name = "Mushroom Valley", from = 1400, to = 1500, speed = 120000, color = rgb(122, 184, 90),
		odds = { Common = 10.77, Uncommon = 48.31, Legendary = 34.62, ["Brainrot God"] = 5.923, Secret = 0.3731, Fantastic = 0.01154 },
	},
	{
		name = "Gear Valley", from = 1500, to = 1600, speed = 144000, color = rgb(168, 124, 84),
		odds = { Common = 7.538, Uncommon = 44.62, Legendary = 39.23, ["Brainrot God"] = 8.046, Secret = 0.5462, Fantastic = 0.02308 },
	},
	{
		name = "Dino Valley", from = 1600, to = 1700, speed = 172000, color = rgb(140, 176, 74),
		odds = { Common = 4.308, Uncommon = 40.92, Legendary = 43.85, ["Brainrot God"] = 10.17, Secret = 0.7192, Fantastic = 0.03462 },
	},
	{
		name = "Cloud Valley", from = 1700, to = 1800, speed = 206000, color = rgb(220, 235, 255),
		odds = { Common = 1.077, Uncommon = 37.23, Legendary = 48.46, ["Brainrot God"] = 12.29, Secret = 0.8923, Fantastic = 0.04615 },
	},
	{
		name = "City Valley", from = 1800, to = 1900, speed = 256000, color = rgb(90, 96, 112),
		odds = { Uncommon = 32.92, Legendary = 50.31, ["Brainrot God"] = 15.31, Secret = 1.373, Fantastic = 0.08846 },
	},
	{
		name = "Pirate Valley", from = 1900, to = 2000, speed = 326000, color = rgb(242, 212, 140),
		odds = { Uncommon = 28.31, Legendary = 50.77, ["Brainrot God"] = 18.77, Secret = 2.008, Fantastic = 0.1462 },
	},
	{
		name = "Pizza Valley", from = 2000, to = 2100, speed = 396000, color = rgb(240, 180, 90),
		odds = { Uncommon = 23.69, Legendary = 51.23, ["Brainrot God"] = 22.23, Secret = 2.642, Fantastic = 0.2038 },
	},
	{
		name = "Sakura Valley", from = 2100, to = 2200, speed = 486000, color = rgb(168, 212, 140),
		odds = { Uncommon = 19.08, Legendary = 51.69, ["Brainrot God"] = 25.69, Secret = 3.277, Fantastic = 0.2615 },
	},
	{
		name = "Robot Valley", from = 2200, to = 2300, speed = 596000, color = rgb(138, 152, 176),
		odds = { Uncommon = 14.77, Legendary = 51, ["Brainrot God"] = 29.54, Secret = 4.262, Fantastic = 0.4308 },
	},
	{
		name = "Honey Valley", from = 2300, to = 2400, speed = 736000, color = rgb(242, 184, 58),
		odds = { Uncommon = 11.08, Legendary = 48, ["Brainrot God"] = 34.15, Secret = 5.946, Fantastic = 0.8231 },
	},
	{
		name = "Magic Valley", from = 2400, to = 2500, speed = 916000, color = rgb(76, 106, 168),
		odds = { Uncommon = 7.385, Legendary = 45, ["Brainrot God"] = 38.77, Secret = 7.631, Fantastic = 1.215 },
	},
	{
		name = "Storm Valley", from = 2500, to = 2600, speed = 1156000, color = rgb(94, 110, 128),
		odds = { Uncommon = 3.692, Legendary = 42, ["Brainrot God"] = 43.38, Secret = 9.315, Fantastic = 1.608 },
	},
	{
		name = "Husatron Valley", from = 2600, to = 2700, speed = 1436000, color = rgb(200, 138, 76),
		odds = { Legendary = 39, ["Brainrot God"] = 48, Secret = 11, Fantastic = 2 },
	},
} :: { any }
for i, zone in LIST do
	local gate = Config.Gate
	zone.needs = if i == 1 then 0 else zone.speed - math.min(if i >= gate.op then gate.opLess else gate.less, zone.speed * gate.share)
	zone.power = if zone.speed <= Config.ShownLeast then Config.BaseSpeed else Config.BaseSpeed + zone.speed / Config.ShownTimes
end
Zones.List = LIST :: { Zone }

-- The first valley that is closed for this speed (as the screen shows it), or because they haven't
-- been far enough yet. best is how many meters they ever got. nil if every valley is open.
function Zones.closed(shown: number, best: number): (Zone?, number)
	if Config.Gate.on then
		local _, been = Zones.at(best)
		for i, zone in Zones.List do
			if math.floor(shown) < zone.needs or i > been + (if been >= Config.Gate.op then Config.Gate.opNew else Config.Gate.new) then
				return zone, i
			end
		end
	end
	return nil, #Zones.List + 1
end

function Zones.at(meters: number): (Zone, number)
	for i = #Zones.List, 2, -1 do
		if meters >= Zones.List[i].from then
			return Zones.List[i], i
		end
	end
	return Zones.List[1], 1
end

return Zones
