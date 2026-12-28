--!strict
-- Everyone who is playing, their progress, and the ways progress goes up.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Deep = require(Shared:WaitForChild("Deep"))
local Stats = require(Shared:WaitForChild("Stats"))
local Goals = require(Shared:WaitForChild("Goals"))
local Items = require(Shared:WaitForChild("Items"))
local Pets = require(Shared:WaitForChild("Pets"))
local Overhead = require(script.Parent.Overhead)

export type Session = {
	data: Stats.Data,
	real: Stats.Data?, -- your own progress, kept safe while you use the test menu
	canSave: boolean,
	passes: { [string]: boolean },
	friends: number,
	joined: number,
	gifts: number, -- playtime gifts claimed this visit
	energy: number,
	wantsSprint: boolean,
	exhausted: boolean,
	station: string?, -- the gym mat you are training on
	stationRoot: BasePart?,
	matSince: number?, -- standing still on a mat since then
	matRest: boolean, -- a set just ended by itself, so take a step before the next
	matTold: boolean, -- knows someone else is using this mat
	popTokens: number,
	lastPop: number,
	lastPosition: Vector3?,
	stillFor: number,
	speed: number,
	strengthCombo: number,
	strengthComboAt: number,
	sinceGold: number, -- pops since the last gold bubble
	nextGoal: number,
	nextBoss: number,
	staminaCombo: number,
	staminaComboAt: number,
	runnersNear: { [number]: boolean },
	safeUntil: number, -- can't be hit by another runner until then
	lungeAt: number, -- when a runner may try to bump them again
	lungers: { [number]: boolean }, -- runners who are trying right now
	slowUntil: number,
	flyUntil: number,
	flyReady: number,
	tookOff: CFrame?, -- where to put you back if a flight ends in mid-air
	slamUntil: number, -- diving, until then at the latest
	peak: number?, -- the highest you have been since your feet left the ground
	lastHeight: number,
	flew: boolean, -- since your feet left the ground
	cloneUntil: number, -- faster until then
	toldAsleep: boolean,
	onTree: boolean, -- been to the top of the Spirit Tree, and not back down yet
	member: boolean, -- in your Roblox group
	treeUntil: number, -- earning double until then
	spinUntil: number,
	spinPrizes: { any }, -- won on the wheel, and given when it stops
	heldPasses: { [string]: boolean }?, -- put aside by the test menu
	codeAgain: number, -- when another code can be tried
	shrineUntil: number, -- calmed by the quiet shrine until then
	treeReady: number,
	nextEndless: number, -- when you can hear about new endless auras again
	braveUntil: number, -- the bonus for surviving a disaster
	braveTimes: number,
	formUntil: number,
	formReady: number,
	petFed: number, -- how much your pet has grown since the last look
	afk: { seconds: number, strength: number, stamina: number, aura: number }?, -- earned this time on the AFK island
}

local Live = require(script.Parent.Live)

local Sessions = {}
Sessions.all = {} :: { [Player]: Session }
Sessions.stormUntil = 0
Sessions.event = "" -- today's theme, from src/shared/Days.luau

local remotes = Instance.new("Folder")
remotes.Name = "Remotes"
remotes.Parent = ReplicatedStorage

function Sessions.remote(name: string): RemoteEvent
	local event = Instance.new("RemoteEvent")
	event.Name = name
	event.Parent = remotes
	return event
end

local noticeRemote = Sessions.remote("Notice")
function Sessions.notify(player: Player, message: string, color: Color3?)
	noticeRemote:FireClient(player, message, color)
end

-- From here on you're testing: what gets saved is your progress as it is now.
function Sessions.stopSaving(session: Session)
	if not session.real then
		local copy: any = table.clone(session.data)
		for key, value in copy do
			if type(value) == "table" then
				copy[key] = table.clone(value)
			end
		end
		session.real = copy
	end
end

-- What to save for this player
function Sessions.toSave(session: Session): Stats.Data
	return session.real or session.data
end

function Sessions.create(data: Stats.Data, canSave: boolean): Session
	return {
		data = data,
		canSave = canSave,
		passes = {},
		friends = 0,
		petFed = 0,
		joined = os.clock(),
		gifts = 0,
		energy = Stats.maxEnergy(data.stamina),
		wantsSprint = false,
		exhausted = false,
		station = nil,
		stationRoot = nil,
		matRest = false,
		matTold = false,
		popTokens = Config.MaxPopsPerSecond,
		lastPop = 0,
		lastPosition = nil,
		stillFor = 0,
		speed = 0,
		strengthCombo = 0,
		strengthComboAt = 0,
		sinceGold = 0,
		nextGoal = 0,
		nextBoss = 0,
		staminaCombo = 0,
		staminaComboAt = 0,
		runnersNear = {},
		safeUntil = 0,
		lungeAt = 0,
		lungers = {},
		slowUntil = 0,
		flyUntil = 0,
		flyReady = 0,
		tookOff = nil,
		slamUntil = 0,
		peak = nil,
		lastHeight = 0,
		flew = false,
		cloneUntil = 0,
		toldAsleep = false,
		onTree = false,
		member = false,
		treeUntil = 0,
		spinUntil = 0,
		spinPrizes = {},
		heldPasses = nil,
		codeAgain = 0,
		shrineUntil = 0,
		treeReady = 0,
		nextEndless = 0,
		braveUntil = 0,
		braveTimes = 1,
		formUntil = 0,
		formReady = 0,
		afk = nil,
	}
