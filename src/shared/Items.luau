--!strict
-- Everything players can get. Cash items cost Ryo won in battles. Players see
-- "Ryo"; the code calls it cash.
-- Robux items need an id from create.roblox.com. An id of 0 keeps the item
-- hidden from players until it is set up (see LAUNCH.md).
export type Item = { id: string, kind: "Style" | "Title", name: string, price: number, color: Color3 }
export type Pass = { key: string, name: string, about: string, robux: number, id: number }
export type Product = { key: string, name: string, about: string, robux: number, id: number, cash: number, boostMinutes: number }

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
		{ key = "DoubleStrength", name = "2x Strength", about = "Double strength forever", robux = 99, id = 0 },
		{ key = "DoubleStamina", name = "2x Stamina", about = "Double stamina forever", robux = 99, id = 0 },
		{ key = "DoubleAura", name = "2x Aura", about = "Double aura forever", robux = 179, id = 0 },
		{ key = "AutoTrain", name = "Auto Train", about = "Pops the gym bubbles for you", robux = 79, id = 0 },
		{ key = "PetNova", name = "Nova Spirit", about = "Star spirit pet, +30% training", robux = 79, id = 0 },
	} :: { Pass },

	Products = {
		{ key = "Boost", name = "2x Everything", about = "Double all training for 15 min", robux = 19, id = 0, cash = 0, boostMinutes = 15 },
		{ key = "CashSmall", name = "500 Ryo", about = "For the item shop", robux = 9, id = 0, cash = 500, boostMinutes = 0 },
		{ key = "CashBig", name = "2,500 Ryo", about = "For the item shop", robux = 39, id = 0, cash = 2500, boostMinutes = 0 },
	} :: { Product },
}

function Items.find(id: string): Item?
	for _, item in Items.Cash do
		if item.id == id then
			return item
		end
	end
	return nil
end

return Items
