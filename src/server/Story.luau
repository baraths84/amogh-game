--!strict
-- Moves players through the story. Kairo tells it, in src/client/Story.luau.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local List = require(Shared:WaitForChild("Story"))
local Rewards = require(script.Parent.Rewards)
local Sessions = require(script.Parent.Sessions)

local GOLD = Color3.fromRGB(255, 215, 70)

local Story = {}

local function finish(player: Player, session: Sessions.Session, number: number)
	session.data.chapter = number
	local cash, keys = Sessions.earnCash(player, List.Chapters[number].cash), Sessions.earnKeys(player, 1)
	Sessions.notify(player, `CHAPTER {number} DONE! +{cash} Ryo and {if keys == 1 then "a key" else `{keys} keys`}`, GOLD)
	Sessions.publish(player)
end

-- Is the Hush waiting for this player in the tower?
function Story.hushWaits(session: Sessions.Session): boolean
	return session.data.chapter == List.Last - 1
end

function Story.beatHush(player: Player, session: Sessions.Session)
	if Story.hushWaits(session) then
		finish(player, session, List.Last)
		Rewards.give(player, session, { pet = "astra" })
	end
end

-- Runs twice a second for everyone. The story starts after the tour.
function Story.update(player: Player, session: Sessions.Session)
	local next = session.data.chapter + 1
	if session.data.tutorial == 1 and next < List.Last and List.done(next, session.data) then
		finish(player, session, next)
	end
end

return Story