end

function Sessions.rootOf(player: Player): BasePart?
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not character or not humanoid or humanoid.Health <= 0 then
		return nil
	end
	return character:FindFirstChild("HumanoidRootPart") :: BasePart?
end

-- Attributes can't hold tables, so lists become "a,b" and counts become "a=1,b=2".
local function listOf(set: { [string]: boolean }): string
	local list = {}
	for id in set do
		table.insert(list, id)
	end
	table.sort(list)
	return table.concat(list, ",")
end

local function countsOf(counts: { [string]: number }): string
	local list = {}
	for id, count in counts do
		table.insert(list, `{id}={math.floor(count)}`)
	end
	table.sort(list)
	return table.concat(list, ",")
end

-- Leaves out anything at zero
local function held(counts: { [string]: number }): { [string]: number }
	local list = {}
	for id, count in counts do
		if count > 0 then
			list[id] = count
		end
	end
	return list
end

-- Copies progress onto the player, where their screen can read it.
function Sessions.publish(player: Player)
	local session = Sessions.all[player]
	if not session then
		return
	end
	local data = session.data
	player:SetAttribute("Strength", data.strength)
	player:SetAttribute("Stamina", data.stamina)
	player:SetAttribute("Aura", data.aura)
	player:SetAttribute("Rebirths", data.rebirths)
	data.top = math.max(data.top, data.rebirths)
	player:SetAttribute("Top", data.top)
	player:SetAttribute("Ultimates", data.ultimates)
	player:SetAttribute("Level", Stats.level(data.strength, data.stamina))
	player:SetAttribute("MaxEnergy", Stats.maxEnergy(data.stamina))
	player:SetAttribute("Energy", session.energy)
	player:SetAttribute("Cash", data.cash)
	player:SetAttribute("Knockouts", data.kos)
	player:SetAttribute("Pops", data.pops)
	player:SetAttribute("Tutorial", data.tutorial)
	player:SetAttribute("Sparked", data.sparked)
	player:SetAttribute("Awake", data.awake)
	player:SetAttribute("Matches", data.matches)
	player:SetAttribute("GoalHave", Goals.have(data.goal, data))
	player:SetAttribute("Goal", data.goal)
	player:SetAttribute("Streak", data.streak)
	player:SetAttribute("TourCode", if data.codes.TRAINEE then 1 else 0)
	player:SetAttribute("BoostUntil", data.boostUntil)
	player:SetAttribute("Style", data.style)
	player:SetAttribute("Title", data.title)
	player:SetAttribute("Pet", data.pet)
	player:SetAttribute("PetXp", countsOf(data.petXp))
	player:SetAttribute("Element", data.element)
	player:SetAttribute("StrengthCombo", session.strengthCombo)
	player:SetAttribute("StaminaCombo", session.staminaCombo)
	player:SetAttribute("Gifts", session.gifts)
	player:SetAttribute("Friends", session.friends)
	local afk = session.afk
	player:SetAttribute("AfkSeconds", if afk then afk.seconds else nil)
	player:SetAttribute("AfkStrength", if afk then afk.strength else nil)
	player:SetAttribute("AfkStamina", if afk then afk.stamina else nil)
	player:SetAttribute("AfkAura", if afk then afk.aura else nil)
	player:SetAttribute("Owned", listOf(data.owned))
	player:SetAttribute("Found", listOf(data.found))
	player:SetAttribute("Radiant", listOf(data.radiant))
	player:SetAttribute("Prizes", listOf(data.prizes))
	player:SetAttribute("Spares", countsOf(data.spares))
	player:SetAttribute("Meters", countsOf(data.meters))
	player:SetAttribute("BossWins", countsOf(data.bossWins))
	player:SetAttribute("Tips", listOf(data.tips))
	player:SetAttribute("Scrolls", listOf(data.scrolls))
	player:SetAttribute("Blossoms", countsOf(data.blossoms))
	player:SetAttribute("Chapter", data.chapter)
	player:SetAttribute("TrialBest", countsOf(data.trialBest))
	player:SetAttribute("UnderSeen", data.underSeen)
	player:SetAttribute("DeepEnd", data.deepEnd) -- before Deep, whose change is what tells the ending
	player:SetAttribute("Deep", data.deep)
	player:SetAttribute("Echoes", countsOf(held(data.echoes)))
	player:SetAttribute("Letters", countsOf(held(data.letters)))
	player:SetAttribute("Hollows", data.hollows)
	player:SetAttribute("UnderChests", countsOf(data.underChests))
	player:SetAttribute("Keys", data.keys)
	player:SetAttribute("SpinDay", data.spinDay)
	player:SetAttribute("Spins", data.spins)
	player:SetAttribute("LastDaily", data.lastDaily)
	player:SetAttribute("EggDay", data.eggDay)
	player:SetAttribute("EggPet", data.eggPet)
	player:SetAttribute("JarAura", data.jarAura)
	player:SetAttribute("JarStrength", data.jarStrength)
	player:SetAttribute("JarStamina", data.jarStamina)
	player:SetAttribute("JarSeconds", data.jarSeconds)
	player:SetAttribute("TowerBest", data.towerBest)
	player:SetAttribute("Hushed", data.hushed)
	player:SetAttribute("Quiet", data.quiet)
	player:SetAttribute("NoDuels", data.noDuels)
	player:SetAttribute("NoTrades", data.noTrades)
	player:SetAttribute("Muted", data.muted)
	player:SetAttribute("NoVfx", data.noVfx)
	for key in session.passes do
		player:SetAttribute(key, true)
	end
	if player.Character then
		Overhead.refresh(player.Character, player)
	end
