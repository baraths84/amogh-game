--!strict
-- Everyone who is playing right now, and the only place where money and
-- brainrots change hands. Screens are told what changed; they never decide it.
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Auras = require(Shared:WaitForChild("Auras"))
local Brainrots = require(Shared:WaitForChild("Brainrots"))
local Config = require(Shared:WaitForChild("Config"))
local Economy = require(Shared:WaitForChild("Economy"))
local Zones = require(Shared:WaitForChild("Zones"))
local Items = require(Shared:WaitForChild("Items"))
local Themes = require(Shared:WaitForChild("Themes"))
local Storms = require(Shared:WaitForChild("Storms"))
local Skins = require(Shared:WaitForChild("Skins"))
local Data = require(script.Parent.Data)

local Remotes = ReplicatedStorage:WaitForChild("Remotes")

export type Session = {
	player: Player,
	data: Data.Save,
	plot: number, -- which base is theirs
	race: any?, -- the race they're in
	passes: { [string]: boolean },
	dirty: boolean, -- their screen needs the news
	built: string, -- what their base looked like last time it was built
	nextGate: number, -- when they may walk into the race again
	friends: number, -- how many bots race them, one for each Roblox friend
	fresh: boolean, -- never raced yet, until they have been put where the opening starts
	blockWeek: string?, -- the theme they saw when they last asked for a lucky block
	maySpin: boolean?, -- Roblox lets them buy random items
	friendBoost: number, -- 0.1 is 10% more money
	double: number?, -- until when the court trains twice as fast
	nextDouble: number?, -- when the x2 button may be used again
	nextGame: number?, -- when a game on the court may pay again
	special: string?, -- what kind of special race their next one is
	sure: string?, -- a rarity that will spawn in their next race
	asked: number, -- for slowing down anyone who sends too much
}

local Sessions = {}
Sessions.all = {} :: { [Player]: Session }

function Sessions.note(player: Player, text: string, tone: string?)
	Remotes.Note:FireClient(player, text, tone or "info")
end

-- Hands over a boost or helmets from the shop
function Sessions.boost(session: Session, item: any)
	if item.luck then
		local boosts = session.data.boosts
		if item.luck == 4 then
			-- 2x that still runs becomes 4x, and counts as a whole one at least: 2x and then 4x is 30 minutes of 4x
			boosts.luck4 += item.duration + (if boosts.luck2 > 0 then math.max(boosts.luck2, item.duration) else 0)
			boosts.luck2 = 0
		else
			boosts.luck2 += item.duration -- while 4x runs it waits, and starts after it
		end
	end
	for _, key in item.boosts or {} do
		session.data.boosts[key] += item.seconds or Items.BoostSeconds
	end
	session.data.helmets += item.helmets or 0
	session.data.spins += item.spins or 0
	session.dirty = true
end

-- Boosts run out while they play
function Sessions.tick(session: Session, seconds: number)
	local boosts = session.data.boosts
	local paused = boosts.luck4 > 0
	for key, left in boosts do
		if left > 0 and not (paused and key == "luck2") then
			boosts[key] = math.max(0, left - seconds)
			if boosts[key] == 0 then
				session.dirty = true
				Sessions.note(session.player, `{Items.BoostNames[key]} ran out`, "info")
			end
		end
	end
end

-- Their points of speed. The screen shows Economy.shown of them. plain leaves out Huss Juice and the aura spark.
function Sessions.speed(session: Session, plain: boolean?): number
	local speed = Economy.speed(session.data.speed, session.data.rebirths)
	if session.data.boosts.juice > 0 and not plain then
		speed *= Items.JuiceTimes
	end
	if not plain then
		speed *= Auras.times(session.data.aura)
	end
	return if session.passes.speed then speed * Items.SpeedTimes else speed
end

function Sessions.capacity(session: Session): number
	return Economy.capacity(session.data.backpack) + (if session.passes.bag then Items.ExtraBag else 0)
end

-- plain leaves out the Golden Bat
function Sessions.bonus(session: Session, plain: boolean?): number
	local bat = if session.data.boosts.bat > 0 and not plain then Items.BatTimes else 1
	return Economy.bonus(Skins.best(session.data.skins), session.data.rebirths) * (1 + Brainrots.pages(session.data.found) * Config.PageBonus) * (if session.passes.money then 2 else 1) * bat * (if plain then 1 else 1 + session.friendBoost)
end

-- How many studs a second they really run with empty hands
function Sessions.running(session: Session, plain: boolean?): number
	local number = Sessions.speed(session, plain)
	local legs = Economy.running(number)
	if plain then
		return legs
	end
	-- Legs grow much slower than the number does. An aura spark should be felt, so it does the rest.
	return math.max(legs, math.min(Config.TopSpeed, Economy.running(number / Auras.times(session.data.aura)) * Auras.times(session.data.aura)))
end

