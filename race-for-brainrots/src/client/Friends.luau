--!strict
-- The bot racers look like your own Roblox friends: their names and avatars.
-- It all happens on your screen, so everyone races their own friends. If you have
-- no friends on Roblox yet, a few made-up racers run instead.
local Players = game:GetService("Players")

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))

export type Friend = { id: number, name: string, model: Model? }

local MADE_UP = { "Sock Goblin", "Captain Crumbs", "Turbo Nonna", "Big Gino", "Pasta Pete", "Zia Zoom" }
local MOST_AVATARS = 12 -- ready for a few races in a row

local Friends = {}
local list: { Friend } = {}
Friends.none = true -- until we know better

local function shuffle(what: { any })
	for i = #what, 2, -1 do
		local j = math.random(i)
		what[i], what[j] = what[j], what[i]
	end
end

local function fetch()
	local pages = Players:GetFriendsAsync(Players.LocalPlayer.UserId)
	for _ = 1, 4 do -- up to 200 is plenty to pick from
		for _, friend in pages:GetCurrentPage() do
			table.insert(list, { id = friend.Id, name = if friend.DisplayName and friend.DisplayName ~= "" then friend.DisplayName else friend.Username })
		end
		if pages.IsFinished then
			break
		end
		pages:AdvanceToNextPageAsync()
	end
end

-- known is called with how many friends there are
function Friends.start(known: (number) -> ())
	task.spawn(function()
		pcall(fetch)
		shuffle(list)
		Friends.none = #list == 0
		known(#list)
		for i = 1, math.min(#list, MOST_AVATARS) do
			local friend = list[i]
			local ok, model = pcall(function()
				local description = Players:GetHumanoidDescriptionFromUserIdAsync(friend.id)
				return Players:CreateHumanoidModelFromDescriptionAsync(description, Enum.HumanoidRigType.R15)
			end)
			if ok and model then
				friend.model = model
			end
			task.wait(0.2) -- avatars are heavy, so one at a time
		end
	end)
end

-- Who runs in the next race. Friends whose avatars have loaded go first.
function Friends.pick(count: number): { Friend }
	local out: { Friend } = {}
	if Friends.none then
		local names = table.clone(MADE_UP)
		shuffle(names)
		for i = 1, count do
			table.insert(out, { id = 0, name = names[(i - 1) % #names + 1] })
		end
		return out
	end
	local ready, waiting = {}, {}
	for _, friend in list do
		if not Players:GetPlayerByUserId(friend.id) then -- not someone who's really here
			table.insert(if friend.model then ready else waiting, friend)
		end
	end
	shuffle(ready)
	for _, from in { ready, waiting, list } do
		for _, friend in from do
			if #out < count and not table.find(out, friend) then
				table.insert(out, friend)
			end
		end
	end
	-- The race can start before your friends are known. Nobody runs without a name.
	for i = #out + 1, count do
		table.insert(out, { id = 0, name = MADE_UP[(i - 1) % #MADE_UP + 1] })
	end
	return out
end

Friends.Most = Config.Bots

return Friends