end

-- Everything that speeds up one stat, except combos and arenas
local function rate(session: Session, pass: string?): number
	local total = Stats.multiplier(session.data.rebirths, session.data.ultimates)
	if session.data.top >= Config.MasterRebirths then
		total *= Config.MasterBonus
	end
	total *= 1 + math.min(Config.MaxFriendBonus, session.friends * Config.FriendBonus)
	if pass and session.passes[pass] then
		total *= 2
	end
	if os.time() < session.data.boostUntil then
		total *= 2
	end
	if session.formUntil > 0 then
		total *= Config.FormTraining
	end
	if os.clock() < session.treeUntil then
		total *= 2
	end
	if os.clock() < session.braveUntil then
		total *= session.braveTimes
	end
	if os.clock() < session.shrineUntil then
		total *= Config.ShrineBoost
	end
	total *= 1 + Deep.ever(session.data.echoes) * Deep.Lesson
	local helping = 0
	for _, pet in Pets.out(session.data.pet) do
		helping += Pets.boost(pet.id, (Pets.level(session.data.petXp[pet.id] or 0)), session.data.radiant[pet.id])
	end
	return total * (1 + helping)
end

function Sessions.addStrength(session: Session, amount: number)
	session.petFed = 2
	session.data.strength += amount * rate(session, "DoubleStrength") * Stats.bonus(session.data.top, "strength") * (if Sessions.event == "Strength" then 2 else 1) * Live.times("StrengthTimes")
end

function Sessions.addStamina(session: Session, amount: number)
	session.petFed = 2
	session.data.stamina += amount * rate(session, "DoubleStamina") * Stats.bonus(session.data.top, "stamina") * (if Sessions.event == "Stamina" then 2 else 1) * Live.times("StaminaTimes")
end

local function upgrade(session: Session, line: Items.Line): number
	return Items.times(line, function(key)
		return session.passes[key] == true
	end)
end

function Sessions.addAura(session: Session, amount: number)
	if Workspace:GetServerTimeNow() < Sessions.stormUntil then
		amount *= 2
	end
	if Sessions.event == "Aura" then
		amount *= 2
	end
	session.petFed = math.max(session.petFed, 1)
	amount *= upgrade(session, "Aura")
	session.data.aura += amount * rate(session) * Stats.bonus(session.data.top, "aura") * Live.times("AuraTimes")
end

-- Ryo earned by playing, with the Ryo upgrade. Returns how much it came to.
-- Prizes from crates and the wheel, and Ryo bought in packs, don't come through
-- here: they are worth exactly what they say.
function Sessions.earnCash(player: Player, amount: number): number
	local session = Sessions.all[player]
	if not session then
		return 0
	end
	local gold = if session.data.top >= Config.GoldRebirths then Config.GoldBonus else 1
	local group = if session.member then 1 + Config.GroupBonus else 1
	amount = math.floor(amount * upgrade(session, "Ryo") * gold * group * Stats.bonus(session.data.top, "ryo") * (if Sessions.event == "Ryo" then 2 else 1) * Live.times("RyoTimes") + 0.001)
	session.data.cash += amount
	Live.earned(player, "Ryo", amount, session.data.cash)
	return amount
end

-- Keys earned by playing. More keys means more crates, so the paid upgrade only
-- counts for players who may buy random items.
function Sessions.earnKeys(player: Player, amount: number): number
	local session = Sessions.all[player]
	if not session then
		return 0
	end
	if player:GetAttribute("MayBuyRandom") == true then
		amount *= upgrade(session, "Keys")
	end
	session.data.keys += amount
	return amount
end

-- Ryo won in battle. The leaderboard counts it before the Ryo upgrade, so a
-- better place can't be bought.
function Sessions.winCash(player: Player, amount: number): number
	local session = Sessions.all[player]
	if not session then
		return 0
	end
	amount = math.floor(amount * (if session.passes.Vip then 1.25 else 1))
	session.data.cashEarned += amount
	local earned = Sessions.earnCash(player, amount)
	Sessions.publish(player)
	return earned
end

-- Someone passing overhead isn't in the place below them until they land.
function Sessions.flying(player: Player): boolean
	local session = Sessions.all[player]
	return session ~= nil and session.flyUntil > 0
end

return Sessions
