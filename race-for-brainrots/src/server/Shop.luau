--!strict
-- Upgrades, better bases, rebirths and selling: everything bought with money.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Brainrots = require(Shared:WaitForChild("Brainrots"))
local Config = require(Shared:WaitForChild("Config"))
local Economy = require(Shared:WaitForChild("Economy"))
local Bases = require(script.Parent.Bases)
local Data = require(script.Parent.Data)
local Sessions = require(script.Parent.Sessions)

local Shop = {}

local function poor(session: Sessions.Session, price: number)
	Sessions.note(session.player, `You need ${Economy.short(price - session.data.money)} more`, "bad")
end

-- count is 1, 5 or 10 levels at once
function Shop.upgrade(session: Sessions.Session, which: any, count: any)
	if type(which) ~= "string" or not (Config.Upgrades :: any)[which] or session.race then
		return
	end
	local many = if count == 5 or count == 10 then count else 1
	local levels = session.data :: any
	local price = Economy.upgradesPrice(which, levels[which], many)
	if not price then
		return
	end
	if not Sessions.pay(session, price) then
		poor(session, price)
		return
	end
	levels[which] += many
	Sessions.note(session.player, if which == "speed" then "You run faster!" elseif which == "strength" then "You carry heavy things faster!" else "You can carry one more brainrot!", "good")
end

function Shop.base(session: Sessions.Session)
	local price = Economy.basePrice(session.data.tier)
	if not price then
		return
	end
	if not Sessions.pay(session, price) then
		poor(session, price)
		return
	end
	session.data.tier += 1
	Bases.build(session)
	local tier = Config.BaseTiers[session.data.tier]
	Sessions.note(session.player, `{tier.name}! Your base now earns {tier.bonus}x`, "good")
end

-- Starts over with money and upgrades, for 1.5x money forever. Brainrots stay.
function Shop.rebirth(session: Sessions.Session)
	if session.race then
		return
	end
	local data = session.data
	local price = Economy.rebirthPrice(data.rebirths)
	if data.money < price then
		poor(session, price)
		return
	end
	local before = Economy.slots(data.rebirths)
	data.rebirths += 1
	data.money, data.speed, data.strength, data.backpack = 0, data.paid.speed, data.paid.strength, 0 -- what Robux paid for stays
	-- Fill the new slots with the best of what's in storage
	local spare: { Data.Item } = {}
	for _, item in data.items do
		item.cash = 0
		if not item.slot then
			table.insert(spare, item)
		end
	end
	table.sort(spare, function(a, b)
		return Brainrots.ById[a.kind].income > Brainrots.ById[b.kind].income
	end)
	for i = 1, math.min(#spare, Economy.slots(data.rebirths) - before) do
		spare[i].slot = Sessions.freeSlot(session)
	end
	session.dirty = true
	Bases.build(session)
	Bases.show(session)
	local slots = Economy.slots(data.rebirths) - before
	local text = `Rebirth {data.rebirths}! All money is now {Config.Rebirth.money}x more`
	if slots > 1 then
		text ..= `, and you have a new floor with {slots} slots!`
	elseif slots == 1 then
		text ..= ", and you have a new slot!"
	else
		text ..= "!"
	end
	Sessions.note(session.player, text, "big")
end

-- Swaps a stored brainrot in, or takes a standing one out
function Shop.place(session: Sessions.Session, id: any)
	local item = Sessions.item(session, id)
	if not item then
		return
	end
	if item.slot then
		Sessions.cashIn(session, item)
		item.slot = nil
	else
		local slot = Sessions.freeSlot(session)
		if not slot then
			Sessions.note(session.player, "Your base is full. Store one first", "bad")
			return
		end
		item.slot = slot
	end
	session.dirty = true
	Bases.show(session)
end

-- Puts the best earners on the slots
function Shop.best(session: Sessions.Session)
	local items = table.clone(session.data.items)
	table.sort(items, function(a, b)
		local x, y = Brainrots.ById[a.kind].income, Brainrots.ById[b.kind].income
		return if x ~= y then x > y else a.id < b.id
	end)
	local slots = Economy.slots(session.data.rebirths)
	for i, item in items do
		Sessions.cashIn(session, item)
		item.slot = if i <= slots then i else nil
	end
	session.dirty = true
	Bases.show(session)
end

function Shop.sell(session: Sessions.Session, id: any)
	local item = if type(id) == "number" then Sessions.take(session, id) else nil
	if item then
		local price = Brainrots.ById[item.kind].income * Config.SellSeconds
		Sessions.earn(session, price)
		Sessions.note(session.player, `Sold {Brainrots.ById[item.kind].name} for ${Economy.short(price)}`, "good")
		Bases.show(session)
	end
end

return Shop
