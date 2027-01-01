--!strict
-- One player's race: exactly 240 seconds (30 for their first) against bots, with the Husatron behind.
-- All of it happens here on the server, as plain numbers. The player's screen gets
-- positions about 15 times a second and draws them, so races cost very little and
-- other players never get in the way.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Brainrots = require(Shared:WaitForChild("Brainrots"))
local Config = require(Shared:WaitForChild("Config"))
local Economy = require(Shared:WaitForChild("Economy"))
local Meadow = require(Shared:WaitForChild("Meadow"))
local Storms = require(Shared:WaitForChild("Storms"))
local Traits = require(Shared:WaitForChild("Traits"))
local Trucks = require(Shared:WaitForChild("Trucks"))
local Zones = require(Shared:WaitForChild("Zones"))
local Bases = require(script.Parent.Bases)
local Course = require(script.Parent.Course)
local Fun = require(script.Parent.Fun)
local Guard = require(script.Parent.Guard)
local Husatron = require(script.Parent.Husatron)
local Racers = require(script.Parent.Racers)
local Sessions = require(script.Parent.Sessions)

local Remotes = ReplicatedStorage:WaitForChild("Remotes")

local STEP = 1 / 15
local START_D = Config.StartD
local HEIGHT = 3.5
local EXIT_D = 11 -- back here, by the entrance, you leave the race
local AWAY_D = 40 -- but only after getting at least this far

export type Race = {
	session: Sessions.Session,
	start: number, -- the moment the clock starts, in server time
	seconds: number, -- how long it lasts
	first: boolean, -- their very first race
	missed: boolean, -- the Husatron has had his turn in it
	slowAt: number?, -- since when everything is in slow motion
	glance: boolean, -- the one that goes to a far valley
	jumpAt: number?, -- when it goes there. nil once it has
	from: number, -- where they start, in studs
	pickups: { [number]: Racers.Pickup },
	coming: { { at: number, d: number } },
	nextPickup: number,
	bots: { Racers.Racer },
	hus: Husatron.Husatron,
	guard: Guard.Guard,
	carry: { string },
	best: number, -- studs
	bestAt: number,
	caught: number, -- how many times
	near: boolean, -- he almost had them, and they haven't got away yet
	closes: number, closeAt: number, -- close calls so far, and when the last one was
	flungUntil: number,
	flungTo: number?, -- where they should be when they land
	safeUntil: number,
	vipUntil: number, -- the Husatron leaves them alone until then
	wall: number, -- studs to the first valley they are too slow for...
	open: boolean, -- ...unless the test menu took them past it
	vipTold: number, -- when the door may say again that it is V.I.P only
	vips: { [number]: boolean }, -- V.I.P rooms they have been in
	swapAt: number, -- when to look again for brainrots whose time is up
	boostUntil: number,
	husses: number, -- left in this race
	hussSeconds: number, hussUntil: number,
	sprintUntil: number,
	away: boolean, -- has left the start area, so coming back means leaving
	holdId: number, holdAt: number, -- the brainrot they hold E at, and since when
	firstHome: number?, -- which bot was back first
	fun: Fun.Fun,
	random: Random,
	over: boolean,
}

local Race = {}
local running: { [Race]: boolean } = {}

local function rootOf(player: Player): BasePart?
	local character = player.Character
	return character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
end

local OUT_X = 50 -- where you are put when your time in a V.I.P room is over
local function put(player: Player, d: number, x: number)
	local character = player.Character
	if character and rootOf(player) then
		character:PivotTo(CFrame.new(x, HEIGHT, -d)) -- facing down the track
	end
end

Race.storms = {} :: { string } -- the mutations that disasters bring right now

function Race.carrySpeed(race: Race): number
	return Sessions.running(race.session) * Economy.weightShare(Economy.weights(race.carry), race.session.data.strength)
end

local function roller(race: Race): () -> number
	return function()
		return race.random:NextNumber()
	end
end

local function spawnAt(race: Race, d: number): Racers.Pickup
	local x, near = 0, d
	for _ = 1, 8 do
		x, near = race.random:NextNumber() * 104 - 52, d + race.random:NextNumber() * 12 - 6
		if Course.clear(x, near, 3) then
			break
		end
	end
	local data = race.session.data
	local luck = Economy.luck(data.rebirths, Economy.boost(data.boosts))
	local kind = Economy.find(near / Config.StudsPerMeter, luck, roller(race))
	for _, storm in Race.storms do
		if roller(race)() < 0.15 then
			kind = Storms.turn(kind, storm) or kind
		end
	end
	if race.fun.special == "golden" and roller(race)() < Config.Special.Golden then
		kind = Storms.turn(kind, "golden") or kind
	end
	local lasts = Config.PickupLasts
	local gone = math.max(race.start, Workspace:GetServerTimeNow()) + lasts[1] + roller(race)() * (lasts[2] - lasts[1])
	local pickup: Racers.Pickup = { id = race.nextPickup, d = near, x = x, kind = kind, gone = gone }
	race.nextPickup += 1
	race.pickups[pickup.id] = pickup
	return pickup
end

-- The brainrot that waits for someone in their very first race
local function starter(race: Race, d: number, x: number)
	local at = x
	for try = 1, 12 do
		if Course.clear(at, d, 4) then
			break
		end
		at = math.clamp(x + (if try % 2 == 0 then 6 else -6) * try, -48, 48)
	end
	local pickup: Racers.Pickup = { id = race.nextPickup, d = d, x = at, kind = Config.First.kind, gone = math.huge, mine = true }
	race.nextPickup += 1
	race.pickups[pickup.id] = pickup
	return pickup
