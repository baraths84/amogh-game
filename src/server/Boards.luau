--!strict
-- The four leaderboards beside the spawn plaza.
local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Stats = require(Shared:WaitForChild("Stats"))
local Sessions = require(script.Parent.Sessions)

local ROWS = 10

type Board = { part: string, key: string, stat: (Stats.Data) -> number, text: (number) -> string }
type Row = { name: string, value: number }

local BOARDS: { Board } = {
	{ part = "AuraBoard", key = "Top_Aura_v1", stat = function(data) return data.aura end, text = Stats.format },
	{ part = "CashBoard", key = "Top_Cash_v1", stat = function(data) return data.cashEarned end, text = function(value) return Stats.format(value) .. " Ryo" end },
	{
		part = "TimeBoard",
		key = "Top_Time_v1",
		stat = function(data) return data.timePlayed end,
		text = function(value) return string.format("%dh %02dm", value // 3600, value % 3600 // 60) end,
	},
	{ part = "RobuxBoard", key = "Top_Robux_v1", stat = function(data) return data.robuxSpent end, text = function(value) return "R$ " .. Stats.format(value) end },
}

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

local function storeFor(board: Board): OrderedDataStore?
	if game.PlaceId == 0 then
		return nil
	end
	local ok, store = pcall(function()
		return DataStoreService:GetOrderedDataStore(board.key)
	end)
	return if ok then store else nil
end

-- The world's best, or just this server's before the game is published
local function rows(board: Board): { Row }
	local found: { Row } = {}
	local store = storeFor(board)
	if store then
		local ok, page = pcall(function()
			return store:GetSortedAsync(false, ROWS):GetCurrentPage()
		end)
		if ok then
			for _, entry in page do
				table.insert(found, { name = nameOf(tonumber(entry.key) or 0), value = entry.value })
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

local function draw(board: Board)
	local part = Workspace:WaitForChild("Map"):WaitForChild("Boards"):WaitForChild(board.part)
	local list = part:FindFirstChild("List", true)
	if not list or not list:IsA("TextLabel") then
		return
	end
	local lines = {}
	for i, row in rows(board) do
		if i <= ROWS then
			table.insert(lines, `{i}. {row.name}  {board.text(row.value)}`)
		end
	end
	list.Text = if #lines > 0 then table.concat(lines, "\n") else "Nobody yet. Be the first!"
end

local Boards = {}

function Boards.submit(userId: number, data: Stats.Data)
	for _, board in BOARDS do
		local value = math.floor(math.min(board.stat(data), 2 ^ 53))
		local store = if value >= 1 then storeFor(board) else nil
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
			for _, board in BOARDS do
				draw(board)
			end
			task.wait(60)
		end
	end)
end

return Boards
