--!strict
-- Every brainrot in the game: name, rarity, income a second,
-- weight, and the number of the valley it lives in (see Zones.luau).
-- How each one looks is in Looks.luau or MoreLooks.luau, under the same id.
export type Kind = { id: string, name: string, rarity: string, income: number, weight: number, home: number, limited: boolean?, bound: boolean?, slow: boolean?, best: number? } -- bound: can't be traded
export type Rarity = { id: string, color: Color3, order: number }

local Config = require(script.Parent:WaitForChild("Config"))
local Eggs = require(script.Parent:WaitForChild("Eggs"))
local Storms = require(script.Parent:WaitForChild("Storms"))
local Themes = require(script.Parent:WaitForChild("Themes"))
local Traits = require(script.Parent:WaitForChild("Traits"))

local Brainrots = {}

local function rgb(r: number, g: number, b: number): Color3
	return Color3.fromRGB(r, g, b)
end

Brainrots.Rarities = {
	{ id = "Common", color = rgb(120, 230, 110), order = 1 },
	{ id = "Uncommon", color = rgb(70, 175, 255), order = 2 },
	{ id = "Legendary", color = rgb(255, 205, 50), order = 3 },
	{ id = "Brainrot God", color = rgb(255, 84, 84), order = 4 },
	{ id = "Secret", color = rgb(236, 236, 244), order = 5 },
	{ id = "Fantastic", color = rgb(255, 130, 235), order = 6 },
} :: { Rarity }

local function kind(id: string, name: string, rarity: string, income: number, weight: number, home: number): Kind
	return { id = id, name = name, rarity = rarity, income = income, weight = math.floor(weight * (1 + Config.HeavierEach * (home - 1)) * 10 + 0.5) / 10, home = home }
end

