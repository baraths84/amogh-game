--!strict
-- The 7-day prizes. One a day, new at midnight UTC. Missing a day only pauses it, and
-- after day 7 it goes round again. No brainrots here: those come from racing.
local Stock = require(script.Parent:WaitForChild("Stock"))

-- One of coins, item, trail or skin. coins is how many minutes of the most money you've ever
-- made a second, and least is the lowest amount. With a trail or a skin it's what you get
-- instead once you have that already.
export type Day = { name: string, icon: string, color: Color3, coins: number?, least: number?, item: string?, trail: string?, skin: string? }

local function rgb(r: number, g: number, b: number): Color3
	return Color3.fromRGB(r, g, b)
end

local Days = {}
Days.List = {
	{ name = "Coins", icon = "cash1", color = rgb(44, 150, 50), coins = 2, least = 50000 },
	{ name = "Huss Juice", icon = "juice", color = rgb(30, 104, 206), item = "juice" },
	{ name = "More Coins", icon = "cash2", color = rgb(44, 150, 50), coins = 10, least = 400000 },
	{ name = "Bubblegum Trail", icon = "trail_gum", color = rgb(226, 70, 150), trail = "gum", coins = 15, least = 1e6 },
	{ name = "Bonk Helmet", icon = "helmet", color = rgb(128, 48, 206), item = "helmet" },
	{ name = "Lots of Coins", icon = "cash3", color = rgb(44, 150, 50), coins = 20, least = 2e6 },
	{ name = "Party Base", icon = "skin_party", color = rgb(206, 142, 22), skin = "party", coins = 40, least = 1e7 },
} :: { Day }

function Days.today(now: number): number
	return Stock.day(now)
end

function Days.coins(day: Day, peak: number): number
	return Stock.price({ minutes = day.coins or 0, least = day.least or 0 } :: any, peak)
end

-- Do they have this trail or skin already?
function Days.had(day: Day, trails: { [string]: boolean }, skins: { [string]: boolean }): boolean
	return (day.trail ~= nil and trails[day.trail] == true) or (day.skin ~= nil and skins[day.skin] == true)
end

return Days