-- What one of theirs makes in a second, before their bonus. The ones from the Jingle Egg go by the best other one.
local tops: { [Session]: { at: number, best: number } } = setmetatable({}, { __mode = "k" }) :: any
function Sessions.earns(session: Session, kind: string, level: number): number
	if not Brainrots.ById[kind].best then
		return Economy.earns(kind, level)
	end
	local top = tops[session]
	if not top or os.clock() - top.at > 0.2 then -- worked out once for a whole list of them
		local best = 0
		for _, item in session.data.items do
			if not Brainrots.ById[item.kind].best then
				best = math.max(best, Economy.earns(item.kind, item.level))
			end
		end
		top = { at = os.clock(), best = best }
		tops[session] = top
	end
	return Economy.earns(kind, level, top.best)
end

-- What the whole base makes in a second
function Sessions.income(session: Session, plain: boolean?): number
	local total = 0
	for _, item in session.data.items do
		if item.slot then
			total += Sessions.earns(session, item.kind, item.level)
		end
	end
	return total * Sessions.bonus(session, plain)
end

-- Remembers the most they could make a second with their best brainrots out, so nobody
-- gets a low price in the item shop by hiding them
function Sessions.climb(session: Session)
	local data = session.data
	local all = {}
	for _, item in data.items do
		table.insert(all, Sessions.earns(session, item.kind, item.level))
	end
	table.sort(all, function(a, b)
		return a > b
	end)
	local total = 0
	for i = 1, math.min(#all, Economy.slots(data.baseLevel)) do
		total += all[i]
	end
	local now = total * Sessions.bonus(session, true)
	if now > data.peak then
		data.peak = now
		session.dirty = true
	end
end

-- This week's numbers for the top 10. A new week starts at zero, and the old one waits for its prize.
-- Weeks in Studio are below zero, so nothing that was only a test ever counts.
function Sessions.week(session: Session): Data.Week
	local data = session.data
	local id = Themes.week(os.time()) * (if RunService:IsStudio() then -1 else 1)
	if data.week.id ~= id then
		if data.week.id > 0 and (data.week.money > 0 or data.week.home > 0) then
			table.insert(data.waiting, data.week)
		end
		data.week = { id = id, money = 0, home = 0 }
	end
	return data.week
end

function Sessions.earn(session: Session, amount: number)
	amount = math.max(0, amount)
	session.data.money += amount
	session.data.earned += amount
	Sessions.week(session).money += amount
	session.dirty = true
end

-- Takes the money if they have it
function Sessions.pay(session: Session, price: number): boolean
	if session.data.money < price then
		return false
	end
	session.data.money -= price
	session.dirty = true
	return true
end

function Sessions.item(session: Session, id: any): (Data.Item?, number?)
	for index, item in session.data.items do
		if item.id == id then
			return item, index
		end
	end
	return nil, nil
end

local function bySlot(session: Session): { [number]: Data.Item }
	local out = {}
	for _, item in session.data.items do
		if item.slot then
			out[item.slot :: number] = item
		end
	end
	return out
end
Sessions.bySlot = bySlot

function Sessions.freeSlot(session: Session): number?
	local used = bySlot(session)
	for slot = 1, Economy.slots(session.data.baseLevel) do
		if not used[slot] then
			return slot
		end
	end
	return nil
end

-- Money waiting on an item goes to its owner before the item moves
function Sessions.cashIn(session: Session, item: Data.Item): number
	local amount = math.floor(item.cash)
	if amount >= 1 then
		item.cash -= amount
		Sessions.earn(session, amount)
	end
	return amount
end

-- Adds a brainrot. It takes a free slot, or the place of the worst one if it's better.
-- Puts it in the index. The last one of a valley means more money from now on.
local function discover(session: Session, kind: string)
	local found = session.data.found
	local plain = Storms.split(kind)
	local new = not found[plain]
	found[Storms.bare(kind)], found[plain] = true, true
	local home = Brainrots.ById[plain].home
	if new and Brainrots.complete(found, home) then
		Sessions.note(session.player, `You found all of {Zones.List[home].name}! +{math.floor(Config.PageBonus * 100 + 0.5)}% money forever!`, "big")
	end
end

function Sessions.give(session: Session, kind: string, itsLevel: number?): Data.Item?
	local level = itsLevel or 1
	local earns = Sessions.earns(session, kind, level)
	local data = session.data
	-- A limited or bound one always fits, and is never sold to make room
	local limited = Brainrots.ById[kind].limited == true or Brainrots.ById[kind].bound == true
	if not limited and #data.items >= Economy.room(data.rebirths) then
		-- No room at all, so the worst one is sold, which may be this one
		local worst: Data.Item? = nil
		for _, other in data.items do
			if not Brainrots.ById[other.kind].limited and not Brainrots.ById[other.kind].bound and (not worst or Sessions.earns(session, other.kind, other.level) < Sessions.earns(session, worst.kind, worst.level)) then
				worst = other
			end
		end
		local swap = worst ~= nil and Sessions.earns(session, worst.kind, worst.level) < earns
		Sessions.earn(session, (if swap and worst then Sessions.earns(session, worst.kind, worst.level) else earns) * Config.SellSeconds)
		Sessions.note(session.player, `Storage is full, so {Brainrots.ById[if swap and worst then worst.kind else kind].name} was sold`, "info")
		if not swap then
			discover(session, kind)
			return nil
		end
		Sessions.take(session, (worst :: Data.Item).id)
	end
	local item: Data.Item = { id = data.nextId, kind = kind, level = level, slot = nil, cash = 0 }
	data.nextId += 1
	table.insert(data.items, item)
	if not limited then
		discover(session, kind)
	end
	local slot = Sessions.freeSlot(session)
	if not slot then
		local worst: Data.Item? = nil
		for _, other in data.items do
			if other.slot and (not worst or Sessions.earns(session, other.kind, other.level) < Sessions.earns(session, worst.kind, worst.level)) then
				worst = other
			end
		end
		if worst and Sessions.earns(session, worst.kind, worst.level) < earns then
			Sessions.cashIn(session, worst)
			slot, worst.slot = worst.slot, nil
		end
	end
	item.slot = slot
	session.dirty = true
	return item
end

function Sessions.take(session: Session, id: number): Data.Item?
	local item, index = Sessions.item(session, id)
	if item and index then
		Sessions.cashIn(session, item)
		table.remove(session.data.items, index)
		session.dirty = true
	end
	return item
end

-- Common, Uncommon, Legendary, Brainrot God, Secret, Fantastic
local hatchSeconds = Config.HatchSeconds
-- Eggs live outside the inventory until the deadline, so they cannot earn or trade.
function Sessions.deposit(session: Session, index: number): number
	local holding = {table.remove(session.data.holding,index)}
	local now = workspace:GetServerTimeNow()
	local timed = 0
	for _, kind in holding do
		local order = Brainrots.RarityById[Brainrots.ById[kind].rarity].order
		local data = session.data
		local delaySeconds = hatchSeconds[order]
		if data.instantUsed < 10 then
			data.instantUsed += 1
			delaySeconds = 0
		else
			timed += 1
		end
		table.insert(data.incubating, { kind = kind, id = data.nextNest, ready = now + delaySeconds })
		data.nextNest += 1
	end
	if #holding > 0 then
		Sessions.week(session).home += #holding
		local data = session.data
		local today = os.time() // 86400
		if today > data.dailyDate then data.dailyDate, data.dailyEggs = today, 0 end
		if data.dailyEggs < 3 then
			data.dailyEggs = math.min(3,data.dailyEggs+#holding)
			if data.dailyEggs == 3 then
				data.helmets += 1
				Sessions.note(session.player,"Daily goal complete! +1 helmet","good")
			end
		end
		session.dirty = true
	end
	return timed
end

-- Tells a player's own screen how things stand
function Sessions.push(session: Session)
	session.dirty = false
	local data = session.data
	local items = {}
	for _, item in data.items do
		table.insert(items, { id = item.id, kind = item.kind, level = item.level, slot = item.slot, pays = if Brainrots.ById[item.kind].best then Sessions.earns(session, item.kind, item.level) else nil })
	end
	local shells = {}
	for _, egg in data.incubating do
		table.insert(shells, {id=egg.id, ready=egg.ready, locked=egg.locked, rarity=Brainrots.ById[egg.kind].rarity})
	end
	Remotes.State:FireClient(session.player, {
		shells=shells, claimed=data.claimed, journey=data.journey, instantUsed=data.instantUsed, dailyDate=data.dailyDate, dailyEggs=data.dailyEggs,
		money = data.money, speed = data.speed, strength = data.strength, backpack = data.backpack,
		skins = data.skins, skin = data.skin, trails = data.trails, trail = data.trail, auras = data.auras, aura = data.aura, gift = data.gift, gamesPaid = data.gamesPaid, peak = data.peak, stock = data.stock,
		rebirths = data.rebirths, baseLevel = data.baseLevel, best = data.best, races = data.races, wins = data.wins,
		items = items, pendingEggs = #data.incubating, holding = data.holding, found = data.found, tips = data.tips,
		speedFactor = Sessions.speed(session)/Economy.speed(data.speed,data.rebirths), speedShown = Economy.shown(Sessions.speed(session)), runSpeed = Sessions.running(session), capacity = Sessions.capacity(session),
		income = Sessions.income(session), bonus = Sessions.bonus(session), passes = session.passes, friendBoost = session.friendBoost, plot = session.plot,
		boosts = data.boosts, helmets = data.helmets, trainer = data.trainer, huss = data.huss, egg = data.egg, prizeDay = data.prizeDay, prizes = data.prizes, games = data.games,
		wheelDay = data.wheelDay, spins = data.spins, blocks = data.blocks, maySpin = session.maySpin == true,
	})
	local stats = session.player:FindFirstChild("leaderstats")
	if stats then
		(stats:FindFirstChild("Speed") :: IntValue).Value = math.floor(math.min(Economy.shown(Sessions.speed(session)), 9e15));
		(stats:FindFirstChild("Money/s") :: StringValue).Value = "$" .. Economy.rate(Sessions.income(session))
	end
end

return Sessions
