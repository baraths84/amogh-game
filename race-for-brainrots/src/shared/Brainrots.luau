--!strict
-- Every brainrot in the game: name, rarity, income a second and weight.
-- How each one looks is in Looks.luau, under the same id.
export type Kind = { id: string, name: string, rarity: string, income: number, weight: number }
export type Rarity = { id: string, color: Color3, order: number }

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

local function kind(id: string, name: string, rarity: string, income: number, weight: number): Kind
	return { id = id, name = name, rarity = rarity, income = income, weight = weight }
end

Brainrots.List = {
	kind("toast", "Toastino Croccantino", "Common", 1, 0.9),
	kind("banana", "Bananello Scivolone", "Common", 2, 0.9),
	kind("sock", "Calzino Puzzolino", "Common", 2, 0.8),
	kind("egg", "Ovetto Caschetto", "Common", 3, 0.9),
	kind("pencil", "Matitone Nasone", "Common", 3, 0.8),
	kind("duck", "Paperella Ombrella", "Common", 4, 1),
	kind("apple", "Melotto Vermetto", "Common", 5, 0.9),
	kind("lemon", "Limonello Occhialino", "Common", 6, 0.9),
	kind("roll", "Rotolino Bagnetto", "Common", 7, 0.8),
	kind("mushroom", "Funghetto Cappellone", "Common", 8, 1),
	kind("carrot", "Carotino Sprintone", "Common", 10, 0.9),
	kind("cactus", "Cactolino Abbraccino", "Common", 12, 1.1),
	kind("mouse", "Gelatopo Freddolino", "Uncommon", 18, 0.9),
	kind("bee", "Apetta Microfono", "Uncommon", 24, 0.8),
	kind("snail", "Lumacorno Turbo", "Uncommon", 30, 1),
	kind("teapot", "Teierotto Fischietto", "Uncommon", 38, 1.1),
	kind("crab", "Granchio Scarpone", "Uncommon", 46, 1),
	kind("turtle", "Tartaruga Paninozza", "Uncommon", 56, 1.2),
	kind("hedgehog", "Riccio Spazzolone", "Uncommon", 68, 1),
	kind("penguin", "Pinguolo Frullatore", "Uncommon", 82, 1),
	kind("pizza", "Pizzafante Mozzarello", "Uncommon", 100, 1.3),
	kind("pig", "Tostaporco Volante", "Uncommon", 124, 1.2),
	kind("hippo", "Ippotazza Bollente", "Uncommon", 150, 1.4),
	kind("koala", "Koalampada Sonnolina", "Legendary", 300, 1),
	kind("frog", "Ranocchio Tamburone", "Legendary", 380, 1.1),
	kind("giraffe", "Giraffone Semaforo", "Legendary", 470, 1.3),
	kind("fox", "Volpino Postino", "Legendary", 580, 1.1),
	kind("panda", "Tacopanda Salsino", "Legendary", 700, 1.3),
	kind("octopus", "Polpo Discoball", "Legendary", 850, 1.2),
	kind("snake", "Serpentubo Lavandino", "Legendary", 1050, 1),
	kind("unicorn", "Unicorno Carrellone", "Legendary", 1250, 1.3),
	kind("bear", "Orsetto Lavatrice", "Legendary", 1500, 1.5),
	kind("owl", "Trombonotto Gufo", "Legendary", 1800, 1),
	kind("dragon", "Dragolino Peperoncino", "Brainrot God", 3000, 1.3),
	kind("lion", "Leonardo Ventilatore", "Brainrot God", 3600, 1.3),
	kind("gorilla", "Gorillone Distributore", "Brainrot God", 4300, 1.6),
	kind("phoenix", "Fenicetta Asciugona", "Brainrot God", 5200, 1),
	kind("whale", "Balenottera Autobus", "Brainrot God", 6300, 1.6),
	kind("rhino", "Rinobulldozer Tremendo", "Brainrot God", 7600, 1.6),
	kind("robocat", "Robogatto Waffolone", "Brainrot God", 9200, 1.2),
	kind("trex", "Tirannosauro Palestrino", "Brainrot God", 11e3, 1.5),
	kind("ghost", "Fantasmino Telefonino", "Secret", 24e3, 0.8),
	kind("ufo", "Dischetto Marzianino", "Secret", 31e3, 1.1),
	kind("sloth", "Bradipo Razzomissile", "Secret", 40e3, 1.5),
	kind("volcano", "Vulcanello Dormiglione", "Secret", 52e3, 1.6),
	kind("astrochick", "Astropollo Lunatico", "Secret", 68e3, 1),
	kind("cube", "Cubo Errorino", "Secret", 88e3, 1.4),
	kind("king", "Re Spaghettone Supremo", "Fantastic", 200e3, 1.6),
	kind("planet", "Gattopianeta Infinito", "Fantastic", 350e3, 1.4),
	kind("baby", "Husatrino Bebe", "Fantastic", 600e3, 1.5),
} :: { Kind }

Brainrots.ById = {} :: { [string]: Kind }
Brainrots.ByRarity = {} :: { [string]: { Kind } }
Brainrots.RarityById = {} :: { [string]: Rarity }
for _, rarity in Brainrots.Rarities do
	Brainrots.RarityById[rarity.id] = rarity
	Brainrots.ByRarity[rarity.id] = {}
end
for _, one in Brainrots.List do
	Brainrots.ById[one.id] = one
	table.insert(Brainrots.ByRarity[one.rarity], one)
end

return Brainrots
