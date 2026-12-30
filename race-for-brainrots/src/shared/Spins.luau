--!strict
-- What the wheel can give. chance is in percent, together exactly 100, and it's also how wide
-- each part of the wheel is. The colors and the brainrot follow the theme of the week. Extra spins cost Robux, so Roblox's rules for paid random items
-- count here: the odds must always be shown before someone buys, and must be true.
-- https://create.roblox.com/docs/production/monetization/paid-random-items
local Stock = require(script.Parent:WaitForChild("Stock"))

-- One of coins, item, trail or kind, the same way as in Days.luau
export type Prize = { name: string, icon: string, color: Color3, chance: number, coins: number?, least: number?, item: string?, trail: string?, kind: string? }

local function rgb(r: number, g: number, b: number): Color3
	return Color3.fromRGB(r, g, b)
end

local Spins = {}
Spins.List = {
	{ name = "Coins", icon = "cash1", color = rgb(88, 200, 96), chance = 30, coins = 2, least = 40000 },
	{ name = "Huss Juice", icon = "juice", color = rgb(64, 150, 246), chance = 14, item = "juice" },
	{ name = "More Coins", icon = "cash2", color = rgb(255, 205, 56), chance = 20, coins = 5, least = 100000 },
	{ name = "Bonk Helmet", icon = "helmet", color = rgb(154, 88, 240), chance = 12, item = "helmet" },
	{ name = "Golden Bat", icon = "bat", color = rgb(255, 146, 44), chance = 12, item = "bat" },
	{ name = "Starry Trail", icon = "trail_starry", color = rgb(236, 84, 180), chance = 3, trail = "starry", coins = 15, least = 1e6 },
	{ name = "Lots of Coins", icon = "cash3", color = rgb(60, 214, 214), chance = 8, coins = 12, least = 400000 },
	{ name = "Brainrot", icon = "wheel", color = rgb(255, 60, 70), chance = 1, kind = "theme" }, -- the one of the week, from Themes.luau,
} :: { Prize }

function Spins.coins(prize: Prize, peak: number): number
	return Stock.price({ minutes = prize.coins or 0, least = prize.least or 0 } :: any, peak)
end

-- share goes from 0 to 1. The answer is which prize lies there.
function Spins.at(share: number): number
	local sum = 0
	for i, prize in Spins.List do
		sum += prize.chance / 100
		if share < sum then
			return i
		end
	end
	return 1
end

-- Where prize i begins on the wheel, from 0 to 1
function Spins.from(i: number): number
	local sum = 0
	for k = 1, i - 1 do
		sum += Spins.List[k].chance / 100
	end
	return sum
end

return Spins