end

local function taken(race: Race, pickup: Racers.Pickup, by: number)
	race.pickups[pickup.id] = nil
	if not pickup.mine and not pickup.dropped then
		table.insert(race.coming, { at = Workspace:GetServerTimeNow() + Config.PickupReturns, d = pickup.d })
	end
	Remotes.Race:FireClient(race.session.player, "took", by, pickup.id)
end

-- One that somebody lost. It lies there for a while, and nothing takes its place after.
local function drop(race: Race, kind: string, d: number, x: number): Racers.Pickup
	local pickup: Racers.Pickup = { id = race.nextPickup, d = d, x = math.clamp(x, -52, 52), kind = kind, gone = Workspace:GetServerTimeNow() + Config.Bat.DropLasts, dropped = true }
	race.nextPickup += 1
	race.pickups[pickup.id] = pickup
	return pickup
end

-- Starts a race for someone who walked in. False if they can't right now.
function Race.begin(session: Sessions.Session): boolean
	local player = session.player
	if session.race or not rootOf(player) then
		return false
	end
	local now = Workspace:GetServerTimeNow()
	local random = Random.new(math.floor(now * 1000) % 2 ^ 31 + player.UserId % 1000)
	-- The second one of someone new goes to a far valley, see jump()
	local glance = session.data.races == 1 and not session.data.tips.glance and not session.data.tips.prizes
	local start = now + Config.LineUpSeconds + Config.CountdownSeconds
	local hussSeconds, husses = Economy.huss(session.data.huss)
	if not glance then
		husses += session.data.moreHuss
		session.data.moreHuss = 0
	end
	local first = session.data.races == 0
	local from = START_D
	local seconds = if first then Config.First.seconds else Config.RaceSeconds
	local fun = Fun.new(not first and not glance and session.data.races >= 2, session.data.races, start, session.special, function()
		return random:NextNumber()
	end)
	session.special = nil
	local race: Race = {
		session = session, start = start, seconds = seconds, first = first, missed = false, slowAt = nil, glance = glance, jumpAt = if glance then start + Config.Glance.runs else nil, from = from, pickups = {}, coming = {}, nextPickup = 1, bots = {},
		hus = Husatron.new(start, Sessions.running(session, true)), guard = Guard.new(from, 0), carry = {}, best = 0, bestAt = start, caught = 0, near = false, closes = 0, closeAt = 0,
		wall = 0, open = false, flungUntil = 0, safeUntil = 0, vipUntil = 0, vips = {}, vipTold = 0, swapAt = start, boostUntil = 0, husses = husses, hussSeconds = hussSeconds, hussUntil = 0, sprintUntil = 0, away = false, firstHome = nil, holdId = 0, holdAt = 0, fun = fun, random = random, over = false,
	}
	local roll = roller(race)
	for i = 1, session.friends do
		race.bots[i] = Racers.new(i, Sessions.running(session, true), session.data.strength, Sessions.capacity(session), roll)
		race.bots[i].tripAt += start
		race.bots[i].homeAt += start
	end
	for _, spot in Meadow.list(session.player.UserId, session.data.races) do -- the ones they saw before they ran
		local one = spawnAt(race, spot.d)
		one.d, one.x, one.kind = spot.d, spot.x, spot.kind
	end
	for meters = math.ceil(Meadow.Ends / Config.StudsPerMeter) + 3, Config.TrackMeters - 6, Config.PickupEveryMeters do
		spawnAt(race, meters * Config.StudsPerMeter)
	end
	if first then
		starter(race, Config.First.at, 0)
		race.hus.busyUntil = math.huge -- step() says when
	end
	if glance then
		local one: Racers.Pickup = { id = race.nextPickup, d = Config.Glance.meters * Config.StudsPerMeter + Config.Glance.ahead, x = 0, kind = Config.Glance.kind, gone = math.huge, mine = true }
		race.nextPickup += 1
		race.pickups[one.id] = one
		race.hus.busyUntil = math.huge -- jump() says when
	end
	-- Really rare, and as far as they can get
	local surprise: Racers.Pickup? = nil
	local wall, closed = Zones.closed(Economy.shown(Sessions.speed(session)), session.data.best)
	race.wall = if wall then wall.from * Config.StudsPerMeter else math.huge
	if not first and not glance then
		for _, one in Config.Surprises do
			local index = closed - 1
			if not surprise and ((index >= one.least and roll() < one.chance) or session.sure == one.rarity) then
				local zone = Zones.List[index]
				local new = spawnAt(race, (zone.from + 25 + roll() * 60) * Config.StudsPerMeter)
				new.kind, new.gone, new.mine = Economy.rare(one.rarity, index), math.huge, true
				surprise = new
			end
		end
		session.sure = nil
	end
	session.race = race
	running[race] = true
	player:SetAttribute("Racing", true)
	Guard.moved(race.guard, from, 0, now + 1)
	put(player, from, 0)
	local pickups, bots = {}, {}
	for _, pickup in race.pickups do
		table.insert(pickups, pickup)
	end
	for _, bot in race.bots do
		table.insert(bots, { d = bot.d, x = bot.x })
	end
	local powers = {}
	for _, one in fun.powers do
		table.insert(powers, one)
	end
	Remotes.Race:FireClient(player, "start", { start = start, pickups = pickups, bots = bots, first = race.first, jumps = if glance then Config.Glance.runs else nil, seconds = race.seconds, husses = husses, hussSeconds = hussSeconds, surprise = surprise, bat = true, special = fun.special, powers = powers })
	return true
