--!strict
-- Everything players can get. Cash items cost Ryo won in battles. Players see
-- "Ryo"; the code calls it cash.
-- Robux items need an id from create.roblox.com. An id of 0 keeps the item
-- hidden from players until it is set up (see LAUNCH.md).
-- look is the shape around you (src/client/Looks.luau). rebirths is how many it
-- takes, for auras that are earned and never sold. under means it stays off the
-- shelf until you know about the Under.
export type Item = { id: string, kind: "Style" | "Title", name: string, price: number, color: Color3, look: string?, rebirths: number?, under: boolean? }
-- Upgrades you can only take one step at a time
export type Line = "Aura" | "Ryo" | "Keys"
export type Pass = { key: string, name: string, about: string, robux: number, id: number, line: Line?, times: number?, gives: { string }?, cash: number? }
export type Product = { key: string, name: string, about: string, robux: number, id: number, cash: number, boostMinutes: number, crate: string?, spins: number? }

local Items = {
	-- Your Roblox group (community). 0 hides everything about it.
	GroupId = 0,

	Cash = {
		{ id = "toxic", kind = "Style", name = "Toxic Aura", price = 250, color = Color3.fromRGB(170, 255, 40) },
		{ id = "frost", kind = "Style", name = "Frost Aura", price = 500, color = Color3.fromRGB(150, 235, 255) },
		{ id = "crimson", kind = "Style", name = "Crimson Aura", price = 1000, color = Color3.fromRGB(255, 40, 60) },
		{ id = "shadow", kind = "Style", name = "Shadow Aura", price = 2500, color = Color3.fromRGB(110, 60, 190) },
		{ id = "sunset", kind = "Style", name = "Sunset Aura", price = 6000, color = Color3.fromRGB(255, 110, 120) },
		{ id = "blossom", kind = "Style", name = "Blossom Aura", price = 2000, color = Color3.fromRGB(255, 160, 200), look = "Petals" },
		{ id = "ember", kind = "Style", name = "Ember Crown", price = 4000, color = Color3.fromRGB(255, 120, 50), look = "Crown" },
		{ id = "koi", kind = "Style", name = "Twin Koi", price = 7500, color = Color3.fromRGB(90, 200, 240), look = "Koi" },
		{ id = "festival", kind = "Style", name = "Festival Aura", price = 12000, color = Color3.fromRGB(255, 178, 84), look = "Lanterns" },
		{ id = "stardust", kind = "Style", name = "Stardust Aura", price = 25000, color = Color3.fromRGB(190, 180, 255), look = "Stars" },
		{ id = "moonlit", kind = "Style", name = "Moonlit Aura", price = 0, color = Color3.fromRGB(186, 206, 255), look = "Moon", rebirths = 1 },
		{ id = "tempest", kind = "Style", name = "Storm Drums", price = 0, color = Color3.fromRGB(255, 226, 110), look = "Drums", rebirths = 3 },
		{ id = "sunrise", kind = "Style", name = "Sunrise Aura", price = 0, color = Color3.fromRGB(255, 150, 80), look = "Sun", rebirths = 6 },
		{ id = "worldtree", kind = "Style", name = "World Tree", price = 0, color = Color3.fromRGB(120, 230, 140), look = "Tree", rebirths = 10 },
		{ id = "wisps", kind = "Style", name = "Grave Lights", price = 15000, color = Color3.fromRGB(120, 236, 214), look = "Wisps", under = true },
		{ id = "roots", kind = "Style", name = "Old Roots", price = 30000, color = Color3.fromRGB(196, 150, 255), look = "Roots", under = true },
		{ id = "blackwater", kind = "Style", name = "Black Water", price = 60000, color = Color3.fromRGB(96, 128, 220), look = "Ink", under = true },
		{ id = "rookie", kind = "Title", name = "ROOKIE", price = 100, color = Color3.fromRGB(190, 200, 215) },
		{ id = "farmer", kind = "Title", name = "AURA FARMER", price = 750, color = Color3.fromRGB(120, 230, 130) },
		{ id = "boss", kind = "Title", name = "FINAL BOSS", price = 3000, color = Color3.fromRGB(255, 90, 90) },
		{ id = "goat", kind = "Title", name = "THE GOAT", price = 10000, color = Color3.fromRGB(255, 215, 70) },
	} :: { Item },

	Passes = {
		{ key = "Vip", name = "VIP", about = "Gold VIP tag and +25% battle Ryo", robux = 149, id = 0 },
		-- Bundles hold other passes, for less than they cost one by one. Nothing in them is random.
		{ key = "StarterBundle", name = "Starter Bundle", about = "2x Strength, 2x Stamina and 3,000 Ryo", robux = 15, id = 0, gives = { "DoubleStrength", "DoubleStamina" }, cash = 3000 },
		{ key = "HeroBundle", name = "Hero Bundle", about = "VIP, Auto Train and the Nova Spirit", robux = 249, id = 0, gives = { "Vip", "AutoTrain", "PetNova" } },
		{ key = "DoubleStrength", name = "2x Strength", about = "Double strength forever", robux = 10, id = 2134095507 },
		{ key = "DoubleStamina", name = "2x Stamina", about = "Double stamina forever", robux = 10, id = 2133652062 },
		-- Upgrades in steps. Each one replaces the one before it, and only the next is offered.
		{ key = "DoubleAura", name = "2x Aura", about = "2x aura forever. Next: 4x", robux = 5, id = 2134117542, line = "Aura", times = 2 },
		{ key = "Aura4", name = "4x Aura", about = "4x aura forever, instead of 2x", robux = 10, id = 0, line = "Aura", times = 4 },
		{ key = "Aura8", name = "8x Aura", about = "8x aura forever, instead of 4x", robux = 20, id = 0, line = "Aura", times = 8 },
		{ key = "Aura16", name = "16x Aura", about = "16x aura forever, instead of 8x", robux = 40, id = 0, line = "Aura", times = 16 },
		{ key = "DoubleRyo", name = "2x Ryo", about = "2x Ryo you earn, forever. Next: 4x", robux = 5, id = 2133971559, line = "Ryo", times = 2 },
		{ key = "Ryo4", name = "4x Ryo", about = "4x Ryo you earn, forever, instead of 2x", robux = 10, id = 0, line = "Ryo", times = 4 },
		{ key = "Ryo8", name = "8x Ryo", about = "8x Ryo you earn, forever, instead of 4x", robux = 20, id = 0, line = "Ryo", times = 8 },
		{ key = "Ryo16", name = "16x Ryo", about = "16x Ryo you earn, forever, instead of 8x", robux = 40, id = 0, line = "Ryo", times = 16 },
		{ key = "DoubleKeys", name = "2x Keys", about = "2x keys you earn, forever. Next: 4x", robux = 5, id = 2134000002, line = "Keys", times = 2 },
		{ key = "Keys4", name = "4x Keys", about = "4x keys you earn, forever, instead of 2x", robux = 10, id = 0, line = "Keys", times = 4 },
		{ key = "Keys8", name = "8x Keys", about = "8x keys you earn, forever, instead of 4x", robux = 20, id = 0, line = "Keys", times = 8 },
		{ key = "Keys16", name = "16x Keys", about = "16x keys you earn, forever, instead of 8x", robux = 40, id = 0, line = "Keys", times = 16 },
		{ key = "AutoTrain", name = "Auto Train", about = "Pops the gym bubbles for you", robux = 79, id = 2134173268 },
		{ key = "BigJar", name = "Bigger Jar", about = "Your spirit jar fills for 8 hours, not 3", robux = 25, id = 0 },
		{ key = "PetNova", name = "Nova Spirit", about = "Star spirit pet, +30% training", robux = 79, id = 0 },
	} :: { Pass },

	Products = {
		{ key = "Boost", name = "2x Everything", about = "Double all training for 15 min", robux = 19, id = 0, cash = 0, boostMinutes = 15 },
		{ key = "CashSmall", name = "500 Ryo", about = "For the item shop", robux = 9, id = 0, cash = 500, boostMinutes = 0 },
		{ key = "CashBig", name = "2,500 Ryo", about = "For the item shop", robux = 39, id = 0, cash = 2500, boostMinutes = 0 },
		{ key = "MythicCrate", name = "Mythic Crate", about = "A rare spirit or better", robux = 49, id = 0, cash = 0, boostMinutes = 0, crate = "Mythic" },
		{ key = "Spin1", name = "1 Extra Spin", about = "One more turn of the Lantern Wheel", robux = 9, id = 0, cash = 0, boostMinutes = 0, spins = 1 },
		{ key = "Spin5", name = "5 Extra Spins", about = "Five more turns of the Lantern Wheel", robux = 35, id = 0, cash = 0, boostMinutes = 0, spins = 5 },
	} :: { Product },
}

