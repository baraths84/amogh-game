--!strict
-- 1v1, 2v2 and 3v3 aura battles for cash. Players are matched by level, and
-- bots fill any empty places so nobody waits long.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Stats = require(Shared:WaitForChild("Stats"))
local BotBrain = require(script.Parent.BotBrain)
local Combat = require(script.Parent.Combat)
local Sessions = require(script.Parent.Sessions)

type Waiting = { player: Player, mode: string, since: number }

local queueRemote = Sessions.remote("Queue")
local waiting: { Waiting } = {}
local busy: { [number]: boolean } = {}

local Matches = {}

local function levelOf(player: Player): number
	return player:GetAttribute("Level") :: number? or 1
end

function Matches.leaveQueue(player: Player)
	for i = #waiting, 1, -1 do
		if waiting[i].player == player then
			table.remove(waiting, i)
		end
	end
	player:SetAttribute("Queue", nil)
end

queueRemote.OnServerEvent:Connect(function(player: Player, mode: unknown)
	Matches.leaveQueue(player)
	local fighter = Combat.fighterOf(player)
	local inMatch = fighter ~= nil and fighter.arena ~= "Brawl" -- a match, a boss or the tower
	if type(mode) == "string" and Config.Modes[mode] and Sessions.all[player] and not inMatch then
		table.insert(waiting, { player = player, mode = mode, since = os.clock() })
		player:SetAttribute("Queue", mode)
	end
end)

