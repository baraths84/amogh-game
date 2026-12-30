--!strict
-- What the item shop sells for game money. The stock is new at midnight UTC, the same
-- for everyone, and everyone gets only a few of each a day.
export type Good = { id: string, name: string, about: string, badge: string, icon: string, tier: string, color: Color3, minutes: number, least: number, aDay: number, item: string?, trail: { Color3 }?, skin: string? }

local function rgb(r: number, g: number, b: number): Color3
	return Color3.fromRGB(r, g, b)
end

local Stock = {}
-- tier is the color of its card (Front.luau). minutes sets the price: that many minutes of the most money you've ever made a second.
-- least is the lowest price. item is the same thing in Items.Products.
Stock.Daily = {
	{ id = "juice", name = "Huss Juice", about = "1.5x speed, 10 min", badge = "x1.5", icon = "juice", tier = "Common", color = rgb(30, 104, 206), minutes = 15, least = 1e6, aDay = 2, item = "juice" },
	{ id = "helmet", name = "Bonk Helmet", about = "Survive 3 bonks", badge = "x3", icon = "helmet", tier = "Rare", color = rgb(128, 48, 206), minutes = 15, least = 1e6, aDay = 2, item = "helmet" },
	{ id = "bat", name = "Golden Bat", about = "2x money and hits farther, 10 min", badge = "x2", icon = "bat", tier = "Hyper", color = rgb(206, 142, 22), minutes = 9, least = 1e6, aDay = 1, item = "bat" },
} :: { Good }
-- Each of these is here for one day in every 20, and yours forever once you buy it.
-- There is one every fourth day.
Stock.Rare = {
	{ id = "fire", name = "Fire Trail", about = "Fire when you run", badge = "RARE", icon = "trail_fire", tier = "Legendary", color = rgb(206, 60, 20), minutes = 120, least = 2e8, aDay = 1, trail = { rgb(255, 236, 90), rgb(255, 120, 20), rgb(220, 30, 20) } },
	{ id = "frost", name = "Frost Trail", about = "Ice when you run", badge = "RARE", icon = "trail_frost", tier = "Legendary", color = rgb(40, 140, 220), minutes = 120, least = 2e8, aDay = 1, trail = { rgb(255, 255, 255), rgb(130, 226, 255), rgb(40, 120, 255) } },
	{ id = "rainbow", name = "Rainbow Base", about = "A skin for your base", badge = "RARE", icon = "skin_rainbow", tier = "Mythic", color = rgb(226, 70, 130), minutes = 300, least = 1e9, aDay = 1, skin = "rainbow" },
	{ id = "slime", name = "Slime Trail", about = "Green goo when you run", badge = "RARE", icon = "trail_slime", tier = "Legendary", color = rgb(44, 150, 50), minutes = 120, least = 2e8, aDay = 1, trail = { rgb(220, 255, 90), rgb(90, 226, 70), rgb(20, 140, 60) } },
	{ id = "rainbowtrail", name = "Rainbow Trail", about = "A rainbow when you run", badge = "RARE", icon = "trail_rainbowtrail", tier = "Mythic", color = rgb(140, 70, 220), minutes = 180, least = 4e8, aDay = 1, trail = { rgb(255, 74, 82), rgb(255, 222, 60), rgb(84, 214, 96), rgb(64, 160, 255), rgb(190, 92, 240) } },
} :: { Good }
-- Not for sale: from the 7-day prizes and the wheel
Stock.Prizes = {
	{ id = "gum", name = "Bubblegum Trail", about = "Bubblegum when you run", badge = "PRIZE", icon = "trail_gum", tier = "Prize", color = rgb(226, 70, 150), minutes = 0, least = 0, aDay = 0, trail = { rgb(255, 255, 255), rgb(255, 140, 206), rgb(120, 236, 214) } },
	{ id = "starry", name = "Starry Trail", about = "Night sky when you run", badge = "PRIZE", icon = "trail_starry", tier = "Prize", color = rgb(74, 66, 190), minutes = 0, least = 0, aDay = 0, trail = { rgb(255, 240, 150), rgb(120, 110, 255), rgb(40, 34, 120) } },
} :: { Good }
Stock.ById = {} :: { [string]: Good }
for _, list in { Stock.Daily, Stock.Rare, Stock.Prizes } do
	for _, good in list do
		Stock.ById[good.id] = good
	end
end

local CYCLE = 20
local EVERY = CYCLE // #Stock.Rare

function Stock.day(now: number): number
	return now // 86400
end
function Stock.left(now: number): number
	return 86400 - now % 86400
end

-- Today's rare one, if there is one, or else the next one and in how many days
function Stock.rare(day: number): (Good, number)
	local wait = -day % EVERY
	return Stock.Rare[(day + wait) % CYCLE // EVERY + 1], wait
end

-- All the rare ones with the days until each is here, the next one first
function Stock.next(day: number): { { good: Good, wait: number } }
	local list = {}
	for wait = 0, CYCLE - 1 do
		local good, more = Stock.rare(day + wait)
		if more == 0 then
			table.insert(list, { good = good, wait = wait })
		end
	end
	return list
end

-- peak is the most money a second they ever made
function Stock.price(good: Good, peak: number): number
	local price = math.max(good.least, peak * 60 * good.minutes)
	local size = 10 ^ math.max(0, math.floor(math.log10(price)) - 1)
	return math.floor(price / size + 0.5) * size
end

return Stock
