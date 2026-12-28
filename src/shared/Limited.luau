--!strict
-- The limited pets. Each board of the week has its own, and they all change every
-- Monday by themselves: the animals and the costumes take turns, and it takes well
-- over a year before the same pair comes round again. Never reorder these lists, only add to the
-- end of BASES before the game has players, or later weeks change.
local Limited = {}

export type Board = { id: string, name: string, about: string }
export type Theme = { id: string, name: string, color: Color3, accent: Color3 }

local rgb = Color3.fromRGB

Limited.Places = 50 -- how many on each board win its pet

Limited.Boards = {
	{ id = "aura", name = "THIS WEEK: AURA", about = "Finish the week in the top 50 for aura" },
	{ id = "cash", name = "THIS WEEK: RYO", about = "Finish the week in the top 50 for Ryo won" },
	{ id = "time", name = "THIS WEEK: TIME PLAYED", about = "Finish the week in the top 50 for time played" },
	{ id = "boss", name = "THIS WEEK: BOSS WINS", about = "Finish the week in the top 50 for boss wins" },
	{ id = "tower", name = "THIS WEEK: TOWER FLOORS", about = "Finish the week in the top 50 for tower floors won" },
	{ id = "fan", name = "THIS WEEK: SUPPORTERS", about = "A thank-you with anything you buy with Robux this week" },
} :: { Board }

Limited.Themes = {
	{ id = "frost", name = "Frost", color = rgb(196, 226, 244), accent = rgb(120, 214, 255) },
	{ id = "festival", name = "Festival", color = rgb(214, 74, 62), accent = rgb(255, 210, 110) },
	{ id = "midnight", name = "Midnight", color = rgb(46, 52, 104), accent = rgb(206, 218, 255) },
	{ id = "blossom", name = "Blossom", color = rgb(250, 206, 220), accent = rgb(232, 96, 140) },
	{ id = "ember", name = "Ember", color = rgb(74, 48, 50), accent = rgb(255, 128, 48) },
	{ id = "thunder", name = "Thunder", color = rgb(96, 84, 150), accent = rgb(255, 232, 96) },
	{ id = "laurel", name = "Champion", color = rgb(244, 236, 220), accent = rgb(255, 196, 60) },
	{ id = "jade", name = "Jade", color = rgb(98, 176, 138), accent = rgb(220, 250, 222) },
} :: { Theme }

Limited.Bases = {
	"sprout", "puff", "cinder", "ripple", "lumi", "nova", "grim", "echo", "volt",
	"luna", "umbra", "kiln", "singe", "magmo", "solara", "pip", "frill", "mossback",
	"abyss", "gust", "reed", "gale", "cirrus", "fizz", "zapra", "rumble", "tempest",
	"mochi", "lily", "umber", "saffron", "pickle", "nutmeg", "clover", "dapple", "glim",
	"thorn", "aurelia", "astra", "dusk", "mirage", "eclipse", "solstice", "zenith", "gloam",
	"wick", "murmur", "rattle", "veil", "whisper", "of_mira", "of_taro", "of_oren", "of_ines",
	"inkling", "vow", "lull", "cairn", "blot", "hark", "flurry", "comet", "brolly",
	"calico", "tumble", "truffle", "marble", "sherbet", "anvil", "lotus", "cobble",
} :: { string }

-- Weeks change on Monday at midnight UTC. Day 0, in 1970, was a Thursday.
function Limited.week(now: number): number
	return (now // 86400 + 3) // 7
end

function Limited.secondsLeft(now: number): number
	return (Limited.week(now) * 7 + 4) * 86400 - now
end

-- The id of the pet a board gives in a week
function Limited.pet(board: string, week: number): string
	for number, one in Limited.Boards do
		if one.id == board then
			local round, step = week // #Limited.Themes, week % #Limited.Themes
			local base = Limited.Bases[(round * #Limited.Boards + step * 11 + number) % #Limited.Bases + 1]
			return `lim_{Limited.Themes[week % #Limited.Themes + 1].id}_{base}`
		end
	end
	return ""
end

-- Which animal in which costume an id is
function Limited.read(id: string): (string?, Theme?)
	local costume, base = string.match(id, "^lim_(%a+)_([%a_]+)$")
	for _, theme in Limited.Themes do
		if theme.id == costume and base and table.find(Limited.Bases, base) then
			return base, theme
		end
	end
	return nil, nil
end

return Limited
