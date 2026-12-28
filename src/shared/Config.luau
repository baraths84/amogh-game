--!strict
-- Every number that changes how the game feels lives here.

-- How meditating looks at each rank
export type Meditation = {
	arms: "Knees" | "Prayer" | "Open",
	hover: number, -- studs off the ground
	rings: number,
	orbs: number,
	lightning: number,
	wings: boolean, -- energy wings and a pillar of light
}
export type AuraTier = { name: string, min: number, color: Color3, rate: number, meditation: Meditation }
export type Arena = { zone: string, name: string, rebirths: number, bonus: number }
-- What a rebirth brings. bonus is how many times more of one thing you earn from
-- then on, pet and style are given to you, and the rest are powers.
export type Perk = { rebirths: number, name: string, how: string, pet: string?, style: string?, bonus: { strength: number?, stamina: number?, aura: number?, ryo: number?, jar: number? }? }

local Config = {
	-- Strength: stand on a gym mat, then pop bubbles before they vanish.
	-- Popping quickly builds a combo, and a combo makes them come faster.
	StrengthPerPop = 2,
	MaxPopsPerSecond = 4, -- the server ignores anything faster
	FastPopSeconds = 0.5, -- popping again this quickly adds 2 to your combo instead of 1
	StrengthComboSeconds = 2.5, -- a combo ends after this long without a pop
	GymIdleSeconds = 20, -- step off the mat after this long without a pop
	Bubbles = {
		most = 4, -- on screen at once
		every = { 0.6, 0.35 }, -- seconds between bubbles, with no combo and with a full one
		life = { 1.8, 1.2 }, -- seconds before a bubble vanishes
	},
	Gold = { every = 8, times = 5 }, -- every eighth bubble is gold, and worth five
	-- Mats in Workspace.Map.Equipment are named after these, plus a number.
	Exercises = {
		Squat = "Squat Rack",
		Bench = "Bench Press",
		Pullup = "Pull-up Bar",
		Curl = "Dumbbells",
		Bag = "Heavy Bag",
	} :: { [string]: string },

	-- Stamina: run laps. Dodging the runners builds a combo.
	StaminaWalking = 3, -- per second
	StaminaSprinting = 4.5, -- per second
	StaminaComboSeconds = 6,
	DodgeStamina = 5, -- for each dodge, and double when a runner went for you

	-- Working out and running always pay 2x, and a full combo pays 3x.
	TrainingBonus = 2,
	ComboBonus = 0.1, -- extra per combo
	MaxCombo = 10,

	-- Aura: stand still anywhere to meditate. Arenas are faster.
	AuraPerSecond = 2,
	MeditateAfter = 1, -- seconds of standing still
	-- While you're away, a spirit jar fills at half the AFK island's speed. It holds
	-- a few hours, and never more than you already have, so nobody skips ahead.
	JarRate = 0.5,
	JarHours = 3,
	BigJarHours = 8, -- with the Bigger Jar pass
	GroupBonus = 0.1, -- more Ryo for members of the group in Items.GroupId
	TradeFee = 100, -- Ryo from each player, for every trade
	JarSmallest = 300, -- it always has room for this much of each
	JarMinutes = 5, -- it stays empty if you were away for less
	-- The AFK island pays strength and stamina too, far slower than training.
	AfkPerSecond = 0.5,
	IdleWarning = 18 * 60, -- Roblox disconnects idle players after 20 minutes

	-- Rebirth: resets strength and stamina, keeps aura and cash.
	RebirthMultiplier = 1.5,
	RebirthBaseNeed = 400, -- strength AND stamina needed the first time
	RebirthNeedGrowth = 1.65, -- a bit faster than the multiplier, so each one takes a little longer

	-- Ultimate Rebirth: a bigger step for people who reach the summit. Rebirths start
	-- again from 0, and it never runs out. Everything you unlocked stays unlocked.
	UltimateAt = 30, -- rebirths for the first one
	UltimateMore = 5, -- and this many more for each one after
	UltimateMultiplier = 5, -- all training, forever, on top of everything else
	UltimateNeed = 3, -- strength and stamina needed grow by this each time

	TradeRebirths = 3, -- for both players


	-- Sprinting
	WalkSpeed = 16,
	SprintSpeed = 26,
	BaseEnergy = 100,
	EnergyDrain = 20, -- per second
	EnergyRegen = 15, -- per second

	AutosaveSeconds = 60,
	-- Flying, once you have enough aura. Every time your aura doubles, flights get longer.
	-- The small islands
	ChestSeconds = 1200,
	ChestCash = 100,
	RingSeconds = 60,
	RingCash = 300,
	RangeSeconds = 20,
	RangeGoal = 12, -- targets for the prize
	RangeCash = 200,
	RangeAgain = 4,
	ScrollCash = 100, -- for each lost scroll, once
	ScrollsCash = 1000, -- for finding them all
	ScrollsKeys = 3,
	BlossomCash = 50, -- for each spirit blossom, once a day
	BellAgain = 6,
	ShrineRest = 3,
	ShrineSeconds = 60,
	ShrineBoost = 1.5,
	ShrineAgain = 600,
	FlyAura = 500,
	FlySeconds = 5,
	FlyGrowth = 1.5,
	FlyMaxSeconds = 20,
	FlyCooldown = 10,
	FlySpeed = 52,
	FlyTop = 125, -- the highest you can go
	FlyReach = 360, -- the farthest from the start

	DoubleJumpAura = 250,

	-- Reaching the top of the Spirit Tree doubles everything you earn for a moment
	TreeSeconds = 5,
	TreeCooldown = 30,

	-- Teleporting between islands
	WarpAura = 1000,
	WarpCooldown = 20,

	-- Diving from the air into a shockwave, as often as you like. Falling from
	-- high up, or landing after a flight, always ends in one too.
	SlamAura = 1500,
	SlamHeight = 7, -- how high up you have to be
	SlamFall = 22, -- a fall this far slams by itself. Higher than any jump
	SlamFull = 45, -- a fall this far makes the biggest one
	SlamRadius = 14,
	SlamPower = 1.5, -- times your blast damage

	-- A copy of you that draws fire while you run faster
	CloneAura = 2500,
	CloneSeconds = 5,
	CloneCooldown = 25,
	CloneSpeed = 40,

	-- Aura forms: a few seconds of extra power
	FormAura = 100,
	FormSeconds = 12,
	FormCooldown = 30,
	FormTraining = 1.5,
	FormDamage = 1.25,

	-- The island bosses, who take turns. See Bosses.luau
	-- Wild spirits: one turns up on an island for a while, and everyone can catch it
	WildFirst = 60, -- seconds after a server starts
	WildEvery = 200,
	WildSeconds = 150,
	WildPets = { "mochi", "kiln", "lily", "pip", "umber", "gust", "saffron", "fizz" }, -- they take turns

	GuardianFirst = 180, -- seconds after a server starts
	GuardianEvery = 360,
	GuardianSeconds = 180, -- how long you have to beat it
	GuardianHealth = 200,
	GuardianHits = 160, -- extra health for each fighter, counted in their own blasts
	GuardianDamage = 0.22, -- share of your health that each hit takes
	GuardianWaveSpeed = 26,
	GuardianReward = 60, -- of each stat
	GuardianCash = 150,
	GuardianKeys = 1,

	-- The Endless Tower: fighters who get stronger on every floor
	TowerSeconds = 90, -- for each floor
	TowerHeal = 0.4, -- of your health, after each floor

	-- The Under (src/server/Under.luau)
	UnderBonus = 9, -- aura for standing still down there
	UnderChestSeconds = 1200, -- before you can open the same chest again
	LanternSeconds = 150, -- how long one burns while you light the rest
	LanternAura = 40,
	HollowSeconds = 240, -- to beat the boss
	UnwriterEvery = 300, -- it comes looking for whoever is down there
	UnwriterWarning = 20,
	UnwriterSeconds = 75, -- then it gives up
	UnwriterCash = 500,
	EchoWait = 26, -- after Suri is free, before the last one wakes
	EchoSeconds = 300,
	UnderRest = 90, -- before the lanterns can be lit again
	HollowCash = 600,
	HollowTraining = 400, -- of each stat

	Gravity = 196.2, -- Roblox's own
	FallHeight = -55, -- fall this far off an island and you go back to the start

	-- Phonk from APM, one of Roblox's music partners, in the Creator Store.
	-- To change the music, put other audio ids here.
	Music = { 14145627857, 14145625743, 14145620056, 14145620741, 14145622615, 14145623221 },
	MusicVolume = 0.25,
	PhonkHit = 0, -- your own sound for popping a bubble. 0 uses the built-in one

	-- The lap runners. These match the loop in scripts/build_map.py.
	Track = { x = 165, z = 0, halfWidth = 62, halfDepth = 37, runners = 12, speed = 14, weave = 5.2 },
	RunnerHitRadius = 2.7,
	RunnerNearRadius = 10,
	-- Once you've found your feet, runners start trying to bump you.
	LungeStamina = 60,
	LungeReach = 9, -- the farthest a runner leaves their line
	LungeNear = 12, -- they start from between here...
	LungeFar = 26, -- ...and here
	LungeWait = 6.5, -- seconds between lunges at you, shorter with a combo
	LungeSoonest = 3,

	-- Where a new player's first fight is: the middle of a row of rocks in the sky
	OpeningRock = Vector3.new(0, 165, -40),
	OpeningGap = 90,

	-- Fighting with aura powers
	BlastSeconds = 0.25,
	BlastRange = 110,
	BurstRadius = 16,
	BurstPower = 2.5, -- times your blast damage
	ShieldSeconds = 1.3,
	ShieldCooldown = 8,

	-- The Brawl Yard: beating a bot trains all three stats, without the 2x
	BrawlReward = 10,
	BrawlBots = 8,

	-- Aura battles for cash
	Modes = { ["1v1"] = 1, ["2v2"] = 2, ["3v3"] = 3 } :: { [string]: number },
	QueueSeconds = 10, -- bots fill empty places after this long
	QueueAlone = 3, -- when nobody else is in the server, there's nobody to wait for
	MatchSeconds = 90,
	WinCash = 100,
	LoseCash = 30,
	KnockoutCash = 15,
	DuelSeconds = 12, -- to answer a challenge
	DuelAgain = 30, -- before you can challenge the same player again
	DuelPaid = 3, -- wins against the same player that pay Ryo, in one server
	DuelReach = 14, -- how near you stand to be offered a duel
	BotMatchCash = 0.6, -- share of the prize when no real players were against you
	Courts = { { x = 37, z = -168 }, { x = 110, z = -168 }, { x = 183, z = -168 } },

	FriendBonus = 0.2, -- per friend in your server
	MaxFriendBonus = 0.6,
	-- Disasters (src/server/Calamity.luau). They land halfway between two Aura Storms
	CalamityFirst = 290, -- seconds after a server starts
	CalamityEvery = 600,
	CalamityWarning = 10,
	CalamitySeconds = 40,
	CalamityWindSpeed = 14, -- you run at 16 or more
	BraveTimes = 1.5, -- times all training, for surviving
	BraveStorm = 2, -- on Storm Friday
	BraveSeconds = 300,
	StormEvery = 600, -- an Aura Storm doubles everyone's aura
	StormSeconds = 60,

	Gifts = { { minutes = 3, cash = 50 }, { minutes = 8, cash = 100 }, { minutes = 15, cash = 175 }, { minutes = 30, cash = 350 } },

	Arenas = {
		{ zone = "Aura", name = "Aura Plaza", rebirths = 0, bonus = 2 },
		{ zone = "Arena1", name = "Sakura Garden", rebirths = 1, bonus = 3 },
		{ zone = "Arena2", name = "Lava Forge", rebirths = 2, bonus = 4 },
		{ zone = "Arena3", name = "Ice Temple", rebirths = 3, bonus = 5 },
		{ zone = "Arena4", name = "Cosmic Void", rebirths = 4, bonus = 7 },
		{ zone = "Arena5", name = "Moon Terrace", rebirths = 7, bonus = 9 },
		{ zone = "Arena6", name = "Dragon's Rest", rebirths = 13, bonus = 12 },
		{ zone = "Arena7", name = "Sky Library", rebirths = 19, bonus = 16 },
		{ zone = "Arena8", name = "Throne of Dawn", rebirths = 25, bonus = 20 },
	} :: { Arena },

	WindRebirths = 6,
	WindSeconds = 3,
	LongFormRebirths = 8,
	GoldRebirths = 10,
	GoldBonus = 1.25,
	CloudRebirths = 12,
	QuickFormRebirths = 15,
	MasterRebirths = 20,
	MasterBonus = 1.25,

	Perks = {
		{ rebirths = 1, name = "Aura Dash", how = "Press Q to dash" },
		{ rebirths = 2, name = "Extra Jump", how = "Jump one more time in the air" },
		{ rebirths = 3, name = "Aura Dragon", how = "A dragon circles you, and you can trade" },
		{ rebirths = 4, name = "Rainbow Aura", how = "Your aura changes color" },
		{ rebirths = 5, name = "Tumble", how = "A pangolin joins you", pet = "tumble" },
		{ rebirths = 6, name = "Second Wind", how = "Every flight lasts 3 seconds longer" },
		{ rebirths = 7, name = "Paper Cranes", how = "An aura of folded cranes", style = "cranes" },
		{ rebirths = 8, name = "Long Form", how = "Your aura form lasts half as long again" },
		{ rebirths = 9, name = "Iron Hands", how = "A quarter more strength, forever", bonus = { strength = 1.25 } },
		{ rebirths = 10, name = "Golden Hands", how = "A quarter more Ryo from everything you do" },
		{ rebirths = 11, name = "Truffle", how = "A dream tapir joins you", pet = "truffle" },
		{ rebirths = 12, name = "Cloud Step", how = "One more jump in the air" },
		{ rebirths = 13, name = "Sleeping Dragon", how = "An aura of old bones that still fly", style = "dragonbone" },
		{ rebirths = 14, name = "Runner's Lungs", how = "A quarter more stamina, forever", bonus = { stamina = 1.25 } },
		{ rebirths = 15, name = "Quick Form", how = "Your aura form comes back twice as fast" },
		{ rebirths = 16, name = "Marble", how = "A snow leopard joins you", pet = "marble" },
		{ rebirths = 17, name = "One Brushstroke", how = "An aura that paints itself", style = "calligraphy" },
		{ rebirths = 18, name = "Deep Pockets", how = "A quarter more Ryo again", bonus = { ryo = 1.25 } },
		{ rebirths = 19, name = "Open Books", how = "An aura of turning pages", style = "pages" },
		{ rebirths = 20, name = "Master's Touch", how = "A quarter more of all training" },
		{ rebirths = 21, name = "Sherbet", how = "A chameleon joins you", pet = "sherbet" },
		{ rebirths = 22, name = "Still Mind", how = "A quarter more aura, forever", bonus = { aura = 1.25 } },
		{ rebirths = 23, name = "Clockwork", how = "An aura of brass gears", style = "clockwork" },
		{ rebirths = 24, name = "Anvil", how = "An iron rhino joins you", pet = "anvil" },
		{ rebirths = 25, name = "Dawn Throne", how = "An aura fit for a king", style = "throne" },
		{ rebirths = 26, name = "Night Shift", how = "Your spirit jar fills for 2 hours longer", bonus = { jar = 2 } },
		{ rebirths = 27, name = "Lotus", how = "A temple elephant joins you", pet = "lotus" },
		{ rebirths = 28, name = "Sword Wheel", how = "An aura of sixteen swords", style = "blades" },
		{ rebirths = 29, name = "Cobble", how = "A crab with a shrine for a shell joins you", pet = "cobble" },
		{ rebirths = 30, name = "The Summit", how = "The mountain aura, and the way to an Ultimate Rebirth", style = "mountain" },
	} :: { Perk },

	-- What each Ultimate Rebirth brings, besides 5x training
	Ultimates = {
		{ rebirths = 1, name = "Phoenix and Genesis", how = "The Phoenix aura, and a kirin joins you", pet = "genesis", style = "phoenix" },
		{ rebirths = 2, name = "Guardian Giant and Paradox", how = "A giant stands behind you, and a two-headed hound beside you", pet = "paradox", style = "colossus" },
		{ rebirths = 3, name = "Black Hole", how = "An aura that bends light", style = "singularity" },
		{ rebirths = 4, name = "Orbit", how = "A star whale joins you", pet = "orbit" },
		{ rebirths = 5, name = "Broken Sky", how = "An aura with another sky inside", style = "shattered" },
		{ rebirths = 6, name = "Eon", how = "A sand sphinx joins you", pet = "eon" },
		{ rebirths = 7, name = "World Serpent", how = "An aura three times round you", style = "serpent" },
		{ rebirths = 10, name = "Creation", how = "An aura with its own planets", style = "creation" },
	} :: { Perk },

	AuraTiers = {
		{
			name = "No Aura",
			min = 0,
			color = Color3.fromRGB(200, 205, 215),
			rate = 0,
			meditation = { arms = "Knees", hover = 0, rings = 1, orbs = 0, lightning = 0, wings = false },
		},
		{
			name = "Spark",
			min = 25,
			color = Color3.fromRGB(120, 210, 255),
			rate = 8,
			meditation = { arms = "Knees", hover = 0.8, rings = 1, orbs = 2, lightning = 0, wings = false },
		},
		{
			name = "Glow",
			min = 100,
			color = Color3.fromRGB(90, 255, 160),
			rate = 14,
			meditation = { arms = "Prayer", hover = 1.6, rings = 2, orbs = 4, lightning = 0, wings = false },
		},
		{
			name = "Blaze",
			min = 400,
			color = Color3.fromRGB(255, 150, 50),
			rate = 22,
			meditation = { arms = "Prayer", hover = 2.6, rings = 3, orbs = 6, lightning = 0, wings = false },
		},
		{
			name = "Storm",
			min = 1500,
			color = Color3.fromRGB(180, 100, 255),
			rate = 32,
			meditation = { arms = "Open", hover = 3.8, rings = 3, orbs = 8, lightning = 3, wings = false },
		},
		{
			name = "Legend",
			min = 6000,
			color = Color3.fromRGB(255, 215, 70),
			rate = 40,
			meditation = { arms = "Open", hover = 5.2, rings = 2, orbs = 10, lightning = 4, wings = true },
		},
		{
			name = "Divine",
			min = 50000,
			color = Color3.fromRGB(255, 120, 200),
			rate = 50,
			meditation = { arms = "Open", hover = 6.4, rings = 3, orbs = 12, lightning = 5, wings = true },
		},
		{
			name = "Infinity",
			min = 1000000,
			color = Color3.fromRGB(255, 70, 70),
			rate = 60,
			meditation = { arms = "Open", hover = 7.6, rings = 4, orbs = 14, lightning = 6, wings = true },
		},
	} :: { AuraTier },
}

return Config
