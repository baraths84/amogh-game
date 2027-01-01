--!strict
-- What gets saved for each player, and the check that keeps a save sensible.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Auras = require(Shared:WaitForChild("Auras"))
local Brainrots = require(Shared:WaitForChild("Brainrots"))
local Config = require(Shared:WaitForChild("Config"))
local Economy = require(Shared:WaitForChild("Economy"))
local Skins = require(Shared:WaitForChild("Skins"))
local Stock = require(Shared:WaitForChild("Stock"))
local Themes = require(Shared:WaitForChild("Themes"))

export type Item = { id: number, kind: string, level: number, slot: number?, cash: number }
export type Week = { id: number, money: number, home: number }
export type Save = {
	scale: number, -- how big the money numbers were when this was saved (Config.MoneyScale)
	money: number,
	earned: number, -- all money ever made, for the leaderboard
	speed: number,
	strength: number,
	backpack: number,
	skins: { [string]: boolean }, -- looks for the base they own...
	skin: string, -- ...and the one it has now
	trails: { [string]: boolean },
	trail: string, -- the one they run with, or ""
	auras: { [string]: boolean }, -- aura sparks they own...
	aura: string, -- ...and the one they have on, or ""
	gift: number, -- seconds a new player still waits for their free lucky block. 0 is done.
	gamesPaid: { day: number, times: number }, -- how many games on the court paid something that day
	moreHuss: number, -- extra husses for the next race, won on the court
	peak: number, -- the most money a second they ever made. Item shop prices follow it.
	stock: { day: number, bought: { [string]: number } }, -- what they bought in the item shop that day
	rebirths: number, baseLevel: number,
	best: number, -- farthest run, in meters
	races: number,
	wins: number,
	nextId: number,
	items: { Item },
	incubating: { { kind: string, ready: number, id: number, locked: boolean? } }, nextNest: number, instantUsed: number, journey: number, dailyDate: number, dailyEggs: number,
	holding: { string }, -- won in a race, but not carried into the base yet
	found: { [string]: boolean }, claimed: {[string]:boolean},
	tips: { [string]: boolean }, -- hints already shown
	seen: number, -- when they last played
	receipts: { [string]: number },
	robux: number, -- spent in this game, for the leaderboard
	boosts: { [string]: number }, -- seconds left of what was bought in the shop
	trainer: number, -- 0 is not bought yet
	huss: number, -- huss level
	hussTrained: number, -- on the way to the next one
	egg: number, -- the big egg: 1 is waiting, 2 is hatched
	prizeDay: number, -- the day of their last 7-day prize
	prizes: number, -- how many they have had
	games: { [string]: number }, -- best scores on the court, only for fun
	wheelDay: number, -- the day of their last free spin
	spins: number, -- paid for and not used yet
	blocks: { string }, -- lucky blocks they still have to open, each with its theme
	week: Week, -- this week, for the top 10
	waiting: { Week }, -- weeks that are over, but not looked at yet
	helmets: number, -- bonks that won't take their brainrots
	paid: { speed: number, strength: number }, -- levels bought with Robux, which a rebirth keeps
}

local Data = {}

function Data.new(): Save
	return {
		scale = Config.MoneyScale, money = 0, earned = 0, speed = 0, strength = 0, backpack = 0, rebirths = 0, baseLevel = 0,
		skins = { classic = true, stealth = true }, skin = "classic", trails = {}, trail = "", auras = {}, aura = "", gift = Config.GiftAfter, gamesPaid = { day = 0, times = 0 }, moreHuss = 0, peak = 0, stock = { day = 0, bought = {} },
		best = 0, races = 0, wins = 0, nextId = 1, items = {}, incubating = {}, nextNest = 1, instantUsed = 0, journey = 0, dailyDate = 0, dailyEggs = 0, holding = {}, found = {}, claimed = {}, tips = {}, seen = 0, receipts = {}, robux = 0,
		paid = { speed = 0, strength = 0 }, boosts = { juice = 0, bat = 0, luck2 = 0, luck4 = 0, helm = 0 }, helmets = 0,
		trainer = 0, huss = 0, hussTrained = 0, egg = 1, prizeDay = 0, prizes = 0, games = {}, wheelDay = 0, spins = 0, blocks = {}, week = { id = 0, money = 0, home = 0 }, waiting = {},
	}
