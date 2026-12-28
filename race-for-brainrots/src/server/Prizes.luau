--!strict
-- Gives out the 7-day prizes. The server's clock decides what day it is.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Days = require(Shared:WaitForChild("Days"))
local Economy = require(Shared:WaitForChild("Economy"))
local Items = require(Shared:WaitForChild("Items"))
local Bases = require(script.Parent.Bases)
local Sessions = require(script.Parent.Sessions)
local Shop = require(script.Parent.Shop)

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

return Prizes
