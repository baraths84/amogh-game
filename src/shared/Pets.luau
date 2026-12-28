--!strict
-- Spirit pets: animals of our own that follow you and speed up all training.
-- Some you find, buy or hatch, some come from an element's boss, and Twilight
-- Spirits are made by fusing a Light one with a Shadow one.
export type Pet = {
	id: string,
	group: string, -- the page of the Index it's on
	side: string, -- Light or Shadow: a kind face or a fierce one
	rarity: string,
	name: string,
	animal: string,
	boost: number, -- 0.1 is 10% more from all training
	color: Color3,
	accent: Color3,
	price: number?, -- in Ryo
	at: Vector3?, -- where to find it. These match scripts/build_map.py
	where: string, -- a clue for the Index
	pass: string?, -- the Robux pass in Items.Passes that gives it
	base: string?, -- a limited pet is this animal
	costume: string?, -- wearing this
}
-- rebirths hides a page, and everyone on it, until you have that many
export type Group = { id: string, name: string, color: Color3, prize: number, rebirths: number?, weekly: boolean? }
export type Recipe = { light: string, shadow: string, makes: string }

local rgb = Color3.fromRGB

local Limited = require(script.Parent.Limited)

local Pets = {}

-- The pages of the Index, and the Ryo for finding everyone on one
Pets.Groups = {
	{ id = "Light", name = "LIGHT", color = rgb(255, 222, 130), prize = 1500 },
	{ id = "Shadow", name = "SHADOW", color = rgb(178, 128, 255), prize = 1500 },
	{ id = "fire", name = "FIRE", color = rgb(255, 132, 70), prize = 2500 },
	{ id = "water", name = "WATER", color = rgb(84, 178, 255), prize = 2500 },
	{ id = "wind", name = "WIND", color = rgb(130, 236, 178), prize = 2500 },
	{ id = "lightning", name = "STORM", color = rgb(255, 226, 92), prize = 2500 },
	{ id = "Wild", name = "WILD", color = rgb(178, 214, 110), prize = 2000 },
	{ id = "Quest", name = "QUEST", color = rgb(140, 220, 255), prize = 7500 },
	{ id = "Twilight", name = "TWILIGHT", color = rgb(255, 150, 214), prize = 5000 },
	{ id = "Under", name = "UNDER", color = rgb(110, 206, 196), prize = 12000, rebirths = 5 },
	{ id = "Summit", name = "SUMMIT", color = rgb(255, 190, 120), prize = 15000 },
	{ id = "Ultimate", name = "ULTIMATE", color = rgb(255, 120, 120), prize = 50000, rebirths = 20 },
	{ id = "Limited", name = "THIS WEEK", color = rgb(255, 96, 150), prize = 0, weekly = true }, -- from src/shared/Limited.luau
} :: { Group }

Pets.Rarities = {
	Common = rgb(176, 190, 214),
	Rare = rgb(88, 170, 255),
	Epic = rgb(190, 110, 255),
	Mythic = rgb(255, 176, 60),
	Limited = rgb(255, 96, 150),
} :: { [string]: Color3 }

local FIRE, WATER, WIND, STORM = "beat Emberjaw, the fire boss", "beat Tidemaw, the water boss", "beat Galewing, the wind boss", "beat Voltusk, the lightning boss"
local UNDER = "down in the Under. Open its chests, or beat the Hollow"

