--!strict
-- What the Husatron decides. He runs after one racer at a time, faster the farther
-- they've gone. If they get too far away he jumps. A tossed brainrot distracts him.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Economy = require(Shared:WaitForChild("Economy"))

local RULES = Config.Husatron

export type Runner = { d: number, x: number, safeUntil: number, best: number }
export type Husatron = {
	d: number,
	x: number,
	mode: string, -- sleep, chase, leap, dance, bait, snack
	busyUntil: number,
	target: number, -- 0 is the player, 1 and up are bots
	rethinkAt: number,
	speed: number, -- right now, for the screens
	fromD: number, fromX: number, toD: number, toX: number, -- a jump, or a snack
}

local Husatron = {}
Husatron.Modes = { "sleep", "chase", "leap", "dance", "bait", "snack" }

function Husatron.new(now: number): Husatron
	return {
		d = -RULES.StartBehind, x = 0, mode = "sleep", busyUntil = now + RULES.Sleeps, target = 0,
		rethinkAt = now + RULES.Sleeps + RULES.RethinkSeconds * 2, -- the player gets him first
		speed = 0, fromD = 0, fromX = 0, toD = 0, toX = 0,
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
	hus.toX = math.clamp(runner.x * 0.5, -30, 30)
end

-- Someone was caught: he dances, then lands behind his next target
function Husatron.celebrate(hus: Husatron, now: number)
	hus.mode, hus.busyUntil, hus.speed = "dance", now + RULES.DanceSeconds, 0
end

-- A brainrot was tossed here. True if he falls for it.
function Husatron.bait(hus: Husatron, now: number, d: number, x: number): boolean
	if hus.mode ~= "chase" or math.abs(hus.d - d) > RULES.SnackReach then
		return false
	end
	hus.mode, hus.toD, hus.toX = "bait", d, x
	hus.busyUntil = now + 6 -- gives up if he can't get there
	return true
end

local function pick(hus: Husatron, now: number, runners: { [number]: Runner }, bots: number, roll: () -> number)
	hus.rethinkAt = now + RULES.RethinkSeconds * (0.7 + roll() * 0.6)
	if bots > 0 and roll() < RULES.BotChance then
		-- Usually someone in front. That's more fun to watch.
		local best, bestScore = 0, -math.huge
		for i = 1, bots do
			local score = runners[i].d + roll() * 900
			if now >= runners[i].safeUntil and score > bestScore then
				best, bestScore = i, score
			end
		end
		hus.target = best
	else
		hus.target = 0
	end
end

-- Moves him by dt. caught is called with who he got.
function Husatron.step(hus: Husatron, now: number, dt: number, runners: { [number]: Runner }, bots: number, roll: () -> number, caught: (number) -> ())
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
			pick(hus, now, runners, bots, roll)
			leap(hus, now, runners[hus.target])
		end
		return
	elseif hus.mode == "snack" then
		if now >= hus.busyUntil then
			hus.mode = "chase"
		end
		return
	elseif hus.mode == "bait" then
		local dd, dx = hus.toD - hus.d, hus.toX - hus.x
		local far = math.sqrt(dd * dd + dx * dx)
		hus.speed = 60
		if far < 4 or now >= hus.busyUntil then
			hus.mode, hus.busyUntil, hus.speed = "snack", now + RULES.SnackSeconds, 0
		else
			hus.d += dd / far * math.min(far, hus.speed * dt)
			hus.x += dx / far * math.min(far, hus.speed * dt)
		end
		return
	end
	if now >= hus.rethinkAt then
		pick(hus, now, runners, bots, roll)
	end
	local runner = runners[hus.target]
	local dd, dx = runner.d - hus.d, runner.x - hus.x
	local far = math.sqrt(dd * dd + dx * dx)
	if far > RULES.LeapGap then
		leap(hus, now, runner)
		return
	end
	hus.speed = Husatron.speedAt(runner.d) * (if far > RULES.CatchUpGap then RULES.CatchUpTimes else 1)
	if far > 0.1 then
		hus.d += dd / far * math.min(far, hus.speed * dt)
		hus.x += dx / far * math.min(far, hus.speed * dt)
	end
	-- Whoever he runs into is caught, not just the one he's after
	for index = 0, bots do
		local other = runners[index]
		if now >= other.safeUntil and (other.d - hus.d) ^ 2 + (other.x - hus.x) ^ 2 < RULES.CatchReach ^ 2 then
			caught(index)
			return
		end
	end
end

return Husatron
