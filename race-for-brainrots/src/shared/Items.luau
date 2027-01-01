--!strict
-- Everything sold for Robux. Create each one on the Creator Dashboard, then put
-- its number here. Anything with id 0 shows in the
-- game but says it isn't on sale yet, so fill them in before the game goes public.
-- robux is the planned price, shown until the item has a number. After that Roblox's own price shows.
return {
	Passes = {
		money = { id = 2135802298, name = "2x Money", about = "Double money, forever", robux = 149, badge = "x2", icon = "cash1", color = Color3.fromRGB(30, 104, 206) },
		speed = { id = 2135333587, name = "Turbo Shoes", about = "15% faster, forever", robux = 99, badge = "+15%", icon = "shoe", color = Color3.fromRGB(128, 48, 206) },
		bag = { id = 2135473131, name = "Giant Backpack", about = "Carry 2 more, forever", robux = 99, badge = "+2", icon = "backpack", color = Color3.fromRGB(206, 142, 22) },
		vip = { id = 2135123981, name = "V.I.P", about = "Hide in the V.I.P rooms", robux = 149, badge = "V.I.P", icon = "crown", color = Color3.fromRGB(206, 142, 22) },
	},
	Products = {
		-- Better chances for rare eggs in races. What they do to the chances is in the Luck window, before the buy button.
		luck2 = {id=3757396908, random=true, name="2x Luck", about="15 minutes of race luck", robux=119, icon="shell_star", luck=2, duration=900},
		luck4 = {id=3757397048, random=true, name="4x Luck", about="15 min. Turns your 2x into 4x!", robux=179, icon="shell_diamond", luck=4, duration=900},
		-- Only this many exist, in all servers together (see src/server/Limited.luau)
		limited = { id = 3756446458, name = "Cristallino Supremo", about = "Only 10 ever! $300M/s", robux = 199, kind = "supremo", stock = 10, badge = "1/10", icon = "supremo", color = Color3.fromRGB(150, 50, 200) },
		-- A paid random item: only sold to players Roblox allows it for, with the odds next to the wheel
		spin = { id = 3756446658, name = "Wheel Spin", about = "One more spin", robux = 25, random = true, spins = 1, badge = "+1", icon = "wheel", color = Color3.fromRGB(236, 84, 180) },
		block = { id = 3756447142, name = "Lucky Block", about = "A random brainrot", robux = 49, random = true, block = true, badge = "?", icon = "luckyblock", color = Color3.fromRGB(34, 150, 44) },
		-- The Jingle Egg (Eggs.luau has who is in it). Paid random items too: the odds are in its window.
		eggs1 = { id = 3756447468, name = "1 Jingle Egg", about = "1 random animal", robux = 59, random = true, eggs = 1, icon = "jingleegg", color = Color3.fromRGB(106, 34, 196) },
		eggs3 = { id = 3756448206, name = "3 Jingle Eggs", about = "3 random animals", robux = 149, random = true, eggs = 3, icon = "jingleegg", color = Color3.fromRGB(106, 34, 196) },
		eggs10 = { id = 3756448502, name = "10 Jingle Eggs", about = "10 random animals", robux = 479, random = true, eggs = 10, icon = "jingleegg", color = Color3.fromRGB(106, 34, 196) },
		eggs50 = { id = 3756448744, name = "50 Jingle Eggs", about = "50 random animals", robux = 2099, random = true, eggs = 50, icon = "jingleegg", color = Color3.fromRGB(106, 34, 196) },
		juice = { id = 3756449188, name = "Huss Juice", about = "1.5x speed, 10 min", robux = 49, boosts = { "juice" }, badge = "x1.5", icon = "juice", color = Color3.fromRGB(30, 104, 206) },
		helmet = { id = 3756449526, name = "Bonk Helmet", about = "Survive 3 bonks", robux = 59, helmets = 3, badge = "x3", icon = "helmet", color = Color3.fromRGB(128, 48, 206) },
		-- Also what a player gets for watching an ad (src/server/Ads.luau). Roblox wants the shop to sell it too.
		helm = { id = 0, name = "5-Minute Helmet", about = "No bonk takes your eggs, 5 min", robux = 29, boosts = { "helm" }, seconds = 300, badge = "5m", icon = "helmet", color = Color3.fromRGB(128, 48, 206) },
		bat = { id = 3756449813, name = "Golden Bat", about = "2x money and hits farther, 10 min", robux = 49, boosts = { "bat" }, badge = "x2", icon = "bat", color = Color3.fromRGB(206, 142, 22) },
		pack = { id = 3756450255, name = "Huss Pack", about = "All 3, cheaper", robux = 119, boosts = { "juice", "bat" }, helmets = 3, badge = "3 in 1", icon = "pack", color = Color3.fromRGB(200, 34, 34) },
		-- Fills today's item shop up again. The same things at the same prices, so nothing about it is random.
		restock = { id = 3756450510, name = "Restock", about = "Fill up the item shop", robux = 49, restock = true, badge = "NEW", icon = "bat", color = Color3.fromRGB(206, 142, 22) },
		cash = { id = 3756450840, name = "Money Truck", about = "30 min of money, now", robux = 39, badge = "30m", icon = "truck", color = Color3.fromRGB(200, 34, 34) },
		speed10 = { id = 3756451512, name = "Speed Boost", about = "2,000 or 20% more speed, for good", robux = 179, which = "speed", badge = "+2K", icon = "shoe", color = Color3.fromRGB(30, 104, 206) },
		strength10 = { id = 3756451891, name = "Strength Boost", about = "2,000 or 20% more strength, for good", robux = 179, which = "strength", badge = "+2K", icon = "dumbbell", color = Color3.fromRGB(200, 34, 34) },
	},
	-- Boosts only count down while you're in the game. Buying one again adds more time.
	BoostSeconds = 600,
	BoostNames = { luck2="2x Luck", luck4="4x Luck", juice = "Huss Juice", bat = "Golden Bat", helm = "Bonk Helmet" } :: { [string]: string },
	JuiceTimes = 1.5,
	BatTimes = 2,
	SpeedTimes = 1.15,
	ExtraBag = 2,
	TruckMinutes = 30,
	TruckLeast = 200000, -- so a new player still gets something worth buying
}