-- A bundle is only for people who have nothing in it yet, so nobody pays twice.
function Items.bundleOpen(gives: { string }, owns: (string) -> boolean): boolean
	for _, key in gives do
		if owns(key) then
			return false
		end
	end
	return true
end

-- How much an upgrade line multiplies by, from a way to check for a pass. 1 is none.
function Items.times(line: Line, owns: (string) -> boolean): number
	local best = 1
	for _, pass in Items.Passes do
		if pass.line == line and pass.times and owns(pass.key) then
			best = math.max(best, pass.times)
		end
	end
	return best
end

-- The step of an upgrade line to offer next, or nil if they have the last one
function Items.next(line: Line, owns: (string) -> boolean): Pass?
	local best = Items.times(line, owns)
	for _, pass in Items.Passes do -- in order
		if pass.line == line and pass.times and pass.times > best then
			return pass
		end
	end
	return nil
end

-- Is an upgrade line shown to this player yet? Ryo and keys wait for 2x Aura, and
-- keys are only for players who may buy random items, because they open crates.
function Items.offered(line: Line, owns: (string) -> boolean, mayBuyRandom: boolean): boolean
	return line == "Aura" or (Items.times("Aura", owns) > 1 and (line ~= "Keys" or mayBuyRandom))
end

function Items.find(id: string): Item?
	for _, item in Items.Cash do
		if item.id == id then
			return item
		end
	end
	return nil
end

return Items