Brainrots.List = {
	-- 1. Starter Valley
	kind("sock", "Calzino Puzzolino", "Common", 200, 0.8, 1),
	kind("egg", "Ovetto Caschetto", "Common", 200, 0.9, 1),
	kind("apple", "Melotto Vermetto", "Common", 200, 0.9, 1),
	kind("duck", "Paperella Ombrella", "Common", 400, 1, 1),
	-- 2. Desert Valley
	kind("cactus", "Cactolino Abbraccino", "Common", 400, 1.1, 2),
	kind("lemon", "Limonello Occhialino", "Common", 600, 0.9, 2),
	kind("camel", "Cammello Clessidrone", "Uncommon", 3600, 1.3, 2),
	kind("snake", "Serpentubo Lavandino", "Legendary", 60000, 1, 2),
	-- 3. Lava Valley
	kind("toast", "Toastino Croccantino", "Common", 600, 0.9, 3),
	kind("teapot", "Teierotto Fischietto", "Uncommon", 4000, 1.1, 3),
	kind("hippo", "Ippotazza Bollente", "Uncommon", 4400, 1.4, 3),
	-- 4. Jungle Valley
	kind("banana", "Bananello Scivolone", "Common", 800, 0.9, 4),
	kind("snail", "Lumacorno Turbo", "Uncommon", 4800, 1, 4),
	kind("koala", "Koalampada Sonnolina", "Legendary", 64000, 1, 4),
	kind("giraffe", "Giraffone Semaforo", "Legendary", 68000, 1.3, 4),
	-- 5. Galaxy Valley
	kind("pencil", "Matitone Nasone", "Common", 1000, 0.8, 5),
	kind("star", "Stellina Mappamonda", "Uncommon", 5200, 1, 5),
	kind("hedgehog", "Riccio Spazzolone", "Uncommon", 5800, 1, 5),
	-- 6. Glitch Valley
	kind("roll", "Rotolino Bagnetto", "Common", 1000, 0.8, 6),
	kind("gamepad", "Joystickino Pollicione", "Uncommon", 6400, 1, 6),
	kind("tv", "Televisorio Pantofola", "Legendary", 74000, 1.2, 6),
	-- 7. Secret Valley
	kind("piggy", "Salvadanaio Grugnolo", "Uncommon", 7000, 1.3, 7),
	kind("fox", "Volpino Postino", "Legendary", 78000, 1.1, 7),
	kind("mystery", "Pacchetto Misterioso", "Legendary", 84000, 1.1, 7),
	-- 8. Ice Valley
	kind("popsicle", "Ghiacciolo Sciarpetta", "Common", 1400, 0.9, 8),
	kind("mouse", "Gelatopo Freddolino", "Uncommon", 7800, 0.9, 8),
	kind("penguin", "Pinguolo Frullatore", "Uncommon", 8600, 1, 8),
	kind("yeti", "Yetino Paraorecchie", "Legendary", 90000, 1.4, 8),
	-- 9. Ocean Valley
	kind("jellyfish", "Medusina Lampadario", "Uncommon", 9400, 1, 9),
	kind("crab", "Granchio Scarpone", "Uncommon", 10400, 1, 9),
	kind("shark", "Squaletto Salvagente", "Legendary", 96000, 1.2, 9),
	kind("octopus", "Polpo Discoball", "Legendary", 102000, 1.2, 9),
	-- 10. Pumpkin Valley
	kind("carrot", "Carotino Sprintone", "Common", 1600, 0.9, 10),
	kind("candy", "Caramellino Vampirello", "Common", 2000, 0.8, 10),
	kind("crow", "Corvetto Cappelluccio", "Uncommon", 11400, 0.9, 10),
	kind("pumpkin", "Zuccotto Pattinello", "Legendary", 110000, 1.2, 10),
	-- 11. Cheese Valley
	kind("cheese", "Formaggino Didgei", "Uncommon", 12600, 1.1, 11),
	kind("cow", "Muccalatte Cartoncina", "Uncommon", 13800, 1.2, 11),
	kind("fondue", "Fondutella Bollicina", "Legendary", 118000, 1.2, 11),
	-- 12. Toy Valley
	kind("yoyo", "Yoyolino Capriola", "Common", 2400, 0.8, 12),
	kind("train", "Trenino Ciufciuffo", "Legendary", 126000, 1.4, 12),
	kind("jackbox", "Pagliaccio Mollettone", "Legendary", 134000, 1.1, 12),
	-- 13. Music Valley
	kind("bee", "Apetta Microfono", "Uncommon", 15200, 0.8, 13),
	kind("guitar", "Chitarrina Rockettara", "Legendary", 144000, 1.1, 13),
	kind("frog", "Ranocchio Tamburone", "Legendary", 154000, 1.1, 13),
	kind("owl", "Trombonotto Gufo", "Legendary", 164000, 1, 13),
	-- 14. Gem Valley
	kind("mole", "Talpone Minatore", "Uncommon", 16800, 1.2, 14),
	kind("ring", "Anellone Brillantino", "Legendary", 176000, 1, 14),
	kind("diamond", "Diamantino Cravattino", "Brainrot God", 600000, 1.2, 14),
	-- 15. Mushroom Valley
	kind("mushroom", "Funghetto Cappellone", "Common", 2800, 1, 15),
	kind("gnome", "Gnometto Cappuccione", "Uncommon", 18600, 1, 15),
	kind("ladybug", "Coccinella Puntinata", "Uncommon", 20000, 1, 15),
	-- 16. Gear Valley
	kind("bulb", "Lampadino Ideona", "Uncommon", 22000, 0.9, 16),
	kind("clock", "Svegliotto Ritardone", "Legendary", 188000, 1.1, 16),
	kind("gorilla", "Gorillone Distributore", "Brainrot God", 660000, 1.6, 16),
	kind("cube", "Cubo Errorino", "Secret", 4.8e6, 1.4, 16),
	-- 17. Dino Valley
	kind("dodo", "Dodo Surfistello", "Legendary", 200000, 1.2, 17),
	kind("mammoth", "Mammuttino Shampoo", "Brainrot God", 720000, 1.6, 17),
	kind("trex", "Tirannosauro Palestrino", "Brainrot God", 800000, 1.5, 17),
	kind("volcano", "Vulcanello Dormiglione", "Secret", 5.6e6, 1.6, 17),
	-- 18. Cloud Valley
	kind("pig", "Tostaporco Volante", "Uncommon", 24000, 1.2, 18),
	kind("balloon", "Cagnolino Palloncino", "Uncommon", 28000, 0.8, 18),
	kind("cloud", "Nuvoletta Stivalina", "Legendary", 220000, 0.9, 18),
	kind("phoenix", "Fenicetta Asciugona", "Brainrot God", 880000, 1, 18),
	-- 19. City Valley
	kind("taxi", "Tassista Tassametro", "Legendary", 220000, 1.4, 19),
	kind("bear", "Orsetto Lavatrice", "Legendary", 240000, 1.5, 19),
	kind("rhino", "Rinobulldozer Tremendo", "Brainrot God", 960000, 1.6, 19),
	kind("whale", "Balenottera Autobus", "Brainrot God", 1.06e6, 1.6, 19),
	-- 20. Pirate Valley
	kind("anchor", "Ancorotto Vacanziero", "Legendary", 260000, 1.4, 20),
	kind("parrot", "Pappagallo Bendato", "Legendary", 280000, 1, 20),
	kind("chest", "Forziere Mangiamonete", "Brainrot God", 1.16e6, 1.4, 20),
	kind("cannon", "Cannoncino Bumbum", "Brainrot God", 1.28e6, 1.6, 20),
	-- 21. Pizza Valley
	kind("pizza", "Pizzafante Mozzarello", "Uncommon", 30000, 1.3, 21),
	kind("turtle", "Tartaruga Paninozza", "Uncommon", 32000, 1.2, 21),
	kind("panda", "Tacopanda Salsino", "Legendary", 300000, 1.3, 21),
	kind("fries", "Patatino Ketchuppo", "Legendary", 320000, 1, 21),
	kind("king", "Re Spaghettone Supremo", "Fantastic", 4e7, 1.6, 21),
	-- 22. Sakura Valley
	kind("koi", "Pescerosso Vaschetta", "Legendary", 340000, 1.2, 22),
	kind("lantern", "Lanternina Ventaglia", "Legendary", 360000, 0.9, 22),
	kind("sushi", "Samurai Sushino", "Brainrot God", 1.4e6, 1.2, 22),
	kind("dragon", "Dragolino Peperoncino", "Brainrot God", 1.54e6, 1.3, 22),
	-- 23. Robot Valley
	kind("battery", "Pilotto Scossone", "Legendary", 400000, 1.1, 23),
	kind("vacuum", "Aspirapolvero Proboscio", "Brainrot God", 1.68e6, 1.4, 23),
	kind("robocat", "Robogatto Waffolone", "Brainrot God", 1.86e6, 1.2, 23),
	kind("ghost", "Fantasmino Telefonino", "Secret", 6.6e6, 0.8, 23),
	-- 24. Honey Valley
	kind("lion", "Leonardo Ventilatore", "Brainrot God", 2e6, 1.3, 24),
	kind("sloth", "Bradipo Razzomissile", "Secret", 7.6e6, 1.5, 24),
	kind("honeypot", "Barattolo Mielone", "Secret", 8.8e6, 1.3, 24),
	-- 25. Magic Valley
	kind("unicorn", "Unicorno Carrellone", "Legendary", 420000, 1.3, 25),
	kind("potion", "Pozioncina Bollosa", "Brainrot God", 2.2e6, 1, 25),
	kind("rabbit", "Coniglietto Cilindrone", "Brainrot God", 2.4e6, 1.1, 25),
	kind("wizard", "Mago Lucertolo", "Secret", 1.04e7, 1.2, 25),
	-- 26. Storm Valley
	kind("eel", "Anguilla Caricatore", "Brainrot God", 2.8e6, 1.1, 26),
	kind("ufo", "Dischetto Marzianino", "Secret", 1.2e7, 1.1, 26),
	kind("tornado", "Tornadino Girotondo", "Secret", 1.4e7, 1.2, 26),
	kind("planet", "Gattopianeta Infinito", "Fantastic", 6e7, 1.4, 26),
	-- 27. Husatron Valley
	kind("astrochick", "Astropollo Lunatico", "Secret", 1.64e7, 1, 27),
	kind("drummer", "Tamburello Husatrone", "Secret", 1.9e7, 1.3, 27),
	kind("baby", "Husatrino Bebe", "Fantastic", 9.2e7, 1.5, 27),
	kind("goldbat", "Mazzadoro Regale", "Fantastic", 1.4e8, 1.5, 27),
} :: { Kind }

