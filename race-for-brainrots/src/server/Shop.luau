--!strict
-- Upgrades, better bases, rebirths and selling: everything bought with money.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Auras = require(Shared:WaitForChild("Auras"))
local Brainrots = require(Shared:WaitForChild("Brainrots"))
local Config = require(Shared:WaitForChild("Config"))
local Economy = require(Shared:WaitForChild("Economy"))
local Items = require(Shared:WaitForChild("Items"))
local Skins = require(Shared:WaitForChild("Skins"))
local Stock = require(Shared:WaitForChild("Stock"))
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

-- Buys a look for the base, or changes to one they own
function Shop.skin(session: Sessions.Session, id: any)
	local data = session.data
	local skin = if type(id) == "string" then Skins.ById[id] else nil
	if not skin or session.race then
		return
	end
	if not data.skins[id] then
		if skin.limited then
			Sessions.note(session.player, if id == "party" then "This one is the day 7 prize" else "This one only comes to the item shop", "info")
			return
		elseif skin.needs and data.best < skin.needs then
			Sessions.note(session.player, `Run to valley {math.floor(skin.needs / 100) + 1} first`, "bad")
			return
		elseif not Sessions.pay(session, skin.price) then
			poor(session, skin.price)
			return
		end
		data.skins[id] = true
		Sessions.note(session.player, `{skin.name} Base! Your base earns {Skins.best(data.skins)}x`, "big")
	end
	data.skin = id
	session.dirty = true
	Bases.build(session)
end

-- Something from the item shop, or a trail they own on or off
function Shop.coin(session: Sessions.Session, id: any)
	local data = session.data
	local good = if type(id) == "string" then Stock.ById[id] else nil
	if not good or session.race then
		return
	end
	if data.trails[id] then
		data.trail = if data.trail == id then "" else id
		session.dirty = true
		Shop.wear(session)
		return
	elseif good.skin and data.skins[good.skin] then
		Shop.skin(session, good.skin)
		return
	end
	local day = Stock.day(os.time())
	if not good.item then
		local today, wait = Stock.rare(day)
		if today ~= good or wait > 0 then
			return
		end
	end
	if data.stock.day ~= day then
		data.stock = { day = day, bought = {} }
	end
	local had = data.stock.bought[id] or 0
	if had >= good.aDay then
		Sessions.note(session.player, "Sold out for today. Come back tomorrow!", "bad")
		return
	end
	Sessions.climb(session)
	local price = Stock.price(good, data.peak)
	if not Sessions.pay(session, price) then
		poor(session, price)
		return
	end
	data.stock.bought[id] = had + 1
	if good.item then
		Sessions.boost(session, (Items.Products :: any)[good.item])
	elseif good.skin then
		data.skins[good.skin], data.skin = true, good.skin
		Bases.build(session)
	else
		data.trails[id], data.trail = true, id
		Shop.wear(session)
	end
	Sessions.note(session.player, `{good.name} is yours!`, "big")
end

-- An aura spark: the free one from Don Voltino, one to buy, or one they own on or off
function Shop.aura(session: Sessions.Session, id: any)
	local data = session.data
	if session.race then
		return
	end
	if not data.auras[Auras.First] then
		data.auras[Auras.First], data.aura = true, Auras.First
		session.dirty = true
		Shop.wear(session)
	end
	local aura = if type(id) == "string" then Auras.ById[id] else nil
	if not aura then
		return
	end
	if data.auras[id] then
		data.aura = if data.aura == id then "" else id
	elseif Sessions.pay(session, aura.price) then
		data.auras[id], data.aura = true, id -- AuraView.luau says so once it has landed
	else
		poor(session, aura.price)
		return
	end
	session.dirty = true
	Shop.wear(session)
end

-- Puts their trail on their back, and their aura spark around them
function Shop.wear(session: Sessions.Session)
	local character = session.player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not root then
		return
	end
	(character :: Model):SetAttribute("Aura", if session.data.aura ~= "" then session.data.aura else nil)
	for _, old in root:GetChildren() do
		if old.Name == "HussTrail" then
			old:Destroy()
		end
	end
	local good = Stock.ById[session.data.trail]
	local colors = good and good.trail
	if not colors then
		return
	end
	local ends = {}
	for i, y in { 1.6, -2.4 } do
		local at = Instance.new("Attachment")
		at.Name = "HussTrail"
		at.Position = Vector3.new(0, y, 0.6)
		at.Parent = root
		ends[i] = at
	end
	local points = {}
	for i, color in colors do
		table.insert(points, ColorSequenceKeypoint.new((i - 1) / (#colors - 1), color))
	end
	local new = Instance.new("Trail")
	new.Name = "HussTrail"
	new.Attachment0, new.Attachment1 = ends[1], ends[2]
	new.Color = ColorSequence.new(points)
	new.Transparency = NumberSequence.new(0.15, 1)
	new.WidthScale = NumberSequence.new(1, 0.3)
	new.Lifetime = 0.7
	new.LightInfluence = 0
	new.FaceCamera = true
	new.Parent = root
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
		return Sessions.earns(session, a.kind, a.level) > Sessions.earns(session, b.kind, b.level)
	end)
	for i = 1, math.min(#spare, Economy.slots(data.rebirths) - before) do
		spare[i].slot = Sessions.freeSlot(session)
	end
	session.dirty = true
	Bases.build(session)
	Bases.show(session)
	local slots = Economy.slots(data.rebirths) - before
	local text = `Rebirth {data.rebirths}! {Config.Rebirth.money}x money`
	if slots > 1 then
		text ..= `, and a new floor with {slots} slots!`
	elseif slots == 1 then
		text ..= ", and a new slot!"
	else
		text ..= "!"
	end
	Sessions.note(session.player, text, "big")
end

-- One level up for the brainrot on this slot of their own base
function Shop.level(session: Sessions.Session, slot: any)
	local item = if type(slot) == "number" and not session.race then Sessions.bySlot(session)[slot] else nil
	if not item then
		return
	end
	if Brainrots.ById[item.kind].best then
		Sessions.note(session.player, "This one grows by itself: always 10% better than your best other brainrot!", "info")
		return
	end
	local price = Economy.levelPrice(item.kind, item.level)
	if not Sessions.pay(session, price) then
		poor(session, price)
		return
	end
	item.level += 1
	Bases.show(session)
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
		local x, y = Sessions.earns(session, a.kind, a.level), Sessions.earns(session, b.kind, b.level)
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
	local one = if type(id) == "number" then (Sessions.item(session, id)) else nil
	if one and Brainrots.ById[one.kind].limited then
		Sessions.note(session.player, if Brainrots.ById[one.kind].bound then "You only get one of these, so it can't be sold!" else "Only 10 of these exist, so it can't be sold!", "info")
		return
	end
	local item = if one then Sessions.take(session, one.id) else nil
	if item then
		local price = Sessions.earns(session, item.kind, item.level) * Config.SellSeconds
		Sessions.earn(session, price)
		Sessions.note(session.player, `Sold {Brainrots.ById[item.kind].name} for ${Economy.short(price)}`, "good")
		Bases.show(session)
	end
end

return Shop
