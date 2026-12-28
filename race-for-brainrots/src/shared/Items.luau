--!strict
-- Everything sold for Robux. Create each one on the Creator Dashboard, then put
-- its number here. Anything with id 0 shows in the
-- game but says it isn't on sale yet, so fill them in before the game goes public.
-- robux is the planned price, shown until the item has a number. After that Roblox's own price shows.
return {
	Passes = {
		money = { id = 0, name = "2x Money", about = "All your brainrots earn double, forever", robux = 149, badge = "x2", icon = "cash", color = Color3.fromRGB(30, 104, 206) },
		speed = { id = 0, name = "Turbo Shoes", about = "Run 15% faster, forever", robux = 99, badge = "+15%", icon = "shoe", color = Color3.fromRGB(128, 48, 206) },
		bag = { id = 0, name = "Giant Backpack", about = "Carry 2 more brainrots, forever", robux = 99, badge = "+2", icon = "backpack", color = Color3.fromRGB(206, 142, 22) },
		vip = { id = 0, name = "V.I.P", about = "Enter the V.I.P rooms: the Husatron chases someone else for 10 seconds", robux = 149, badge = "V.I.P", icon = "vip", color = Color3.fromRGB(206, 142, 22) },
	},
	Products = {
		-- Only this many exist, in all servers together (see src/server/Limited.luau)
		limited = { id = 0, name = "Cristallino Supremo", about = "Only 10 will ever exist. $1.5M a second!", robux = 199, kind = "supremo", stock = 10, badge = "1/10", icon = "supremo", color = Color3.fromRGB(150, 50, 200) },
		-- A paid random item: only sold to players Roblox allows it for, with the odds next to the wheel
		spin = { id = 0, name = "Wheel Spin", about = "One more spin of the wheel", robux = 25, random = true, spins = 1, badge = "+1", icon = "wheely", color = Color3.fromRGB(236, 84, 180) },
		block = { id = 0, name = "Lucky Block", about = "A random brainrot. See the odds!", robux = 49, random = true, block = true, badge = "?", icon = "block_candy", color = Color3.fromRGB(190, 90, 230) },
		juice = { id = 0, name = "Huss Juice", about = "Run 1.5x faster for 10 minutes", robux = 49, boosts = { "juice" }, badge = "x1.5", icon = "juice", color = Color3.fromRGB(30, 104, 206) },
		helmet = { id = 0, name = "Bonk Helmet", about = "Keep your brainrots through 3 bonks", robux = 59, helmets = 3, badge = "x3", icon = "helmet", color = Color3.fromRGB(128, 48, 206) },
		bat = { id = 0, name = "Golden Bat", about = "2x money for 10 minutes", robux = 49, boosts = { "bat" }, badge = "x2", icon = "bonkbat", color = Color3.fromRGB(206, 142, 22) },
		pack = { id = 0, name = "Huss Pack", about = "All three together, for less", robux = 119, boosts = { "juice", "bat" }, helmets = 3, badge = "3 in 1", icon = "husspack", color = Color3.fromRGB(200, 34, 34) },
		cash = { id = 0, name = "Money Truck", about = "30 minutes of money, right now", robux = 39, badge = "30m", icon = "truck", color = Color3.fromRGB(200, 34, 34) },
		speed10 = { id = 0, name = "+10 Speed", about = "10 speed levels, kept after a rebirth", robux = 179, which = "speed", badge = "+10", icon = "shoe", color = Color3.fromRGB(30, 104, 206) },
		strength10 = { id = 0, name = "+10 Strength", about = "10 strength levels, kept after a rebirth", robux = 179, which = "strength", badge = "+10", icon = "dumbbell", color = Color3.fromRGB(200, 34, 34) },
	},
	-- Boosts only count down while you're in the game. Buying one again adds more time.
	BoostSeconds = 600,
	BoostNames = { juice = "Huss Juice", bat = "Golden Bat" } :: { [string]: string },
	JuiceTimes = 1.5,
	BatTimes = 2,
	SpeedTimes = 1.15,
	ExtraBag = 2,
	TruckMinutes = 30,
	TruckLeast = 1000, -- so a new player still gets something worth buying
}
