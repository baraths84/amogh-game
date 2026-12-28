--!strict
-- Everything players can get. Cash items cost Ryo won in battles. Players see
-- "Ryo"; the code calls it cash.
-- Robux items need an id from create.roblox.com. An id of 0 keeps the item
-- hidden from players until it is set up (see LAUNCH.md).
-- look is the shape around you (src/client/Looks.luau). rebirths is how many it
-- takes, for auras that are earned and never sold. under means it stays off the
-- shelf until you know about the Under. ultimates is how many Ultimate Rebirths it takes, and
-- won is how you get one that nothing else gives.
export type Item = { id: string, kind: "Style" | "Title", name: string, price: number, color: Color3, look: string?, rebirths: number?, ultimates: number?, under: boolean?, won: string?, aura: number? }
-- What an upgrade is for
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
		{ id = "homeward", kind = "Style", name = "The Way Home", price = 0, color = Color3.fromRGB(255, 196, 120), look = "Doorway", under = true, won = "FINISH THE STORY" },
		{ id = "lastlight", kind = "Style", name = "Last Light", price = 0, color = Color3.fromRGB(150, 236, 255), look = "Guidelight", under = true, won = "FINISH THE STORY" },
		{ id = "fireflies", kind = "Style", name = "Firefly Field", price = 3000, color = Color3.fromRGB(196, 255, 120), look = "Fireflies" },
		{ id = "masks", kind = "Style", name = "Three Masks", price = 18000, color = Color3.fromRGB(230, 70, 60), look = "Masks" },
		{ id = "kites", kind = "Style", name = "Kite Day", price = 40000, color = Color3.fromRGB(255, 110, 100), look = "Kites" },
		{ id = "snowfall", kind = "Style", name = "First Snow", price = 80000, color = Color3.fromRGB(166, 224, 255), look = "Snowfall" },
		{ id = "cranes", kind = "Style", name = "Paper Cranes", price = 0, color = Color3.fromRGB(255, 176, 190), look = "Cranes", rebirths = 7 },
		{ id = "dragonbone", kind = "Style", name = "Sleeping Dragon", price = 0, color = Color3.fromRGB(110, 236, 200), look = "Dragonbone", rebirths = 13 },
		{ id = "calligraphy", kind = "Style", name = "One Brushstroke", price = 0, color = Color3.fromRGB(230, 60, 60), look = "Calligraphy", rebirths = 17 },
		{ id = "pages", kind = "Style", name = "Open Books", price = 0, color = Color3.fromRGB(130, 190, 255), look = "Pages", rebirths = 19 },
		{ id = "clockwork", kind = "Style", name = "Clockwork", price = 0, color = Color3.fromRGB(255, 190, 90), look = "Clockwork", rebirths = 23 },
		{ id = "throne", kind = "Style", name = "Dawn Throne", price = 0, color = Color3.fromRGB(255, 170, 110), look = "Throne", rebirths = 25 },
		{ id = "blades", kind = "Style", name = "Sword Wheel", price = 0, color = Color3.fromRGB(150, 200, 255), look = "Blades", rebirths = 28 },
		{ id = "mountain", kind = "Style", name = "The Summit", price = 0, color = Color3.fromRGB(255, 200, 130), look = "Mountain", rebirths = 30 },
		{ id = "phoenix", kind = "Style", name = "Phoenix", price = 0, color = Color3.fromRGB(255, 96, 60), look = "Phoenix", ultimates = 1 },
		{ id = "colossus", kind = "Style", name = "Guardian Giant", price = 0, color = Color3.fromRGB(140, 160, 255), look = "Colossus", ultimates = 2 },
		{ id = "singularity", kind = "Style", name = "Black Hole", price = 0, color = Color3.fromRGB(255, 160, 80), look = "Singularity", ultimates = 3 },
		{ id = "shattered", kind = "Style", name = "Broken Sky", price = 0, color = Color3.fromRGB(180, 130, 255), look = "Shattered", ultimates = 5 },
		{ id = "serpent", kind = "Style", name = "World Serpent", price = 0, color = Color3.fromRGB(60, 190, 160), look = "Serpent", ultimates = 7 },
		{ id = "creation", kind = "Style", name = "Creation", price = 0, color = Color3.fromRGB(255, 220, 150), look = "Creation", ultimates = 10 },
		{ id = "bamboo", kind = "Style", name = "Bamboo Wind", price = 22000, color = Color3.fromRGB(140, 220, 120), look = "Bamboo" },
		{ id = "starfall", kind = "Style", name = "Starfall", price = 0, color = Color3.fromRGB(255, 200, 110), look = "Starfall", won = "SURVIVE 4 DISASTERS" },
		{ id = "cyclone", kind = "Style", name = "Cyclone", price = 0, color = Color3.fromRGB(150, 230, 214), look = "Cyclone", won = "SURVIVE 14 DISASTERS" },
		{ id = "rainbow", kind = "Style", name = "After the Rain", price = 0, color = Color3.fromRGB(150, 206, 255), look = "Rainbow", won = "SURVIVE 30 DISASTERS" },
		{ id = "sevenlights", kind = "Style", name = "Seven Lanterns", price = 0, color = Color3.fromRGB(255, 190, 110), look = "Seven", won = "MISSIONS ON ALL 7 DAYS" },
		{ id = "choir", kind = "Style", name = "Deep Choir", price = 120000, color = Color3.fromRGB(150, 226, 226), look = "Choir", under = true },
		{ id = "unwritten", kind = "Style", name = "Unwritten", price = 0, color = Color3.fromRGB(230, 74, 78), look = "Unwritten", under = true, won = "BEAT THE UNWRITER 6 TIMES" },
		{ id = "hushbreaker", kind = "Style", name = "Hushbreaker", price = 0, color = Color3.fromRGB(255, 214, 130), look = "Hushbreaker", under = true, won = "WIN THE LAST FIGHT" },
		{ id = "summit", kind = "Title", name = "THE SUMMIT", price = 0, color = Color3.fromRGB(255, 190, 120), rebirths = 30 },
		{ id = "ultimate", kind = "Title", name = "ULTIMATE", price = 0, color = Color3.fromRGB(255, 110, 110), ultimates = 1 },
		{ id = "rookie", kind = "Title", name = "ROOKIE", price = 100, color = Color3.fromRGB(190, 200, 215) },
		{ id = "farmer", kind = "Title", name = "AURA FARMER", price = 750, color = Color3.fromRGB(120, 230, 130) },
		{ id = "boss", kind = "Title", name = "FINAL BOSS", price = 3000, color = Color3.fromRGB(255, 90, 90) },
		{ id = "goat", kind = "Title", name = "THE GOAT", price = 10000, color = Color3.fromRGB(255, 215, 70) },
	} :: { Item },

	Passes = {
		{ key = "Vip", name = "VIP", about = "Gold VIP tag and +25% battle Ryo", robux = 149, id = 2134195122 },
		-- Bundles hold other passes, for less than they cost one by one. Nothing in them is random.
		{ key = "StarterBundle", name = "Starter Bundle", about = "2x Strength, 2x Stamina and 3,000 Ryo", robux = 15, id = 2134354389, gives = { "DoubleStrength", "DoubleStamina" }, cash = 3000 },
		{ key = "HeroBundle", name = "Hero Bundle", about = "VIP, Auto Train and the Nova Spirit", robux = 249, id = 2134167625, gives = { "Vip", "AutoTrain", "PetNova" } },
		{ key = "DoubleStrength", name = "2x Strength", about = "Double strength forever", robux = 10, id = 2134095507 },
		{ key = "DoubleStamina", name = "2x Stamina", about = "Double stamina forever", robux = 10, id = 2133652062 },
		-- The upgrades on the side of the screen, one step at a time. A bigger one replaces
		-- the one before it, and a line goes away once you own its last.
		{ key = "DoubleAura", name = "2x Aura", about = "Double aura forever", robux = 5, id = 2134117542, line = "Aura", times = 2 },
		{ key = "Aura4", name = "4x Aura", about = "4x aura forever, instead of 2x", robux = 10, id = 2133977772, line = "Aura", times = 4 },
		{ key = "Aura8", name = "8x Aura", about = "8x aura forever, instead of 4x", robux = 20, id = 2133799862, line = "Aura", times = 8 },
		{ key = "DoubleRyo", name = "2x Ryo", about = "Double the Ryo you earn, forever", robux = 5, id = 2133971559, line = "Ryo", times = 2 },
		{ key = "DoubleKeys", name = "2x Keys", about = "Double the keys you earn, forever", robux = 5, id = 2134000002, line = "Keys", times = 2 },
		{ key = "AutoTrain", name = "Auto Train", about = "Pops the gym bubbles for you", robux = 79, id = 2134173268 },
		{ key = "BigJar", name = "Bigger Jar", about = "Your spirit jar fills for 8 hours, not 3", robux = 25, id = 2134320402 },
		{ key = "PetNova", name = "Nova Spirit", about = "Star spirit pet, +30% training", robux = 79, id = 2133758062 },
	} :: { Pass },

	Products = {
		{ key = "Boost", name = "2x Everything", about = "Double all training for 15 min", robux = 19, id = 3753938471, cash = 0, boostMinutes = 15 },
		{ key = "CashSmall", name = "500 Ryo", about = "For the item shop", robux = 9, id = 3753938013, cash = 500, boostMinutes = 0 },
		{ key = "CashBig", name = "2,500 Ryo", about = "For the item shop", robux = 39, id = 3753938255, cash = 2500, boostMinutes = 0 },
		{ key = "MythicCrate", name = "Mythic Crate", about = "A rare spirit or better", robux = 49, id = 3753938928, cash = 0, boostMinutes = 0, crate = "Mythic" },
		{ key = "Spin1", name = "1 Extra Spin", about = "One more turn of the Lantern Wheel", robux = 9, id = 3753939166, cash = 0, boostMinutes = 0, spins = 1 },
		{ key = "Spin5", name = "5 Extra Spins", about = "Five more turns of the Lantern Wheel", robux = 35, id = 3753939424, cash = 0, boostMinutes = 0, spins = 5 },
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

-- The next upgrade to offer for a line, or nil if they own the last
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
	local number = tonumber(string.match(id, "^endless_(%d+)$"))
	return if number and number >= 1 and number < 1e9 then Items.endless(number) else nil
end

-- Past the last aura on the list there's always one more, for every 10,000 aura you
-- earn. They're made from their number: src/client/Endless.luau draws them.
Items.EndlessFrom, Items.EndlessStep = 50000, 10000

local FIRST = { "Drifting", "Rising", "Burning", "Silent", "Golden", "Broken", "Sleeping", "Hidden", "Howling", "Gentle", "Endless", "Falling", "Woven" }
local SECOND = { "Tide", "Lotus", "Storm", "Lantern", "Feather", "Oath", "Garden", "Mirror", "Comet", "Bell", "River", "Thorn", "Crown", "Ember", "Mist", "Arrow", "Dream" }

-- How many you've reached
function Items.reached(aura: number): number
	return math.max(0, (aura - Items.EndlessFrom) // Items.EndlessStep)
end

function Items.endless(number: number): Item
	local name = `{FIRST[number % #FIRST + 1]} {SECOND[number % #SECOND + 1]}`
	return {
		id = `endless_{number}`,
		kind = "Style",
		name = if number > #FIRST * #SECOND then `{name} {number}` else name,
		price = 0,
		color = Color3.fromHSV(number * 0.618 % 1, 0.45 + number % 3 * 0.15, 1), -- never close to the last few
		look = `Endless{number}`,
		aura = Items.EndlessFrom + Items.EndlessStep * number,
	}
end

return Items
