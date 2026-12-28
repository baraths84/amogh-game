--!strict
-- Runs the game on each rebirth island. The server decides every catch, strike
-- and swap; a player's screen only says what they pressed.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Climb = require(Shared:WaitForChild("Climb"))
local List = require(Shared:WaitForChild("Trials"))
local Stats = require(Shared:WaitForChild("Stats"))
local Zones = require(Shared:WaitForChild("Zones"))
local Combat = require(script.Parent.Combat)
local Sessions = require(script.Parent.Sessions)

local GOLD = Color3.fromRGB(255, 214, 120)
local PETAL_STAMINA, STRIKE_STRENGTH, ROUND_AURA, ROUND_XP, ECHO_ALL = 6, 9, 14, 24, 60
local LATE = 0.6 -- how old a press may be when it gets here
local AGAIN = 3
local DAY = 86400

local trialRemote = Sessions.remote("Trial")
local zoneFolder = Workspace:WaitForChild("Map"):WaitForChild("Zones")

type Play = {
	trial: List.Trial,
	center: Vector3,
	ends: number,
	score: number,
	petal: number,
	strike: number,
	began: number, -- server time the mark started swinging
	gold: number,
	round: number,
	bell: number,
	readyAt: number,
	rival: Combat.Fighter?,
	song: { number }, -- bells still to ring
	on: number, -- the bell you're standing at
}
local plays: { [Player]: Play } = {}
local again: { [Player]: number } = {}
local Trials = {}

-- Set by src/server/Under.luau, to hear about anyone who reaches a goal
Trials.onGoal = nil :: ((Player, Sessions.Session, string) -> ())?

local function setScore(player: Player, play: Play, score: number)
	play.score = score
	player:SetAttribute("TrialScore", score)
end

local function stop(player: Player, play: Play)
	plays[player] = nil
	again[player] = os.clock() + AGAIN
	player:SetAttribute("Trial", nil)
	player:SetAttribute("Petal", nil)
	if play.rival then
		Combat.remove(play.rival)
	end
	local fighter = Combat.fighterOf(player)
	if fighter and (play.trial.id == "echo" or play.trial.id == "shades") then
		Combat.remove(fighter)
	end
	local session = Sessions.all[player]
	if not session then
		return
	end
	local data, trial = session.data, play.trial
	local best = data.trialBest[trial.id] or 0
	local record = play.score > best
	if trial.id == "echo" then
		data.trialBest.echo = best + play.score -- echoes beaten, ever
	elseif record then
		data.trialBest[trial.id] = play.score
	end
	local today = os.time() // DAY
	if play.score >= trial.goal and (data.trialDay[trial.id] or 0) < today then
		data.trialDay[trial.id] = today
		local cash = Sessions.earnCash(player, trial.cash)
		Sessions.notify(player, `{trial.name}: done for today! +{cash} Ryo`, GOLD)
	elseif trial.id ~= "echo" then
		Sessions.notify(player, `{play.score} {trial.unit}.{if record then " Your best yet!" else ` Your best is {best}.`}`, GOLD)
	end
	Sessions.publish(player)
	if play.score >= trial.goal and Trials.onGoal then
		Trials.onGoal(player, session, trial.id)
	end
end

local function nextPetal(player: Player, play: Play)
	if play.trial.id == "climb" then
		play.petal = play.score + 1
	else
		local all = if play.trial.id == "lights" then List.Lights else List.Petals
		play.petal = (play.petal + math.random(3, all - 3) - 1) % all + 1 -- never right beside you
	end
	player:SetAttribute("Petal", play.petal)
end

local function nextStrike(player: Player, play: Play)
	play.strike += 1
	play.began = Workspace:GetServerTimeNow() + 0.35
	play.gold = math.random() * 1.2 - 0.6
	trialRemote:FireClient(player, "Swing", play.strike, play.began, play.gold)
end

local function nextRound(player: Player, play: Play)
	play.round += 1
	local bell = math.random(3)
	local swaps = {}
	local start = bell
	for i = 1, List.swaps(play.round) do
		local a = math.random(3)
		local b = (a + math.random(2) - 1) % 3 + 1
		swaps[i] = { a, b }
		bell = if bell == a then b elseif bell == b then a else bell
	end
	play.bell = bell
	play.readyAt = os.clock() + List.Look + #swaps * List.swapSeconds(play.round) - 0.2
	trialRemote:FireClient(player, "Bells", play.round, start, swaps)
end

