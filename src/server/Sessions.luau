--!strict
-- Everyone who is playing, their progress, and the ways progress goes up.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Stats = require(Shared:WaitForChild("Stats"))
local Pets = require(Shared:WaitForChild("Pets"))
local Overhead = require(script.Parent.Overhead)

export type Session = {
	data: Stats.Data,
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
	onMat: boolean, -- has to step off a mat before the next set starts
	popTokens: number,
	lastPop: number,
	lastPosition: Vector3?,
	stillFor: number,
	speed: number,
	strengthCombo: number,
	strengthComboAt: number,
	staminaCombo: number,
	staminaComboAt: number,
	runnersNear: { [number]: boolean },
	safeUntil: number, -- can't be hit by another runner until then
	slowUntil: number,
	flyUntil: number,
	flyReady: number,
	tookOff: CFrame?, -- where to put you back if a flight ends in mid-air
	toldAsleep: boolean,
	formUntil: number,
	formReady: number,
	afk: { seconds: number, strength: number, stamina: number, aura: number }?, -- earned this time on the AFK island
}

local Sessions = {}
Sessions.all = {} :: { [Player]: Session }
Sessions.stormUntil = 0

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

function Sessions.create(data: Stats.Data, canSave: boolean): Session
	return {
		data = data,
		canSave = canSave,
		passes = {},
		friends = 0,
		joined = os.clock(),
		gifts = 0,
		energy = Stats.maxEnergy(data.stamina),
		wantsSprint = false,
		exhausted = false,
		station = nil,
		stationRoot = nil,
		onMat = false,
		popTokens = Config.MaxPopsPerSecond,
		lastPop = 0,
		lastPosition = nil,
		stillFor = 0,
		speed = 0,
		strengthCombo = 0,
		strengthComboAt = 0,
		staminaCombo = 0,
		staminaComboAt = 0,
		runnersNear = {},
		safeUntil = 0,
		slowUntil = 0,
		flyUntil = 0,
		flyReady = 0,
		tookOff = nil,
		toldAsleep = false,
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
	player:SetAttribute("Level", Stats.level(data.strength, data.stamina))
	player:SetAttribute("MaxEnergy", Stats.maxEnergy(data.stamina))
	player:SetAttribute("Energy", session.energy)
	player:SetAttribute("Cash", data.cash)
	player:SetAttribute("Knockouts", data.kos)
	player:SetAttribute("Pops", data.pops)
	player:SetAttribute("Tutorial", data.tutorial)
	player:SetAttribute("Awake", data.awake)
	player:SetAttribute("Matches", data.matches)
	player:SetAttribute("Streak", data.streak)
	player:SetAttribute("TourCode", if data.codes.TRAINEE then 1 else 0)
	player:SetAttribute("BoostUntil", data.boostUntil)
	player:SetAttribute("Style", data.style)
	player:SetAttribute("Title", data.title)
	player:SetAttribute("Pet", data.pet)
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
	local owned = {}
	for id in data.owned do
		table.insert(owned, id)
	end
	player:SetAttribute("Owned", table.concat(owned, ","))
	for key in session.passes do
		player:SetAttribute(key, true)
	end
	if player.Character then
		Overhead.refresh(player.Character, player)
	end
end

-- Everything that speeds up one stat, except combos and arenas
local function rate(session: Session, pass: string): number
	local total = Stats.multiplier(session.data.rebirths)
	total *= 1 + math.min(Config.MaxFriendBonus, session.friends * Config.FriendBonus)
	if session.passes[pass] then
		total *= 2
	end
	if os.time() < session.data.boostUntil then
		total *= 2
	end
	if session.formUntil > 0 then
		total *= Config.FormTraining
	end
	total *= 1 + Pets.boost(session.data.pet)
	return total
end

function Sessions.addStrength(session: Session, amount: number)
	session.data.strength += amount * rate(session, "DoubleStrength")
end

function Sessions.addStamina(session: Session, amount: number)
	session.data.stamina += amount * rate(session, "DoubleStamina")
end

function Sessions.addAura(session: Session, amount: number)
	if Workspace:GetServerTimeNow() < Sessions.stormUntil then
		amount *= 2
	end
	session.data.aura += amount * rate(session, "DoubleAura")
end

-- Cash won by playing. Only this counts on the leaderboard, so it can't be bought.
function Sessions.winCash(player: Player, amount: number): number
	local session = Sessions.all[player]
	if not session then
		return 0
	end
	amount = math.floor(amount * (if session.passes.Vip then 1.25 else 1))
	session.data.cash += amount
	session.data.cashEarned += amount
	Sessions.publish(player)
	return amount
end

-- Someone passing overhead isn't in the place below them until they land.
function Sessions.flying(player: Player): boolean
	local session = Sessions.all[player]
	return session ~= nil and session.flyUntil > 0
end

return Sessions