end

-- There is no maximum in the game. These only keep a broken save from breaking more.
local MOST_MONEY, MOST_LEVELS = 1e300, 1e6

local function number(value: any, most: number): number
	return if type(value) == "number" and value == value then math.clamp(value, 0, most) else 0
end

local function flags(value: any): { [string]: boolean }
	local out = {}
	if type(value) == "table" then
		for key, on in value do
			if type(key) == "string" and on == true then
				out[key] = true
			end
		end
	end
	return out
end

-- Rebuilds a save from whatever was stored, dropping anything that makes no sense
function Data.clean(raw: any): Save
	local data = Data.new()
	if type(raw) ~= "table" then
		return data
	end
	-- Everything costs and earns more since file 17, so older money becomes more too
	local grown = Config.MoneyScale / math.clamp(number(raw.scale, Config.MoneyScale), 1, Config.MoneyScale)
	local function cash(value: any): number
		return math.min(number(value, MOST_MONEY) * grown, MOST_MONEY)
	end
	data.money = cash(raw.money)
	data.earned = cash(raw.earned)
	data.robux = math.floor(number(raw.robux, 1e9))
	data.speed = math.floor(number(raw.speed, MOST_LEVELS))
	data.strength = math.floor(number(raw.strength, MOST_LEVELS))
	data.backpack = math.floor(number(raw.backpack, Config.Upgrades.backpack.max))
	for id in flags(raw.skins) do
		if Skins.ById[id] then
			data.skins[id] = true
		end
	end
	for i = 2, math.min(number(raw.tier, 5), 5) do -- saves from before there were skins to choose from
		data.skins[Skins.List[i].id] = true
	end
	data.skin = if data.skins[raw.skin] then raw.skin else "classic"
	for id in flags(raw.trails) do
		if Stock.ById[id] and Stock.ById[id].trail then
			data.trails[id] = true
		end
	end
	data.trail = if data.trails[raw.trail] then raw.trail else ""
	for id in flags(raw.auras) do
		if Auras.ById[id] then
			data.auras[id] = true
		end
	end
	data.aura = if data.auras[raw.aura] then raw.aura else ""
	data.gift = if raw.gift == nil then (if number(raw.races, 1e9) == 0 then Config.GiftAfter else 0) else number(raw.gift, Config.GiftAfter)
	if type(raw.gamesPaid) == "table" then
		data.gamesPaid = { day = number(raw.gamesPaid.day, 1e9), times = number(raw.gamesPaid.times, 1000) }
	end
	data.moreHuss = math.floor(number(raw.moreHuss, 1))
	data.peak = cash(raw.peak)
	if type(raw.stock) == "table" and type(raw.stock.bought) == "table" then
		data.stock.day = number(raw.stock.day, 1e9)
		for id in Stock.ById do
			data.stock.bought[id] = number(raw.stock.bought[id], 1000)
		end
	end
	data.rebirths = math.floor(number(raw.rebirths, 1000))
	data.baseLevel = if raw.baseLevel == nil then math.min(#Config.BasePrices, Economy.legacyExtra(data.rebirths)) else math.floor(number(raw.baseLevel, #Config.BasePrices))
	data.best = number(raw.best, Config.TrackMeters)
	data.races = math.floor(number(raw.races, 1e9))
	data.journey = math.floor(number(raw.journey,3))
	data.dailyDate = math.floor(number(raw.dailyDate,1e8))
	data.dailyEggs = math.floor(number(raw.dailyEggs,3))
	data.instantUsed = math.floor(number(raw.instantUsed, 10))
	data.wins = math.floor(number(raw.wins, 1e9))
	data.seen = number(raw.seen, 1e12)
	data.trainer = math.floor(number(raw.trainer, Config.Trainer.most))
	data.huss = math.floor(number(raw.huss, Config.Huss.most))
	data.hussTrained = number(raw.hussTrained, 1e9)
	data.egg = if raw.egg == 1 then 1 elseif raw.egg == nil and (data.seen == 0 or data.races == 0) then 1 else 2 -- one each, ever
	data.found = flags(raw.found)
	data.claimed = flags(raw.claimed)
	data.tips = flags(raw.tips)
	if (raw.egg == nil and data.egg == 2) or data.tips.prizes then -- they played before there was an opening
		for _, name in Config.Opening do
			data.tips[name] = true
		end
	end
	if type(raw.games) == "table" then
		for _, id in Config.Games do
			data.games[id] = math.floor(number(raw.games[id], 1e5))
		end
	end
	data.prizeDay = number(raw.prizeDay, 1e9)
	data.wheelDay = number(raw.wheelDay, 1e9)
	data.spins = math.floor(number(raw.spins, 1e5))
	if type(raw.blocks) == "table" then
		for _, id in raw.blocks do
			if id == "jingle" or Themes.ById[id] then
				table.insert(data.blocks, id)
			end
		end
	end
	data.prizes = math.floor(number(raw.prizes, 1e9))
	local function week(one: any): Week?
		if type(one) ~= "table" or type(one.id) ~= "number" or one.id % 1 ~= 0 then
			return nil
		end
		return { id = one.id, money = cash(one.money), home = number(one.home, 1e9) }
	end
	data.week = week(raw.week) or data.week
	if type(raw.waiting) == "table" then
		for _, one in raw.waiting do
			local old = week(one)
			if old and old.id > 0 and #data.waiting < 8 then
				table.insert(data.waiting, old)
			end
		end
	end
	local slots, taken, highest = Economy.slots(data.baseLevel), {}, 0
	if type(raw.items) == "table" then
		for _, item in raw.items do
			if type(item) == "table" and Brainrots.ById[item.kind] and (#data.items < Economy.room(data.rebirths) or Brainrots.ById[item.kind].limited or Brainrots.ById[item.kind].bound) then
				highest += 1
				local slot = item.slot
				if type(slot) ~= "number" or slot < 1 or slot > slots or slot % 1 ~= 0 or taken[slot] then
					slot = nil
				else
					taken[slot] = true
				end
				table.insert(data.items, { id = highest, kind = item.kind, level = math.max(1, math.floor(number(item.level, 500))), slot = slot, cash = cash(item.cash) })
			end
		end
	end
	data.nextId = highest + 1
	if type(raw.incubating) == "table" then
		for _, saved in raw.incubating do
			if type(saved) == "table" and type(saved.kind) == "string" and Brainrots.ById[saved.kind] then
				local ready = number(saved.ready, os.time() + 18001)
				table.insert(data.incubating, {kind = saved.kind, locked = saved.locked == true, ready = ready, id = data.nextNest})
				data.nextNest += 1
			end
		end
	end
	if type(raw.holding) == "table" then
		for _, kind in raw.holding do
			if Brainrots.ById[kind] then
				table.insert(data.holding, kind)
			end
		end
	end
	if type(raw.paid) == "table" then
		data.paid.speed = math.floor(number(raw.paid.speed, MOST_LEVELS))
		data.paid.strength = math.floor(number(raw.paid.strength, MOST_LEVELS))
	end
	if type(raw.boosts) == "table" then
		for key in data.boosts do
			data.boosts[key] = number(raw.boosts[key], 1e7)
		end
	end
	data.helmets = math.floor(number(raw.helmets, 1e5))
	if type(raw.receipts) == "table" then
		for id, at in raw.receipts do
			if type(id) == "string" and type(at) == "number" then
				data.receipts[id] = at
			end
		end
	end
	return data
end

return Data
