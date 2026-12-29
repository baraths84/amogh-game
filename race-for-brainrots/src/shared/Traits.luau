--!strict
-- Traits: 1 in 10 brainrots that you pick up gets one from the Husatron. It wears something for it
-- (TRAIT in Looks.luau) and earns more, on top of any mutation. It's written behind the rest of a
-- brainrot's id with a wave: "egg~cool", or "egg+lava~cool".
export type Trait = { id: string, name: string, bonus: number, chance: number, color: Color3 }

local function rgb(r: number, g: number, b: number): Color3
	return Color3.fromRGB(r, g, b)
end

local Traits = {}
Traits.Chance = 0.1 -- of all that are picked up

-- chance is how often it's this one, compared to the others
Traits.List = {
	{ id = "cool", name = "Cool", bonus = 1.5, chance = 24, color = rgb(120, 200, 255) }, -- sunglasses
	{ id = "party", name = "Party", bonus = 1.5, chance = 22, color = rgb(255, 130, 200) }, -- a party hat
	{ id = "chef", name = "Chef", bonus = 1.75, chance = 16, color = rgb(246, 246, 250) },
	{ id = "cowboy", name = "Cowboy", bonus = 2, chance = 12, color = rgb(230, 166, 96) },
	{ id = "bonked", name = "Bonked", bonus = 2.25, chance = 9, color = rgb(255, 170, 150) }, -- a bump, and it sees stars
	{ id = "wizard", name = "Wizard", bonus = 2.5, chance = 7, color = rgb(170, 130, 255) },
	{ id = "rich", name = "Rich", bonus = 3, chance = 5, color = rgb(130, 236, 120) }, -- a top hat and a gold chain
	{ id = "angel", name = "Angel", bonus = 3.5, chance = 3, color = rgb(255, 246, 190) }, -- wings and a halo
	{ id = "royal", name = "Royal", bonus = 4, chance = 1.5, color = rgb(255, 205, 60) }, -- a crown
	{ id = "sahur", name = "Sahur", bonus = 5, chance = 0.5, color = rgb(255, 150, 70) }, -- the Husatron's own bats
} :: { Trait }
Traits.ById = {} :: { [string]: Trait }
for _, trait in Traits.List do
	Traits.ById[trait.id] = trait
end

-- roll is from 0 to 1
function Traits.pick(roll: number): Trait
	local all = 0
	for _, trait in Traits.List do
		all += trait.chance
	end
	local at = roll * all
	for _, trait in Traits.List do
		at -= trait.chance
		if at < 0 then
			return trait
		end
	end
	return Traits.List[1]
end

return Traits