Pets.List = {
	{ id = "sprout", group = "Light", side = "Light", rarity = "Common", name = "Sprout", animal = "Fawn", boost = 0.05, color = rgb(222, 176, 126), accent = rgb(92, 178, 96), at = Vector3.new(24, 3, 145), where = "hiding near the Spirit Tree" },
	{ id = "puff", group = "Light", side = "Light", rarity = "Common", name = "Puff", animal = "Bunny", boost = 0.08, color = rgb(255, 238, 240), accent = rgb(255, 170, 190), at = Vector3.new(-112, 3, 112), where = "napping on the AFK Island" },
	{ id = "cinder", group = "Light", side = "Light", rarity = "Rare", name = "Cinder", animal = "Fox", boost = 0.1, color = rgb(255, 172, 112), accent = rgb(255, 112, 60), at = Vector3.new(-160, 3, 34), where = "keeping warm behind the Iron Gym" },
	{ id = "ripple", group = "Light", side = "Light", rarity = "Rare", name = "Ripple", animal = "Otter", boost = 0.12, color = rgb(120, 176, 232), accent = rgb(70, 120, 204), price = 400, where = "for sale in the shop" },
	{ id = "lumi", group = "Light", side = "Light", rarity = "Epic", name = "Lumi", animal = "Moon dove", boost = 0.2, color = rgb(236, 240, 255), accent = rgb(255, 224, 140), where = "waiting at the end of 7 days of lanterns" },
	{ id = "nova", group = "Light", side = "Light", rarity = "Mythic", name = "Nova", animal = "Winged lion", boost = 0.3, color = rgb(255, 206, 104), accent = rgb(255, 150, 120), pass = "PetNova", where = "in the ROBUX page" },

	{ id = "grim", group = "Shadow", side = "Shadow", rarity = "Common", name = "Grim", animal = "Raven", boost = 0.1, color = rgb(44, 40, 60), accent = rgb(196, 48, 66), at = Vector3.new(-262, 3, 98), where = "lurking behind Stoneheart" },
	{ id = "echo", group = "Shadow", side = "Shadow", rarity = "Rare", name = "Echo", animal = "Bat", boost = 0.14, color = rgb(74, 54, 96), accent = rgb(255, 120, 190), where = "sleeping inside crates" },
	{ id = "volt", group = "Shadow", side = "Shadow", rarity = "Rare", name = "Volt", animal = "Storm wolf", boost = 0.18, color = rgb(58, 54, 82), accent = rgb(255, 222, 96), price = 1500, where = "for sale in the shop" },
	{ id = "luna", group = "Shadow", side = "Shadow", rarity = "Epic", name = "Hex", animal = "Midnight cat", boost = 0.25, color = rgb(38, 30, 62), accent = rgb(168, 96, 240), price = 5000, where = "for sale in the shop" },
	{ id = "umbra", group = "Shadow", side = "Shadow", rarity = "Mythic", name = "Umbra", animal = "Shadow dragon", boost = 0.28, color = rgb(48, 34, 50), accent = rgb(230, 56, 56), price = 12000, where = "for sale in the shop" },

	{ id = "kiln", group = "fire", side = "Light", rarity = "Common", name = "Kiln", animal = "Red panda", boost = 0.1, color = rgb(206, 96, 56), accent = rgb(255, 180, 96), where = FIRE },
	{ id = "singe", group = "fire", side = "Light", rarity = "Rare", name = "Singe", animal = "Fire newt", boost = 0.16, color = rgb(255, 128, 72), accent = rgb(255, 214, 96), where = FIRE },
	{ id = "magmo", group = "fire", side = "Shadow", rarity = "Epic", name = "Magmo", animal = "Lava bull", boost = 0.24, color = rgb(78, 48, 46), accent = rgb(255, 104, 40), where = FIRE },
	{ id = "solara", group = "fire", side = "Light", rarity = "Mythic", name = "Solara", animal = "Sunbird", boost = 0.36, color = rgb(255, 148, 60), accent = rgb(255, 232, 120), where = FIRE },

	{ id = "pip", group = "water", side = "Light", rarity = "Common", name = "Pip", animal = "Penguin", boost = 0.1, color = rgb(64, 96, 150), accent = rgb(255, 178, 74), where = WATER },
	{ id = "frill", group = "water", side = "Light", rarity = "Rare", name = "Frill", animal = "Axolotl", boost = 0.16, color = rgb(255, 196, 212), accent = rgb(240, 104, 150), where = WATER },
	{ id = "mossback", group = "water", side = "Light", rarity = "Epic", name = "Mossback", animal = "Sea turtle", boost = 0.24, color = rgb(112, 192, 168), accent = rgb(48, 124, 132), where = WATER },
	{ id = "abyss", group = "water", side = "Shadow", rarity = "Mythic", name = "Abyss", animal = "Sea serpent", boost = 0.36, color = rgb(30, 74, 128), accent = rgb(96, 236, 255), where = WATER },

	{ id = "gust", group = "wind", side = "Light", rarity = "Common", name = "Gust", animal = "Flying squirrel", boost = 0.1, color = rgb(186, 200, 190), accent = rgb(120, 206, 160), where = WIND },
	{ id = "reed", group = "wind", side = "Light", rarity = "Rare", name = "Reed", animal = "Crane", boost = 0.16, color = rgb(248, 252, 250), accent = rgb(226, 72, 72), where = WIND },
	{ id = "gale", group = "wind", side = "Shadow", rarity = "Epic", name = "Gale", animal = "Cloud ram", boost = 0.24, color = rgb(94, 118, 122), accent = rgb(176, 244, 216), where = WIND },
	{ id = "cirrus", group = "wind", side = "Light", rarity = "Mythic", name = "Cirrus", animal = "Sky horse", boost = 0.36, color = rgb(232, 250, 246), accent = rgb(120, 226, 196), where = WIND },

	{ id = "fizz", group = "lightning", side = "Light", rarity = "Common", name = "Fizz", animal = "Hedgehog", boost = 0.1, color = rgb(222, 192, 150), accent = rgb(120, 104, 214), where = STORM },
	{ id = "zapra", group = "lightning", side = "Light", rarity = "Rare", name = "Zapra", animal = "Zebra foal", boost = 0.16, color = rgb(246, 246, 252), accent = rgb(94, 84, 190), where = STORM },
	{ id = "rumble", group = "lightning", side = "Shadow", rarity = "Epic", name = "Rumble", animal = "Thunder boar", boost = 0.24, color = rgb(66, 60, 92), accent = rgb(255, 216, 84), where = STORM },
	{ id = "tempest", group = "lightning", side = "Shadow", rarity = "Mythic", name = "Tempest", animal = "Storm tiger", boost = 0.36, color = rgb(238, 240, 255), accent = rgb(104, 96, 236), where = STORM },

	{ id = "mochi", group = "Wild", side = "Light", rarity = "Common", name = "Mochi", animal = "Raccoon", boost = 0.08, color = rgb(166, 150, 146), accent = rgb(255, 196, 120), where = "wandering the islands, and often in the Whisper Grove. Watch for the wild spirit message" },
	{ id = "lily", group = "Wild", side = "Light", rarity = "Common", name = "Lily", animal = "Pond frog", boost = 0.09, color = rgb(128, 200, 104), accent = rgb(255, 150, 190), where = "wandering the islands, and often in the Whisper Grove. Watch for the wild spirit message" },
	{ id = "umber", group = "Wild", side = "Light", rarity = "Rare", name = "Umber", animal = "Honey bear", boost = 0.13, color = rgb(150, 98, 62), accent = rgb(255, 196, 70), where = "wandering the islands, and often in the Whisper Grove. Watch for the wild spirit message" },
	{ id = "saffron", group = "Wild", side = "Shadow", rarity = "Rare", name = "Saffron", animal = "Masked monkey", boost = 0.15, color = rgb(112, 74, 62), accent = rgb(255, 162, 40), where = "wandering the islands, and often in the Whisper Grove. Watch for the wild spirit message" },
	{ id = "pickle", group = "Wild", side = "Light", rarity = "Common", name = "Pickle", animal = "Pond gator", boost = 0.1, color = rgb(112, 168, 92), accent = rgb(232, 220, 150), where = "wandering the islands, and often in the Whisper Grove. Watch for the wild spirit message" },
	{ id = "nutmeg", group = "Wild", side = "Light", rarity = "Rare", name = "Nutmeg", animal = "Sleepy sloth", boost = 0.14, color = rgb(176, 142, 110), accent = rgb(116, 166, 96), where = "wandering the islands, and often in the Whisper Grove. Watch for the wild spirit message" },
	{ id = "clover", group = "Wild", side = "Light", rarity = "Epic", name = "Clover", animal = "Highland calf", boost = 0.2, color = rgb(206, 122, 66), accent = rgb(120, 190, 90), where = "wandering the islands, and often in the Whisper Grove. Watch for the wild spirit message" },
	{ id = "dapple", group = "Wild", side = "Light", rarity = "Epic", name = "Dapple", animal = "Giraffe calf", boost = 0.22, color = rgb(244, 206, 128), accent = rgb(170, 98, 54), where = "wandering the islands, and often in the Whisper Grove. Watch for the wild spirit message" },

	{ id = "glim", group = "Quest", side = "Light", rarity = "Epic", name = "Glim", animal = "Jellyfish", boost = 0.24, color = rgb(172, 206, 255), accent = rgb(255, 146, 220), where = "the rarest light on the Lantern Wheel" },
	{ id = "thorn", group = "Quest", side = "Shadow", rarity = "Epic", name = "Thorn", animal = "Scorpion", boost = 0.26, color = rgb(70, 38, 58), accent = rgb(255, 84, 120), where = "at the end of the season track" },
	{ id = "aurelia", group = "Quest", side = "Light", rarity = "Epic", name = "Aurelia", animal = "Peacock", boost = 0.28, color = rgb(38, 110, 160), accent = rgb(96, 226, 190), where = "find all the lost scrolls in the sky" },
	{ id = "astra", group = "Quest", side = "Light", rarity = "Mythic", name = "Astra", animal = "Star stag", boost = 0.42, color = rgb(222, 228, 255), accent = rgb(255, 214, 120), where = "beat the Hush and finish the story" },

	{ id = "dusk", group = "Twilight", side = "Light", rarity = "Epic", name = "Dusk", animal = "Moth", boost = 0.26, color = rgb(206, 176, 232), accent = rgb(255, 178, 122), where = "fuse Sprout with Grim" },
	{ id = "mirage", group = "Twilight", side = "Shadow", rarity = "Epic", name = "Mirage", animal = "Jackal", boost = 0.28, color = rgb(116, 84, 142), accent = rgb(255, 196, 120), where = "fuse Puff with Echo" },
	{ id = "eclipse", group = "Twilight", side = "Shadow", rarity = "Mythic", name = "Eclipse", animal = "Panther", boost = 0.34, color = rgb(44, 36, 74), accent = rgb(255, 170, 84), where = "fuse Cinder with Volt" },
	{ id = "solstice", group = "Twilight", side = "Light", rarity = "Mythic", name = "Solstice", animal = "Owl", boost = 0.38, color = rgb(156, 132, 206), accent = rgb(255, 214, 130), where = "fuse Ripple with Hex" },
	{ id = "zenith", group = "Twilight", side = "Shadow", rarity = "Mythic", name = "Zenith", animal = "Star dragon", boost = 0.45, color = rgb(74, 58, 134), accent = rgb(255, 168, 220), where = "fuse Lumi with Umbra" },

	{ id = "gloam", group = "Under", side = "Shadow", rarity = "Rare", name = "Gloam", animal = "Lantern fish", boost = 0.3, color = rgb(52, 60, 96), accent = rgb(140, 255, 214), where = UNDER },
	{ id = "wick", group = "Under", side = "Light", rarity = "Rare", name = "Wick", animal = "Candle mole", boost = 0.32, color = rgb(104, 82, 88), accent = rgb(255, 196, 110), where = UNDER },
	{ id = "murmur", group = "Under", side = "Light", rarity = "Epic", name = "Murmur", animal = "Cave salamander", boost = 0.38, color = rgb(238, 214, 222), accent = rgb(150, 120, 236), where = UNDER },
	{ id = "rattle", group = "Under", side = "Shadow", rarity = "Epic", name = "Rattle", animal = "Bone fox", boost = 0.4, color = rgb(50, 46, 66), accent = rgb(112, 232, 214), where = UNDER },
	{ id = "veil", group = "Under", side = "Light", rarity = "Mythic", name = "Veil", animal = "Manta ray", boost = 0.5, color = rgb(40, 62, 112), accent = rgb(150, 220, 255), where = UNDER },
	{ id = "whisper", group = "Under", side = "Shadow", rarity = "Mythic", name = "Whisper", animal = "Hushling", boost = 0.55, color = rgb(24, 22, 42), accent = rgb(190, 160, 255), where = UNDER },
	{ id = "of_mira", group = "Under", side = "Light", rarity = "Epic", name = "Chime", animal = "Bell goat", boost = 0.34, color = rgb(236, 226, 214), accent = rgb(222, 168, 84), where = "free Mira, down in the Under" },
	{ id = "of_taro", group = "Under", side = "Light", rarity = "Epic", name = "Scramble", animal = "Ring-tailed lemur", boost = 0.35, color = rgb(150, 146, 156), accent = rgb(126, 236, 180), where = "free Taro, down in the Under" },
	{ id = "of_oren", group = "Under", side = "Shadow", rarity = "Epic", name = "Bokken", animal = "Armadillo guard", boost = 0.36, color = rgb(120, 66, 62), accent = rgb(214, 182, 120), where = "free Oren, down in the Under" },
	{ id = "of_ines", group = "Under", side = "Light", rarity = "Epic", name = "Tidbit", animal = "Seahorse", boost = 0.37, color = rgb(110, 172, 220), accent = rgb(255, 214, 130), where = "free Ines, down in the Under" },
	{ id = "inkling", group = "Under", side = "Shadow", rarity = "Mythic", name = "Inkling", animal = "Little octopus", boost = 0.48, color = rgb(92, 62, 120), accent = rgb(255, 236, 196), where = "read all eight of Suri's letters" },
	{ id = "vow", group = "Under", side = "Light", rarity = "Mythic", name = "Vow", animal = "Black swan", boost = 0.6, color = rgb(40, 38, 56), accent = rgb(255, 214, 150), where = "finish the Under's story" },

	{ id = "lull", group = "Under", side = "Shadow", rarity = "Rare", name = "Lull", animal = "Glass bat", boost = 0.31, color = rgb(116, 170, 178), accent = rgb(206, 255, 244), where = UNDER },
	{ id = "cairn", group = "Under", side = "Light", rarity = "Epic", name = "Cairn", animal = "Stone tortoise", boost = 0.42, color = rgb(118, 124, 128), accent = rgb(142, 232, 170), where = UNDER },
	{ id = "blot", group = "Under", side = "Shadow", rarity = "Epic", name = "Blot", animal = "Ink hedgehog", boost = 0.46, color = rgb(52, 46, 72), accent = rgb(214, 66, 72), where = "beat the Unwriter 3 times" },
	{ id = "hark", group = "Under", side = "Light", rarity = "Mythic", name = "Hark", animal = "Lyrebird", boost = 0.65, color = rgb(108, 78, 92), accent = rgb(255, 206, 120), where = "win the last fight under the roots" },

	{ id = "flurry", group = "Quest", side = "Light", rarity = "Rare", name = "Flurry", animal = "Whirlwind weasel", boost = 0.16, color = rgb(214, 224, 220), accent = rgb(120, 214, 178), where = "survive a disaster" },
	{ id = "comet", group = "Quest", side = "Light", rarity = "Epic", name = "Comet", animal = "Shooting-star hare", boost = 0.27, color = rgb(80, 86, 156), accent = rgb(255, 224, 132), where = "survive 8 disasters" },
	{ id = "brolly", group = "Quest", side = "Light", rarity = "Epic", name = "Brolly", animal = "Umbrella frog", boost = 0.32, color = rgb(118, 192, 108), accent = rgb(74, 140, 80), where = "survive 20 disasters" },
	{ id = "calico", group = "Quest", side = "Light", rarity = "Epic", name = "Calico", animal = "Festival cat", boost = 0.35, color = rgb(252, 244, 230), accent = rgb(232, 132, 60), where = "finish the daily missions on every day of the week" },

	{ id = "tumble", group = "Summit", side = "Light", rarity = "Rare", name = "Tumble", animal = "Pangolin", boost = 0.22, color = rgb(196, 150, 104), accent = rgb(118, 82, 60), where = "rebirth 5 times to meet it" },
	{ id = "truffle", group = "Summit", side = "Light", rarity = "Rare", name = "Truffle", animal = "Dream tapir", boost = 0.27, color = rgb(70, 64, 88), accent = rgb(244, 240, 250), where = "rebirth 11 times to meet it" },
	{ id = "marble", group = "Summit", side = "Light", rarity = "Epic", name = "Marble", animal = "Snow leopard", boost = 0.33, color = rgb(232, 236, 242), accent = rgb(96, 104, 128), where = "rebirth 16 times to meet it" },
	{ id = "sherbet", group = "Summit", side = "Light", rarity = "Epic", name = "Sherbet", animal = "Chameleon", boost = 0.38, color = rgb(120, 214, 170), accent = rgb(255, 150, 190), where = "rebirth 21 times to meet it" },
	{ id = "anvil", group = "Summit", side = "Shadow", rarity = "Epic", name = "Anvil", animal = "Iron rhino", boost = 0.43, color = rgb(104, 110, 124), accent = rgb(255, 140, 70), where = "rebirth 24 times to meet it" },
	{ id = "lotus", group = "Summit", side = "Light", rarity = "Mythic", name = "Lotus", animal = "Temple elephant", boost = 0.5, color = rgb(168, 184, 214), accent = rgb(255, 170, 204), where = "rebirth 27 times to meet it" },
	{ id = "cobble", group = "Summit", side = "Light", rarity = "Mythic", name = "Cobble", animal = "Shrine crab", boost = 0.56, color = rgb(226, 98, 76), accent = rgb(120, 128, 140), where = "rebirth 29 times to meet it" },

	{ id = "genesis", group = "Ultimate", side = "Light", rarity = "Mythic", name = "Genesis", animal = "Kirin", boost = 0.7, color = rgb(90, 150, 150), accent = rgb(255, 206, 96), where = "waiting past your first Ultimate Rebirth" },
	{ id = "paradox", group = "Ultimate", side = "Shadow", rarity = "Mythic", name = "Paradox", animal = "Two-headed hound", boost = 0.85, color = rgb(46, 38, 54), accent = rgb(255, 90, 60), where = "waiting past Ultimate Rebirth 2" },
	{ id = "orbit", group = "Ultimate", side = "Light", rarity = "Mythic", name = "Orbit", animal = "Star whale", boost = 1, color = rgb(48, 60, 130), accent = rgb(170, 200, 255), where = "waiting past Ultimate Rebirth 4" },
	{ id = "eon", group = "Ultimate", side = "Light", rarity = "Mythic", name = "Eon", animal = "Sand sphinx", boost = 1.2, color = rgb(226, 190, 124), accent = rgb(60, 150, 190), where = "waiting past Ultimate Rebirth 6" },
} :: { Pet }

