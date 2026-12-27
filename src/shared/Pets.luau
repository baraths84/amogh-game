--!strict
-- Spirit pets: little animals, good and evil, that follow you and speed up all training.
-- You find some, buy some with Ryo, and pick one with Robux. None are random.
export type Pet = {
	id: string,
	side: string, -- Light or Shadow
	name: string,
	boost: number, -- 0.1 is 10% more from all training
	color: Color3,
	accent: Color3,
	price: number?, -- in Ryo
	at: Vector3?, -- where to find it. These match scripts/build_map.py
	where: string?, -- a clue for the shop
	pass: string?, -- the Robux pass in Items.Passes that gives it
}

local rgb = Color3.fromRGB

local Pets = {}

-- Good spirits come first, then evil ones. The sides only change how they look.
Pets.List = {
	{ id = "sprout", side = "Light", name = "Sprout", boost = 0.05, color = rgb(222, 176, 126), accent = rgb(92, 178, 96), at = Vector3.new(24, 3, 145), where = "hiding near the Spirit Tree" },
	{ id = "puff", side = "Light", name = "Puff", boost = 0.08, color = rgb(255, 238, 240), accent = rgb(255, 170, 190), at = Vector3.new(-112, 3, 112), where = "napping on the AFK Island" },
	{ id = "cinder", side = "Light", name = "Cinder", boost = 0.1, color = rgb(255, 172, 112), accent = rgb(255, 112, 60), at = Vector3.new(-160, 3, 34), where = "keeping warm behind the Iron Gym" },
	{ id = "ripple", side = "Light", name = "Ripple", boost = 0.12, color = rgb(120, 176, 232), accent = rgb(70, 120, 204), price = 400 },
	{ id = "nova", side = "Light", name = "Nova", boost = 0.3, color = rgb(255, 206, 104), accent = rgb(255, 150, 120), pass = "PetNova" },
	{ id = "grim", side = "Shadow", name = "Grim", boost = 0.1, color = rgb(44, 40, 60), accent = rgb(196, 48, 66), at = Vector3.new(-262, 3, 98), where = "lurking behind Stoneheart" },
	{ id = "volt", side = "Shadow", name = "Volt", boost = 0.18, color = rgb(58, 54, 82), accent = rgb(255, 222, 96), price = 1500 },
	{ id = "luna", side = "Shadow", name = "Hex", boost = 0.25, color = rgb(38, 30, 62), accent = rgb(168, 96, 240), price = 5000 },
	{ id = "umbra", side = "Shadow", name = "Umbra", boost = 0.28, color = rgb(48, 34, 50), accent = rgb(230, 56, 56), price = 12000 },
} :: { Pet }

function Pets.find(id: string): Pet?
	for _, pet in Pets.List do
		if pet.id == id then
			return pet
		end
	end
	return nil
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

function Pets.boost(id: string, level: number): number
	local pet = Pets.find(id)
	return if pet then pet.boost + (level - 1) / 100 else 0
end

return Pets
