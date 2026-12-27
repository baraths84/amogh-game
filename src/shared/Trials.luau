--!strict
-- What there is to do on each rebirth island: catch petals, strike the anvil,
-- follow your spirit under the ice, and fight your own echo. Both sides use
-- this maths, so what you see is what the server checks.
export type Trial = { zone: string, id: string, name: string, how: string, goal: number, unit: string, seconds: number, cash: number }

local Trials = {}

Trials.List = {
	{ zone = "Arena1", id = "petals", name = "PETAL RUN", how = "Run to the glowing petal before the wind takes it", goal = 12, unit = "petals", seconds = 30, cash = 150 },
	{ zone = "Arena2", id = "anvil", name = "HAMMER TIME", how = "Strike when the mark is in the gold", goal = 14, unit = "points", seconds = 40, cash = 250 },
	{ zone = "Arena3", id = "bells", name = "UNDER THE ICE", how = "Watch the bell your spirit hides under", goal = 4, unit = "rounds", seconds = 90, cash = 350 },
	{ zone = "Arena4", id = "echo", name = "YOUR ECHO", how = "It has your strength and your health. Be better", goal = 1, unit = "wins", seconds = 90, cash = 500 },
} :: { Trial }

function Trials.at(zone: string?): (Trial?, number)
	for number, trial in Trials.List do
		if trial.zone == zone then
			return trial, number
		end
	end
	return nil, 0
end

-- Petals land in a ring around the middle of the island
Trials.Petals = 11
Trials.PetalReach = 4
function Trials.petal(center: Vector3, number: number): Vector3
	local angle = number / Trials.Petals * math.pi * 2
	local far = if number % 2 == 0 then 13 else 7.5
	return center + Vector3.new(math.cos(angle) * far, -6.4, math.sin(angle) * far)
end

-- The hammer: the mark swings from -1 to 1 and back, quicker with every strike
Trials.Strikes = 10
Trials.Perfect, Trials.Good = 0.13, 0.32
function Trials.swing(strike: number): number
	return math.max(1.05, 2.1 - strike * 0.11)
end

function Trials.mark(elapsed: number, strike: number): number
	return -math.cos(math.max(0, elapsed) / Trials.swing(strike) * math.pi * 2)
end

function Trials.strike(mark: number, gold: number): number
	local miss = math.abs(mark - gold)
	return if miss <= Trials.Perfect then 2 elseif miss <= Trials.Good then 1 else 0
end

-- The bells: how many times they swap in a round, and how long one swap takes
Trials.Rounds = 6
Trials.Look = 1.4 -- seconds you see your spirit before it hides
function Trials.swaps(round: number): number
	return 2 + round * 2
end

function Trials.swapSeconds(round: number): number
	return math.max(0.26, 0.72 - round * 0.08)
end

return Trials
