--!strict
-- Keeps count of the daily missions, and the endless ones after them, and pays them out.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Days = require(Shared:WaitForChild("Days"))
local List = require(Shared:WaitForChild("Missions"))
local Sessions = require(script.Parent.Sessions)

local GOLD = Color3.fromRGB(255, 215, 70)

local Missions = {}

-- Set by src/server/init.server.luau: a new weekday with every mission done, and how many that makes
Missions.onStamp = function(_: Player, _: Sessions.Session, _: number) end

-- Runs twice a second for everyone.
function Missions.update(player: Player, session: Sessions.Session)
	local data = session.data :: any
	local today = os.time() // 86400
	local list = List.today(today)
	if data.missionDay ~= today then
		data.missionDay = today
		for i, mission in list do
			data["missionBase" .. i] = data[mission.stat]
			data["missionDone" .. i] = 0
		end
		data.extraDone = 0
		data.extraBase = -1 -- not started
	end
	local done, justDone = 0, false
	for i, mission in list do
		local count = math.clamp(data[mission.stat] - data["missionBase" .. i], 0, mission.need)
		if count >= mission.need and data["missionDone" .. i] == 0 then
			data["missionDone" .. i] = 1
			local cash, keys = Sessions.earnCash(player, List.Reward), Sessions.earnKeys(player, 1)
			justDone = true
			Sessions.notify(player, `MISSION DONE! {mission.text}: +{cash} Ryo and {if keys == 1 then "a key" else `{keys} keys`}`, GOLD)
		end
		if data["missionDone" .. i] == 1 then
			done += 1
			count = mission.need
		end
		player:SetAttribute("Mission" .. i, math.floor(count))
	end
	player:SetAttribute("MissionDay", today)
	player:SetAttribute("MissionsDone", done)
	if justDone and done == #list then
		local weekday = "Day" .. Days.index(os.time())
		local stamped = 1
		for i = 1, 7 do
			stamped += if weekday ~= "Day" .. i and data.meters["Day" .. i] then 1 else 0
		end
		if not data.meters[weekday] then
			data.meters[weekday] = 1
			Missions.onStamp(player, session, stamped)
		end
		local cash = Sessions.earnCash(player, List.AllReward)
		data.boostUntil = math.max(os.time(), data.boostUntil) + List.AllBoostMinutes * 60
		Sessions.notify(player, `ALL MISSIONS DONE! +{cash} Ryo and {List.AllBoostMinutes} minutes of 2x`, GOLD)
	end
	if done == #list then
		local extra = List.extra(today, data.extraDone)
		if data.extraBase < 0 then
			data.extraBase = data[extra.stat]
		end
		local count = data[extra.stat] - data.extraBase
		if count >= extra.need then
			data.extraDone += 1
			local cash = Sessions.earnCash(player, List.ExtraReward)
			local keys = if data.extraDone % List.ExtraKeyEvery == 0 then Sessions.earnKeys(player, 1) else 0
			Sessions.notify(player, `MISSION DONE! +{cash} Ryo{if keys == 0 then "" elseif keys == 1 then " and a key" else ` and {keys} keys`}. Here's another`, GOLD)
			data.extraBase = data[List.extra(today, data.extraDone).stat]
			count = 0
		end
		player:SetAttribute("ExtraDone", data.extraDone)
		player:SetAttribute("ExtraCount", math.floor(math.max(0, count)))
	end
end

return Missions
