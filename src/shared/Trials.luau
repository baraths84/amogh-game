--!strict
-- What there is to do on each rebirth island: catch petals, strike the anvil,
-- follow your spirit under the ice, and fight your own echo. Both sides use
-- this maths, so what you see is what the server checks.
export type Trial = { zone: string, id: string, name: string, how: string, goal: number, unit: string, seconds: number, cash: number, rebirths: number }

local Trials = {}

Trials.List = {
	{ zone = "Arena1", id = "petals", name = "PETAL RUN", how = "Run to the glowing petal before the wind takes it", goal = 12, unit = "petals", seconds = 30, cash = 150, rebirths = 1 },
	{ zone = "Arena2", id = "anvil", name = "HAMMER TIME", how = "Strike when the mark is in the gold", goal = 14, unit = "points", seconds = 40, cash = 250, rebirths = 2 },
	{ zone = "Arena3", id = "bells", name = "UNDER THE ICE", how = "Watch the bell your spirit hides under", goal = 4, unit = "rounds", seconds = 90, cash = 350, rebirths = 3 },
	{ zone = "Arena4", id = "echo", name = "YOUR ECHO", how = "It has your strength and your health. Be better", goal = 1, unit = "wins", seconds = 90, cash = 500, rebirths = 4 },
	-- Down in the Under. Each frees someone, the first time: see src/shared/Deep.luau
	{ zone = "Deep1", id = "toll", name = "THE EVENING SONG", how = "Listen, then walk to the bells in the same order", goal = 3, unit = "songs", seconds = 120, cash = 400, rebirths = 5 },
	{ zone = "Deep2", id = "climb", name = "THE FALLING STREET", how = "Jump from step to step, all the way up. No flying", goal = 11, unit = "steps", seconds = 100, cash = 500, rebirths = 5 },
	{ zone = "Deep3", id = "shades", name = "THREE STUDENTS", how = "Beat them one after another", goal = 3, unit = "beaten", seconds = 180, cash = 600, rebirths = 5 },
	{ zone = "Deep4", id = "lights", name = "LOST LIGHTS", how = "Catch each light before it swims off", goal = 10, unit = "lights", seconds = 45, cash = 500, rebirths = 5 },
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

-- The Under's games. Places match scripts/under_lands.py.
local X = 3000
Trials.Steps = {
	Vector3.new(X + 171, 4.6, 47.2), Vector3.new(X + 185.3, 10.6, 51.4), Vector3.new(X + 191.8, 16.6, 64.4), Vector3.new(X + 186.9, 22.6, 77.6),
	Vector3.new(X + 174.4, 28.6, 82.8), Vector3.new(X + 162.4, 34.6, 77.3), Vector3.new(X + 158.3, 40.6, 65.2), Vector3.new(X + 164.2, 46.6, 54.4),
	Vector3.new(X + 175.7, 52.6, 51.5), Vector3.new(X + 185.3, 58.6, 57.7), Vector3.new(X + 169.3, 60, 64.2),
}
Trials.Bells = { Vector3.new(X - 165.9, 1.4, 77.3), Vector3.new(X - 162.1, 1.4, 70), Vector3.new(X - 162.8, 1.4, 61.7), Vector3.new(X - 167.7, 1.4, 55.1), Vector3.new(X - 175.4, 1.4, 52.1) }
Trials.BellReach = 3.2
Trials.BellGap = 0.7 -- seconds between two bells in the song
function Trials.song(round: number): number
	return 2 + round -- how many bells
end

Trials.Lights = 9
function Trials.light(number: number): Vector3
	local angle = number * 2.4
	local far = 6 + number * 1.9
	return Vector3.new(X + 146 + math.cos(angle) * far, 4 + number % 3 * 3.4, -134 + math.sin(angle) * far)
end

-- Where the next thing to touch is, in the games about running
function Trials.spot(id: string, center: Vector3, number: number): Vector3
	return if id == "climb" then Trials.Steps[number] + Vector3.new(0, 3, 0) elseif id == "lights" then Trials.light(number) else Trials.petal(center, number)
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
