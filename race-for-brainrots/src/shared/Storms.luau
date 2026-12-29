--!strict
-- The disasters that come over the whole server, and what each one turns some brainrots into.
-- A mutated brainrot is written as its own id, a plus, and the mutation: "egg+lava".
-- To add one: a line here, its look in Looks.luau (MUTATE), and what falls in StormView.luau.
export type Storm = {
	id: string, name: string, -- the mutation
	bonus: number, -- how much more money it makes
	chance: number, -- how often it comes, compared to the others
	color: Color3, -- of its name, and of what falls
	storm: string, soon: string, now: string, -- the disaster and its announcements
	tint: Color3, -- what the light looks like while it's here
}

local function rgb(r: number, g: number, b: number): Color3
	return Color3.fromRGB(r, g, b)
end

local Storms = {}
Storms.Every = 15 * 60 -- seconds, counted from the whole hour, so every server has them at the same time
Storms.Lasts = 60
Storms.Warning = 60 -- how long before it starts everyone hears which one it is
Storms.InBase = 0.05 -- each brainrot in a base also has this chance. One in every base always gets it.
Storms.OnTrack = 0.3 -- how many near each racer change per second

-- From the smallest bonus to the biggest. A better one can replace a worse one.
Storms.List = {
	{ id = "soaked", name = "Soaked", bonus = 1.5, chance = 26, color = rgb(90, 180, 255), storm = "RAIN", soon = "Dark clouds are coming!", now = "IT'S POURING! Some brainrots get SOAKED", tint = rgb(206, 220, 244) },
	{ id = "windy", name = "Windy", bonus = 1.75, chance = 22, color = rgb(170, 255, 214), storm = "TORNADO", soon = "The wind is picking up!", now = "A TORNADO! Some brainrots get WINDY", tint = rgb(222, 236, 224) },
	{ id = "frozen", name = "Frozen", bonus = 2, chance = 20, color = rgb(190, 238, 255), storm = "BLIZZARD", soon = "It's getting very cold!", now = "A BLIZZARD! Some brainrots get FROZEN", tint = rgb(222, 236, 255) },
	{ id = "lava", name = "Lava", bonus = 2.5, chance = 16, color = rgb(255, 140, 40), storm = "VOLCANO", soon = "The ground is rumbling!", now = "THE VOLCANO ERUPTS! Some brainrots turn to LAVA", tint = rgb(255, 224, 204) },
	{ id = "cosmic", name = "Cosmic", bonus = 3, chance = 12, color = rgb(198, 140, 255), storm = "METEOR SHOWER", soon = "Something is falling from space!", now = "A METEOR SHOWER! Some brainrots go COSMIC", tint = rgb(224, 210, 255) },
	{ id = "huss", name = "Huss", bonus = 5, chance = 4, color = rgb(255, 210, 90), storm = "HUSATRON STORM", soon = "Huss... huss... huss...", now = "IT'S RAINING BATS! Some brainrots go HUSS", tint = rgb(255, 236, 206) },
} :: { Storm }
Storms.ById = {} :: { [string]: Storm }
Storms.Rank = {} :: { [string]: number }
for i, storm in Storms.List do
	Storms.ById[storm.id], Storms.Rank[storm.id] = storm, i
end

-- "egg+lava" is "egg" and "lava". A plain one is "egg" and nil.
function Storms.split(kind: string): (string, string?)
	local at = string.find(kind, "+", 1, true)
	if at then
		return string.sub(kind, 1, at - 1), string.sub(kind, at + 1)
	end
	return kind, nil
end

-- What this one turns into, or nil if it already is that or something better
function Storms.turn(kind: string, id: string): string?
	local plain, had = Storms.split(kind)
	if had and Storms.Rank[had] >= Storms.Rank[id] then
		return nil
	end
	return `{plain}+{id}`
end

-- The ones that are here right now, as Weather writes them on the Workspace: "lava=1234.5;soaked=1250"
export type Now = { storm: Storm, ends: number }
function Storms.read(words: any): { Now }
	local out: { Now } = {}
	if type(words) == "string" then
		for id, ends in string.gmatch(words, "(%a+)=([%d%.]+)") do
			if Storms.ById[id] then
				table.insert(out, { storm = Storms.ById[id], ends = tonumber(ends) or 0 })
			end
		end
	end
	return out
end

-- roll is from 0 to 1
function Storms.pick(roll: number): Storm
	local all = 0
	for _, storm in Storms.List do
		all += storm.chance
	end
	local at = roll * all
	for _, storm in Storms.List do
		at -= storm.chance
		if at < 0 then
			return storm
		end
	end
	return Storms.List[1]
end

return Storms
