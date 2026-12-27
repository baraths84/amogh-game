--!strict
-- Everything players can get. Cash items cost Ryo won in battles. Players see
-- "Ryo"; the code calls it cash.
-- Robux items need an id from create.roblox.com. An id of 0 keeps the item
-- hidden from players until it is set up (see LAUNCH.md).
export type Item = { id: string, kind: "Style" | "Title", name: string, price: number, color: Color3 }
export type Pass = { key: string, name: string, about: string, robux: number, id: number, aura: number? }
export type Product = { key: string, name: string, about: string, robux: number, id: number, cash: number, boostMinutes: number, crate: string? }

local Items = {
	Cash = {
		{ id = "toxic", kind = "Style", name = "Toxic Aura", price = 250, color = Color3.fromRGB(170, 255, 40) },
		{ id = "frost", kind = "Style", name = "Frost Aura", price = 500, color = Color3.fromRGB(150, 235, 255) },
		{ id = "crimson", kind = "Style", name = "Crimson Aura", price = 1000, color = Color3.fromRGB(255, 40, 60) },
		{ id = "shadow", kind = "Style", name = "Shadow Aura", price = 2500, color = Color3.fromRGB(110, 60, 190) },
		{ id = "sunset", kind = "Style", name = "Sunset Aura", price = 6000, color = Color3.fromRGB(255, 110, 120) },
		{ id = "rookie", kind = "Title", name = "ROOKIE", price = 100, color = Color3.fromRGB(190, 200, 215) },
		{ id = "farmer", kind = "Title", name = "AURA FARMER", price = 750, color = Color3.fromRGB(120, 230, 130) },
		{ id = "boss", kind = "Title", name = "FINAL BOSS", price = 3000, color = Color3.fromRGB(255, 90, 90) },
		{ id = "goat", kind = "Title", name = "THE GOAT", price = 10000, color = Color3.fromRGB(255, 215, 70) },
	} :: { Item },

	Passes = {
		{ key = "Vip", name = "VIP", about = "Gold VIP tag and +25% battle Ryo", robux = 149, id = 0 },
		{ key = "DoubleStrength", name = "2x Strength", about = "Double strength forever", robux = 10, id = 0 },
		{ key = "DoubleStamina", name = "2x Stamina", about = "Double stamina forever", robux = 10, id = 0 },
		-- Aura upgrades. Each one replaces the one before it, and only the next is offered.
		{ key = "DoubleAura", name = "2x Aura", about = "2x aura forever. Next: 4x", robux = 5, id = 0, aura = 2 },
		{ key = "Aura4", name = "4x Aura", about = "4x aura forever, instead of 2x", robux = 10, id = 0, aura = 4 },
		{ key = "Aura8", name = "8x Aura", about = "8x aura forever, instead of 4x", robux = 20, id = 0, aura = 8 },
		{ key = "Aura16", name = "16x Aura", about = "16x aura forever, instead of 8x", robux = 40, id = 0, aura = 16 },
		{ key = "AutoTrain", name = "Auto Train", about = "Pops the gym bubbles for you", robux = 79, id = 0 },
		{ key = "PetNova", name = "Nova Spirit", about = "Star spirit pet, +30% training", robux = 79, id = 0 },
	} :: { Pass },

	Products = {
		{ key = "Boost", name = "2x Everything", about = "Double all training for 15 min", robux = 19, id = 0, cash = 0, boostMinutes = 15 },
		{ key = "CashSmall", name = "500 Ryo", about = "For the item shop", robux = 9, id = 0, cash = 500, boostMinutes = 0 },
		{ key = "CashBig", name = "2,500 Ryo", about = "For the item shop", robux = 39, id = 0, cash = 2500, boostMinutes = 0 },
		{ key = "MythicCrate", name = "Mythic Crate", about = "A rare spirit or better", robux = 49, id = 0, cash = 0, boostMinutes = 0, crate = "Mythic" },
	} :: { Product },
}

-- The best aura upgrade someone has, from a way to check for a pass. 1 is none.
function Items.auraBoost(owns: (string) -> boolean): number
	local best = 1
	for _, pass in Items.Passes do
		if pass.aura and owns(pass.key) then
			best = math.max(best, pass.aura)
		end
	end
	return best
end

-- The aura upgrade to offer next, or nil if they have the last one
function Items.nextAura(owns: (string) -> boolean): Pass?
	local best = Items.auraBoost(owns)
	for _, pass in Items.Passes do -- in order
		if pass.aura and pass.aura > best then
			return pass
		end
	end
	return nil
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
