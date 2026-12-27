--!strict
-- The season track: free for everyone. Playing earns season points, and points
-- open thirty prizes. A season is one month long, and says when it ends.
local Prizes = require(script.Parent.Prizes)

local NAMES = {
	"FIRST SNOW", "PAPER MOONS", "WAKING ROOTS", "FALLING PETALS", "SKY LANTERNS", "HIGH SUN",
	"STAR RIVER", "THUNDER DRUMS", "HARVEST MOON", "RED LEAVES", "LONG SHADOWS", "SILENT FROST",
}

local Season = {}
Season.Levels = 30

-- Points for playing, from numbers that are saved anyway
Season.Points = {
	pops = 1,
	dodges = 2,
	kos = 5,
	matches = 40,
	wins = 40,
	floors = 15,
	guardians = 120,
	catches = 60,
	timePlayed = 1 / 6, -- ten a minute
} :: { [string]: number }

-- Which season a moment is in. Months change at midnight UTC.
function Season.at(time: number): number
	local date = os.date("!*t", time) :: any
	return date.year * 12 + date.month - 1
end

function Season.ends(season: number): number
	local next = season + 1
	return os.time({ year = next // 12, month = next % 12 + 1, day = 1, hour = 0 })
end

function Season.name(season: number): string
	return NAMES[season % 12 + 1]
end

-- Points needed for a level on its own, and for everything up to it
function Season.need(level: number): number
	return 100 + 15 * level
end

function Season.total(level: number): number
	return 100 * level + 15 * level * (level + 1) // 2
end

function Season.level(points: number): number
	local level = 0
	while level < Season.Levels and points >= Season.total(level + 1) do
		level += 1
	end
	return level
end

function Season.prize(level: number): Prizes.Day
	if level == Season.Levels then
		return { pet = "thorn" }
	elseif level == 15 then
		return { pet = "echo" }
	elseif level % 10 == 0 then
		return { keys = 5 }
	elseif level % 5 == 0 then
		return { boost = 30 }
	elseif level % 3 == 0 then
		return { keys = 1 }
	end
	return { cash = 100 + 20 * level }
end

return Season
