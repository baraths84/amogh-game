--!strict
-- The weekly top 10: who made the most money and who brought home the most brainrots. Everyone in
-- a top 10 gets that board's own brainrot, which there is no other way to get. A week ends on
-- Monday at midnight UTC. The boards themselves are drawn by Boards.luau.
local DataStoreService = game:GetService("DataStoreService")

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Brainrots = require(Shared:WaitForChild("Brainrots"))
local Themes = require(Shared:WaitForChild("Themes"))
local Sessions = require(script.Parent.Sessions)

local TOP = 10
local LATE, SETTLED = 240, 300 -- last scores still count this many seconds after the end, and the prizes come after this many
local DIGITS = 1e12

local Weekly = {}
Weekly.Keys = { "money", "home" }
local stores: { [string]: OrderedDataStore } = {}
local winners: { [string]: { [number]: boolean } } = {} -- of the weeks that are over
local sent: { [string]: number } = {}

-- Roblox can't store numbers this big in a list, so it keeps how many digits they have
function Weekly.score(key: string, value: number): number
	return math.floor(if key == "money" then math.log10(1 + value) * DIGITS else value)
end

function Weekly.store(key: string, week: number): OrderedDataStore?
	local name = `Week_{key}_{week}`
	if not stores[name] then
		pcall(function()
			stores[name] = DataStoreService:GetOrderedDataStore(name)
		end)
	end
	return stores[name]
end

local function put(userId: number, key: string, week: number, value: number)
	local score = Weekly.score(key, value)
	local name = `{key}{week}_{userId}`
	-- Tests in Studio have weeks below zero, and those never leave Studio
	if week < 0 or userId <= 0 or score <= 0 or sent[name] == score then
		return
	end
	local store = Weekly.store(key, week)
	if store and pcall(function()
		store:SetAsync(tostring(userId), score)
	end) then
		sent[name] = score
	end
end

function Weekly.submit(session: Sessions.Session)
	local week = Sessions.week(session)
	for _, key in Weekly.Keys do
		put(session.player.UserId, key, week.id, (week :: any)[key])
	end
end

-- Who was in the top 10 of a week that's over, or nil if Roblox didn't answer
local function top(key: string, week: number): { [number]: boolean }?
	local name = `{key}{week}`
	if not winners[name] then
		local store = Weekly.store(key, week)
		local out = {}
		if not store or not pcall(function()
			for _, entry in store:GetSortedAsync(false, TOP):GetCurrentPage() do
				out[tonumber(entry.key) or 0] = true
			end
		end) then
			return nil
		end
		winners[name] = out
	end
	return winners[name]
end

-- Sends in what was left of the last week, and hands out its prizes. Also works weeks later.
function Weekly.settle(session: Sessions.Session, now: number)
	Sessions.week(session)
	local waiting = session.data.waiting
	for i = #waiting, 1, -1 do
		local old = waiting[i]
		local over = now - Themes.ends(old.id)
		if over < LATE then
			for _, key in Weekly.Keys do
				put(session.player.UserId, key, old.id, (old :: any)[key])
			end
		end
		if over < SETTLED then
			continue
		end
		local won: { string } = {}
		local known = true
		for _, key in Weekly.Keys do
			local list = top(key, old.id)
			if not list then
				known = false
			elseif list[session.player.UserId] then
				table.insert(won, key)
			end
		end
		if known and waiting[i] == old and Sessions.all[session.player] == session then -- asking takes a while
			table.remove(waiting, i)
			for _, key in won do
				local kind = Brainrots.Top[key]
				Sessions.give(session, kind)
				Sessions.note(session.player, `TOP 10 LAST WEEK! You won {Brainrots.ById[kind].name}!`, "big")
			end
		end
	end
end

return Weekly
