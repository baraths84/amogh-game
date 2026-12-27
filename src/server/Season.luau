--!strict
-- Counts season points and pays out the season track. See src/shared/Season.luau.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Track = require(Shared:WaitForChild("Season"))
local Rewards = require(script.Parent.Rewards)
local Sessions = require(script.Parent.Sessions)

local GOLD = Color3.fromRGB(255, 215, 70)

local claimRemote = Sessions.remote("SeasonClaim")
local seen: { [Player]: { [string]: number } } = {}
local Season = {}

-- Hands over every prize that's open and not taken yet. Returns how many.
local function pay(player: Player, session: Sessions.Session): number
	local data = session.data
	local open = Track.level(data.seasonPoints)
	local count = 0
	while data.seasonPaid < open do
		data.seasonPaid += 1 -- first, so nothing can be paid twice
		count += 1
		Rewards.give(player, session, Track.prize(data.seasonPaid), true)
	end
	return count
end

-- Runs twice a second for everyone.
function Season.update(player: Player, session: Sessions.Session)
	local data = session.data
	local now = Track.at(os.time())
	if data.season ~= now then
		if data.season > 0 and pay(player, session) > 0 then
			Sessions.notify(player, "Last season's prizes are yours. A new season has begun!", GOLD)
		end
		data.season, data.seasonPoints, data.seasonPaid = now, 0, 0
	end
	local numbers = data :: any
	local before = seen[player]
	local after: { [string]: number } = {}
	for stat, points in Track.Points do
		after[stat] = numbers[stat]
		if before then
			data.seasonPoints += math.max(0, numbers[stat] - before[stat]) * points
		end
	end
	seen[player] = after
	player:SetAttribute("Season", data.season)
	player:SetAttribute("SeasonPoints", math.floor(data.seasonPoints))
	player:SetAttribute("SeasonPaid", data.seasonPaid)
end

function Season.forget(player: Player)
	seen[player] = nil
end

claimRemote.OnServerEvent:Connect(function(player: Player)
	local session = Sessions.all[player]
	if session and session.data.season > 0 and pay(player, session) > 0 then
		player:SetAttribute("SeasonPaid", session.data.seasonPaid)
	end
end)

return Season