-- Fusing uses up both spirits. What you get is always the same, and shown first.
Pets.Recipes = {
	{ light = "sprout", shadow = "grim", makes = "dusk" },
	{ light = "puff", shadow = "echo", makes = "mirage" },
	{ light = "cinder", shadow = "volt", makes = "eclipse" },
	{ light = "ripple", shadow = "luna", makes = "solstice" },
	{ light = "lumi", shadow = "umbra", makes = "zenith" },
} :: { Recipe }

-- Getting a pet you already have gives you a spare. Three spares make yours Radiant.
Pets.RadiantCost = 3
Pets.RadiantBoost = 0.05
Pets.RadiantChance = 0.02 -- a new pet that is Radiant from the start

function Pets.of(group: string): { Pet }
	local list = {}
	for _, pet in Pets.List do
		if pet.group == group then
			table.insert(list, pet)
		end
	end
	return list
end

-- The pets of the week aren't in the list. They're put together from their id.
local made: { [string]: Pet } = {}
local function limited(id: string): Pet?
	local base, theme = Limited.read(id)
	if base and theme and not made[id] then
		for _, pet in Pets.List do
			if pet.id == base then
				made[id] = {
					id = id,
					base = base,
					costume = theme.id,
					group = "Limited",
					side = pet.side,
					rarity = "Limited",
					name = `{theme.name} {pet.name}`,
					animal = pet.animal,
					boost = 0.35,
					color = pet.color:Lerp(theme.color, 0.78),
					accent = theme.accent,
					where = "won in an earlier week",
				}
			end
		end
	end
	return made[id]