local function fightEcho(player: Player, session: Sessions.Session, play: Play)
	local arena = "Echo" .. player.UserId
	local floor = play.center - Vector3.new(0, 8.5, 0) -- the zone's middle is 10 above the island
	local me = Combat.join(player, arena, 1, false, function(fighter)
		Combat.remove(fighter)
		if plays[player] == play then
			Sessions.notify(player, "Your echo wins this one. It knows all your moves")
			stop(player, play)
		end
	end)
	if not me then
		stop(player, play)
		return
	end
	local beaten = session.data.trialBest.echo or 0
	play.rival = Combat.addBot({
		arena = arena,
		team = 2,
		name = "ECHO OF YOU",
		home = floor + Vector3.new(8, 3.3, 0),
		minimum = floor + Vector3.new(-12, 3.3, -12),
		maximum = floor + Vector3.new(12, 3.3, 12),
		health = me.maxHealth,
		damage = me.damage * math.min(0.85, 0.4 + beaten * 0.03),
		skill = math.min(0.8, 0.25 + beaten * 0.04),
	}, function(rival)
		Combat.remove(rival)
		play.rival = nil
		if plays[player] == play and Sessions.all[player] == session then
			setScore(player, play, 1)
			Sessions.addStrength(session, ECHO_ALL)
			Sessions.addStamina(session, ECHO_ALL)
			Sessions.addAura(session, ECHO_ALL)
			Sessions.notify(player, "You beat yourself. Your echo will be stronger next time", GOLD)
			stop(player, play)
		end
	end)
end

-- Three of Oren's students, each better than the last
local function nextShade(player: Player, play: Play)
	local arena = "Echo" .. player.UserId
	local me = Combat.fighterOf(player)
	if not me then
		return
	end
	local floor = Vector3.new(play.center.X, 2.3, play.center.Z)
	local number = play.score + 1
	play.rival = Combat.addBot({
		arena = arena,
		team = 2,
		name = ({ "FIRST STUDENT", "SECOND STUDENT", "LAST STUDENT" })[number],
		trait = Climb.Traits[4],
		home = floor + Vector3.new(0, 3.3, -9),
		minimum = floor + Vector3.new(-13, 3.3, -11),
		maximum = floor + Vector3.new(13, 3.3, 11),
		health = me.damage * (6 + number * 5),
		damage = me.maxHealth * (0.03 + number * 0.015),
		skill = 0.15 + number * 0.15,
	}, function(rival)
		Combat.remove(rival)
		play.rival = nil
		local session = Sessions.all[player]
		if plays[player] == play and session then
			setScore(player, play, play.score + 1)
			Sessions.addStrength(session, ECHO_ALL)
			Sessions.addStamina(session, ECHO_ALL)
			if play.score >= play.trial.goal then
				stop(player, play)
			else
				task.delay(1.5, function()
					if plays[player] == play then
						nextShade(player, play)
					end
				end)
			end
		end
	end)
end

local function fightShades(player: Player, play: Play)
	local me = Combat.join(player, "Echo" .. player.UserId, 1, false, function(fighter)
		Combat.remove(fighter)
		if plays[player] == play then
			Sessions.notify(player, "They bow and wait. Come back when you're ready")
			stop(player, play)
		end
	end)
	if me then
		nextShade(player, play)
	else
		stop(player, play)
	end
end

