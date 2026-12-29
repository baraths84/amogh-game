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
	{ id = "sandy", name = "Sandy", bonus = 1.6, chance = 20, color = rgb(240, 206, 130), storm = "SANDSTORM", soon = "There is sand in the air!", now = "A SANDSTORM! Some brainrots get SANDY", tint = rgb(250, 232, 200) },
	{ id = "windy", name = "Windy", bonus = 1.75, chance = 20, color = rgb(170, 255, 214), storm = "TORNADO", soon = "The wind is picking up!", now = "A TORNADO! Some brainrots get WINDY", tint = rgb(222, 236, 224) },
	{ id = "foggy", name = "Foggy", bonus = 1.8, chance = 18, color = rgb(206, 216, 232), storm = "FOG", soon = "It's getting hard to see!", now = "THICK FOG! Some brainrots get FOGGY", tint = rgb(226, 230, 238) },
	{ id = "frozen", name = "Frozen", bonus = 2, chance = 18, color = rgb(190, 238, 255), storm = "BLIZZARD", soon = "It's getting very cold!", now = "A BLIZZARD! Some brainrots get FROZEN", tint = rgb(222, 236, 255) },
	{ id = "slimy", name = "Slimy", bonus = 2.1, chance = 16, color = rgb(140, 240, 80), storm = "SLIME RAIN", soon = "Something green is dripping!", now = "IT'S RAINING SLIME! Some brainrots get SLIMY", tint = rgb(224, 246, 210) },
	{ id = "bubbly", name = "Bubbly", bonus = 2.2, chance = 14, color = rgb(150, 236, 255), storm = "BUBBLE STORM", soon = "Blub... blub... blub...", now = "BUBBLES EVERYWHERE! Some brainrots get BUBBLY", tint = rgb(222, 244, 255) },
	{ id = "sugary", name = "Sugary", bonus = 2.3, chance = 14, color = rgb(255, 150, 214), storm = "CANDY RAIN", soon = "It smells like candy!", now = "IT'S RAINING CANDY! Some brainrots get SUGARY", tint = rgb(255, 230, 244) },
	{ id = "blossom", name = "Blossom", bonus = 2.4, chance = 12, color = rgb(255, 184, 212), storm = "PETAL STORM", soon = "Flowers are opening!", now = "A PETAL STORM! Some brainrots BLOSSOM", tint = rgb(255, 234, 240) },
	{ id = "lava", name = "Lava", bonus = 2.5, chance = 14, color = rgb(255, 140, 40), storm = "VOLCANO", soon = "The ground is rumbling!", now = "THE VOLCANO ERUPTS! Some brainrots turn to LAVA", tint = rgb(255, 224, 204) },
	{ id = "charged", name = "Charged", bonus = 2.75, chance = 11, color = rgb(255, 240, 90), storm = "THUNDERSTORM", soon = "Your hair stands up!", now = "A THUNDERSTORM! Some brainrots get CHARGED", tint = rgb(214, 216, 236) },
	{ id = "cosmic", name = "Cosmic", bonus = 3, chance = 10, color = rgb(198, 140, 255), storm = "METEOR SHOWER", soon = "Something is falling from space!", now = "A METEOR SHOWER! Some brainrots go COSMIC", tint = rgb(224, 210, 255) },
	{ id = "prisma", name = "Rainbow", bonus = 3.25, chance = 8, color = rgb(255, 120, 120), storm = "RAINBOW RAIN", soon = "The sky is getting colorful!", now = "RAINBOW RAIN! Some brainrots go RAINBOW", tint = rgb(255, 244, 236) },
	{ id = "golden", name = "Golden", bonus = 3.5, chance = 6, color = rgb(255, 214, 70), storm = "GOLD RAIN", soon = "Something shiny is coming!", now = "IT'S RAINING GOLD! Some brainrots go GOLDEN", tint = rgb(255, 242, 206) },
	{ id = "shadow", name = "Shadow", bonus = 3.75, chance = 5, color = rgb(150, 120, 200), storm = "ECLIPSE", soon = "The sun is going away!", now = "AN ECLIPSE! Some brainrots turn to SHADOW", tint = rgb(176, 170, 206) },
	{ id = "aurora", name = "Aurora", bonus = 4, chance = 4, color = rgb(110, 255, 200), storm = "NORTHERN LIGHTS", soon = "The sky starts to glow!", now = "NORTHERN LIGHTS! Some brainrots go AURORA", tint = rgb(206, 240, 234) },
	{ id = "ghostly", name = "Ghostly", bonus = 4.25, chance = 4, color = rgb(226, 240, 255), storm = "GHOST NIGHT", soon = "Boo... boo... boo...", now = "GHOSTS EVERYWHERE! Some brainrots go GHOSTLY", tint = rgb(200, 210, 238) },
	{ id = "huss", name = "Huss", bonus = 5, chance = 3, color = rgb(255, 210, 90), storm = "HUSATRON STORM", soon = "Huss... huss... huss...", now = "IT'S RAINING BATS! Some brainrots go HUSS", tint = rgb(255, 236, 206) },
	{ id = "void", name = "Void", bonus = 6, chance = 1.5, color = rgb(190, 90, 255), storm = "BLACK HOLE", soon = "Everything feels lighter...", now = "A BLACK HOLE! Some brainrots go VOID", tint = rgb(204, 190, 232) },
} :: { Storm }
Storms.ById = {} :: { [string]: Storm }
Storms.Rank = {} :: { [string]: number }
for i, storm in Storms.List do
	Storms.ById[storm.id], Storms.Rank[storm.id] = storm, i
end

-- "egg+lava~cool" is "egg", "lava" and "cool" (its trait, see Traits.luau). A plain one is only "egg".
function Storms.split(kind: string): (string, string?, string?)
	local trait: string? = nil
	local at = string.find(kind, "~", 1, true)
	if at then
		kind, trait = string.sub(kind, 1, at - 1), string.sub(kind, at + 1)
	end
	at = string.find(kind, "+", 1, true)
	if at then
		return string.sub(kind, 1, at - 1), string.sub(kind, at + 1), trait
	end
	return kind, nil, trait
end

-- The same one without its trait, which is what the index counts
function Storms.bare(kind: string): string
	local at = string.find(kind, "~", 1, true)
	return if at then string.sub(kind, 1, at - 1) else kind
end

-- What this one turns into, or nil if it already is that or something better. It keeps its trait.
function Storms.turn(kind: string, id: string): string?
	local plain, had, trait = Storms.split(kind)
	if had and Storms.Rank[had] >= Storms.Rank[id] then
		return nil
	end
	return `{plain}+{id}` .. (if trait then "~" .. trait else "")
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
