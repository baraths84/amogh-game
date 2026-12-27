--!strict
-- The element you pick changes how your blasts look and adds one small extra.
-- They are meant to be equally strong, so the choice is about style.
export type Element = { id: string, name: string, icon: string, color: Color3, about: string }

local Elements = {}

Elements.List = {
	{ id = "fire", name = "FIRE", icon = "Flame", color = Color3.fromRGB(255, 122, 50), about = "Hits keep burning for a moment" },
	{ id = "water", name = "WATER", icon = "Drop", color = Color3.fromRGB(80, 160, 255), about = "Hits heal you a little" },
	{ id = "wind", name = "WIND", icon = "Swirl", color = Color3.fromRGB(150, 240, 200), about = "Your burst charges faster" },
	{ id = "lightning", name = "LIGHTNING", icon = "Bolt", color = Color3.fromRGB(190, 140, 255), about = "Every 5th hit does double damage" },
} :: { Element }

Elements.Burn = 0.15 -- share of the hit, a second later
Elements.Heal = 0.15 -- share of the damage you do
Elements.Charge = 1.3
Elements.BigHit = 5 -- every how many hits

function Elements.find(id: string): Element?
	for _, element in Elements.List do
		if element.id == id then
			return element
		end
	end
	return nil
end

return Elements
