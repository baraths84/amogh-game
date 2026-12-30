--!strict
-- The Jingle Egg, after Barath's picture of its window: who is in it, how likely, and what it costs.
-- It costs Robux, so Roblox's rules for paid random items count: the chances (together exactly 100)
-- are what the players read, and what the server uses. Never change an id, saved ones use them.
export type Animal = { id: string, name: string, rarity: string, chance: number }

local Eggs = {}
Eggs.Name = "Jingle Egg"
Eggs.Best = 1.1 -- each one earns this many times what your best other brainrot earns, also later on
Eggs.Least = 6000 -- and never less than this a second
Eggs.List = {
	{ id = "eggriffin", name = "Grifoncello Dorato", rarity = "Uncommon", chance = 40 },
	{ id = "eggcerberus", name = "Cerberino Trifauci", rarity = "Legendary", chance = 27 },
	{ id = "eggkraken", name = "Re Krakenotto", rarity = "Legendary", chance = 18 },
	{ id = "eggkitsune", name = "Kitsunetta Codabianca", rarity = "Brainrot God", chance = 10 },
	{ id = "eggphoenix", name = "Fenicione Fiammante", rarity = "Secret", chance = 4 },
	{ id = "eggrider", name = "Cavaliere Senzatesta", rarity = "Fantastic", chance = 1 },
} :: { Animal }
-- The buttons under it, from left to right. The first one says what 50 single eggs would cost.
Eggs.Packs = { "eggs50", "eggs10", "eggs3", "eggs1" }

-- share goes from 0 to 1
function Eggs.open(share: number): string
	local sum = 0
	for _, one in Eggs.List do
		sum += one.chance / 100
		if share < sum then
			return one.id
		end
	end
	return Eggs.List[1].id
end

return Eggs
