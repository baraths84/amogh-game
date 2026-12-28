--!strict
-- Every number that decides how the game plays. Change them here, nowhere else.
local Config = {
	-- The race
	RaceSeconds = 120, -- a race always lasts exactly this long
	LineUpSeconds = 2.5, -- a look at everyone on the line, with the Husatron waiting behind them...
	CountdownSeconds = 3, -- ...then 3, 2, 1. The clock starts after both
	StartD = 18, -- studs past the entrance where everyone lines up
	Lanes = { 10, -10, 20, -20, 30 }, -- where the bots stand. You get the middle.
	StudsPerMeter = 4,
	TrackMeters = 1600,
	TrackHalfWidth = 38, -- studs from the middle to the edge you can run on
	Bots = 5,
	PickupEveryMeters = 5, -- one brainrot about this often
	PickupReturns = 14, -- seconds until something new appears where one was taken
	GrabReach = 10, -- studs
	HoldSeconds = { 0.35, 0.45, 0.55, 0.7, 0.85, 1 }, -- how long you hold E, from Common to Fantastic
	HoldSlows = 0.3, -- your speed while you hold it
	-- First one back through the entrance with at least one brainrot gets this
	HomeBonus = 50,
	BotsHome = { from = 32, to = 62, share = 0.5 }, -- seconds until a bot turns back, and how many of them do
	RacerPrize = { 1, 0.6, 0.4, 0.25, 0.15, 0.1 }, -- share of the prize for 1st, 2nd, 3rd...

	-- Running
	BaseSpeed = 20, -- studs a second with no upgrades
	SpeedPerLevel = 1,
	-- Speed has no maximum. Up to EasySpeed every point is a stud a second. After that
	-- each point adds less to how fast you really run, never quite reaching TopSpeed,
	-- because nobody could steer around a fence any faster.
	EasySpeed = 80,
	TopSpeed = 130,
	MinSpeedShare = 0.35, -- never slower than this, however much you carry
	-- The HUSS: a quick burst sideways, or forward if you run straight
	DashStuds = 28,
	DashSeconds = 0.2,
	DashWait = 2,
	-- What you hear on every huss. Until there is a recording, Roblox's computer voice
	-- says it. To use your own: upload the sound to Roblox and put its number in recording.
	HussVoice = { recording = 0, say = "huss, huss, huss!", voice = "5", pitch = 2, speed = 1.6 },
	BoostTimes = 1.5, -- speed on a boost pad
	BoostSeconds = 1.6,
	SlowTimes = 0.6, -- speed in mud, sand and lava

	-- The Husatron. Its speed depends on how far you have run.
	Husatron = {
		Bands = {
			{ from = 0, speed = 14, name = "SLOW" },
			{ from = 100, speed = 19.5, name = "NORMAL" },
			{ from = 250, speed = 26, name = "FAST" },
			{ from = 500, speed = 33, name = "VERY FAST" },
			{ from = 750, speed = 41, name = "EXTREMELY FAST" },
			{ from = 1000, speed = 50, name = "NIGHTMARE" },
			{ from = 1300, speed = 57, name = "NIGHTMARE" },
		},
		KeepsUpFrom = 75, -- if you run faster than this, he gets faster by the same share
		StartBehind = 32, -- studs outside the entrance, where he waits
		Sleeps = 4, -- seconds before he sets off
		CatchReach = 8,
		CatchUpGap = 200, -- farther behind than this, it runs a bit faster...
		CatchUpTimes = 1.3,
		LeapGap = 420, -- ...and farther than this, it jumps
		LandBehind = 90,
		LeapSeconds = 1.3,
		DanceSeconds = 2.6, -- how long it celebrates a catch
		SafeSeconds = 5.5, -- how long after a catch you can't be caught
		FlingMin = 30, -- meters you're thrown back
		FlingMax = 80,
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
	BaseTiers = {
		{ name = "Gray Base", bonus = 1, price = 0 },
		{ name = "Brick Base", bonus = 1.25, price = 5e3 },
		{ name = "Candy Base", bonus = 1.6, price = 6e5 },
		{ name = "Gold Base", bonus = 2, price = 12e7 },
		{ name = "Cosmic Base", bonus = 3, price = 25e9 },
	},
	MaxItems = 120, -- brainrots one player can own...
	SpareItems = 60, -- ...or this many more than there are slots, if that is more
	SellSeconds = 60, -- selling pays this many seconds of income
	OfflineHours = 2,
	OfflineShare = 0.5,

	-- Upgrades: price = first * growth ^ level. Without a max they go on forever.
	Upgrades = {
		speed = { first = 15, growth = 1.507 },
		strength = { first = 60, growth = 2.45 },
		backpack = { max = 2, first = 500, growth = 13 },
	},
	StartBackpack = 3,

	Rebirth = {
		first = 2e5,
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

return Config
