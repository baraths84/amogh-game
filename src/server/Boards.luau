--!strict
-- The four leaderboards beside the spawn plaza. They turn over now and then to show
-- the best of this week, which starts again every Monday. The top 50 on each board of
-- the week win its limited pet, from src/shared/Limited.luau.
local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Pets = require(Shared:WaitForChild("Pets"))
local Stats = require(Shared:WaitForChild("Stats"))
local Limited = require(Shared:WaitForChild("Limited"))
local Rewards = require(script.Parent.Rewards)
local Sessions = require(script.Parent.Sessions)

local ROWS = 10
local TURN = 15 -- seconds on each side
local PAPER, RED = Color3.fromRGB(236, 220, 188), Color3.fromRGB(166, 44, 36)

-- What you get when you join after a week you finished well
local WEEK_PRIZES = { 3000, 2000, 1500, 750, 750, 750, 750, 750, 750, 750 }

type Board = { part: string, title: string, key: string, weekly: string?, side: number?, stat: (Stats.Data) -> number, text: (number) -> string }
type Row = { name: string, value: number }

local places: { [number]: { [string]: number } } = {} -- where people here are on the boards of the week

local function hours(value: number): string
	return string.format("%dh %02dm", value // 3600, value % 3600 // 60)
end

local function bossWins(data: Stats.Data): number
	local all = 0
	for _, wins in data.bossWins do
		all += wins
	end
	return all
end

local BOARDS: { Board } = {
	{ part = "AuraBoard", title = "Most Aura", key = "Top_Aura_v1", stat = function(data) return data.aura end, text = Stats.format },
	{ part = "CashBoard", title = "Most Ryo Won", key = "Top_Cash_v1", stat = function(data) return data.cashEarned end, text = function(value) return Stats.format(value) .. " Ryo" end },
	{
		part = "TimeBoard",
		title = "Most Time Played",
		key = "Top_Time_v1",
		stat = function(data) return data.timePlayed end,
		text = hours,
	},
	{ part = "RobuxBoard", title = "Top Robux", key = "Top_Robux_v1", stat = function(data) return data.robuxSpent end, text = function(value) return "R$ " .. Stats.format(value) end },
	{ part = "AuraBoard", title = "This Week: Aura", key = "Week_Aura_v1_", weekly = "aura", side = 1, stat = function(data) return data.aura - data.weekAura end, text = Stats.format },
	{ part = "CashBoard", title = "This Week: Ryo", key = "Week_Cash_v1_", weekly = "cash", side = 1, stat = function(data) return data.cashEarned - data.weekCash end, text = function(value) return Stats.format(value) .. " Ryo" end },
	{ part = "TimeBoard", title = "This Week: Time", key = "Week_Time_v1_", weekly = "time", side = 1, stat = function(data) return data.timePlayed - data.weekTime end, text = hours },
	{ part = "RobuxBoard", title = "This Week: Robux", key = "Week_Robux_v1_", weekly = "fan", side = 1, stat = function(data) return data.robuxSpent - data.weekRobux end, text = function(value) return "R$ " .. Stats.format(value) end },
	{ part = "AuraBoard", title = "This Week: Bosses", key = "Week_Boss_v1_", weekly = "boss", side = 2, stat = function(data) return bossWins(data) - data.weekBosses end, text = function(value) return Stats.format(value) .. " wins" end },
	{ part = "CashBoard", title = "This Week: Tower", key = "Week_Tower_v1_", weekly = "tower", side = 2, stat = function(data) return data.floors - data.weekFloors end, text = function(value) return Stats.format(value) .. " floors" end },
}

local function thisWeek(): number
	return Limited.week(os.time())
end

local names: { [number]: string } = {}
local function nameOf(userId: number): string
	if not names[userId] then
		local ok, name = pcall(function()
			return Players:GetNameFromUserIdAsync(userId)
		end)
		if not ok then
			return "Player"
		end
		names[userId] = name
	end
	return names[userId]
end

local function storeFor(board: Board, week: number?): OrderedDataStore?
	if game.PlaceId == 0 then
		return nil
	end
	local ok, store = pcall(function()
		return DataStoreService:GetOrderedDataStore(if board.weekly then board.key .. (week or thisWeek()) else board.key)
	end)
	return if ok then store else nil
end

-- The world's best, or just this server's before the game is published
local function rows(board: Board): { Row }
	local found: { Row } = {}
	local store = storeFor(board)
	if store then
		local ok, page = pcall(function()
			return store:GetSortedAsync(false, if board.weekly then Limited.Places else ROWS):GetCurrentPage()
		end)
		if ok then
			for place, entry in page do
				local id = tonumber(entry.key) or 0
				if board.weekly and places[id] then
					places[id][board.weekly] = place
				end
				if place > ROWS then
					continue -- on the board of the week, but there's no room to write it
				end
				table.insert(found, { name = nameOf(id), value = Stats.unpack(entry.value) })
			end
			return found
		end
	end
	for player, session in Sessions.all do
		local value = board.stat(session.data)
		if value >= 1 then
			table.insert(found, { name = player.Name, value = value })
		end
	end
	table.sort(found, function(a: Row, b: Row)
		return a.value > b.value
	end)
	return found
end

local KIND = 2 -- goes up when a board of the week is added
local drawn: { [Board]: string } = {}

local function read(board: Board)
	local lines = {}
	for i, row in rows(board) do
		if i <= ROWS then
			table.insert(lines, `{i}. {row.name}  {board.text(row.value)}`)
		end
	end
	drawn[board] = if #lines > 0 then table.concat(lines, "\n") else "Nobody yet. Be the first!"
	if board.weekly then
		local pet = Pets.find(Limited.pet(board.weekly, thisWeek())) :: Pets.Pet
		drawn[board] ..= if board.weekly == "fan" then `\nEvery supporter gets {pet.name}` else `\nTop {Limited.Places} win {pet.name}`
	end
end

local function draw(board: Board)
	local part = Workspace:WaitForChild("Map"):WaitForChild("Boards"):WaitForChild(board.part)
	local list = part:FindFirstChild("List", true)
	if not list or not list:IsA("TextLabel") then
		return
	end
	list.Text = drawn[board] or "Loading..."
	local title = part:FindFirstChild("Title", true)
	if title and title:IsA("TextLabel") then
		title.Text = board.title
		title.TextColor3 = if board.weekly then PAPER else RED
		title.BackgroundColor3 = RED
		title.BackgroundTransparency = if board.weekly then 0 else 1
	end
end

-- Pays anyone who finished last week in the top ten, then starts them on this week.
-- If Roblox can't say who won, it tries again later instead of skipping the prize.
local function newWeek(player: Player, session: Sessions.Session)
	local data, now = session.data, thisWeek()
	if data.week == now then
		if data.weekKind < KIND then -- a save from before there were more boards
			data.weekKind = KIND
			data.weekTime, data.weekRobux, data.weekBosses, data.weekFloors = data.timePlayed, data.robuxSpent, bossWins(data), data.floors
		end
		return
	end
	local won = 0
	local pets = {}
	for _, board in BOARDS do
		local store = if board.weekly and data.week > 0 then storeFor(board, data.week) else nil
		if store then
			local ok, page = pcall(function()
				return store:GetSortedAsync(false, Limited.Places):GetCurrentPage()
			end)
			if not ok then
				return
			end
			for place, entry in page do
				if entry.key == tostring(player.UserId) then
					won += if board.weekly == "fan" then 0 else WEEK_PRIZES[place] or 0 -- nothing is won by spending
					if board.weekly ~= "fan" then
						table.insert(pets, Limited.pet(board.weekly :: string, data.week))
					end
				end
			end
		end
	end
	if Sessions.all[player] ~= session or data.week == now then
		return -- they left, or this ran twice
	end
	data.week, data.weekAura, data.weekCash, data.weekKind = now, data.aura, data.cashEarned, KIND
	data.weekTime, data.weekRobux, data.weekBosses, data.weekFloors = data.timePlayed, data.robuxSpent, bossWins(data), data.floors
	for _, pet in pets do
		Sessions.notify(player, `You finished last week in the top {Limited.Places}!`, Color3.fromRGB(255, 200, 70))
		Rewards.give(player, session, { pet = pet })
	end
	if won > 0 then
		data.cash += won
		Sessions.publish(player)
		Sessions.notify(player, `You made last week's top ten! +{won} Ryo`, Color3.fromRGB(255, 200, 70))
	end
end

local Boards = {}

function Boards.submit(userId: number, data: Stats.Data)
	for _, board in BOARDS do
		local value = Stats.pack(board.stat(data))
		local store = if value >= 1 and (not board.weekly or data.week == thisWeek()) then storeFor(board) else nil
		if store then
			pcall(function()
				store:SetAsync(tostring(userId), value)
			end)
		end
	end
end

function Boards.start()
	task.spawn(function()
		while true do
			places = {}
			for player in Sessions.all do
				places[player.UserId] = {}
			end
			for _, board in BOARDS do
				read(board)
			end
			for player in Sessions.all do
				local list = {}
				for board, place in places[player.UserId] or {} do
					table.insert(list, `{board}={place}`)
				end
				player:SetAttribute("WeekPlaces", table.concat(list, ","))
			end
			for turn = 0, 3 do -- all time, the week, all time, the week's other boards
				for _, board in BOARDS do
					if (board.side or 0) == (if turn % 2 == 0 then 0 else (turn + 1) // 2) then
						draw(board)
					end
				end
				task.wait(TURN)
			end
		end
	end)
	task.spawn(function()
		while true do
			for player, session in table.clone(Sessions.all) do
				task.spawn(newWeek, player, session)
			end
			task.wait(20)
		end
	end)
end

return Boards