end

function Pets.find(id: string): Pet?
	for _, pet in Pets.List do
		if pet.id == id then
			return pet
		end
	end
	return limited(id)
end

-- Pets share the list of owned items, so their ids get a prefix there.
function Pets.key(pet: Pet): string
	return "pet_" .. pet.id
end

-- Pets grow while they're out with you as you train. Each level adds 1% to
-- their boost, and levels 5, 10 and 20 change how they look.
Pets.MaxLevel = 20
Pets.LevelCost = 40 -- level 1 to 2 takes this much, 2 to 3 twice that, and so on
Pets.Stages = { 5, 10, 20 }

-- The level, and how far it is to the next one, from 0 to 1
function Pets.level(xp: number): (number, number)
	local level = 1
	while level < Pets.MaxLevel do
		local cost = Pets.LevelCost * level
		if xp < cost then
			return level, xp / cost
		end
		xp -= cost
		level += 1
	end
	return level, 1
end

-- How much it takes to reach a level from nothing
function Pets.xpFor(level: number): number
	return Pets.LevelCost * level * (level - 1) / 2
end

-- Several can be out at once. They're saved and sent as one line: "sprout,luna".
Pets.MaxOut = 3

function Pets.out(line: string): { Pet }
	local list = {}
	for id in string.gmatch(line, "[^,]+") do
		local pet = Pets.find(id)
		if pet and #list < Pets.MaxOut then
			table.insert(list, pet)
		end
	end
	return list
