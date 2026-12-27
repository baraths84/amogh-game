--!strict
-- Your Roblox friends' avatars, for the bots and runners to wear. This all
-- happens on your own screen, so everyone sees their own friends.
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")

export type Friend = { id: number, name: string, model: Model, used: { [string]: boolean } }

local Friends = {}
local ready: { Friend } = {}
local loading = true

local function shuffled(list: { any }): { any }
	for i = #list, 2, -1 do
		local j = math.random(i)
		list[i], list[j] = list[j], list[i]
	end
	return list
end

local function everyone(): { any }
	local list = {}
	local pages = Players:GetFriendsAsync(Players.LocalPlayer.UserId)
	for _ = 1, 4 do -- up to 200 friends is plenty to pick from
		for _, friend in pages:GetCurrentPage() do
			table.insert(list, friend)
		end
		if pages.IsFinished then
			break
		end
		pages:AdvanceToNextPageAsync()
	end
	return shuffled(list)
end

-- Loads avatars one after another. If Roblox can't, the bots keep their made-up looks.
function Friends.start()
	task.spawn(function()
		local most = if UserInputService.TouchEnabled then 10 else 20 -- avatars are heavy for phones
		local ok, list = pcall(everyone)
		if ok then
			for _, friend in list do
				if #ready >= most then
					break
				end
				local made, model = pcall(function()
					local description = Players:GetHumanoidDescriptionFromUserIdAsync(friend.Id)
					return Players:CreateHumanoidModelFromDescriptionAsync(description, Enum.HumanoidRigType.R15)
				end)
				if made and model then
					local name = if friend.DisplayName ~= "" then friend.DisplayName else friend.Username
					table.insert(ready, { id = friend.Id, name = name, model = model, used = {} })
				end
				task.wait(0.2)
			end
		end
		loading = false
	end)
end

function Friends.loading(): boolean
	return loading
end

local function canUse(friend: Friend, place: string): boolean
	return not friend.used[place] and not Players:GetPlayerByUserId(friend.id)
end

function Friends.free(place: string): boolean
	for _, friend in ready do
		if canUse(friend, place) then
			return true
		end
	end
	return false
end

-- A friend who isn't already in this place, or really here in the server
function Friends.borrow(place: string): Friend?
	for _, friend in shuffled(table.clone(ready)) do
		if canUse(friend, place) then
			friend.used[place] = true
			return friend
		end
	end
	return nil
end

function Friends.giveBack(friend: Friend, place: string)
	friend.used[place] = nil
end

return Friends