local function nextSong(player: Player, play: Play)
	play.round += 1
	play.song = {}
	local last = 0
	for i = 1, List.song(play.round) do
		last = (last + math.random(1, #List.Bells - 1) - 1) % #List.Bells + 1 -- never the same one twice running
		play.song[i] = last
	end
	play.readyAt = os.clock() + 1 + #play.song * List.BellGap
	trialRemote:FireClient(player, "Song", play.round, table.clone(play.song))
end

local function listen(player: Player, session: Sessions.Session, play: Play, root: BasePart)
	local on = 0
	for i, at in List.Bells do
		local gap = root.Position - at
		if Vector3.new(gap.X, 0, gap.Z).Magnitude < List.BellReach then
			on = i
		end
	end
	if on == play.on then
		return
	end
	play.on = on
	if on == 0 or os.clock() < play.readyAt or #play.song == 0 then
		return
	end
	local right = play.song[1] == on
	trialRemote:FireClient(player, "Rang", right, on)
	if not right then
		play.song = {}
		stop(player, play)
		return
	end
	table.remove(play.song, 1)
	if #play.song > 0 then
		return
	end
	setScore(player, play, play.score + 1)
	Sessions.addAura(session, ROUND_AURA * play.round * 2)
	Sessions.publish(player)
	if play.round >= List.Rounds then
		stop(player, play)
		return
	end
	play.readyAt = math.huge
	task.delay(1.6, function()
		if plays[player] == play then
			nextSong(player, play)
		end
	end)
end

local function start(player: Player, session: Sessions.Session, root: BasePart)
	local zone = Zones.at(zoneFolder, root.Position)
	local trial = List.at(zone)
	if
		not trial
		or plays[player]
		or os.clock() < (again[player] or 0)
		or session.data.rebirths < trial.rebirths
		or session.station
		or session.flyUntil > 0
		or Combat.fighterOf(player)
	then
		return
	end
	local part = zoneFolder:FindFirstChild(trial.zone) :: BasePart
	local play: Play = {
		trial = trial,
		center = part.Position,
		ends = os.clock() + trial.seconds,
		score = 0,
		petal = 1,
		strike = 0,
		began = 0,
		gold = 0,
		round = 0,
		bell = 0,
		readyAt = 0,
		rival = nil,
		song = {},
		on = 0,
	}
	plays[player] = play
	player:SetAttribute("TrialScore", 0)
	player:SetAttribute("TrialUntil", Workspace:GetServerTimeNow() + trial.seconds)
	player:SetAttribute("Trial", trial.id)
	if trial.id == "petals" or trial.id == "climb" or trial.id == "lights" then
		nextPetal(player, play)
	elseif trial.id == "toll" then
		nextSong(player, play)
	elseif trial.id == "shades" then
		fightShades(player, play)
	elseif trial.id == "anvil" then
		nextStrike(player, play)
	elseif trial.id == "bells" then
		nextRound(player, play)
	else
		fightEcho(player, session, play)
	end
end

local function strike(player: Player, session: Sessions.Session, play: Play, at: number)
	local now = Workspace:GetServerTimeNow()
	if at ~= at or at < play.began or at > now + 0.1 or now - at > LATE then
		return
	end
	local points = List.strike(List.mark(at - play.began, play.strike), play.gold)
	setScore(player, play, play.score + points)
	trialRemote:FireClient(player, "Struck", points)
	if points > 0 then
		Sessions.addStrength(session, STRIKE_STRENGTH * points)
		Sessions.publish(player)
	end
	if play.strike >= List.Strikes then
		stop(player, play)
	else
		nextStrike(player, play)
	end
end

local function pick(player: Player, session: Sessions.Session, play: Play, bell: unknown)
	if os.clock() < play.readyAt or play.bell == 0 then
		return
	end
	local right = bell == play.bell
	trialRemote:FireClient(player, "Picked", right, play.bell)
	play.bell = 0
	if right then
		setScore(player, play, play.score + 1)
		Sessions.addAura(session, ROUND_AURA * play.round)
		session.petFed += ROUND_XP * play.round
		Sessions.publish(player)
	end
	if not right or play.round >= List.Rounds then
		stop(player, play)
		return
	end
	task.delay(1.6, function()
		if plays[player] == play then
			nextRound(player, play)
		end
	end)
end

trialRemote.OnServerEvent:Connect(function(player: Player, what: unknown, value: unknown)
	local session = Sessions.all[player]
	local root = Sessions.rootOf(player)
	local play = plays[player]
	if not session or not root then
		return
	elseif what == "Start" then
		start(player, session, root)
	elseif play and what == "Stop" then
		stop(player, play)
	elseif play and what == "Strike" and play.trial.id == "anvil" and type(value) == "number" then
		strike(player, session, play, value)
	elseif play and what == "Pick" and play.trial.id == "bells" then
		pick(player, session, play, value)
	end
end)

local function check(player: Player, play: Play)
	local session, root = Sessions.all[player], Sessions.rootOf(player)
	if not session or not root or os.clock() > play.ends or Zones.at(zoneFolder, root.Position) ~= play.trial.zone or session.flyUntil > 0 then
		stop(player, play)
		return
	end
	local id = play.trial.id
	if id == "toll" then
		listen(player, session, play, root)
	end
	if id ~= "petals" and id ~= "climb" and id ~= "lights" then
		return
	end
	local gap = root.Position - List.spot(id, play.center, play.petal)
	if Vector3.new(gap.X, 0, gap.Z).Magnitude < List.PetalReach and (id == "petals" or math.abs(gap.Y) < 6) then
		setScore(player, play, play.score + 1)
		Sessions.addStamina(session, PETAL_STAMINA * Stats.training(play.score) / Stats.training(0))
		if id == "climb" and play.score >= play.trial.goal then
			stop(player, play)
			return
		end
		nextPetal(player, play)
		Sessions.publish(player)
	end
end

-- Ends whatever they're playing
function Trials.stop(player: Player)
	local play = plays[player]
	if play then
		stop(player, play)
	end
end

function Trials.forget(player: Player)
	local play = plays[player]
	if play then
		stop(player, play)
	end
	plays[player], again[player] = nil, nil
end

function Trials.start()
	task.spawn(function()
		while true do
			task.wait(0.1)
			for player, play in table.clone(plays) do
				check(player, play)
			end
		end
	end)
end

return Trials
