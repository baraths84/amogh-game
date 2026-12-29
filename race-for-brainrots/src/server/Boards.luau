--!strict
-- The leaderboards over the shops, shared by every server: the two big ones start over every week
-- and have prizes (Weekly.luau), the four smaller ones are forever.
local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Brainrots = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Brainrots"))
local Themes = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Themes"))
local Economy = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Economy"))
local Sessions = require(script.Parent.Sessions)
local Weekly = require(script.Parent.Weekly)

local ROWS = 10
local EVERY = 90
local DIGITS = 1e12

type Board = { name: string, store: () -> OrderedDataStore?, score: (Sessions.Session) -> number, show: (number) -> string }

local function board(name: string, score: (Sessions.Session) -> number, show: (number) -> string): Board
	local store: OrderedDataStore? = nil
	pcall(function()
		store = DataStoreService:GetOrderedDataStore(`Board2_{name}`)
	end)
	return { name = name, store = function()
		return store
	end, score = score, show = show }
end

local function count(found: { [string]: boolean }): number
	local total = 0
	for id in found do
		if string.find(id, "+", 1, true) then
			continue -- a mutation of one that counts already
		end
		total += 1
	end
	return total
end

local money: (number) -> string
local BOARDS: { Board } = {
	-- Roblox can't store numbers this big in a list, so it keeps how many digits they have
	board("Money", function(s)
		return math.log10(1 + s.data.earned) * DIGITS
	end, function(n)
		return money(n)
	end),
	board("Distance", function(s)
		return s.data.best
	end, function(n)
		return `{n}m`
	end),
	board("Rebirths", function(s)
		return s.data.rebirths
	end, function(n)
		return tostring(n)
	end),
	board("Found", function(s)
		return count(s.data.found)
	end, function(n)
		return `{n}/{#Brainrots.List}`
	end),
}

function money(n: number): string
	return "$" .. Economy.short(10 ^ (n / DIGITS) - 0.5)
end
local WEEKLY: { Board } = {}
for key, name in { money = "WeekMoney", home = "WeekHome" } :: { [string]: string } do
	table.insert(WEEKLY, {
		name = name,
		store = function()
			return Weekly.store(key, Themes.week(os.time()))
		end,
		score = function(session)
			return Weekly.score(key, (Sessions.week(session) :: any)[key])
		end,
		show = if key == "money" then money else tostring,
	})
end

local Boards = {}
local sent: { [string]: number } = {}
local names: { [number]: string } = {}

local function nameOf(userId: number): string
	if not names[userId] then
		local ok, name = pcall(function()
			return Players:GetNameFromUserIdAsync(userId)
		end)
		names[userId] = if ok then name else "Player"
	end
	return names[userId]
end

local function label(parent: Instance, x: number, y: number, w: number, text: string, color: Color3, align: Enum.TextXAlignment)
	local new = Instance.new("TextLabel")
	new.BackgroundTransparency = 1
	new.Position = UDim2.fromScale(x, y)
	new.Size = UDim2.fromScale(w, 0.088)
	new.FontFace = Font.new("rbxasset://fonts/families/Montserrat.json", Enum.FontWeight.Heavy)
	new.TextScaled = true
	new.TextColor3 = color
	new.TextXAlignment = align
	new.Text = text
	new.Parent = parent
end

local MEDALS = { Color3.fromRGB(255, 214, 64), Color3.fromRGB(214, 224, 240), Color3.fromRGB(236, 158, 92) }
local function draw(one: Board, rows: { { id: number, value: number } })
	local part = Workspace.Map.Boards:FindFirstChild(one.name)
	local gui = part and part:FindFirstChild("Rows")
	if not gui then
		return
	end
	gui:ClearAllChildren()
	if #rows == 0 then
		label(gui, 0.05, 0.42, 0.9, "Nobody yet. Be the first!", Color3.new(1, 1, 1), Enum.TextXAlignment.Center)
	end
	for i, row in rows do
		local color = MEDALS[i] or Color3.new(1, 1, 1)
		local y = 0.02 + (i - 1) * 0.097
		label(gui, 0.03, y, 0.1, tostring(i), color, Enum.TextXAlignment.Left)
		label(gui, 0.14, y, 0.54, nameOf(row.id), color, Enum.TextXAlignment.Left)
		label(gui, 0.69, y, 0.28, one.show(row.value), color, Enum.TextXAlignment.Right)
	end
end

-- Sends one player's scores in
function Boards.submit(session: Sessions.Session)
	for _, one in BOARDS do
		local value = math.floor(math.min(one.score(session), 9e15))
		local store = one.store()
		local name = `{one.name}{session.player.UserId}`
		if store and value > 0 and session.player.UserId > 0 and sent[name] ~= value then
			if pcall(function()
				store:SetAsync(tostring(session.player.UserId), value)
			end) then
				sent[name] = value
			end
		end
	end
	Weekly.submit(session)
end

local function refresh(boards: { Board })
	for _, one in boards do
		local rows = {}
		local best: { [number]: number } = {}
		local store = one.store()
		if store then
			pcall(function()
				for _, entry in store:GetSortedAsync(false, ROWS):GetCurrentPage() do
					best[tonumber(entry.key) or 0] = entry.value
				end
			end)
		end
		for player, session in Sessions.all do -- people here now, with their newest score
			local value = math.floor(one.score(session))
			if value > 0 then
				best[player.UserId] = value
				names[player.UserId] = player.Name
			end
		end
		for id, value in best do
			table.insert(rows, { id = id, value = value })
		end
		table.sort(rows, function(a, b)
			return a.value > b.value
		end)
		while #rows > ROWS do
			table.remove(rows)
		end
		draw(one, rows)
	end
end

function Boards.refresh()
	refresh(WEEKLY)
	refresh(BOARDS)
end

function Boards.start()
	task.spawn(function()
		while true do
			for _, session in table.clone(Sessions.all) do
				Boards.submit(session)
				Weekly.settle(session, os.time())
			end
			Boards.refresh()
			task.wait(EVERY)
		end
	end)
end

return Boards
