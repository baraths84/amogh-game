--!strict
-- Everything sold for Robux. Create each one on the Creator Dashboard, then put
-- its number here. Anything with id 0 shows in the
-- game but says it isn't on sale yet, so fill them in before the game goes public.
return {
	Passes = {
		money = { id = 0, name = "2x Money", about = "All your brainrots earn double, forever" },
		speed = { id = 0, name = "Turbo Shoes", about = "Run 15% faster, forever" },
		bag = { id = 0, name = "Giant Backpack", about = "Carry 2 more brainrots, forever" },
	},
	Products = {
		cash = { id = 0, name = "Money Truck", about = "30 minutes of your base's income, right now" },
		speed10 = { id = 0, name = "+10 Speed", about = "10 speed levels, kept after a rebirth", robux = 179, which = "speed" },
		strength10 = { id = 0, name = "+10 Strength", about = "10 strength levels, kept after a rebirth", robux = 179, which = "strength" },
	},
	SpeedTimes = 1.15,
	ExtraBag = 2,
	TruckMinutes = 30,
	TruckLeast = 1000, -- so a new player still gets something worth buying
}
