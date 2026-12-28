--!strict
-- Friend Boost: more money for every Roblox friend who is in the same server as you.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local Sessions = require(script.Parent.Sessions)

local Party = {}

-- Counts again for everyone. Roblox remembers the answers, so this is cheap.
local function count()
	for player, session in Sessions.all do
		task.spawn(function()
			local friends = 0
			for _, other in Players:GetPlayers() do
				if other ~= player then
					local ok, yes = pcall(function()
						return (player :: any):IsFriendsWithAsync(other.UserId)
					end)
					friends += if ok and yes then 1 else 0
				end
			end
			local boost = math.min(friends * Config.FriendBoost, Config.FriendBoostMost)
			if session.friendBoost ~= boost then
				session.friendBoost = boost
				session.dirty = true
			end
		end)
	end
end

function Party.start()
	Players.PlayerRemoving:Connect(function()
		task.wait(1)
		count()
	end)
	task.spawn(function()
		while true do -- also catches people who become friends while they play
			count()
			task.wait(20)
		end
	end)
end

return Party
