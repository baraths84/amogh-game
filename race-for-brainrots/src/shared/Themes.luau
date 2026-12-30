--!strict
-- The theme of the week, for the wheel and the lucky block together. Every Monday at midnight
-- UTC the next one starts, on every server at once, and after the last one the first comes back.
--
-- To add a theme, copy one of these and change it. Nothing else is needed: its brainrots are ones
-- from Brainrots.luau (like) in the theme's colors. Never change the id of a theme or the order of
-- its block, because saved brainrots use them.
--
-- Wheel spins and lucky blocks cost Robux, so Roblox's rules for paid random items count: the
-- chances (together exactly 100) are what the players read, and what the server uses.
export type Prize = { name: string, like: string, chance: number }
export type Theme = {
	id: string, name: string, block: { Prize }, wheel: string,
	colors: { Color3 }, -- the wheel and the block. Neighbors on the wheel are different.
	paint: Color3, glow: Color3, -- the brainrots, and what floats around them
	neon: boolean,
}

local function rgb(r: number, g: number, b: number): Color3
	return Color3.fromRGB(r, g, b)
end

local Themes = {}
Themes.List = {
	{
		id = "lava", name = "Lava Week", wheel = "Girandolina Lavina", neon = true, paint = rgb(150, 48, 34), glow = rgb(255, 150, 40),
		colors = { rgb(236, 70, 48), rgb(255, 146, 44), rgb(150, 40, 46), rgb(255, 205, 56) },
		block = {
			{ name = "Fonduta Fuocherella", like = "fondue", chance = 45 }, { name = "Pizzetta Bollentina", like = "pizza", chance = 30 },
			{ name = "Fenicetta Magmosa", like = "phoenix", chance = 17 }, { name = "Dragolino Lavagrande", like = "dragon", chance = 7 },
			{ name = "Vulcanello Furioso", like = "volcano", chance = 1 },
		},
	},
	{
		id = "ice", name = "Ice Week", wheel = "Girandolina Gelatina", neon = false, paint = rgb(110, 200, 255), glow = rgb(214, 244, 255),
		colors = { rgb(64, 150, 246), rgb(150, 220, 255), rgb(44, 96, 200), rgb(100, 226, 226) },
		block = {
			{ name = "Ghiacciolo Brividino", like = "popsicle", chance = 45 }, { name = "Pinguino Geladino", like = "penguin", chance = 30 },
			{ name = "Yeti Fioccone", like = "yeti", chance = 17 }, { name = "Mammuttino Polare", like = "mammoth", chance = 7 },
			{ name = "Balenottera Glaciale", like = "whale", chance = 1 },
		},
	},
	{
		id = "candy", name = "Candy Week", wheel = "Girandolina Zuccherina", neon = false, paint = rgb(255, 130, 200), glow = rgb(255, 236, 130),
		colors = { rgb(255, 122, 190), rgb(130, 226, 190), rgb(190, 120, 246), rgb(255, 214, 96) },
		block = {
			{ name = "Caramellina Frizzante", like = "candy", chance = 45 }, { name = "Apetta Zuccherina", like = "bee", chance = 30 },
			{ name = "Barattolo Gommosino", like = "honeypot", chance = 17 }, { name = "Scatolotto Marshmallino", like = "jackbox", chance = 7 },
			{ name = "Unicorno Zuccherato", like = "unicorn", chance = 1 },
		},
	},
	{
		id = "galaxy", name = "Galaxy Week", wheel = "Girandolina Stellare", neon = true, paint = rgb(98, 56, 214), glow = rgb(150, 230, 255),
		colors = { rgb(112, 60, 226), rgb(236, 84, 200), rgb(50, 50, 140), rgb(80, 170, 255) },
		block = {
			{ name = "Stellina Cometina", like = "star", chance = 45 }, { name = "Medusa Nebulosa", like = "jellyfish", chance = 30 },
			{ name = "Dischetto Galattico", like = "ufo", chance = 17 }, { name = "Astropollo Supernovo", like = "astrochick", chance = 7 },
			{ name = "Gattopianeta Cosmico", like = "planet", chance = 1 },
		},
	},
} :: { Theme }

-- What the five in every block earn, from the likeliest to the rarest, and the one on the wheel
Themes.Income = { 50000, 250000, 1.5e6, 1.2e7, 1e8 }
Themes.Rarity = { "Uncommon", "Legendary", "Brainrot God", "Secret", "Fantastic" }
Themes.WheelIncome = 4e6

Themes.ById = {} :: { [string]: Theme }
for _, theme in Themes.List do
	Themes.ById[theme.id] = theme
end

local WEEK, MONDAY = 7 * 86400, 4 * 86400 -- the clock began on a Thursday
function Themes.at(now: number): Theme
	return Themes.List[(now - MONDAY) // WEEK % #Themes.List + 1]
end

-- Which week it is, and when a week is over
function Themes.week(now: number): number
	return (now - MONDAY) // WEEK
end
function Themes.ends(week: number): number
	return (week + 1) * WEEK + MONDAY
end

-- Seconds until the next theme
function Themes.left(now: number): number
	return WEEK - (now - MONDAY) % WEEK
end

function Themes.countdown(now: number): string
	local left = math.ceil(Themes.left(now))
	if left >= 86400 then
		return `{left // 86400}d {left // 3600 % 24}h`
	end
	return string.format("%02d:%02d:%02d", left // 3600, left // 60 % 60, left % 60)
end

-- The ids of its brainrots
function Themes.kind(theme: Theme, n: number): string
	return `{theme.id}{n}`
end
function Themes.wheelKind(theme: Theme): string
	return `wheel_{theme.id}`
end

-- share goes from 0 to 1. The answer is which of the five it is.
function Themes.open(theme: Theme, share: number): number
	local sum = 0
	for n, prize in theme.block do
		sum += prize.chance / 100
		if share < sum then
			return n
		end
	end
	return 1
end

return Themes
