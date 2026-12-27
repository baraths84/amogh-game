--!strict
-- Challenging someone in your server to a 1v1. They choose whether to accept,
-- the winner earns Ryo, and the loser loses nothing.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local Combat = require(script.Parent.Combat)
local Matches = require(script.Parent.Matches)
local Sessions = require(script.Parent.Sessions)

type Challenge = { from: Player, ends: number }

-- From a player: "Ask" and a UserId, "Yes" or "No".
-- To a player: who is asking, their level, and seconds to answer. Nil closes the card.
local duelRemote = Sessions.remote("Duel")
local asked: { [Player]: Challenge } = {} -- by the player being asked
local lastAsk: { [Player]: { [number]: number } } = {}
local paid: { [string]: number } = {}

local Duels = {}

-- Why this player can't duel right now, or nil if they can
local function unable(player: Player): string?
	local session = Sessions.all[player]
	local fighter = Combat.fighterOf(player)
	if not session or not Sessions.rootOf(player) then
		return "isn't ready yet"
	elseif session.data.tutorial == 0 then
		return "is still with Kairo"
	elseif fighter and fighter.arena ~= "Brawl" then
		return "is in a fight"
	elseif player:GetAttribute("Station") then
		return "is working out"
	end
	return nil
end

local function outgoing(player: Player): boolean
	for _, challenge in asked do
		if challenge.from == player then
			return true
		end
	end
	return false
end

local function find(from: Player, id: number): Player?
	for _, player in Players:GetPlayers() do
		if player.UserId == id and player ~= from then
			return player
		end
	end
	return nil
end

local function ask(from: Player, to: Player)
	local id = to.UserId
	local mine, theirs = unable(from), unable(to)
	local times = lastAsk[from] or {}
	lastAsk[from] = times
	local again = (times[id] or -math.huge) + Config.DuelAgain - os.clock()
	local refusal = if mine
		then "Finish what you're doing first"
		elseif to:GetAttribute("NoDuels") == 1 then `{to.DisplayName} isn't taking duels`
		elseif theirs then `{to.DisplayName} {theirs}`
		elseif asked[to] or outgoing(from) or asked[from] then "Someone is still deciding on a duel"
		elseif again > 0 then `You can ask {to.DisplayName} again in {math.ceil(again)}s`
		else nil
	if refusal then
		Sessions.notify(from, refusal)
		return
	end
	times[id] = os.clock()
	local challenge = { from = from, ends = os.clock() + Config.DuelSeconds }
	asked[to] = challenge
	duelRemote:FireClient(to, from.DisplayName, from:GetAttribute("Level") or 1, Config.DuelSeconds)
	Sessions.notify(from, `You challenged {to.DisplayName}!`)
	task.delay(Config.DuelSeconds, function()
		if asked[to] == challenge then
			asked[to] = nil
			duelRemote:FireClient(to, nil)
			Sessions.notify(from, `{to.DisplayName} didn't answer`)
		end
	end)
end

-- The same two players can only earn from each other a few times.
local function pay(winner: Player, loser: Player): number
	local pair = `{math.min(winner.UserId, loser.UserId)}-{math.max(winner.UserId, loser.UserId)}`
	paid[pair] = (paid[pair] or 0) + 1
	return if paid[pair] <= Config.DuelPaid then Config.WinCash else 0
end

local function answer(player: Player, yes: boolean)
	local challenge = asked[player]
	if not challenge then
		return
	end
	asked[player] = nil
	local from = challenge.from
	if not Sessions.all[from] then
		Sessions.notify(player, "They left the game")
	elseif not yes then
		Sessions.notify(from, `{player.DisplayName} said not now`)
	elseif unable(player) or unable(from) then
		Sessions.notify(player, "One of you is busy now")
		Sessions.notify(from, "One of you is busy now")
	elseif not Matches.duel(from, player, pay) then
		Sessions.notify(player, "Every court is taken. Try again soon!")
		Sessions.notify(from, "Every court is taken. Try again soon!")
	end
end

function Duels.forget(player: Player)
	local mine = asked[player]
	if mine then
		asked[player] = nil
		Sessions.notify(mine.from, `{player.DisplayName} left the game`)
	end
	for to, challenge in asked do
		if challenge.from == player then
			asked[to] = nil
			duelRemote:FireClient(to, nil)
		end
	end
	lastAsk[player] = nil
end

duelRemote.OnServerEvent:Connect(function(player: Player, what: unknown, id: unknown)
	if what == "Ask" and type(id) == "number" then
		local to = find(player, id)
		if to then
			ask(player, to)
		end
	elseif what == "Yes" or what == "No" then
		answer(player, what == "Yes")
	end
end)

return Duels