-- The players for the next match in a mode, or nil if it should keep waiting
local function pick(mode: string): { Player }?
	local queue: { Waiting } = {}
	for _, item in waiting do
		if item.mode == mode and Sessions.rootOf(item.player) then
			table.insert(queue, item)
		end
	end
	local first = queue[1]
	if not first then
		return nil
	end
	local places = Config.Modes[mode] * 2
	if #queue < places and os.clock() - first.since < (if #Players:GetPlayers() > 1 then Config.QueueSeconds else Config.QueueAlone) then
		return nil
	end
	-- Whoever waited longest plays now, with the players closest to their level.
	local level = levelOf(first.player)
	table.sort(queue, function(a: Waiting, b: Waiting)
		if a == first or b == first then
			return a == first and b ~= first
		end
		return math.abs(levelOf(a.player) - level) < math.abs(levelOf(b.player) - level)
	end)
	local players = {}
	for i = 1, math.min(places, #queue) do
		players[i] = queue[i].player
	end
	return players
end

local function sendHome(player: Player, home: CFrame)
	if player.Parent and player.Character then
		player.Character:PivotTo(home)
	end
end

-- payDuel says what a duel's winner earns, and is nil for ordinary matches.
local function play(mode: string, court: number, players: { Player }, payDuel: ((winner: Player, loser: Player) -> number)?)
	local arena = "Court" .. court
	local where = Config.Courts[court]
	local size = Config.Modes[mode]
	local homes: { [Player]: CFrame } = {}
	local teamOf: { [Player]: number } = {}
	local counts = { 0, 0 }
	local knockouts: { [Player]: number } = {}
	local total = 0
	local auras = 0

	local function onDown(fighter: Combat.Fighter, by: Combat.Fighter?)
		Combat.remove(fighter)
		if by and by.player then
			knockouts[by.player] = (knockouts[by.player] or 0) + 1
			local session = Sessions.all[by.player]
			if session then
				session.data.kos += 1
			end
		end
		if fighter.player then
			Sessions.notify(fighter.player, "Knocked out!")
			sendHome(fighter.player, homes[fighter.player])
		end
	end
	local function spot(team: number, place: number): Vector3
		return Vector3.new(where.x + (place - (size + 1) / 2) * 12, 4, where.z + (if team == 1 then 28 else -28))
	end

	-- Strongest first, always onto the smaller team, keeps teams even.
	table.sort(players, function(a, b)
		return levelOf(a) > levelOf(b)
	end)
	for i, player in players do
		local root = Sessions.rootOf(player)
		if root then
			local brawling = Combat.fighterOf(player)
			if brawling then
				Combat.remove(brawling)
			end
			local team = if counts[1] == counts[2] then (if i % 4 < 2 then 1 else 2) elseif counts[1] < counts[2] then 1 else 2
			counts[team] += 1
			total += levelOf(player)
			local session = Sessions.all[player]
			auras += if session then session.data.aura else 0
			homes[player] = CFrame.new(root.Position)
			teamOf[player] = team
			local position = spot(team, counts[team])
			local character = player.Character :: Model
			character:PivotTo(CFrame.new(position) * CFrame.Angles(0, if team == 1 then 0 else math.pi, 0))
			Combat.join(player, arena, team, true, onDown)
		end
	end
	local people = counts[1] + counts[2]
	if people == 0 then
		return
	end

	-- Bots fight at the players' level, and as well as their average aura calls for.
	local level = total / people
	local statEach = 5 * (level - 1) ^ 2
	local skill, tough, power = Stats.rival(auras / people)
	local realRivals = counts[1] > 0 and counts[2] > 0
	for team = 1, 2 do
		while counts[team] < size do
			counts[team] += 1
			local home = spot(team, counts[team])
			Combat.addBot({
				arena = arena,
				team = team,
				name = BotBrain.name(),
				home = Vector3.new(home.X, 3.3, home.Z),
				minimum = Vector3.new(where.x - 30, 0, where.z - 33),
				maximum = Vector3.new(where.x + 30, 0, where.z + 33),
				health = Stats.maxHealth(statEach, 0) * tough,
				damage = Stats.damage(statEach, 0) * power,
				skill = skill + math.random() * 0.1,
				frozen = true,
			}, onDown)
		end
	end

	local function tell(message: string)
		for player in teamOf do
			Sessions.notify(player, message)
		end
	end
	for count = 3, 1, -1 do
		tell(`{mode} starts in {count}`)
		task.wait(1)
	end
	tell("FIGHT!")
	for _, fighter in Combat.inArena(arena) do
		fighter.frozen = false
	end

	-- Fight until one side is out or time runs out.
	local health = { 0, 0 }
	local ends = os.clock() + Config.MatchSeconds
	repeat
		task.wait(0.25)
		health = { 0, 0 }
		for _, fighter in Combat.inArena(arena) do
			health[fighter.team] += fighter.health / fighter.maxHealth
		end
	until health[1] == 0 or health[2] == 0 or os.clock() >= ends

	local winner = if health[1] > health[2] then 1 elseif health[2] > health[1] then 2 else 0
	for _, fighter in Combat.inArena(arena) do
		Combat.remove(fighter)
		if fighter.player then
			sendHome(fighter.player, homes[fighter.player])
		end
	end
	for player, team in teamOf do
		local session = Sessions.all[player]
		if session then
			local won = team == winner
			session.data.matches += 1
			if won then
				session.data.wins += 1
			end
			if payDuel then
				local other = if players[1] == player then players[2] else players[1]
				local cash = if won and other then Sessions.winCash(player, payDuel(player, other)) else 0
				Sessions.notify(
					player,
					if won
						then `DUEL WON!{if cash > 0 then ` +{cash} Ryo` else ""}`
						elseif winner == 0 then "The duel is a draw"
						else "Good duel! You lose nothing",
					if won then Color3.fromRGB(255, 215, 70) else nil
				)
				continue
			end
			local prize = (if won then Config.WinCash else Config.LoseCash) * (if realRivals then 1 else Config.BotMatchCash)
			local cash = Sessions.winCash(player, prize + (knockouts[player] or 0) * Config.KnockoutCash)
			Sessions.notify(
				player,
				if won then `VICTORY! +{cash} Ryo` elseif winner == 0 then `Draw. +{cash} Ryo` else `Defeat. +{cash} Ryo`,
				if won then Color3.fromRGB(255, 215, 70) else nil
			)
		end
	end
end

local function freeCourt(): number?
	for i in Config.Courts do
		if not busy[i] then
			return i
		end
	end
	return nil
end

local function open(mode: string, court: number, players: { Player }, payDuel: ((winner: Player, loser: Player) -> number)?)
	busy[court] = true
	for _, player in players do
		Matches.leaveQueue(player)
	end
	task.spawn(function()
		local ok, err = pcall(play, mode, court, players, payDuel)
		if not ok then
			warn("Match stopped:", err)
			for _, fighter in Combat.inArena("Court" .. court) do
				Combat.remove(fighter)
			end
		end
		busy[court] = nil
	end)
end

-- Two players against each other, right away. False if every court is taken.
function Matches.duel(a: Player, b: Player, pay: (winner: Player, loser: Player) -> number): boolean
	local court = freeCourt()
	if not court then
		return false
	end
	open("1v1", court, { a, b }, pay)
	return true
end

function Matches.start()
	task.spawn(function()
		while true do
			task.wait(0.5)
			for mode in Config.Modes do
				local court = freeCourt()
				local players = if court then pick(mode) else nil
				if court and players then
					open(mode, court, players)
				end
			end
		end
	end)
end

return Matches
