--!strict
-- The game's maths. No Roblox services in here, so it can be tested anywhere.
local Config = require(script.Parent.Config)
local Worlds = require(script.Parent.Worlds)
local Items = require(script.Parent.Items)

export type Data = {
	strength: number,
	stamina: number,
	aura: number,
	rebirths: number,
	top: number, -- the most rebirths you've ever had. What it opened stays open
	ultimates: number, -- Ultimate Rebirths
	timePlayed: number,
	cash: number,
	cashEarned: number, -- won in battles, for the leaderboard
	robuxSpent: number,
	kos: number,
	pops: number, -- gym bubbles popped, ever
	matches: number,
	wins: number,
	streak: number,
	lastDaily: number, -- day number of the last daily reward
	lastSeen: number, -- for aura earned while away
	trialBest: { [string]: number }, -- your best on each rebirth island
	trialDay: { [string]: number }, -- the day each one last paid its prize
	underSeen: number, -- visits to the Under
	underChests: { [string]: number }, -- when you last opened each chest there
	hollows: number, -- wins against its boss
	deep: number, -- chapters of the Under's story you've finished
	echoes: { [string]: number }, -- who you've freed there
	letters: { [string]: number }, -- Suri's letters you've read
	deepEnd: string, -- how the story ended: home, light or nothing yet
	week: number, -- the week the next two started counting in
	weekAura: number, -- how much you had when it began
	weekCash: number,
	weekKind: number, -- which boards of the week this save knows
	weekTime: number,
	weekRobux: number,
	weekBosses: number,
	weekFloors: number,
	endless: number, -- how many endless auras you've been told about
	thanked: number, -- the last week you got a supporter pet
	awake: number, -- 1 once you have been to the Aura Plaza. No aura from meditating before that.
	afk: number, -- 1 if you left from the AFK island
	boostUntil: number,
	style: string,
	title: string,
	owned: { [string]: boolean },
	codes: { [string]: boolean },
	sparked: number, -- 1 once Kairo has given you your first aura
	tutorial: number, -- 1 once Kairo's tour is finished or skipped
	dodges: number, -- runners dodged, ever
	guardians: number,
	forms: number,
	catches: number, -- wild spirits caught, ever
	petUps: number, -- levels your pets have gained, ever
	pet: string,
	petXp: { [string]: number }, -- how much each pet has grown
	element: string,
	missionDay: number, -- the day these missions are for
	missionBase1: number, -- what each mission's number was when the day began
	missionBase2: number,
	missionBase3: number,
	missionDone1: number,
	missionDone2: number,
	missionDone3: number,
	found: { [string]: boolean }, -- every pet you've ever had, for the Index
	spares: { [string]: number },
	radiant: { [string]: boolean },
	prizes: { [string]: boolean }, -- Index pages you've been paid for
	meters: { [string]: number }, -- boss wins since the last drop, by element
	bossWins: { [string]: number },
	keys: number,
	crates: number, -- opened, ever
	goal: number, -- how many of the goals in Goals.luau are done
	spinDay: number, -- the day of your last free spin
	spins: number, -- extra spins that were bought
	eggDay: number, -- the day your egg was laid. It hatches the day after
	eggPet: string,
	jarAura: number, -- earned while away, waiting to be collected
	jarStrength: number,
	jarStamina: number,
	jarSeconds: number,
	towerBest: number,
	floors: number, -- tower floors won, ever
	extraDone: number, -- extra missions finished today
	extraBase: number,
	hushed: number, -- 1 if chat shouldn't mention you
	quiet: number, -- 1 if Kairo shouldn't send reminders
	noDuels: number, -- 1 if nobody may challenge you
	noTrades: number, -- 1 if nobody may ask to trade
	muted: number, -- 1 if all sound is off
	noVfx: number, -- 1 if visual effects are off
	chapter: number, -- how many chapters of the story are done
	season: number, -- the month the points below are for
	seasonPoints: number,
	seasonPaid: number, -- prizes taken so far
	chestAt: number, -- when the treasure chest was last opened
	ringsBest: number, -- fastest flight through the sky rings, in tenths of a second
	ringsDay: number, -- the last day the rings paid their big prize
	rangeBest: number, -- most targets hit in one go
	rangeDay: number,
	tips: { [string]: boolean }, -- what Kairo has already taught you
	scrolls: { [string]: boolean }, -- lost scrolls found on the sky islands
	blossoms: { [string]: number }, -- the day each island's blossom was last picked
	receipts: { [string]: number }, -- Robux purchases already handed out, and when
}

local Stats = {}