end

-- Everyone in it goes to the far valley, waits there for a moment, and runs for the Fantastic
local function jump(race: Race, now: number)
	local rules = Config.Glance
	race.jumpAt = nil
	race.from, race.start, race.seconds = rules.meters * Config.StudsPerMeter, now + rules.wait, rules.seconds
	race.boostUntil, race.sprintUntil, race.flungUntil, race.flungTo, race.hussUntil = 0, 0, 0, nil, 0
	local _, husses = Economy.huss(race.session.data.huss)
	race.husses = husses -- the ones from the start line don't count
	local bots = {}
	for i, bot in race.bots do
		bot.d, bot.x, bot.best = race.from, Config.Lanes[(i - 1) % #Config.Lanes + 1], race.from
		bot.state, bot.want, bot.busyUntil, bot.pace = "run", nil, 0, 0.3
		bots[i] = { d = bot.d, x = bot.x }
	end
	local hus = race.hus
	hus.d, hus.x, hus.mode, hus.target, hus.busyUntil = race.from - Config.Husatron.LandBehind, 0, "sleep", 0, race.start + rules.comes
	Guard.moved(race.guard, race.from, 0, now + 1)
	put(race.session.player, race.from, 0)
	Remotes.Race:FireClient(race.session.player, "jump", { start = race.start, seconds = race.seconds, from = race.from, bots = bots, husses = husses, hussSeconds = race.hussSeconds })
end

local function flungTo(race: Race, d: number): (number, number)
	local rules = Config.Husatron
	local back = (rules.FlingMin + race.random:NextNumber() * (rules.FlingMax - rules.FlingMin)) * Config.StudsPerMeter
	local toD = math.max(race.from - 60, START_D, d - back)
	local toX = race.random:NextNumber() * 96 - 48
	for _ = 1, 6 do
		if Course.clear(toX, toD, 4) then
			break
		end
		toX = race.random:NextNumber() * 96 - 48
	end
	return toD, toX
end

-- Takes the newest brainrots out of a pile, if there are any
local function lose(carry: { string }): { string }
	local lost = {}
	for _ = 1, math.min(#carry, Config.Husatron.Takes) do
		table.insert(lost, table.remove(carry) :: string)
	end
	return lost
end

local function catch(race: Race, who: number, now: number)
	local rules = Config.Husatron
	local player = race.session.player
	if who > 0 then -- he swings and runs on, still after the player
		local bot = race.bots[who]
		local lost = lose(bot.carry)
		bot.fromD, bot.fromX = bot.d, bot.x
		bot.toD, bot.toX = flungTo(race, bot.d)
		bot.state, bot.busyUntil, bot.safeUntil, bot.want = "flung", now + rules.FlingSeconds, now + rules.SafeSeconds, nil
		Remotes.Race:FireClient(player, "caughtBot", who, #lost, bot.toD, bot.toX)
		return
	end
	if race.first then -- so close! Nobody loses anything in their first race
		race.missed = true
		race.safeUntil = now + rules.TripSeconds + 0.5
		Husatron.trip(race.hus, now)
		Remotes.Race:FireClient(player, "missed")
		return
	end
	if race.glance then
		race.seconds = now + rules.FlingSeconds + 1 - race.start
	end
	race.near = false
	if now < race.fun.shieldUntil then -- his bat bounces off, and he goes with it
		race.fun.shieldUntil = 0
		race.safeUntil = now + rules.FlySeconds + 0.5
		Husatron.fly(race.hus, now, -rules.HussLeast, true)
		Remotes.Race:FireClient(player, "shielded", 0)
		return
	end
	Husatron.celebrate(race.hus, now)
	-- The brainrots are gone for good. Nobody gets it.
	-- Only a Bonk Helmet saves them: one that lasts a while, or else one of those that they count.
	local lasting = race.session.data.boosts.helm > 0
	local saved = #race.carry > 0 and (lasting or race.session.data.helmets > 0)
	if saved and not lasting then
		race.session.data.helmets -= 1
		race.session.dirty = true
	end
	local lost = if saved then {} else lose(race.carry)
	race.caught += 1
	local toD, toX = flungTo(race, race.guard.d)
	race.flungUntil = now + rules.FlingSeconds + 0.4
	race.safeUntil = now + rules.SafeSeconds
	race.flungTo = toD
	Remotes.Race:FireClient(player, "caught", lost, race.guard.d, race.guard.x, toD, toX, race.carry, saved)
	Guard.moved(race.guard, toD, toX, now + rules.FlingSeconds + 1.2)
end

-- Nobody comes home from their first race with nothing
local function gift(race: Race)
	if race.first and #race.carry == 0 then
		table.insert(race.carry, Config.First.kind)
		Sessions.note(race.session.player, `A mystery egg followed you home!`, "good")
	end
end

-- Started holding E at one. Picking it up only works after holding long enough.
function Race.hold(session: Sessions.Session, id: any)
	local race = session.race :: Race?
	if race and type(id) == "number" and race.pickups[id] then
		race.holdId, race.holdAt = id, Workspace:GetServerTimeNow()
	end
end

-- He flies off, and everything goes on at its usual speed. The slow motion took no time from the race.
local function away(race: Race, now: number)
	race.seconds += now - (race.slowAt or now)
	race.slowAt, race.missed = nil, true
	Husatron.fly(race.hus, now, Config.First.fly)
	Remotes.Race:FireClient(race.session.player, "missed", true, race.seconds)
end

local function gap(race: Race): number
	return math.sqrt((race.hus.d - race.guard.d) ^ 2 + (race.hus.x - race.guard.x) ^ 2)
end

-- He almost had them, and they got away. Pays a little, and gives back how much.
local function escaped(race: Race, now: number): number
	local rules = Config.Husatron
	race.near = false
	if race.closes >= rules.CloseMost or now < race.closeAt + rules.CloseWait then
		return 0
	end
	race.closes += 1
	race.closeAt = now
	local pay = math.max(5, math.floor(Economy.prize(math.max(0, race.guard.d) / Config.StudsPerMeter, 1, Sessions.bonus(race.session)) * rules.ClosePay))
	Sessions.earn(race.session, pay)
	return pay
end

-- A huss right next to him sends him flying the other way
local function knock(race: Race, now: number)
	local rules, hus, guard = Config.Husatron, race.hus, race.guard
	if race.first or race.glance or hus.mode ~= "chase" or hus.target ~= 0 or now < race.vipUntil or gap(race) > rules.HussReach then
		return
	end
	local _, index = Zones.at(math.max(0, guard.d) / Config.StudsPerMeter)
	local missing = if index > 1 then math.max(0, 1 - Sessions.speed(race.session) / Zones.List[index].power) else 0
	local studs = math.max(rules.HussLeast, rules.HussFly * (1 - missing * 1.5))
	local to = hus.d + (if hus.d > guard.d then studs else -studs)
	to = math.clamp(to, -rules.StartBehind, Config.TrackMeters * Config.StudsPerMeter)
	Husatron.fly(hus, now, to - hus.d, true)
	Remotes.Race:FireClient(race.session.player, "hussed", if race.near then escaped(race, now) else 0)
end

-- Q: one of their husses
function Race.huss(session: Sessions.Session)
	local race = session.race :: Race?
	local now = Workspace:GetServerTimeNow()
	if race and race.first and not race.missed and not race.slowAt then
		return -- the only one they have is for the Husatron
	end
	if race and race.husses > 0 and now >= race.start - 0.5 and now >= race.flungUntil - 0.5 and now >= race.hussUntil - 1 then
		race.husses -= 1
		race.hussUntil = now + race.hussSeconds + 0.5
		Guard.huss(race.guard)
		if race.slowAt then -- right in his face
			away(race, now)
		else
			knock(race, now)
		end
	end
end

-- Sprint is held until release. Allow normal network latency on release.
function Race.sprint(session: Sessions.Session, active: any)
	local race = session.race :: Race?
	if race and type(active)=="boolean" then
		race.sprintUntil = if active then math.huge else Workspace:GetServerTimeNow()+0.35
	end
end

-- On their own screen the Husatron touched them. Messages take a moment, so here he can
-- still be a few steps away. Saying it never helps anyone, so there's nothing to cheat.
function Race.touched(session: Sessions.Session)
	local race = session.race :: Race?
	local now = Workspace:GetServerTimeNow()
	if not race or race.over or race.hus.mode ~= "chase" or now < race.safeUntil or now < race.vipUntil or now < race.start then
		return
	end
	local reach = Config.Husatron.CatchReach + 14 + Race.carrySpeed(race) * 0.4
	if (race.hus.d - race.guard.d) ^ 2 + (race.hus.x - race.guard.x) ^ 2 < reach ^ 2 then
		catch(race, 0, now)
	end
end

-- On their own screen a truck hit them. It flings them back, and they keep their brainrots.
function Race.truck(session: Sessions.Session, n: any)
	local race = session.race :: Race?
	local now = Workspace:GetServerTimeNow()
	if not race or race.over or type(n) ~= "number" or n % 1 ~= 0 or n < 1 or n > Trucks.Count or now < race.start or now < race.flungUntil then
		return
	end
	local d, x = race.guard.d, race.guard.x
	if math.abs(d - Trucks.road(n)) > Trucks.Wide / 2 + 8 + Race.carrySpeed(race) * 0.4 then
		return
	end
	local near = false
	for ago = 0, 0.8, 0.1 do
		for lane = 1, 2 do
			local truck = Trucks.on(n, lane, now - ago)
			near = near or (truck ~= nil and math.abs(truck.x - x) < Trucks.Long / 2 + 14)
		end
	end
	if not near then
		return
	end
	local rules = Config.Husatron
	local toD = math.max(START_D, d - (Trucks.Back[1] + race.random:NextNumber() * (Trucks.Back[2] - Trucks.Back[1])) * Config.StudsPerMeter)
	local toX = math.clamp(x, -48, 48)
	for _ = 1, 6 do
		if Course.clear(toX, toD, 4) then
			break
		end
		toX = race.random:NextNumber() * 96 - 48
	end
	race.flungUntil = now + rules.FlingSeconds + 0.4
	race.safeUntil = math.max(race.safeUntil, now + rules.FlingSeconds + 6) -- time to get away from the Husatron, who is behind them now
	race.flungTo = toD
	Remotes.Race:FireClient(session.player, "truck", toD, toX)
	Guard.moved(race.guard, toD, toX, now + rules.FlingSeconds + 1.2)
end

local function hasGear(player: Player, name: string): boolean
	local character = player.Character
	local gear = character and character:FindFirstChild(name)
	return gear ~= nil and gear:IsA("Tool") and gear:GetAttribute("RaceGear") == name
end

function Race.trap(session: Sessions.Session)
	local race = session.race :: Race?
	local now = Workspace:GetServerTimeNow()
	if not race or race.over or now < race.start or now < race.flungUntil or not hasGear(session.player, "Trap") then return end
	local fun = race.fun
	if now < fun.nextTrap then return end
	fun.nextTrap = now + 1.5
	if fun.trapsLeft <= 0 then
		Sessions.note(session.player, "Traps refill next race!", "info")
		return
	end
	local id = 4 - fun.trapsLeft
	fun.trapsLeft -= 1
	local x, d = race.guard.x, race.guard.d
	table.insert(fun.traps, { id = id, x = x, d = d, expires = now + 15 })
	Remotes.Race:FireClient(session.player, "snare", id, x, d, fun.trapsLeft)
end

local function tickTraps(race: Race, now: number)
	local fun = race.fun
	for i = #fun.traps, 1, -1 do
		local trap = fun.traps[i]
		local hit = false
		if now < trap.expires then
			for who, bot in race.bots do
				if bot.state == "run" and now >= bot.safeUntil and (bot.d - trap.d)^2 + (bot.x - trap.x)^2 <= 36 then
					bot.state, bot.busyUntil, bot.pace = "trip", now + 2.5, 0.2
					if fun.swing and fun.swing.who == who then fun.swing = nil end
					hit = true
					break
				end
			end
		end
		if hit or now >= trap.expires then
			table.remove(fun.traps, i)
			Remotes.Race:FireClient(race.session.player, "snareEnd", trap.id, hit)
		end
	end
end

-- A swing of their bat
function Race.bat(session: Sessions.Session)
	local race = session.race :: Race?
	local now = Workspace:GetServerTimeNow()
	if not race or race.over or now < race.start or now < race.flungUntil then
		return
	end
	if not hasGear(session.player, "Bat") then return end
	local rules, guard = Config.Bat, race.guard
	local hit = Fun.swing(race.fun, now, guard.d, guard.x, Race.carrySpeed(race), session.data.boosts.bat > 0, race.bots)
	for _, who in hit or {} do
		local bot = race.bots[who]
		local side = if bot.x >= guard.x then 1 else -1
		local far = (rules.Meters[1] + race.random:NextNumber() * (rules.Meters[2] - rules.Meters[1])) * Config.StudsPerMeter
		bot.fromD, bot.fromX = bot.d, bot.x
		bot.toD, bot.toX = math.clamp(bot.d + far * 0.7, Config.StartD, Config.TrackMeters * Config.StudsPerMeter - 24), math.clamp(bot.x + side * far * 0.7, -54, 54)
		bot.state, bot.busyUntil, bot.safeUntil, bot.want = "flung", now + Config.Husatron.FlingSeconds, now + rules.SafeSeconds, nil
		local dropped, lost = {}, #bot.carry
		for i = 1, math.min(lost, rules.Drops) do -- the best ones, around where they stood
			local best = 1
			for k, kind in bot.carry do
				if Brainrots.ById[kind].income > Brainrots.ById[bot.carry[best]].income then
					best = k
				end
			end
			table.insert(dropped, drop(race, table.remove(bot.carry, best) :: string, bot.d + i * 7 - 3, bot.x + (if i % 2 == 0 then 6 else -6)))
		end
		table.clear(bot.carry)
		Remotes.Race:FireClient(session.player, "batted", who, bot.toD, bot.toX, dropped)
	end
end

-- One of the racers hit them back: a short tumble, and the newest brainrot lies right in front of them
local function struck(race: Race, who: number, now: number)
	local player, rules, guard = race.session.player, Config.Husatron, race.guard
	if now < race.fun.shieldUntil then
		race.fun.shieldUntil = 0
		Remotes.Race:FireClient(player, "shielded", who)
		return
	end
	local kind = table.remove(race.carry) :: string
	local toD, toX = math.max(START_D, guard.d - 18), math.clamp(guard.x + (if guard.x > race.bots[who].x then 14 else -14), -48, 48)
	race.flungUntil = now + rules.FlingSeconds + 0.4
	race.safeUntil = math.max(race.safeUntil, now + rules.FlingSeconds + 5)
	race.flungTo = toD
	Remotes.Race:FireClient(player, "struck", who, toD, toX, race.carry, drop(race, kind, toD + 14, toX))
	Guard.moved(guard, toD, toX, now + rules.FlingSeconds + 1.2)
end

-- Stepped into a V.I.P room
local function vip(race: Race, room: number, now: number)
	if race.vips[room] then
		return
	end
	race.vips[room] = true
	race.vipUntil = now + Config.VipSeconds
	local target, gap = 0, math.huge
	for i, bot in race.bots do
		local far = math.abs(bot.d - race.hus.d)
		if bot.state ~= "home" and far < gap then
			target, gap = i, far
		end
	end
	race.hus.target = target
	Remotes.Race:FireClient(race.session.player, "vip", target, room)
end

-- It goes on their pile
local function pick(race: Race, pickup: Racers.Pickup)
	local session = race.session
	-- Now and then the Husatron gives it a trait. Not in the opening, where one thing comes at a time.
	local kind, trait = pickup.kind, nil :: Traits.Trait?
	if not pickup.mine and not pickup.dropped and race.fun.on and race.random:NextNumber() < Traits.Chance then
		trait = Traits.pick(race.random:NextNumber())
		kind = `{kind}~{(trait :: Traits.Trait).id}`
	end
	table.insert(race.carry, kind)
	taken(race, pickup, 0)
	Remotes.Race:FireClient(session.player, "carry", race.carry)
	if trait then
		Remotes.Race:FireClient(session.player, "trait", trait.id, pickup.d, pickup.x)
	end
end

-- The player says they picked one up. Only counts if they could have.
function Race.grab(session: Sessions.Session, id: any)
	local race = session.race :: Race?
	if not race or race.over or type(id) ~= "number" or race.glance then -- that valley is only to look at
		return
	end
	local now = Workspace:GetServerTimeNow()
	local pickup = race.pickups[id]
	if not pickup or now < race.start or now < race.flungUntil then
		return
	end
	-- A little less than on screen, as messages don't all take equally long
	local order = Brainrots.RarityById[Brainrots.ById[pickup.kind].rarity].order
	if race.holdId ~= id or now - race.holdAt < Config.HoldSeconds[order] * 0.7 then
		return
	end
	local reach = Config.GrabReach + 4 + Race.carrySpeed(race) * 0.35
	if (pickup.d - race.guard.d) ^ 2 + (pickup.x - race.guard.x) ^ 2 > reach ^ 2 then
		return
	end
	if not race.open and pickup.d > race.wall then -- not through the wall
		return
	end
	if #race.carry >= Sessions.capacity(session) then
		Remotes.Race:FireClient(session.player, "full")
		return
	end
	pick(race, pickup)
end

-- Throws one away to run faster
function Race.toss(session: Sessions.Session, index: any)
	local race = session.race :: Race?
	local now = Workspace:GetServerTimeNow()
	if not race or race.over or type(index) ~= "number" or not race.carry[index] or now < race.flungUntil or now < race.start then
		return
	end
	local kind = table.remove(race.carry, index) :: string
	Remotes.Race:FireClient(session.player, "carry", race.carry)
	Remotes.Race:FireClient(session.player, "tossed", kind, race.guard.d - 5, race.guard.x)
end

-- Walked back out through the entrance. The race is over for them, without a prize,
-- and they keep what they carry.
local function leave(race: Race)
	local bonus = (if #race.carry > 0 and not race.firstHome then Config.HomeBonus else 0) * (if race.fun.special == "golden" then Config.Special.GoldenPrize else 1)
	race.over = true
	running[race] = nil
	local session = race.session
	local player, data = session.player, session.data
	session.race = nil
	data.races += 1
	data.best = math.max(data.best, math.floor(race.best / Config.StudsPerMeter))
	gift(race)
	for _, kind in race.carry do
		table.insert(data.holding, kind)
	end
	session.dirty = true
	session.nextGate = Workspace:GetServerTimeNow() + 2
	player:SetAttribute("Racing", nil)
	local character = player.Character
	if character and rootOf(player) then
		character:PivotTo(if race.first then Bases.front(session.plot) else CFrame.lookAt(Vector3.new(0, HEIGHT, 18), Vector3.new(0, HEIGHT, 60)))
	end
	Sessions.earn(session, bonus)
	Remotes.Race:FireClient(player, "left", race.carry, bonus)
end

-- Back from the far valley, with nothing but a wish
local function wake(race: Race)
	race.over = true
	running[race] = nil
	local session = race.session
	session.race = nil
	session.data.races += 1
	session.data.tips.glance = true
	session.dirty = true
	session.nextGate = Workspace:GetServerTimeNow() + 2
	session.player:SetAttribute("Racing", nil)
	local character = session.player.Character
	if character and rootOf(session.player) then
		character:PivotTo(Bases.front(session.plot))
	end
	Remotes.Race:FireClient(session.player, "woke")
end

local function finish(race: Race)
	if race.glance then
		wake(race)
		return
	end
	race.over = true
	running[race] = nil
	local session = race.session
	local player, data = session.player, session.data
	session.race = nil
	-- Who got farthest. A tie goes to whoever was there first.
	local order = { { who = 0, best = race.best, at = race.bestAt, carry = race.carry } }
	for _, bot in race.bots do
		table.insert(order, { who = bot.index, best = bot.best, at = bot.bestAt, carry = bot.carry })
	end
	table.sort(order, function(a, b)
		return if a.best ~= b.best then a.best > b.best else a.at < b.at
	end)
	local place, results = 1, {}
	for i, one in order do
		if one.who == 0 then
			place = i
		end
		table.insert(results, { who = one.who, meters = math.floor(one.best / Config.StudsPerMeter), count = #one.carry })
	end
	local meters = race.best / Config.StudsPerMeter
	local prize = Economy.prize(meters, place, Sessions.bonus(session)) * (if race.fun.special == "golden" then Config.Special.GoldenPrize else 1)
	local record = meters > data.best + 1
	data.races += 1
	data.wins += if place == 1 then 1 else 0
	data.best = math.max(data.best, math.floor(meters))
	gift(race)
	for _, kind in race.carry do
		table.insert(data.holding, kind)
	end
	Sessions.earn(session, prize)
	session.nextGate = Workspace:GetServerTimeNow() + 2
	player:SetAttribute("Racing", nil)
	local character = player.Character
	if character and rootOf(player) then
		character:PivotTo(Bases.front(session.plot))
	end
	Remotes.Race:FireClient(player, "finish", { place = place, results = results, prize = prize, kinds = race.carry, meters = math.floor(meters), hits = race.fun.hits, record = record, caught = race.caught, first = race.first })
end

local function snapshot(race: Race)
	local hus = race.hus
	local out = { math.floor(hus.d * 10) / 10, math.floor(hus.x * 10) / 10, table.find(Husatron.Modes, hus.mode) :: number, math.floor(hus.speed) }
	for _, bot in race.bots do
		table.insert(out, math.floor(bot.d * 10) / 10)
		table.insert(out, math.floor(bot.x * 10) / 10)
		table.insert(out, if bot.state == "run" then 1 elseif bot.state == "trip" then 2 elseif bot.state == "home" then 4 else 3)
		table.insert(out, math.floor(bot.best))
	end
	Remotes.Snap:FireClient(race.session.player, out)
end

local function step(race: Race, now: number, dt: number)
	local session = race.session
	local root = rootOf(session.player)
	local guard = race.guard
	if root then
		local d, x = -root.Position.Z, root.Position.X
		if now < race.start then
			if d > race.from + 6 or d < race.from - START_D - 6 or math.abs(x) > Config.TrackHalfWidth then
				put(session.player, race.from, 0) -- no early starts
			end
			Guard.moved(guard, race.from, 0, now + 0.3)
		elseif now >= race.flungUntil then
			if Course.onBoost(x, d, 8 + dt * 80) then
				race.boostUntil = now + Config.BoostSeconds + 0.5
			end
			local speed = Race.carrySpeed(race) * (if now < race.boostUntil then Config.BoostTimes else 1) * (if now < race.hussUntil then Config.Huss.times elseif now < race.sprintUntil then Config.Sprint.times else 1)
			local landing = race.flungTo
			if landing and now >= race.flungUntil + 0.8 then
				race.flungTo = nil
				if d > landing + speed * 1.6 + 25 then -- didn't go where they were thrown
					put(session.player, landing, x)
					Guard.moved(guard, landing, x, now + 0.4)
					d = landing
				end
			end
			-- Only the pass opens the V.I.P rooms, each for one visit
			local room = Course.vip(x, d)
			if room and session.passes.vip and race.vips[room] and now >= race.vipUntil then
				put(session.player, d, OUT_X)
				Guard.moved(guard, d, OUT_X, now + 0.5)
				room, x = nil, OUT_X
			end
			local within = Config.TrackHalfWidth + (if room and session.passes.vip then 20 else 2)
			if not session.passes.vip and now >= race.vipTold and Course.vipDoor(x, d) then
				race.vipTold = now + 30
				Remotes.Race:FireClient(session.player, "vipOnly")
			end
			-- The first valley they are too slow for is closed. Speed that comes in the race opens more.
			if not race.open and not race.glance then
				local zone = Zones.closed(Economy.shown(Sessions.speed(session)), session.data.best)
				race.wall = math.max(race.wall, if zone then zone.from * Config.StudsPerMeter else math.huge)
				if d > race.wall + 3 and now >= guard.trustUntil then
					d = race.wall - 8
					put(session.player, d, x)
					Guard.moved(guard, d, x, now + 0.4)
				end
			end
			local inside = d > -10 and d < Config.TrackMeters * Config.StudsPerMeter + 4 and math.abs(x) < within and root.Position.Y > -20 and root.Position.Y < 60
			if inside and Guard.allow(guard, now, dt, d, x, speed) then
				if d > race.best and not race.glance then
					race.best, race.bestAt = d, now
				end
				if room then
					vip(race, room, now)
				end
				if d > AWAY_D and not race.glance then
					race.away = true
				elseif race.away and d < EXIT_D then
					leave(race)
					return
				end
			elseif now >= guard.trustUntil and now >= guard.holdUntil then
				put(session.player, guard.d, guard.x)
				Guard.pulled(guard, now + 0.4)
			end
		end
	end
	if now >= race.start + race.seconds then
		finish(race)
		return
	end
	if now < race.start then
		return
	end
	if race.jumpAt and now >= race.jumpAt then
		jump(race, now)
		return
	end
	local roll = roller(race)
	if race.slowAt then
		dt *= Config.First.slow
	end
	for i = #race.coming, 1, -1 do
		local one = race.coming[i]
		if now >= one.at then
			table.remove(race.coming, i)
			Remotes.Race:FireClient(session.player, "new", spawnAt(race, one.d))
		end
	end
	-- Brainrots whose time is up make room for others, unless someone is picking them up
	if now >= race.swapAt then
		race.swapAt = now + 0.5
		local gone, new = {}, {}
		for id, pickup in race.pickups do
			if now >= pickup.gone and not (id == race.holdId and now - race.holdAt < 3) then
				table.insert(gone, id)
			end
		end
		for _, id in gone do
			local old = race.pickups[id]
			race.pickups[id] = nil
			if not old.dropped then
				table.insert(new, spawnAt(race, old.d))
			end
		end
		if #gone > 0 then
			Remotes.Race:FireClient(session.player, "swap", gone, new)
		end
	end
	tickTraps(race, now)
	-- Power-ups, and the racers who swing back
	local fun = race.fun
	if fun.on and now >= race.flungUntil then
		local got, new = Fun.touch(fun, now, guard.d, guard.x, roll)
		for _, one in got do
			local rules = Config.Powers.ById[one.kind]
			if one.kind == "turbo" then
				race.boostUntil = now + rules.seconds + 0.5
			elseif one.kind == "shield" then
				fun.shieldUntil = now + rules.seconds
			elseif one.kind == "magnet" then
				fun.magnetUntil = now + rules.seconds
			else
				fun.giantUntil = now + rules.seconds
			end
			Remotes.Race:FireClient(session.player, "power", one.id, one.kind)
		end
		if #new > 0 then
			Remotes.Race:FireClient(session.player, "powers", new)
		end
		if now < fun.magnetUntil and now >= fun.pullAt and #race.carry < Sessions.capacity(session) then
			local best: Racers.Pickup?, far = nil, Config.Powers.Pull
			for _, pickup in race.pickups do
				local gone = math.sqrt((pickup.d - guard.d) ^ 2 + (pickup.x - guard.x) ^ 2)
				if gone < far and not pickup.mine and (race.open or pickup.d < race.wall) then -- the really rare ones have to be earned
					best, far = pickup, gone
				end
			end
			if best then
				fun.pullAt = now + Config.Powers.PullEach
				pick(race, best)
			end
		end
		local what, who = Fun.back(fun, now, dt, guard.d, guard.x, #race.carry, now < race.safeUntil, race.bots, roll)
		if what == "hit" then
			struck(race, who, now)
		elseif what then
			Remotes.Race:FireClient(session.player, what, who)
		end
	end
	-- A disaster changes some of the brainrots around the runner
	for _, storm in Race.storms do
		if roll() >= Storms.OnTrack * dt then
			continue
		end
		local able: { Racers.Pickup } = {}
		for id, pickup in race.pickups do
			if id ~= race.holdId and pickup.d > guard.d + 20 and pickup.d < guard.d + 380 and Storms.turn(pickup.kind, storm) then
				table.insert(able, pickup)
			end
		end
		if #able > 0 then
			local one = able[1 + math.floor(roll() * #able) % #able]
			one.kind = Storms.turn(one.kind, storm) :: string
			Remotes.Race:FireClient(session.player, "mutated", one.id, one.kind)
		end
	end
	local hus = race.hus
	for _, bot in race.bots do
		local chased = hus.mode == "chase" and bot.d > hus.d and bot.d - hus.d < 70 and math.abs(bot.x - hus.x) < 12
		Racers.step(bot, now, dt, race.pickups, chased, roll, if race.open or race.glance then math.huge else race.wall, function(who, pickup)
			table.insert(who.carry, pickup.kind)
			taken(race, pickup, who.index)
		end)
		if bot.state == "home" and not bot.told then
			bot.told = true
			Remotes.Race:FireClient(session.player, "botHome", bot.index, race.firstHome == nil)
			race.firstHome = race.firstHome or bot.index
		end
	end
	if hus.target ~= 0 then
		local bot = race.bots[hus.target]
		if now >= race.vipUntil or not bot or bot.state == "home" then
			hus.target = 0
		end
	end
	local legs = Race.carrySpeed(race)
	local runners: { [number]: Husatron.Runner } = { [0] = { d = guard.d, x = guard.x, safeUntil = math.max(race.safeUntil, race.vipUntil), best = race.best, least = Husatron.least(guard.d, Sessions.speed(session), legs) } }
	if race.glance and not race.jumpAt then -- he always gets them well before they get there
		local gap = math.sqrt((hus.d - guard.d) ^ 2 + (hus.x - guard.x) ^ 2)
		hus.rush = legs + gap / math.max(0.3, race.start + Config.Glance.hits - now)
	end
	if race.first and not race.missed then
		local rules = Config.First
		if hus.mode == "sleep" and now >= race.start + rules.comes then
			Husatron.pounce(hus, now, runners[0])
			hus.toD = guard.d + rules.lands
		elseif race.slowAt then
			hus.rush = 1.5
			race.safeUntil = now + 1 -- he never gets there
			if now > race.slowAt + rules.waits + 2 then
				away(race, now)
			end
		elseif hus.mode == "chase" then
			hus.rush = rules.rush
			if math.sqrt((hus.d - guard.d) ^ 2 + (hus.x - guard.x) ^ 2) < rules.slowAt then
				race.slowAt = now
				Remotes.Race:FireClient(session.player, "slow")
			end
		end
	end
	for i, bot in race.bots do
		runners[i] = bot :: any
	end
	Husatron.step(hus, now, dt, runners, #race.bots, now < race.vipUntil and hus.target == 0, function(who)
		catch(race, who, now)
	end)
	if not race.first and not race.glance and hus.mode == "chase" and hus.target == 0 then
		local far = gap(race)
		if now < race.vipUntil or now < race.safeUntil then
			race.near = false
		elseif far < Config.Husatron.CloseReach then
			race.near = true
		elseif race.near and far > Config.Husatron.CloseGone then
			local pay = escaped(race, now)
			if pay > 0 then
				Remotes.Race:FireClient(session.player, "close", pay)
			end
		end
	end
	snapshot(race)
end

-- Someone left, or their character came back after falling
function Race.cancel(session: Sessions.Session)
	local race = session.race :: Race?
	if race then
		race.over = true
		running[race] = nil
		session.race = nil
	end
end

function Race.returned(session: Sessions.Session)
	local race = session.race :: Race?
	if race then
		Guard.moved(race.guard, race.guard.d, race.guard.x, Workspace:GetServerTimeNow() + 1)
		put(session.player, race.guard.d, race.guard.x)
	end
end

-- Moves the clock forward by hand, for the test menu in Studio
function Race.jump(session: Sessions.Session, meters: number)
	local race = session.race :: Race?
	if race then
		local d = meters * Config.StudsPerMeter
		race.open = true
		Remotes.Race:FireClient(session.player, "open")
		Guard.moved(race.guard, d, 0, Workspace:GetServerTimeNow() + 1)
		put(session.player, d, 0)
	end
end

function Race.start()
	Players.CharacterAutoLoads = true
	local waited = 0
	RunService.Heartbeat:Connect(function(dt)
		waited += dt
		local now = Workspace:GetServerTimeNow()
		-- The end is checked every frame, so a race is never longer than it should be
		for race in table.clone(running) do
			if now >= race.start + race.seconds then
				step(race, now, 0)
			end
		end
		if waited >= STEP then
			local elapsed = math.min(waited, 0.25)
			waited = 0
			for race in table.clone(running) do
				step(race, now, elapsed)
			end
		end
	end)
end

return Race
