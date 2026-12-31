--!strict
-- Gives out the 7-day prizes, what the games on the court pay, and a new player's free lucky block. The server's clock decides what day it is.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Brainrots = require(Shared:WaitForChild("Brainrots"))
local Config = require(Shared:WaitForChild("Config"))
local Days = require(Shared:WaitForChild("Days"))
local Economy = require(Shared:WaitForChild("Economy"))
local Items = require(Shared:WaitForChild("Items"))
local Storms = require(Shared:WaitForChild("Storms"))
local Themes = require(Shared:WaitForChild("Themes"))
local Bases = require(script.Parent.Bases)
local Sessions = require(script.Parent.Sessions)
local Shop = require(script.Parent.Shop)

local Remotes = ReplicatedStorage:WaitForChild("Remotes")

local Prizes = {}

-- Hands over a prize of the 7 days or the wheel. The answer is what to call it.
function Prizes.give(session: Sessions.Session, prize: any): string
	local data = session.data
	session.dirty = true
	Sessions.climb(session)
	if prize.item then
		Sessions.boost(session, (Items.Products :: any)[prize.item])
	elseif prize.kind then
		Sessions.give(session, prize.kind)
		Bases.show(session)
	elseif prize.coins and ((not prize.trail and not prize.skin) or Days.had(prize, data.trails, data.skins)) then
		local amount = Days.coins(prize, data.peak)
		Sessions.earn(session, amount)
		return `${Economy.short(amount)}`
	elseif prize.trail then
		data.trails[prize.trail], data.trail = true, prize.trail
		Shop.wear(session)
	elseif prize.skin then
		data.skins[prize.skin], data.skin = true, prize.skin
		Bases.build(session)
	end
	return prize.name
end

-- Today's prize. True if they got one
function Prizes.claim(session: Sessions.Session): boolean
	local data = session.data
	local today = Days.today(os.time())
	if today <= data.prizeDay or session.race then
		return false
	end
	data.prizeDay = today
	data.prizes += 1
	local name = Prizes.give(session, Days.List[(data.prizes - 1) % #Days.List + 1])
	Sessions.note(session.player, `You got {name}!`, "big")
	return true
end

-- They finished a game on the basketball court. Their own screen counts the points, so what it
-- can pay is small, and only a few times a day.
function Prizes.game(session: Sessions.Session, id: any, points: any)
	if type(id) ~= "string" or not table.find(Config.Games, id) or type(points) ~= "number" or points ~= points or session.race then
		return
	end
	if session.player:GetAttribute("Trained") == nil then -- you only play on your own court
		return
	end
	local data, rules, now = session.data, Config.GamePay, os.clock()
	points = math.clamp(math.floor(points), 0, 1e5)
	local before = data.games[id] or 0
	data.games[id] = math.max(before, points)
	session.dirty = true
	local today = Days.today(os.time())
	if data.gamesPaid.day ~= today then
		data.gamesPaid = { day = today, times = 0 }
	end
	if points < 1 or data.gamesPaid.times >= rules.aDay or now < (session.nextGame or 0) then
		return
	end
	session.nextGame = now + rules.wait
	data.gamesPaid.times += 1
	Sessions.climb(session)
	local share = math.min(1, points / (Config.GamePar :: any)[id])
	local amount = math.max(1, math.floor(math.max(rules.least, data.peak * rules.seconds) * share))
	Sessions.earn(session, amount)
	local huss = points > before and before > 0 and data.moreHuss == 0
	if huss then
		data.moreHuss = 1
	end
	Remotes.Race:FireClient(session.player, "gamePaid", amount, huss, rules.aDay - data.gamesPaid.times)
end

-- A new player's free lucky block, after their first few minutes
function Prizes.gift(session: Sessions.Session, seconds: number)
	local data = session.data
	if data.egg ~= 1 and not session.race then
		local reward = 0
		if data.journey == 0 and data.instantUsed >= 1 then reward = 25000
		elseif data.journey == 1 and data.speed > 0 then reward = 75000
		elseif data.journey == 2 and data.instantUsed >= 5 then reward = 150000 end
		if reward > 0 then
			data.journey += 1
			Sessions.earn(session,reward)
			Sessions.note(session.player,`Goal {data.journey}/3 complete! +${Economy.short(reward)}`,"good")
		end
	end
	if data.gift <= 0 or data.egg == 1 then
		return
	end
	data.gift = math.max(0, data.gift - seconds)
	if data.gift == 0 then
		table.insert(data.blocks, Themes.at(os.time()).id)
		session.dirty = true
		Sessions.note(session.player, "Your free Lucky Block is here!", "big")
	end
end

-- The opening: everything the base has made so far flies to them
function Prizes.collect(session: Sessions.Session)
	if (session.data.races ~= 1 and session.data.races ~= 2) or session.data.tips.speed then
		return
	end
	local all = 0
	for _, item in session.data.items do
		all += Sessions.cashIn(session, item)
	end
	-- Always enough for the first level
	local short = (Economy.upgradePrice("speed", 0) or 0) - session.data.money
	if short > 0 and session.data.speed == 0 and session.data.races == 2 then
		Sessions.earn(session, short)
		all += short
	end
	session.dirty = true
	Remotes.Race:FireClient(session.player, "cash", 0, all)
end

-- The opening: a few meteors just for them, and the brainrot from their first race is worth more
function Prizes.meteor(session: Sessions.Session)
	if session.data.races ~= 1 or session.data.tips.storm then
		return
	end
	session.data.tips.storm = true
	local best: any, at = nil, 0
	for slot, item in Sessions.bySlot(session) do
		if not Brainrots.ById[item.kind].limited and not Brainrots.ById[item.kind].best and Storms.turn(item.kind, Config.First.storm) and (not best or Economy.earns(item.kind, item.level) > Economy.earns(best.kind, best.level)) then
			best, at = item, slot
		end
	end
	if best then
		best.kind = Storms.turn(best.kind, Config.First.storm) :: string
		session.data.found[Storms.bare(best.kind)] = true
		session.dirty = true
		Bases.show(session)
		Remotes.Race:FireClient(session.player, "meteor", best.kind, at)
	end
end

return Prizes
