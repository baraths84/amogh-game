--!strict
-- Every number that decides how the game plays. Change them here, nowhere else.
local Config = {
	GameName = "HUSS VALLEY FOR BRAINROTS", -- on the sign over the way out (scripts/plaza.py reads it from here)
	-- The race
	PageBonus = 0.02, -- more money for every valley whose brainrots you found all of, forever
	AtHome = 0.7, -- how often a brainrot you find is one that lives in that valley
	RaceSeconds = 240, -- a race always lasts exactly this long
	LineUpSeconds = 2.5, -- a look at everyone on the line, with the Husatron waiting behind them...
	CountdownSeconds = 3, -- ...then 3, 2, 1. The clock starts after both
	StartD = 18, -- studs past the entrance where everyone lines up
	Lanes = { 10, -10, 20, -20, 30 }, -- where the bots stand. You get the middle.
	-- What a new player sees, once. The big egg falls first, at their base. After the first race,
	-- once their brainrot is in the base: the rarest brainrot over their head, and the 7-day prizes.
	Version = "FILE 19", -- shown in the TEST menu
	-- egg, and then their first race. Back home: money and a first speed level, meteors that make
	-- their new brainrot better, Don Voltino's free aura, a short look at a far valley (that's
	-- the second race), the best brainrot there is, their basketball court, and the 7-day prizes.
	Opening = { "egg", "aura", "storm", "glance", "dream", "speed", "court", "bye", "prizes" },
	-- For "Good job! You're on your own now!" at the end of it. Put the number of a sound or a picture
	-- here, and it plays or shows there. 0 is none: then you hear the game's own fanfare.
	GoodbyeSound = 0,
	GoodbyePicture = 0,
	Creators = {} :: { number }, -- user ids that may use the creator panel, besides whoever owns the game on Roblox
	MostGiven = 1e6, -- the panel never lifts a speed or strength level over this, the most that is saved
	OpeningWait = 2.5, -- seconds before it begins
	-- Look: seconds to look at what came out of the egg
	Egg = { Kind = "jester", Look = 4.5 },
	-- A player's very first race: short, with a nice brainrot close to the start that only they can
	-- take. The Husatron jumps in right after GO. Just before he hits, everything is in slow motion
	-- until they huss him away. They always get home with a brainrot.
	First = {
		seconds = 30, kind = "star", at = 185, storm = "cosmic",
		comes = 0.8, lands = 95, rush = 34, -- seconds after GO, studs in front of them, studs a second
		slowAt = 30, -- studs between them when the slow motion starts
		slow = 0.1, waits = 8, -- how slow, and after how many seconds they huss by themselves
		fly = 330, -- studs he flies
	},
	-- Their second race starts like any other. After `runs` seconds everyone in it is teleported
	-- to a valley far away, for `seconds`. Nothing from there can be kept.
	Glance = { runs = 3.5, seconds = 10, wait = 2.2, meters = 620, kind = "king", ahead = 230, comes = 1.2, hits = 5 }, -- ahead: studs to the brainrot. Seconds until the Husatron comes, and until he hits
	-- Now and then one that is really rare turns up in the farthest valley they can get into, and
	-- the whole screen says so. least: the first valley for it.
	Surprises = {
		{ rarity = "Fantastic", chance = 1 / 50, least = 18 },
		{ rarity = "Secret", chance = 1 / 30, least = 11 },
	},
	StudsPerMeter = 8,
	TrackMeters = 2700,
	PickupLasts = { 25, 60 }, -- seconds until one on the track leaves and another takes its place
	VipSeconds = 10, -- how long the Husatron leaves you alone after a V.I.P room. Each room works once a race.
	TrackHalfWidth = 60, -- studs from the middle to the edge you can run on
	Bots = 5,
	PickupEveryMeters = 3, -- one brainrot about this often
	PickupReturns = 14, -- seconds until something new appears where one was taken
	GrabReach = 10, -- studs
	HoldSeconds = { 0.35, 0.45, 0.55, 0.7, 0.85, 1 }, -- how long you hold E, from Common to Fantastic
	HoldSlows = 0.3, -- your speed while you hold it
	-- First one back through the entrance with at least one brainrot gets this
	HomeBonus = 10000,
	BotsHome = { from = 48, to = 95, share = 0.5 }, -- seconds until a bot turns back, and how many of them do
	RacerPrize = { 1, 0.6, 0.4, 0.25, 0.15, 0.1 }, -- share of the prize for 1st, 2nd, 3rd...

	-- Running
	-- THE BIG NUMBERS. Speed and strength on the screen are 200 for every point of what the game
	-- calculates with, so 5,000 speed is 45 points. Money is 200 times what it was before file 17:
	-- MoneyScale is only there to bring older saves along.
	ShownTimes = 200,
	ShownLeast = 100, -- what a new player sees
	MoneyScale = 200,
	BaseSpeed = 20, -- the points with no upgrades, and studs a second
	-- The speed number has no maximum. The first levels add 1 each, later ones add more
	-- and more: SpeedCurve is how gently that grows (bigger is gentler).
	SpeedFlat = 10,
	SpeedCurve = 40,
	-- The number climbs into the thousands, your legs don't: you run
	-- BaseSpeed * (number / BaseSpeed) ^ RunPower studs a second. From EasySpeed on it adds less,
	-- never quite reaching TopSpeed, because nobody could steer around a fence any faster.
	RunPower = 0.3,
	EarlyLegs = 0.15, -- the first upgrades give this much on top, so each one can be felt
	EarlyOver = 10, -- how many speed numbers that takes
	EasySpeed = 80,
	TopSpeed = 130,
	MinSpeedShare = 0.35, -- never slower than this, however much you carry
	-- SPRINT, on Shift: everyone has it. In a race it lasts a moment and then has to
	-- recharge. In the safe zone you can hold it as long as you like.
	Sprint = { times = 1.25, seconds = 2, wait = 4, home = 1.6 },
	-- THE HUSS, on Q: a burst sideways (or forward if you run straight), and then you run
	-- a lot faster for a while. Beginners have one per race. The huss trainer gives more.
	DashStuds = 28,
	DashSeconds = 0.2,
	Huss = {
		times = 1.7, seconds = 2, husses = 1,
		most = 20, -- the highest huss level
		longer = 0.2, -- seconds more for each level
		moreEvery = 4, -- one more huss per race every so many levels
		first = 15, growth = 1.5, -- seconds of training for level 1, and how much more each next one takes
	},
	-- The huss trainer is the basketball court in front of your base. Every upgrade makes it train
	-- faster and look cooler.
	Trainer = { first = 30000, growth = 12, most = 10, faster = 1.8 },
	-- The purple x2 button on the court. In seconds: how long until it first comes, how long between
	-- two of them, how long it stays, and how long your huss then trains twice as fast.
	Double = { first = 3, every = 7, shows = 4, seconds = 8 },
	-- The Fuse Machine: three brainrots become one, and nobody knows which. It costs so many seconds
	-- of what the BETTER one earns. chance: out of 100. times: it earns more than this many times all
	-- three together, and with worse it earns no more than that.
	Fuse = { needs = 3, seconds = 90, ways = {
		{ name = "WORSE", chance = 50, times = 0.5, worse = true },
		{ name = "BETTER", chance = 30, times = 1, worse = false },
		{ name = "GREAT", chance = 16, times = 2, worse = false },
		{ name = "JACKPOT", chance = 4, times = 5, worse = false },
	} },
	-- You only get into a valley with the speed on its sign, or a little less. less: that much.
	-- new: this many valleys you have never been in open at a time, so nobody buys a way to the end.
	-- op: from this valley on it's opLess and opNew. share: never more than this part of what the sign says.
	Gate = { on = true, less = 2000, op = 10, opLess = 5000, share = 0.4, new = 3, opNew = 1 },
	Boost = { least = 2000, share = 0.2 }, -- what a Speed or Strength Boost gives: this much, or this part of what you have
	Winter = true, -- snow along the track and Christmas on the bases. false takes both away
	-- What a game on the court pays: up to so many seconds of the most money you've ever made a
	-- second, for the points in GamePar or more. Only a few times a day, or it would be better
	-- than racing. A new best also gives one huss extra in your next race.
	GamePay = { seconds = 60, least = 12000, aDay = 10, wait = 8 },
	GamePar = { bats = 15, row = 3, snake = 20, memory = 24, whack = 30 },
	GiftAfter = 170, -- seconds until a new player gets a free lucky block, once
	Games = { "bats", "row", "snake", "memory", "whack" }, -- what you can play on it, see Client > Arcade
	-- Leveling up a brainrot: each level multiplies what it earns. The first one costs this
	-- many seconds of its income, and the price climbs faster than what it earns.
	-- slow: leveling up the ones that earn far more than all others costs so many times more.
	Level = { times = 1.5, first = 120, growth = 3, slow = 30 },

	-- THE HUSS SOUND: the number of the one Barath uploaded to Roblox. To change it, put another here.
	HussSound = 102579593338204,
	HussSeconds = 1.87, -- it stops here, before the next huss can start
	-- Free ones from Roblox's Creator Store. The first is used if HussSound can't load, and
	-- the TEST button in Studio plays them one by one.
	HussChoices = { -- all by Pro Sound Effects, Roblox's sound partner
		{ id = 9116428910, name = "short vocal hiss" },
		{ id = 9116428382, name = "longer vocal hiss" },
		{ id = 9117019672, name = "blowing out air" },
		{ id = 9119304514, name = "funny ah-choo" },
		{ id = 9116405618, name = "breathy poof" },
	},
	-- THE BAT, on a click or F: from the third race on, everyone can hit the other racers. They
	-- tumble away and drop what they carry. Now and then one of them swings back: you see the bat go
	-- up first, and if it hits you drop one brainrot, right there.
	Bat = {
		Reach = 13, Wait = 1.1, GoldReach = 18, GoldWait = 0.7, GiantReach = 30, -- studs, and seconds between swings
		Drops = 4, DropLasts = 14, -- the most that one hit leaves on the ground, and for how long
		Meters = { 5, 9 }, -- how far they fly
		SafeSeconds = 4, -- before the same one can be hit again
		BackFirst = 20, BackWait = 22, BackMost = 4, BackReach = 11, BackChance = 0.45, -- chance in each second that one is next to you
		Warns = 0.75,
	},
	-- POWER-UPS: glowing things to run through
	Powers = {
		ById = {} :: { [string]: { id: string, name: string, about: string, seconds: number, color: Color3 } },
		Every = 40, EveryParty = 14, Reach = 8, Returns = 25,
		Pull = 20, PullEach = 0.3, -- the magnet: studs, and seconds between two brainrots
		List = {
			{ id = "turbo", name = "TURBO", about = "Run super fast!", seconds = 5, color = Color3.fromRGB(255, 146, 44) },
			{ id = "shield", name = "SHIELD", about = "Blocks one hit!", seconds = 20, color = Color3.fromRGB(70, 175, 255) },
			{ id = "magnet", name = "MAGNET", about = "Brainrots fly to you!", seconds = 7, color = Color3.fromRGB(236, 62, 86) },
			{ id = "giant", name = "GIANT BAT", about = "Bonk everyone!", seconds = 12, color = Color3.fromRGB(150, 220, 70) },
		},
	},
	-- SPECIAL RACES, from the fifth race on
	Special = {
		ById = {} :: { [string]: { id: string, name: string, about: string, color: Color3 } },
		chance = 0.2, from = 4,
		Golden = 0.25, GoldenPrize = 2, -- how many brainrots are golden, and the prizes
		MoonGravity = 62, MoonJump = 20,
		List = {
			{ id = "golden", name = "GOLDEN RACE", about = "Golden brainrots everywhere, and 2x prizes!", color = Color3.fromRGB(255, 205, 50) },
			{ id = "moon", name = "MOON RACE", about = "Everyone jumps super high!", color = Color3.fromRGB(170, 160, 255) },
			{ id = "power", name = "POWER PARTY", about = "Power-ups everywhere!", color = Color3.fromRGB(255, 130, 200) },
		},
	},
	JumpSeconds = { 0.8, 1.35 }, -- how long the pads before a road keep you in the air
	BoostTimes = 1.5, -- speed on a boost pad
	BoostSeconds = 1.6,
	SlowTimes = 0.6, -- speed in mud, sand and lava

	-- The Husatron. Its speed depends on how far you have run.
	Husatron = {
		Bands = {
			{ from = 0, speed = 14, name = "SLOW" },
			{ from = 100, speed = 16, name = "SLOW" },
			{ from = 200, speed = 18.8, name = "NORMAL" },
			{ from = 300, speed = 20.7, name = "NORMAL" },
			{ from = 400, speed = 23.4, name = "NORMAL" },
			{ from = 500, speed = 26, name = "FAST" },
			{ from = 600, speed = 28.5, name = "FAST" },
			{ from = 800, speed = 32.7, name = "FAST" },
			{ from = 1000, speed = 37.7, name = "VERY FAST" },
			{ from = 1200, speed = 43.4, name = "VERY FAST" },
			{ from = 1400, speed = 48.9, name = "EXTREMELY FAST" },
			{ from = 1600, speed = 55, name = "EXTREMELY FAST" },
			{ from = 1800, speed = 62.8, name = "EXTREMELY FAST" },
			{ from = 2000, speed = 70.1, name = "NIGHTMARE" },
			{ from = 2200, speed = 76, name = "NIGHTMARE" },
			{ from = 2400, speed = 81.2, name = "NIGHTMARE" },
			{ from = 2600, speed = 84.9, name = "NIGHTMARE" },
		},
		-- Too slow for a valley (from the second on)? Then he is faster than you: 0.97 times your
		-- legs, and TooSlow more for every part of the recommended speed that you're missing.
		TooSlow = 1.7,
		KeepsUpFrom = 105, -- if you run faster than this, he gets faster by the same share
		StartBehind = 32, -- studs outside the entrance, where he waits
		Sleeps = 4, -- seconds before he sets off
		CatchReach = 8,
		CatchUpGap = 200, -- farther behind than this, it runs a bit faster...
		CatchUpTimes = 1.3,
		LeapGap = 420, -- ...and farther than this, it jumps
		LandBehind = 90,
		LeapSeconds = 1.3,
		FlySeconds = 1.8, -- how long he flies when someone husses him in their first race
		-- A huss this near (studs) sends him flying back so far. Less where you're too slow for the valley.
		HussReach = 45, HussFly = 150, HussLeast = 50,
		-- A close call: he was this near, and you got away this far. It pays this part of a first
		-- prize, so often in one race, with so many seconds in between.
		CloseReach = 15, CloseGone = 45, ClosePay = 0.1, CloseMost = 3, CloseWait = 10,
		TripSeconds = 2.8, -- how long he lies there when he misses in someone's first race
		DanceSeconds = 2.6, -- how long it celebrates a catch
		SafeSeconds = 3.9, -- how long after a catch you can't be caught: until he has landed behind you
		FlingMin = 22, -- meters you're thrown back
		FlingMax = 60,
		FlingSeconds = 1.5,
		Takes = math.huge, -- brainrots lost per catch, newest first. math.huge is all of them
		Calls = { "TUNG!", "TUNG TUNG!", "TUNG TUNG TUNG!" }, -- what he shouts
	},

	-- Your base. Floor 1 has 10 slots, all open from the start. Rebirth 1 opens floor 2
	-- with one side of 5; the next three rebirths each open a slot on the side with the
	-- door. Rebirth 5 opens floor 3 the same way, and so on without an end.
	FirstFloorSlots = 10,
	WholeSideSlots = 5,
	DoorSideSlots = 3,
	-- Paid looks for the base. Each one makes everything in it earn more.
	FriendBoost = 0.1, -- 10% more money for each Roblox friend in your server...
	FriendBoostMost = 0.5, -- ...up to this
	MaxItems = 120, -- brainrots one player can own...
	SpareItems = 60, -- ...or this many more than there are slots, if that is more
	SellSeconds = 60, -- selling pays this many seconds of income
	OfflineHours = 2,
	OfflineShare = 0.5,

	-- The first `easy` levels only grow by `early`, so the start goes fast.
	-- Upgrades: price = first * growth ^ level. Without a max they go on forever.
	Upgrades = {
		speed = { first = 12000, early = 1.27, easy = 28, growth = 1.8 },
		strength = { first = 12000, growth = 2.45 },
		backpack = { max = 2, first = 100000, growth = 13 },
	},
	StartBackpack = 3,
	HeavierEach = 0.07, -- brainrots weigh this much more for every valley, so strength never stops helping

	Rebirth = {
		first = 4e7,
		growth = 10, -- each one costs this many times more than the last...
		laterFrom = 8, -- ...and from this many on, it gets very hard
		laterGrowth = 20,
		money = 1.5, -- 1.5x money each time
		speed = 0.03, -- +3% speed each, up to 10
		luck = 0.05, -- +5% better finds each, up to 10
	},

	TradeSlots = 6,
	TradeSeconds = 5, -- both sides must stay ready this long

	Music = { 14145627857, 14145625743, 14145620056, 14145620741, 14145622615, 14145623221 },
	MusicVolume = 0.22,
}

Config.Powers.ById = {}
Config.Special.ById = {}
for _, one in Config.Powers.List do
	Config.Powers.ById[one.id] = one
end
for _, one in Config.Special.List do
	Config.Special.ById[one.id] = one
end

return Config
