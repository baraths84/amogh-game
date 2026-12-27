--!strict
-- Kairo's daily missions. Everyone gets the same three on the same day: one for
-- training, one for fighting and one for aura. Each counts up one number in
-- your save, starting from where it was when the day began.
export type Mission = { text: string, stat: string, need: number }

local GROUPS: { { Mission } } = {
	{
		{ text = "Pop 40 bubbles in the Iron Gym", stat = "pops", need = 40 },
		{ text = "Dodge 15 runners on the track", stat = "dodges", need = 15 },
		{ text = "Pop 80 bubbles in the Iron Gym", stat = "pops", need = 80 },
		{ text = "Dodge 25 runners on the track", stat = "dodges", need = 25 },
	},
	{
		{ text = "Beat 10 fighters", stat = "kos", need = 10 },
		{ text = "Play 2 aura battles", stat = "matches", need = 2 },
		{ text = "Win an aura battle", stat = "wins", need = 1 },
	},
	{
		{ text = "Earn 200 aura", stat = "aura", need = 200 },
		{ text = "Use your aura form 3 times", stat = "forms", need = 3 },
		{ text = "Play for 15 minutes", stat = "timePlayed", need = 900 },
		{ text = "Help beat the island guardian", stat = "guardians", need = 1 },
	},
}

local Missions = {}
Missions.Count = #GROUPS
Missions.Reward = 100 -- Ryo for each
Missions.AllReward = 200 -- extra Ryo for doing all three
Missions.AllBoostMinutes = 10

function Missions.today(day: number): { Mission }
	local list = {}
	for _, group in GROUPS do
		table.insert(list, group[day % #group + 1])
	end
	return list
end

return Missions
