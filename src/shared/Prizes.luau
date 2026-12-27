--!strict
-- Everything with a random prize, and the daily rewards. The same tables decide
-- the prize on the server and show the chances on screen, so they always match.
local Pets = require(script.Parent.Pets)

export type Prize = {
	weight: number, -- a share of the total, so weights that add to 100 are percentages
	cash: number?,
	keys: number?,
	boost: number?, -- minutes of 2x
	pet: string?,
}
export type Crate = { id: string, name: string, about: string, color: Color3, keys: number?, price: number?, product: string?, prizes: { Prize } }
export type Day = { cash: number?, keys: number?, boost: number?, pet: string? }

local rgb = Color3.fromRGB
local Prizes = {}

-- Every prize is always worth something: a pet you already have becomes a spare.
Prizes.Crates = {
	{
		id = "Island", name = "Island Crate", about = "Opened with a key. Keys come from playing.", color = rgb(96, 190, 130), keys = 1,
		prizes = {
			{ weight = 30, cash = 150 },
			{ weight = 20, cash = 300 },
			{ weight = 14, boost = 5 },
			{ weight = 8, keys = 2 },
			{ weight = 6, pet = "kiln" },
			{ weight = 6, pet = "pip" },
			{ weight = 6, pet = "gust" },
			{ weight = 6, pet = "fizz" },
			{ weight = 4, pet = "echo" },
		},
	},
	{
		id = "Spirit", name = "Spirit Crate", about = "Opened with Ryo.", color = rgb(120, 110, 240), price = 1500,
		prizes = {
			{ weight = 24, cash = 750 },
			{ weight = 14, boost = 15 },
			{ weight = 9, pet = "kiln" },
			{ weight = 9, pet = "pip" },
			{ weight = 9, pet = "gust" },
			{ weight = 9, pet = "fizz" },
			{ weight = 10, pet = "echo" },
			{ weight = 3.5, pet = "singe" },
			{ weight = 3.5, pet = "frill" },
			{ weight = 3.5, pet = "reed" },
			{ weight = 3.5, pet = "zapra" },
			{ weight = 0.5, pet = "magmo" },
			{ weight = 0.5, pet = "mossback" },
			{ weight = 0.5, pet = "gale" },
			{ weight = 0.5, pet = "rumble" },
		},
	},
	{
		id = "Mythic", name = "Mythic Crate", about = "Opened with Robux. Every pet in it can also be won from a boss.", color = rgb(255, 150, 60), product = "MythicCrate",
		prizes = {
			{ weight = 17, pet = "singe" },
			{ weight = 17, pet = "frill" },
			{ weight = 17, pet = "reed" },
			{ weight = 17, pet = "zapra" },
			{ weight = 6, pet = "magmo" },
			{ weight = 6, pet = "mossback" },
			{ weight = 6, pet = "gale" },
			{ weight = 6, pet = "rumble" },
			{ weight = 2, pet = "solara" },
			{ weight = 2, pet = "abyss" },
			{ weight = 2, pet = "cirrus" },
			{ weight = 2, pet = "tempest" },
		},
	},
} :: { Crate }

-- One free spin a day. More can be bought, so every chance is on the wheel.
Prizes.Wheel = {
	{ weight = 23, cash = 100 },
	{ weight = 14, boost = 5 },
	{ weight = 18, cash = 250 },
	{ weight = 14, keys = 1 },
	{ weight = 12, cash = 500 },
	{ weight = 9, boost = 15 },
	{ weight = 7, keys = 3 },
	{ weight = 3, pet = "glim" },
} :: { Prize }

-- Seven lanterns, then around again. A day you miss only waits for you.
Prizes.Days = {
	{ cash = 100 },
	{ keys = 1 },
	{ cash = 250 },
	{ boost = 15 },
	{ cash = 500 },
	{ keys = 3 },
	{ pet = "lumi" },
} :: { Day }

-- What can be inside the daily egg
Prizes.Egg = {
	{ weight = 20, pet = "kiln" },
	{ weight = 20, pet = "pip" },
	{ weight = 20, pet = "gust" },
	{ weight = 20, pet = "fizz" },
	{ weight = 5, pet = "singe" },
	{ weight = 5, pet = "frill" },
	{ weight = 5, pet = "reed" },
	{ weight = 5, pet = "zapra" },
} :: { Prize }

-- What beating an element's boss can drop. The rest of the time the meter fills instead.
Prizes.Drops = { Common = 40, Rare = 18, Epic = 7, Mythic = 2 } :: { [string]: number }
Prizes.DropMeter = 3 -- wins without a drop before one is certain
Prizes.MythicMeter = 25 -- wins against one element before its mythic pet is certain

function Prizes.crate(id: string): Crate?
	for _, crate in Prizes.Crates do
		if crate.id == id then
			return crate
		end
	end
	return nil
end

function Prizes.total(list: { Prize }): number
	local total = 0
	for _, prize in list do
		total += prize.weight
	end
	return total
end

-- roll is from 0 up to 1
function Prizes.pick(list: { Prize }, roll: number): (Prize, number)
	local left = roll * Prizes.total(list)
	for i, prize in list do
		left -= prize.weight
		if left < 0 then
			return prize, i
		end
	end
	return list[#list], #list
end

-- "12%" or "0.5%"
function Prizes.chance(list: { Prize }, prize: Prize): string
	local percent = prize.weight / Prizes.total(list) * 100
	return (string.gsub(string.format("%.2f", percent), "%.?0+$", "")) .. "%"
end

function Prizes.name(prize: Prize | Day): string
	local pet = prize.pet and Pets.find(prize.pet :: string)
	if pet then
		return pet.name
	elseif prize.cash then
		return `{prize.cash} Ryo`
	elseif prize.keys then
		return if prize.keys == 1 then "1 key" else `{prize.keys} keys`
	end
	return `2x for {prize.boost} min`
end

return Prizes