end

local function join(list: { Pet }): string
	local ids = {}
	for i, pet in list do
		ids[i] = pet.id
	end
	return table.concat(ids, ",")
end

function Pets.isOut(line: string, id: string): boolean
	return string.find("," .. line .. ",", "," .. id .. ",", 1, true) ~= nil
end

function Pets.sendHome(line: string, id: string): string
	local list = Pets.out(line)
	for i = #list, 1, -1 do
		if list[i].id == id then
			table.remove(list, i)
		end
	end
	return join(list)
end

-- The one that's been out longest goes home if there's no room.
function Pets.call(line: string, id: string): string
	local list = Pets.out(Pets.sendHome(line, id))
	while #list >= Pets.MaxOut do
		table.remove(list, 1)
	end
	local pet = Pets.find(id)
	if pet then
		table.insert(list, pet)
	end
	return join(list)
end

-- 1 to 4
function Pets.stage(level: number): number
	local stage = 1
	for _, at in Pets.Stages do
		if level >= at then
			stage += 1
		end
	end
	return stage
end

function Pets.boost(id: string, level: number, radiant: boolean?): number
	local pet = Pets.find(id)
	return if pet then pet.boost + (level - 1) / 100 + (if radiant then Pets.RadiantBoost else 0) else 0
end

return Pets
