--!strict
-- Kairo's daily missions. Everyone gets the same three on the same day: one for
-- training, one for battling and one for pets. Each counts up one number in
-- your save, starting from where it was when the day began.
export type Mission = { text: string, stat: string, need: number }

local GROUPS: { { Mission } } = {
	{
		{ text = "Pop 40 bubbles in the Iron Gym", stat = "pops", need = 40 },
		{ text = "Earn 200 aura", stat = "aura", need = 200 },
		{ text = "Dodge 15 runners on the track", stat = "dodges", need = 15 },
		{ text = "Use your aura form 3 times", stat = "forms", need = 3 },
	},
	{
		{ text = "Play 2 aura battles", stat = "matches", need = 2 },
		{ text = "Beat 10 fighters", stat = "kos", need = 10 },
		{ text = "Win an aura battle", stat = "wins", need = 1 },
	},
	{
		{ text = "Catch a wild spirit", stat = "catches", need = 1 },
		{ text = "Level up a pet", stat = "petUps", need = 1 },
		{ text = "Help beat an island boss", stat = "guardians", need = 1 },
	},
}

local Missions = {}
Missions.Count = #GROUPS
Missions.Reward = 100 -- Ryo for each
Missions.AllReward = 200 -- extra Ryo for doing all three
Missions.AllBoostMinutes = 10

-- After those three, Kairo keeps finding more, and each one asks for a bit more
-- than the last. There is no end to them.
Missions.ExtraReward = 60
Missions.ExtraKeyEvery = 3 -- every third one gives a key too
local EXTRA: { { text: string, stat: string, need: number } } = {
	{ text = "Pop %d bubbles in the Iron Gym", stat = "pops", need = 50 },
	{ text = "Beat %d fighters", stat = "kos", need = 8 },
	{ text = "Dodge %d runners on the track", stat = "dodges", need = 15 },
	{ text = "Win %d floors in the Endless Tower", stat = "floors", need = 5 },
	{ text = "Play for %d minutes", stat = "timePlayed", need = 10 },
}

-- done is how many extra ones you finished today
function Missions.extra(day: number, done: number): Mission
	local kind = EXTRA[(day + done) % #EXTRA + 1]
	local need = math.ceil(kind.need * (1 + done * 0.15))
	return { text = string.format(kind.text, need), stat = kind.stat, need = if kind.stat == "timePlayed" then need * 60 else need }
end

function Missions.today(day: number): { Mission }
	local list = {}
	for _, group in GROUPS do
		table.insert(list, group[day % #group + 1])
	end
	return list
end

return Missions