function Stats.new(): Data
	return {
		strength = 0,
		stamina = 0,
		aura = 0,
		rebirths = 0,
		top = 0,
		ultimates = 0,
		timePlayed = 0,
		cash = 0,
		cashEarned = 0,
		robuxSpent = 0,
		kos = 0,
		pops = 0,
		matches = 0,
		wins = 0,
		streak = 0,
		lastDaily = 0,
		lastSeen = 0,
		trialBest = {},
		trialDay = {},
		underSeen = 0,
		underChests = {},
		hollows = 0,
		deep = 0,
		echoes = {},
		letters = {},
		deepEnd = "",
		week = 0,
		weekAura = 0,
		weekCash = 0,
		weekKind = 0,
		weekTime = 0,
		weekRobux = 0,
		weekBosses = 0,
		weekFloors = 0,
		endless = 0,
		thanked = 0,
		awake = 0,
		afk = 0,
		boostUntil = 0,
		style = "",
		title = "",
		owned = {},
		codes = {},
		sparked = 0,
		tutorial = 0,
		dodges = 0,
		guardians = 0,
		forms = 0,
		catches = 0,
		petUps = 0,
		pet = "",
		petXp = {},
		element = "",
		missionDay = 0,
		missionBase1 = 0,
		missionBase2 = 0,
		missionBase3 = 0,
		missionDone1 = 0,
		missionDone2 = 0,
		missionDone3 = 0,
		found = {},
		spares = {},
		radiant = {},
		prizes = {},
		meters = {},
		bossWins = {},
		keys = 0,
		crates = 0,
		goal = 0,
		spinDay = 0,
		spins = 0,
		eggDay = 0,
		eggPet = "",
		jarAura = 0,
		jarStrength = 0,
		jarStamina = 0,
		jarSeconds = 0,
		towerBest = 0,
		floors = 0,
		extraDone = 0,
		extraBase = 0,
		hushed = 0,
		quiet = 0,
		noDuels = 0,
		noTrades = 0,
		muted = 0,
		noVfx = 0,
		chapter = 0,
		season = 0,
		seasonPoints = 0,
		seasonPaid = 0,
		chestAt = 0,
		ringsBest = 0,
		ringsDay = 0,
		rangeBest = 0,
		rangeDay = 0,
		tips = {},
		scrolls = {},
		blossoms = {},
		receipts = {},
	}
end

function Stats.multiplier(rebirths: number, ultimates: number?): number
	return Config.RebirthMultiplier ^ rebirths * Config.UltimateMultiplier ^ (ultimates or 0)
end

-- How many times more of one thing your rebirths have earned you
function Stats.bonus(top: number, what: string): number
	local total = 1
	for _, perk in Config.Perks do
		local more = perk.bonus and (perk.bonus :: any)[what]
		if more and top >= perk.rebirths then
			total *= more
		end
	end
	return total
end

-- 2x for any workout, rising to 3x with a full combo
function Stats.training(combo: number): number
	return Config.TrainingBonus + math.min(combo, Config.MaxCombo) * Config.ComboBonus
end

-- Strength and stamina must both reach this number to rebirth.
function Stats.rebirthNeed(rebirths: number, ultimates: number?): number
	return math.floor(Config.RebirthBaseNeed * Config.RebirthNeedGrowth ^ rebirths * Config.UltimateNeed ^ (ultimates or 0) / 10 + 0.5) * 10
end

function Stats.canRebirth(strength: number, stamina: number, rebirths: number, ultimates: number?): boolean
	local need = Stats.rebirthNeed(rebirths, ultimates)
	return strength >= need and stamina >= need
end

-- Rebirths needed for your next Ultimate Rebirth
function Stats.ultimateNeed(ultimates: number): number
	return Config.UltimateAt + Config.UltimateMore * ultimates
end

-- Strength, stamina and rebirths go back to 0. Nothing else does.
function Stats.ultimate(data: Data): boolean
	if data.rebirths < Stats.ultimateNeed(data.ultimates) then
		return false
	end
	data.top = math.max(data.top, data.rebirths)
	data.strength, data.stamina, data.rebirths = 0, 0, 0
	data.ultimates += 1
	return true
end

function Stats.rebirth(data: Data): boolean
	if not Stats.canRebirth(data.strength, data.stamina, data.rebirths, data.ultimates) then
		return false
	end
	data.strength = 0
	data.stamina = 0
	data.rebirths += 1
	data.top = math.max(data.top, data.rebirths)
	return true
end

-- Hours of time away that the spirit jar can hold
function Stats.jarHours(bigger: boolean, top: number): number
	return (if bigger then Config.BigJarHours else Config.JarHours) + (Stats.bonus(top, "jar") - 1) * 2
end

function Stats.level(strength: number, stamina: number): number
	return math.floor(math.sqrt((strength + stamina) / 10)) + 1
end

-- How far through the current level you are, from 0 to 1
function Stats.levelProgress(strength: number, stamina: number): number
	local level = Stats.level(strength, stamina)
	local from, to = 10 * (level - 1) ^ 2, 10 * level ^ 2
	return math.clamp((strength + stamina - from) / (to - from), 0, 1)
