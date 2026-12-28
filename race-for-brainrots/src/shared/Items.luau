--!strict
-- Everything sold for Robux. Create each one on the Creator Dashboard, then put
-- its number here. Anything with id 0 stays hidden in the game.
return {
	Passes = {
		money = { id = 0, name = "2x Money", about = "All your brainrots earn double, forever" },
		speed = { id = 0, name = "Turbo Shoes", about = "Run 15% faster, forever" },
		bag = { id = 0, name = "Giant Backpack", about = "Carry 2 more brainrots, forever" },
	},
	Products = {
		cash = { id = 0, name = "Money Truck", about = "30 minutes of your base's income, right now" },
	},
	SpeedTimes = 1.15,
	ExtraBag = 2,
	TruckMinutes = 30,
	TruckLeast = 1000, -- so a new player still gets something worth buying
}