Brainrots.ById = {} :: { [string]: Kind }
Brainrots.ByHome = {} :: { [number]: { Kind } }
Brainrots.ByRarity = {} :: { [string]: { Kind } }
Brainrots.RarityById = {} :: { [string]: Rarity }
for _, rarity in Brainrots.Rarities do
	Brainrots.RarityById[rarity.id] = rarity
	Brainrots.ByRarity[rarity.id] = {}
end
for _, one in Brainrots.List do
	Brainrots.ById[one.id] = one
	table.insert(Brainrots.ByRarity[one.rarity], one)
	Brainrots.ByHome[one.home] = Brainrots.ByHome[one.home] or {}
	table.insert(Brainrots.ByHome[one.home], one)
end

-- How many valleys someone found every brainrot of
function Brainrots.pages(found: { [string]: boolean }): number
	local done = 0
	for home in Brainrots.ByHome do
		done += if Brainrots.complete(found, home) then 1 else 0
	end
	return done
end
function Brainrots.complete(found: { [string]: boolean }, home: number): boolean
	for _, one in Brainrots.ByHome[home] do
		if not found[one.id] then
			return false
		end
	end
	return true
end

-- The one on the pedestal in the safe zone. Only for sale, so it isn't on the track or in the index.
Brainrots.ById.supremo = { id = "supremo", name = "Cristallino Supremo", rarity = "Fantastic", income = 3e8, weight = 1, home = 27, limited = true, slow = true }
-- From the egg on the very first visit. One for each player, and there is no other way to get it.
Brainrots.ById.jester = { id = "jester", name = "Jinglini Monkini", rarity = "Legendary", income = 6000, weight = 1, home = 1, limited = true, bound = true }
-- What came out of that egg before file 12. Saves can still have it.
Brainrots.ById.rainbow = { id = "rainbow", name = "Arcobalino Nuvoletto", rarity = "Legendary", income = 1000, weight = 1, home = 1, limited = true, bound = true }
-- For the top 10 of the week. No other way to get them, and they can't be traded.
Brainrots.Top = { money = "topcash", home = "topcup" } :: { [string]: string }
Brainrots.ById.topcash = { id = "topcash", name = "Banconotto Milionario", rarity = "Secret", income = 6e6, weight = 1.2, home = 1, bound = true }
Brainrots.ById.topcup = { id = "topcup", name = "Trofeone Campionino", rarity = "Secret", income = 6e6, weight = 1.2, home = 1, bound = true }
-- From the wheel and the lucky blocks. Those can cost Robux, so none of these can be traded.
for _, theme in Themes.List do
	local id = Themes.wheelKind(theme)
	Brainrots.ById[id] = { id = id, name = theme.wheel, rarity = "Secret", income = Themes.WheelIncome, weight = 1, home = 1, bound = true }
	for n, prize in theme.block do
		id = Themes.kind(theme, n)
		Brainrots.ById[id] = { id = id, name = prize.name, rarity = Themes.Rarity[n], income = Themes.Income[n], weight = 1.2, home = 1, bound = true, slow = Themes.Income[n] >= 1e8 }
	end
