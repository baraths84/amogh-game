--!strict
-- Spirit pets: little glowing spirits that follow you and speed up all training.
-- You find some, buy some with Ryo, and pick one with Robux. None are random.
export type Pet = {
	id: string,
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

Pets.List = {
	{ id = "sprout", name = "Sprout", boost = 0.05, color = rgb(150, 224, 130), accent = rgb(70, 160, 84), at = Vector3.new(24, 3, 145), where = "Hiding near the Spirit Tree" },
	{ id = "puff", name = "Puff", boost = 0.08, color = rgb(255, 236, 240), accent = rgb(255, 178, 196), at = Vector3.new(-112, 3, 112), where = "Napping on the AFK Island" },
	{ id = "cinder", name = "Cinder", boost = 0.1, color = rgb(255, 150, 80), accent = rgb(214, 74, 44), at = Vector3.new(-160, 3, 34), where = "Warm behind the Iron Gym" },
	{ id = "ripple", name = "Ripple", boost = 0.12, color = rgb(110, 196, 255), accent = rgb(50, 110, 214), price = 400 },
	{ id = "volt", name = "Volt", boost = 0.18, color = rgb(150, 128, 236), accent = rgb(255, 226, 110), price = 1500 },
	{ id = "luna", name = "Luna", boost = 0.25, color = rgb(206, 196, 255), accent = rgb(96, 84, 190), price = 5000 },
	{ id = "nova", name = "Nova", boost = 0.3, color = rgb(255, 214, 120), accent = rgb(255, 120, 180), pass = "PetNova" },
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

function Pets.boost(id: string): number
	local pet = Pets.find(id)
	return if pet then pet.boost else 0
end

return Pets
