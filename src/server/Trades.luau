--!strict
-- Trading spare pets with another player. Only spares can be traded, so nobody
-- ever loses a pet they use. Both players say yes twice, any change starts that
-- over, and the swap happens in one step on the server.
local Players = game:GetService("Players")
local PolicyService = game:GetService("PolicyService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Pets = require(Shared:WaitForChild("Pets"))
local Combat = require(script.Parent.Combat)
local Saves = require(script.Parent.Saves)
local Sessions = require(script.Parent.Sessions)

local MOST = 4 -- pets each way
local ASK_SECONDS = 20
local ASK_AGAIN = 30
local LOOK_SECONDS = 3 -- after a change, before anyone can say yes
local GOLD = Color3.fromRGB(255, 215, 70)

type Side = { player: Player, offer: { string }, yes: number }
type Deal = { sides: { Side }, changed: number }
type Ask = { from: Player, ends: number }

-- From a player: "Ask" and a UserId, "Yes", "No", "Add" and a pet's id, "Take"
-- and which one, "Agree" or "Stop".
-- To a player: "Ask" and a name, "Deal" and how it stands, or "Close".
local tradeRemote = Sessions.remote("Trade")
local deals: { [Player]: Deal } = {}
local asked: { [Player]: Ask } = {}
local lastAsk: { [Player]: number } = {}

local Trades = {}

-- Roblox doesn't allow trading things that can be bought in every country.
-- Until we know, the answer is no.
local function checkPolicy(player: Player)
	player:SetAttribute("MayTrade", false)
	local ok, policy = pcall(function()
		return PolicyService:GetPolicyInfoForPlayerAsync(player)
	end)
	if ok and policy and policy.IsPaidItemTradingAllowed == true and player.Parent == Players then
		player:SetAttribute("MayTrade", true)
	end
end

-- Why this player can't trade right now, or nil if they can
local function unable(player: Player): string?
	local session = Sessions.all[player]
	if not session or session.data.tutorial == 0 then
		return "isn't ready yet"
	elseif session.data.top < Config.TradeRebirths then
		return `needs {Config.TradeRebirths} rebirths to trade`
	elseif player:GetAttribute("MayTrade") ~= true then
		return "can't trade where they live"
	elseif session.real or (not session.canSave and not RunService:IsStudio()) then
		return "can't trade right now" -- what they gave away might come back
	elseif Combat.fighterOf(player) or player:GetAttribute("Station") then
		return "is busy"
	elseif deals[player] then
		return "is already trading"
	end
	return nil
end

local function countIn(offer: { string }, id: string): number
	local count = 0
	for _, one in offer do
		count += if one == id then 1 else 0
	end
	return count
end

-- Does this side still have everything they're offering?
local function canGive(side: Side): boolean
	local session = Sessions.all[side.player]
	if not session then
		return false
	end
	if session.data.cash < Config.TradeFee then
		return false
	end
	for _, id in side.offer do
		if (session.data.spares[id] or 0) < countIn(side.offer, id) then
			return false
		end
	end
	return true
end

local function show(deal: Deal)
	for i, side in deal.sides do
		local other = deal.sides[3 - i]
		tradeRemote:FireClient(side.player, "Deal", {
			with = other.player.DisplayName,
			mine = side.offer,
			theirs = other.offer,
			myYes = side.yes,
			theirYes = other.yes,
			wait = math.max(0, deal.changed + LOOK_SECONDS - os.clock()),
		})
	end
end

local function close(deal: Deal, message: string?)
	for _, side in deal.sides do
		if deals[side.player] == deal then
			deals[side.player] = nil
			tradeRemote:FireClient(side.player, "Close")
			if message then
				Sessions.notify(side.player, message)
			end
		end
	end
end

local function sideOf(deal: Deal, player: Player): Side
	return if deal.sides[1].player == player then deal.sides[1] else deal.sides[2]
end

local function changed(deal: Deal)
	deal.changed = os.clock()
	for _, side in deal.sides do
		side.yes = 0
	end
	show(deal)
end

local function receive(session: Sessions.Session, id: string)
	local data = session.data
	local key = Pets.key(Pets.find(id) :: Pets.Pet)
	if data.owned[key] then
		data.spares[id] = (data.spares[id] or 0) + 1
	else
		data.owned[key] = true
		data.found[id] = true
	end
end

local function swap(deal: Deal)
	local one, two = deal.sides[1], deal.sides[2]
	local first, second = Sessions.all[one.player], Sessions.all[two.player]
	if not first or not second or not canGive(one) or not canGive(two) then
		close(deal, "The trade was cancelled, because something in it is gone")
		return
	end
	-- Nothing in here waits, so it all happens or none of it does.
	first.data.cash -= Config.TradeFee
	second.data.cash -= Config.TradeFee
	for _, id in one.offer do
		first.data.spares[id] -= 1
	end
	for _, id in two.offer do
		second.data.spares[id] -= 1
	end
	for _, id in one.offer do
		receive(second, id)
	end
	for _, id in two.offer do
		receive(first, id)
	end
	close(deal)
	for _, side in { one, two } do
		local session = Sessions.all[side.player] :: Sessions.Session
		Sessions.publish(side.player)
		Sessions.notify(side.player, "TRADE DONE!", GOLD)
		if session.canSave then
			task.spawn(Saves.save, side.player.UserId, session.data, false)
		end
	end
end

local function start(from: Player, to: Player)
	local deal: Deal = {
		sides = { { player = from, offer = {}, yes = 0 }, { player = to, offer = {}, yes = 0 } },
		changed = os.clock(),
	}
	deals[from], deals[to] = deal, deal
	show(deal)
end

local function askThem(from: Player, to: Player)
	local mine, theirs = unable(from), unable(to)
	local wait = (lastAsk[from] or -math.huge) + ASK_AGAIN - os.clock()
	if mine then
		Sessions.notify(
			from,
			if from:GetAttribute("MayTrade") ~= true
				then "Trading isn't available where you live"
				elseif (from:GetAttribute("Top") :: number? or 0) < Config.TradeRebirths then `Trading opens at {Config.TradeRebirths} rebirths`
				else "You can't trade right now"
		)
	elseif theirs then
		Sessions.notify(from, `{to.DisplayName} {theirs}`)
	elseif to:GetAttribute("NoTrades") == 1 then
		Sessions.notify(from, `{to.DisplayName} isn't taking trades`)
	elseif asked[to] or wait > 0 then
		Sessions.notify(from, `Try again in {math.ceil(math.max(wait, 5))}s`)
	else
		lastAsk[from] = os.clock()
		local new = { from = from, ends = os.clock() + ASK_SECONDS }
		asked[to] = new
		tradeRemote:FireClient(to, "Ask", from.DisplayName, ASK_SECONDS)
		Sessions.notify(from, `You asked {to.DisplayName} to trade`)
		task.delay(ASK_SECONDS, function()
			if asked[to] == new then
				asked[to] = nil
				Sessions.notify(from, `{to.DisplayName} didn't answer`)
			end
		end)
	end
end

local function ask(from: Player, id: number)
	local to: Player? = nil
	for _, player in Players:GetPlayers() do
		if player.UserId == id and player ~= from then
			to = player
		end
	end
	if to then
		askThem(from, to)
	end
end

local function answer(player: Player, yes: boolean)
	local open = asked[player]
	if not open then
		return
	end
	asked[player] = nil
	if not yes then
		Sessions.notify(open.from, `{player.DisplayName} said not now`)
	elseif unable(open.from) or unable(player) then
		Sessions.notify(player, "One of you is busy now")
		Sessions.notify(open.from, "One of you is busy now")
	else
		start(open.from, player)
	end
end

tradeRemote.OnServerEvent:Connect(function(player: Player, what: unknown, value: unknown)
	if what == "Ask" and type(value) == "number" then
		ask(player, value)
		return
	elseif what == "Yes" or what == "No" then
		answer(player, what == "Yes")
		return
	end
	local deal, session = deals[player], Sessions.all[player]
	if not deal or not session then
		return
	end
	local side = sideOf(deal, player)
	if what == "Add" and type(value) == "string" and #side.offer < MOST then
		local pet = Pets.find(value)
		if pet and not pet.pass and not pet.costume and (session.data.spares[value] or 0) > countIn(side.offer, value) then
			table.insert(side.offer, value)
			changed(deal)
		end
	elseif what == "Take" and type(value) == "number" and side.offer[value] then
		table.remove(side.offer, value)
		changed(deal)
	elseif what == "Stop" then
		close(deal, "The trade was cancelled")
	elseif what == "Agree" and os.clock() >= deal.changed + LOOK_SECONDS then
		local other = if deal.sides[1] == side then deal.sides[2] else deal.sides[1]
		if #side.offer + #other.offer == 0 then
			return
		elseif session.data.cash < Config.TradeFee then
			Sessions.notify(player, `A trade costs each of you {Config.TradeFee} Ryo`)
			return
		end
		-- The second yes only counts once the other player has said their first.
		if side.yes == 0 then
			side.yes = 1
		elseif side.yes == 1 and other.yes >= 1 then
			side.yes = 2
		end
		if side.yes == 2 and other.yes == 2 then
			swap(deal)
		else
			show(deal)
		end
	end
end)

function Trades.forget(player: Player)
	local deal = deals[player]
	if deal then
		close(deal, "The trade was cancelled")
	end
	asked[player], lastAsk[player] = nil, nil
	for to, open in asked do
		if open.from == player then
			asked[to] = nil
		end
	end
end

function Trades.start()
	for _, player in Players:GetPlayers() do
		task.spawn(checkPolicy, player)
	end
	Players.PlayerAdded:Connect(checkPolicy)
end

return Trades