end
-- From the Jingle Egg. best: what they earn is that many times what your best other one earns.
for _, one in Eggs.List do
	Brainrots.ById[one.id] = { id = one.id, name = one.name, rarity = one.rarity, income = Eggs.Least, weight = 1.2, home = 1, bound = true, best = Eggs.Best }
end

-- Mutated ones and ones with a trait, such as "egg+lava~cool", are worked out when something asks for them
local mutated: { [string]: Kind } = {}
setmetatable(Brainrots.ById, { __index = function(_, id: any): Kind?
	if type(id) ~= "string" then
		return nil
	end
	local plain, mutation, wears = Storms.split(id)
	local one = rawget(Brainrots.ById, plain) :: Kind?
	local storm, trait = if mutation then Storms.ById[mutation] else nil, if wears then Traits.ById[wears] else nil
	if not one or (mutation and not storm) or (wears and not trait) or not (storm or trait) then
		return nil
	end
	local name, times = one.name, 1
	if storm then
		name, times = `{storm.name} {name}`, storm.bonus
	end
	if trait then
		name, times = `{trait.name} {name}`, times * trait.bonus
	end
	mutated[id] = mutated[id] or { id = id, name = name, rarity = one.rarity, income = one.income * times, weight = one.weight, home = one.home, limited = one.limited, bound = one.bound, best = if one.best then one.best * times else nil }
	return mutated[id]
end } :: any)

return Brainrots