end

function Stats.maxEnergy(stamina: number): number
	return Config.BaseEnergy + 10 * math.sqrt(stamina)
end

-- Fighting: strength hits harder, stamina takes more hits, aura powers the burst.
function Stats.damage(strength: number, rebirths: number): number
	return (10 + 0.5 * math.sqrt(strength)) * (1 + 0.1 * rebirths)
end

-- How good the fighters you meet in battles are. New players get slow, gentle
-- ones. They improve a little each time your aura grows tenfold, and the best of
-- them can still be beaten. Returns skill, and their share of a person's health
-- and damage.
function Stats.rival(aura: number): (number, number, number)
	local grown = math.clamp(math.log10(1 + math.max(0, aura) / 50) / 5, 0, 1)
	return 0.05 + 0.75 * grown, 0.6 + 1.2 * grown, 0.4 + 0.5 * grown
end

function Stats.maxHealth(stamina: number, rebirths: number): number
	return (100 + 5 * math.sqrt(stamina)) * (1 + 0.1 * rebirths)
end

-- How long you can fly for: 0 until you have enough aura, then longer as it grows
function Stats.flySeconds(aura: number, rebirths: number?): number
	if aura < Config.FlyAura then
		return 0
	end
	local wind = if (rebirths or 0) >= Config.WindRebirths then Config.WindSeconds else 0
	return math.min(Config.FlyMaxSeconds, Config.FlySeconds + Config.FlyGrowth * math.log(aura / Config.FlyAura, 2)) + wind
end

-- How long an aura form lasts, and how long until the next one
function Stats.formSeconds(rebirths: number): number
	return Config.FormSeconds * (if rebirths >= Config.LongFormRebirths then 1.5 else 1)
end

function Stats.formCooldown(rebirths: number): number
	return Config.FormCooldown * (if rebirths >= Config.QuickFormRebirths then 0.5 else 1)
end

function Stats.auraTier(aura: number): (Config.AuraTier, number)
	local best, index = Config.AuraTiers[1], 1
	for i, tier in Config.AuraTiers do
		if aura >= tier.min then
			best, index = tier, i
		end
	end
	return best, index
end

function Stats.auraColor(aura: number, style: string): Color3
	local item = Items.find(style)
	return if item and item.kind == "Style" then item.color else (Stats.auraTier(aura)).color
end

-- Past the fifth rebirth, every rebirth has its own pair of colors, forever.
function Stats.rebirthColors(rebirths: number): (Color3?, Color3?)
	if rebirths < 5 then
		return nil, nil
	end
	local hue = rebirths * 0.618 % 1 -- steps that never land close to the last few
	return Color3.fromHSV(hue, 0.6, 1), Color3.fromHSV((hue + 0.12 + rebirths % 3 * 0.14) % 1, 0.38, 1)
end

-- The aura multiplier for standing in a zone, if you have unlocked it
function Stats.arenaBonus(zone: string?, rebirths: number): number
	for _, arena in Config.Arenas do
		if arena.zone == zone and rebirths >= arena.rebirths then
			return arena.bonus
		end
	end
	if zone == "Under" and Worlds.knows(rebirths) then
		return Config.UnderBonus
	end
	return 1
end

-- Is this one of the aura places, and is it open to you?
function Stats.givesAura(zone: string?, rebirths: number): boolean
	return Stats.arenaBonus(zone, rebirths) > 1
end

-- 950 -> "950", 1234 -> "1.23K", 5600000 -> "5.6M"
function Stats.format(value: number): string
	if value >= 1e39 then -- past the names people know: 4.2e45
		local power = math.floor(math.log10(value))
		return `{string.format("%.1f", value / 10 ^ power)}e{power}`
	end
	local suffixes = { "", "K", "M", "B", "T", "Qa", "Qi", "Sx", "Sp", "Oc", "No", "Dc" }
	local index = 1
	while value >= 1000 and index < #suffixes do
		value /= 1000
		index += 1
	end
	if index == 1 then
		return tostring(math.floor(value))
	end
	local text = string.format("%.2f", math.floor(value * 100) / 100)
	text = string.gsub(text, "%.?0+$", "")
	return text .. suffixes[index]
end

-- Leaderboards only hold whole numbers up to about 9 followed by 15 zeros. Bigger
-- ones are squeezed so they still sort the right way, and opened again to show.
local SQUEEZE, ROOM = 1e15, 1e12

function Stats.pack(value: number): number
	return if value < SQUEEZE then math.floor(value) else math.floor(SQUEEZE + math.min(math.log10(value / SQUEEZE), 7000) * ROOM)
end

function Stats.unpack(value: number): number
	return if value < SQUEEZE then value else SQUEEZE * 10 ^ math.min(290, (value - SQUEEZE) / ROOM)
end

return Stats
