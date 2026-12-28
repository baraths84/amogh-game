--!strict
-- What the Husatron decides. He always runs after the player, never after a bot,
-- and faster the farther they've gone. If they get too far away he jumps.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Economy = require(Shared:WaitForChild("Economy"))

local RULES = Config.Husatron

export type Runner = { d: number, x: number, safeUntil: number, best: number }
export type Husatron = {
	d: number,
	x: number,
	mode: string, -- sleep, chase, leap, dance
	busyUntil: number,
	keenness: number, -- times his usual speed, so he stays a danger to fast players
	target: number, -- who he is after: 0 is the player. A bot only while the player has V.I.P.
	speed: number, -- right now, for the screens
	fromD: number, fromX: number, toD: number, toX: number, -- a jump
}

local Husatron = {}
Husatron.Modes = { "sleep", "chase", "leap", "dance" }

-- running is how fast the player is with empty hands
function Husatron.new(now: number, running: number): Husatron
	return {
		d = -RULES.StartBehind, x = 0, mode = "sleep", busyUntil = now + RULES.Sleeps,
		keenness = math.max(1, running / RULES.KeepsUpFrom), target = 0, speed = 0, fromD = 0, fromX = 0, toD = 0, toX = 0,
	}
end

-- How fast he runs after someone this many studs along
function Husatron.speedAt(d: number): (number, string)
	local meters = Economy.meters(-d)
	local band = RULES.Bands[1]
	for _, one in RULES.Bands do
		if meters >= one.from then
			band = one
		end
	end
	return band.speed, band.name
end

local function leap(hus: Husatron, now: number, runner: Runner)
	hus.mode, hus.busyUntil = "leap", now + RULES.LeapSeconds
	hus.fromD, hus.fromX = hus.d, hus.x
	hus.toD = math.max(-RULES.StartBehind, runner.d - RULES.LandBehind)
	hus.toX = math.clamp(runner.x * 0.5, -48, 48)
end

-- Wakes up and jumps in farther down the track, so running home means running away from him
function Husatron.pounce(hus: Husatron, now: number, runner: Runner)
	leap(hus, now, runner)
	hus.toD = runner.d + RULES.LandBehind
end

-- He caught the player: he dances, then lands behind them
function Husatron.celebrate(hus: Husatron, now: number)
	hus.mode, hus.busyUntil, hus.speed = "dance", now + RULES.DanceSeconds, 0
end

-- Moves him by dt. runners[0] is the player. caught is called with who he got.
function Husatron.step(hus: Husatron, now: number, dt: number, runners: { [number]: Runner }, bots: number, resting: boolean, caught: (number) -> ())
	if hus.mode == "sleep" then
		if now >= hus.busyUntil then
			hus.mode = "chase"
		end
		return
	elseif hus.mode == "leap" then
		local share = 1 - math.clamp((hus.busyUntil - now) / RULES.LeapSeconds, 0, 1)
		hus.d = hus.fromD + (hus.toD - hus.fromD) * share
		hus.x = hus.fromX + (hus.toX - hus.fromX) * share
		if now >= hus.busyUntil then
			hus.mode = "chase"
		end
		return
	elseif hus.mode == "dance" then
		if now >= hus.busyUntil then
			leap(hus, now, runners[0])
		end
		return
	end
	local runner = runners[hus.target] or runners[0]
	local dd, dx = runner.d - hus.d, runner.x - hus.x
	local far = math.sqrt(dd * dd + dx * dx)
	if resting then -- nobody to run after
		hus.speed = 0
		return
	end
	if far > RULES.LeapGap then
		leap(hus, now, runner)
		return
	end
	hus.speed = Husatron.speedAt(runner.d) * hus.keenness * (if far > RULES.CatchUpGap then RULES.CatchUpTimes else 1)
	if far > 0.1 then
		hus.d += dd / far * math.min(far, hus.speed * dt)
		hus.x += dx / far * math.min(far, hus.speed * dt)
	end
	-- A bot that is right in his way gets bonked too
	for index = 0, bots do
		local other = runners[index]
		-- The player's own screen says when he touches them. That is what they see, so here
		-- he has to be much closer, or he'd hit from far away on a slow connection.
		local reach = if index == 0 then RULES.CatchReach * 0.55 else RULES.CatchReach
		if now >= other.safeUntil and (other.d - hus.d) ^ 2 + (other.x - hus.x) ^ 2 < reach ^ 2 then
			caught(index)
			return
		end
	end
end

return Husatron
