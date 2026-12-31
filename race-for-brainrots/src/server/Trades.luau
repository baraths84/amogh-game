--!strict
-- Two players swap brainrots. Both see both sides, any change takes away both
-- READYs, and the swap happens only after both stay ready for 5 seconds.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Brainrots = require(Shared:WaitForChild("Brainrots"))
local Config = require(Shared:WaitForChild("Config"))
local Economy = require(Shared:WaitForChild("Economy"))
local Bases = require(script.Parent.Bases)
local Data = require(script.Parent.Data)
local Sessions = require(script.Parent.Sessions)

local Remotes = ReplicatedStorage:WaitForChild("Remotes")

type Side = { session: Sessions.Session, offer: { number }, ready: boolean }
type Trade = { sides: { Side }, swapAt: number?, turn: number }

local Trades = {}
Trades.save = nil :: ((Sessions.Session) -> ())? -- set by init, to save right after a swap
local trades: { [Player]: Trade } = {}
local asks: { [Player]: { [Player]: number } } = {} -- who asked whom, and until when

local function tell(trade: Trade)
	for i, side in trade.sides do
		local other = trade.sides[3 - i]
		local function kinds(from: Side)
			local out = {}
			for _, id in from.offer do
				local item = Sessions.item(from.session, id)
				if item then
					table.insert(out, { id = id, kind = item.kind, level = item.level })
				end
			end
			return out
		end
		Remotes.Trade:FireClient(side.session.player, "show", {
			name = other.session.player.DisplayName, mine = kinds(side), theirs = kinds(other),
			ready = side.ready, theirReady = other.ready, swapping = trade.swapAt ~= nil,
		})
	end
end

function Trades.stop(player: Player, why: string)
	local trade = trades[player]
	if trade then
		for _, side in trade.sides do
			trades[side.session.player] = nil
			Remotes.Trade:FireClient(side.session.player, "end", why)
		end
	end
end

function Trades.ask(session: Sessions.Session, userId: any)
	local player = session.player
	local other = type(userId) == "number" and Players:GetPlayerByUserId(userId) or nil
	local theirs = other and Sessions.all[other]
	if not other or not theirs or other == player or trades[player] or session.race then
		return
	end
	if trades[other] or theirs.race then
		Sessions.note(player, `{other.DisplayName} is busy right now`, "bad")
		return
	end
	local mine = asks[other] and asks[other][player]
	if mine and os.clock() < mine then -- they already asked, so this is a yes
		asks[other][player] = nil
		local trade: Trade = { sides = { { session = theirs, offer = {}, ready = false }, { session = session, offer = {}, ready = false } }, turn = 0 }
		trades[player], trades[other] = trade, trade
		tell(trade)
		return
	end
	asks[player] = asks[player] or {}
	if (asks[player][other] or 0) > os.clock() + 20 then
		return -- asked a moment ago
	end
	asks[player][other] = os.clock() + 30
	Sessions.note(player, `Asked {other.DisplayName} to trade`, "info")
	Remotes.Trade:FireClient(other, "asked", player.UserId, player.DisplayName)
end

local function sideOf(trade: Trade, player: Player): Side
	return if trade.sides[1].session.player == player then trade.sides[1] else trade.sides[2]
end

local function swap(trade: Trade)
	local a, b = trade.sides[1], trade.sides[2]
	for i, side in trade.sides do
		local other = trade.sides[3 - i]
		for _, id in side.offer do
			if not Sessions.item(side.session, id) then
				Trades.stop(side.session.player, "Something changed, so the trade was stopped")
				return
			end
		end
		if #side.session.data.items - #side.offer + #other.offer > Economy.room(side.session.data.rebirths) then
			Trades.stop(side.session.player, `{side.session.player.DisplayName} has no room for that`)
			return
		end
	end
	local moving: { { Data.Item } } = { {}, {} }
	for i, side in trade.sides do
		for _, id in side.offer do
			local item = Sessions.take(side.session, id)
			if item then
				table.insert(moving[i], item)
			end
		end
	end
	for i, side in trade.sides do
		for _, item in moving[3 - i] do
			Sessions.give(side.session, item.kind, item.level)
		end
		Bases.show(side.session)
	end
	Trades.stop(a.session.player, "Trade done!")
	for _, side in { a, b } do
		if Trades.save then
			task.spawn(Trades.save, side.session)
		end
	end
end

-- offer adds or takes back one brainrot, ready says yes, stop walks away
function Trades.act(session: Sessions.Session, what: any, id: any)
	local trade = trades[session.player]
	if not trade then
		return
	end
	local side = sideOf(trade, session.player)
	if what == "stop" then
		Trades.stop(session.player, `{session.player.DisplayName} stopped the trade`)
		return
	elseif what == "offer" then
		local at = table.find(side.offer, id)
		if at then
			table.remove(side.offer, at)
		elseif #side.offer < Config.TradeSlots and Sessions.item(session, id) then
			local item = Sessions.item(session, id) :: Data.Item
			if Brainrots.ById[item.kind].bound or item.fused then
				Sessions.note(session.player, "This one can't be traded. It stays with you!", "info")
				return
			end
			table.insert(side.offer, id)
		else
			return
		end
		for _, one in trade.sides do
			one.ready = false
		end
		trade.swapAt = nil
		trade.turn += 1
	elseif what == "ready" then
		if #trade.sides[1].offer + #trade.sides[2].offer == 0 then
			return
		end
		side.ready = not side.ready
		trade.swapAt = nil
		trade.turn += 1
		if trade.sides[1].ready and trade.sides[2].ready then
			trade.swapAt = os.clock() + Config.TradeSeconds
			local turn = trade.turn
			task.delay(Config.TradeSeconds, function()
				if trades[session.player] == trade and trade.turn == turn and trade.swapAt then
					swap(trade)
				end
			end)
		end
	else
		return
	end
	tell(trade)
end

function Trades.busy(player: Player): boolean
	return trades[player] ~= nil
end

function Trades.left(player: Player)
	Trades.stop(player, `{player.DisplayName} left`)
	asks[player] = nil
	for _, list in asks do
		list[player] = nil
	end
end

return Trades
