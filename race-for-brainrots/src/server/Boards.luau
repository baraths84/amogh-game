--!strict
-- The three tall leaderboards, shared by every server: Robux Spent, Money per Second and Top Speed. The last
-- two take turns with the boards of this week, which have prizes (Weekly.luau).
local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Brainrots = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Brainrots"))
local Themes = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Themes"))
local Economy = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Economy"))
local Sessions = require(script.Parent.Sessions)
local Weekly = require(script.Parent.Weekly)

local ROWS = 10 -- of this week. The ones that are forever show 8.
local EVERY, TURN = 90, 14 -- seconds: between two looks at the scores, and between a board and the one it shares its place with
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

local money: (number) -> string
local BOARDS: { Board } = {
	-- Roblox can't store numbers this big in a list, so it keeps how many digits they have
	board("Income", function(s)
		return math.log10(1 + Sessions.income(s, true)) * DIGITS
	end, function(n)
		return "$" .. Economy.rate(math.max(0, 10 ^ (n / DIGITS) - 1)) .. "/s"
	end),
	board("Speed", function(s)
		return math.log10(1 + Economy.shown(Sessions.speed(s, true))) * DIGITS
	end, function(n)
		return Economy.short(math.floor(10 ^ (n / DIGITS) - 0.5))
	end),
	board("Robux", function(s)
		return s.data.robux
	end, function(n)
		return tostring(n)
	end),
}

function money(n: number): string
	return "$" .. Economy.short(math.max(0, 10 ^ (n / DIGITS) - 0.5))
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
-- Where each board hangs, what stands over it, and what its top 10 wins
type Place = { part: string, title: string, color: Color3, win: string? }
local PLACES: { [string]: Place } = {
	Robux = { part = "Robux", title = "Robux Spent", color = Color3.fromRGB(255, 210, 63) },
	Income = { part = "Money", title = "Money / Second", color = Color3.fromRGB(141, 242, 90) },
	Speed = { part = "Speed", title = "Top Speed", color = Color3.fromRGB(127, 224, 255) },
	WeekMoney = { part = "Money", title = "Week Money", color = Color3.fromRGB(255, 226, 110), win = Brainrots.Top.money },
	WeekHome = { part = "Speed", title = "Week Brainrots", color = Color3.fromRGB(255, 226, 110), win = Brainrots.Top.home },
}
type Row = { id: number, value: number }
local latest: { [string]: { Row } } = {}
local function draw(one: Board)
	local place, rows = PLACES[one.name], latest[one.name] or {}
	local boards = Workspace:WaitForChild("Map"):WaitForChild("Boards")
	local part, title = boards:FindFirstChild(place.part), boards:FindFirstChild(place.part .. "Title")
	local gui = part and part:FindFirstChild("Rows")
	if not gui or not title then
		return
	end
	local words = (title :: any).Sign.Words :: TextLabel
	words.Text, words.TextColor3 = place.title, place.color
	gui:ClearAllChildren()
	if #rows == 0 then
		label(gui, 0.05, 0.42, 0.9, "Nobody yet. Be the first!", Color3.new(1, 1, 1), Enum.TextXAlignment.Center)
	end
	local win = place.win
	local most, top = if win then ROWS else 8, if win then 0.15 else 0.02
	if win then
		label(gui, 0.03, 0.005, 0.94, `TOP 10 WIN {string.upper(Brainrots.ById[win].name)}`, place.color, Enum.TextXAlignment.Center)
		label(gui, 0.2, 0.08, 0.6, `Ends in {Themes.countdown(os.time())}`, Color3.new(1, 1, 1), Enum.TextXAlignment.Center)
	end
	for i, row in rows do
		if i > most then
			break
		end
		local color = MEDALS[i] or Color3.new(1, 1, 1)
		local y = top + (i - 1) * (0.98 - top) / most
		label(gui, 0.03, y, 0.13, `#{i}`, color, Enum.TextXAlignment.Left)
		label(gui, 0.18, y, 0.5, nameOf(row.id), color, Enum.TextXAlignment.Left)
		label(gui, 0.69, y, 0.28, one.show(row.value), color, Enum.TextXAlignment.Right)
	end
end

-- Two boards share a place, so they take turns
local weekly = false
local function show()
	for _, one in BOARDS do
		if not weekly or one.name == "Robux" then
			draw(one)
		end
	end
	if weekly then
		for _, one in WEEKLY do
			draw(one)
		end
	end
end
function Boards.turn()
	weekly = not weekly
	show()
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
		latest[one.name] = rows
	end
end

function Boards.refresh()
	refresh(WEEKLY)
	refresh(BOARDS)
	show()
end

function Boards.start()
	task.spawn(function()
		while true do
			task.wait(TURN)
			Boards.turn()
		end
	end)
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
