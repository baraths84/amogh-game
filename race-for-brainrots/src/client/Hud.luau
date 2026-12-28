--!strict
-- What's always on screen: your money, three side buttons, the RACE button, and
-- during a race the clock, distance, weight, speed, standings and the Husatron.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Brainrots = require(Shared:WaitForChild("Brainrots"))
local Config = require(Shared:WaitForChild("Config"))
local Economy = require(Shared:WaitForChild("Economy"))
local Runner = require(script.Parent.Runner)
local Sounds = require(script.Parent.Sounds)
local State = require(script.Parent.State)
local Ui = require(script.Parent.Ui)

local Ask = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Ask") :: RemoteEvent
local touch = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled

local Hud = {}
Hud.gui = nil :: any
Hud.onButton = {} :: { [string]: () -> () }

local TOP, MIDDLE, LEFT = Vector2.new(0.5, 0), Vector2.new(0.5, 0.5), Vector2.new(0, 0.5)
local gui: ScreenGui
local purse: Frame, money: TextLabel, income: TextLabel
local side: Frame, raceButton: TextButton
local race: Frame, clock: TextLabel, meters: TextLabel, zone: TextLabel
local cards: Frame, weight: TextLabel, speed: TextLabel, dash: TextButton
local danger: Frame, dangerFill: Frame, dangerWords: TextLabel
local standings: Frame
local rows: { TextLabel } = {}
local toasts: Frame, tip: Frame, center: TextLabel
local shownMoney = 0

-- ICONS: plain white shapes everyone knows
local function bar(parent: Instance, x: number, y: number, w: number, h: number, turn: number, color: Color3?): Frame
	local new = Instance.new("Frame")
	new.AnchorPoint = MIDDLE
	new.Position = UDim2.fromScale(x, y)
	new.Size = UDim2.fromScale(w, h)
	new.Rotation = turn
	new.BackgroundColor3 = color or Ui.White
	new.BorderSizePixel = 0
	new.Parent = parent
	return new
end
local function head(parent: Instance, x: number, y: number, size: number, turn: number)
	local new = Ui.text("Head", "▲", UDim2.fromScale(x - size / 2, y - size / 2), UDim2.fromScale(size, size), 20, parent)
	new.TextScaled = true
	new.Rotation = turn;
	(new:FindFirstChildOfClass("UIStroke") :: UIStroke).Enabled = false
end

-- The rebirth circle: two arrows chasing each other
local function rebirthIcon(parent: Frame, back: Color3)
	local ring = bar(parent, 0.5, 0.5, 0.62, 0.62, 0)
	ring.BackgroundTransparency = 1
	Ui.round(ring, 100)
	local line = Ui.edge(ring, 6, Ui.White)
	line.Name = "Ring"
	bar(parent, 0.86, 0.42, 0.3, 0.17, 0, back) -- the gaps
	bar(parent, 0.14, 0.58, 0.3, 0.17, 0, back)
	head(parent, 0.81, 0.56, 0.36, 180)
	head(parent, 0.19, 0.44, 0.36, 0)
end
-- Two arrows, one each way
local function tradeIcon(parent: Frame)
	bar(parent, 0.42, 0.34, 0.5, 0.13, 0)
	head(parent, 0.76, 0.34, 0.4, 90)
	bar(parent, 0.58, 0.68, 0.5, 0.13, 0)
	head(parent, 0.24, 0.68, 0.4, -90)
end
-- An open book
local function indexIcon(parent: Frame)
	for _, s in { -1, 1 } do
		local page = bar(parent, 0.5 + s * 0.2, 0.5, 0.36, 0.6, s * -5)
		Ui.round(page, 4)
		for i = 0, 2 do
			bar(page, 0.5, 0.25 + i * 0.24, 0.62, 0.08, 0, Ui.Blue)
		end
	end
end

local function sideButton(name: string, order: number, color: Color3, icon: (Frame, Color3) -> ())
	local button = Ui.button(name, "", UDim2.fromOffset(0, (order - 1) * 104), UDim2.fromOffset(84, 84), Vector2.zero, color, side)
	local art = Ui.group("Icon", UDim2.fromScale(0.5, 0.42), UDim2.fromScale(0.62, 0.62), MIDDLE, button)
	icon(art, color)
	local words = button:FindFirstChild("Words") :: TextLabel
	words.Text = name
	words.TextSize = 21
	words.Position, words.Size = UDim2.new(0, -10, 1, -18), UDim2.new(1, 20, 0, 26)
	button.Activated:Connect(function()
		local act = Hud.onButton[name]
		if act then
			act()
		end
	end)
end

local TONES = { info = Ui.White, good = Ui.Money, bad = Color3.fromRGB(255, 120, 110), big = Ui.Yellow }
-- A line of news that floats up and fades
function Hud.toast(words: string, tone: string?)
	local label = Ui.text("Toast", words, UDim2.new(), UDim2.new(1, 0, 0, if tone == "big" then 40 else 30), if tone == "big" then 32 else 25, toasts, TONES[tone or "info"] or Ui.White)
	label.TextWrapped = false
	local list = toasts:GetChildren()
	if #list > 5 then
		for _, old in list do
			if old:IsA("TextLabel") then
				old:Destroy()
				break
			end
		end
	end
	Ui.bounce(label)
	Sounds.play(if tone == "bad" then "Bad" elseif tone == "good" or tone == "big" then "Win" else "Click", 0.7)
	task.delay(if tone == "big" then 5 else 3, function()
		TweenService:Create(label, TweenInfo.new(0.4), { TextTransparency = 1 }):Play()
		local line = label:FindFirstChildOfClass("UIStroke")
		if line then
			TweenService:Create(line, TweenInfo.new(0.4), { Transparency = 1 }):Play()
		end
		task.wait(0.45)
		label:Destroy()
	end)
end

-- Big words in the middle: 3, 2, 1, GO, BONK
function Hud.shout(words: string, color: Color3, seconds: number)
	center.Text, center.TextColor3, center.Visible = words, color, true
	Ui.bounce(center)
	local mine = words .. os.clock()
	center:SetAttribute("Now", mine)
	task.delay(seconds, function()
		if center:GetAttribute("Now") == mine then
			center.Visible = false
		end
	end)
end

-- The little hint at the side
function Hud.tip(words: string, seconds: number)
	(tip:FindFirstChild("Words") :: TextLabel).Text = words
	tip.Visible = true
	tip.Position = UDim2.new(1, 330, 0.5, 40)
	TweenService:Create(tip, TweenInfo.new(0.5, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Position = UDim2.new(1, -14, 0.5, 40) }):Play()
	task.delay(seconds, function()
		if (tip:FindFirstChild("Words") :: TextLabel).Text == words then
			tip.Visible = false
		end
	end)
end

-- Cards for what you're carrying. Tap one to toss it.
function Hud.carry(kinds: { string }, room: number)
	for _, old in cards:GetChildren() do
		if old:IsA("GuiObject") then
			old:Destroy()
		end
	end
	local size = if room > 7 then 58 else 70
	for i = 1, room do
		local kind = kinds[i]
		local color = if kind then Brainrots.RarityById[Brainrots.ById[kind].rarity].color else Ui.Panel
		local card = Instance.new("TextButton")
		card.Name = `Card{i}`
		card.LayoutOrder = i
		card.Size = UDim2.fromOffset(size, size)
		card.Text = ""
		card.BackgroundColor3 = color:Lerp(Ui.Ink, if kind then 0.25 else 0.1)
		card.BackgroundTransparency = if kind then 0 else 0.45
		Ui.round(card, 12)
		Ui.edge(card, 3).ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		if kind then
			Ui.model(kind, UDim2.fromScale(0.04, 0.02), UDim2.fromScale(0.92, 0.92), card)
			Ui.text("Toss", "✕", UDim2.new(1, -24, 0, -6), UDim2.fromOffset(28, 28), 20, card, Color3.fromRGB(255, 120, 110))
			card.Activated:Connect(function()
				Ask:FireServer("toss", i)
			end)
		end
		card.Parent = cards
	end
	weight.Text = `{Economy.kilos(kinds)} kg`
	weight.TextColor3 = Ui.White:Lerp(Ui.Red, math.clamp((1 - Runner.share) * 1.7, 0, 1))
end

local function time(seconds: number): string
	local whole = math.max(0, math.ceil(seconds))
	return string.format("%d:%02d", whole // 60, whole % 60)
end

local lastTick = 0
function Hud.clock(seconds: number)
	local words = time(math.min(seconds, Config.RaceSeconds))
	if clock.Text ~= words then
		clock.Text = words
		clock.TextColor3 = if seconds <= 10 then Color3.fromRGB(255, 120, 110) else Ui.White
		if seconds <= 10 and seconds > 0 and os.clock() - lastTick > 0.5 then
			lastTick = os.clock()
			Ui.bounce(clock)
			Sounds.play("Tick")
		end
	end
end

function Hud.distance(count: number, name: string, color: Color3)
	meters.Text = `{math.floor(count)}m`
	zone.Text = name
	zone.TextColor3 = color:Lerp(Ui.White, 0.55)
end

-- gap is in meters. after is who he's chasing, or nil for you.
function Hud.husatron(gap: number, mode: string, band: string, after: string?)
	local near = 1 - math.clamp(gap / 60, 0, 1)
	dangerFill.Size = UDim2.new(math.max(0.04, near), 0, 1, 0)
	dangerFill.BackgroundColor3 = Ui.Green:Lerp(Ui.Red, near)
	dangerWords.Text = if mode == "sleep" then "HUSATRON: warming up"
		elseif mode == "dance" then "HUSATRON: dancing"
		elseif mode == "snack" or mode == "bait" then "HUSATRON: eating"
		elseif mode == "leap" then "HUSATRON: jumping!"
		elseif after then `HUSATRON: after {after}`
		else `HUSATRON: {math.floor(gap)}m  {band}`
end

export type Row = { name: string, meters: number, you: boolean }
function Hud.standings(list: { Row })
	for i, label in rows do
		local row = list[i]
		label.Visible = row ~= nil
		if row then
			label.Text = `{i}. {row.name}  {math.floor(row.meters)}m`
			label.TextColor3 = if row.you then Ui.Yellow else Ui.White
		end
	end
end

function Hud.racing(on: boolean)
	race.Visible, side.Visible = on, not on
	raceButton.Visible = not on
	dash.Visible = on
	purse.Visible = not on
	center.Visible = false
	tip.Visible = false
end

function Hud.start()
	gui = Instance.new("ScreenGui")
	gui.Name = "Game"
	gui.ResetOnSpawn = false
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.DisplayOrder = 1
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	Hud.gui = gui
	local scale = Instance.new("UIScale")
	scale.Parent = gui
	local function fit()
		local camera = Workspace.CurrentCamera
		if camera then
			local size = camera.ViewportSize
			scale.Scale = math.clamp(math.min(size.X / 1280, size.Y / 720), 0.52, 1.5)
		end
	end
	fit()
	RunService.Heartbeat:Connect(fit)

	-- Money, bottom left, or higher up on a phone so the thumbstick has room
	purse = Ui.group("Purse", if touch then UDim2.new(0, 14, 0, 56) else UDim2.new(0, 18, 1, -18), UDim2.fromOffset(340, 76), if touch then Vector2.zero else Vector2.new(0, 1), gui)
	money = Ui.text("Money", "$0", UDim2.new(), UDim2.new(1, 0, 0, 50), 48, purse, Ui.Money)
	income = Ui.text("Income", "", UDim2.fromOffset(2, 48), UDim2.new(1, 0, 0, 26), 22, purse, Ui.White)
	money.TextXAlignment, income.TextXAlignment = Enum.TextXAlignment.Left, Enum.TextXAlignment.Left

	side = Ui.group("Side", UDim2.new(0, 22, 0.5, 10), UDim2.fromOffset(84, 292), LEFT, gui)
	sideButton("Rebirth", 1, Ui.Orange, rebirthIcon)
	sideButton("Trade", 2, Ui.Green, tradeIcon)
	sideButton("Index", 3, Ui.Blue, indexIcon)

	raceButton = Ui.button("Race", "RACE!", UDim2.new(0.5, 0, 1, -24), UDim2.fromOffset(210, 70), Vector2.new(0.5, 1), Ui.Red, gui, 42)
	raceButton.Activated:Connect(function()
		Ask:FireServer("race")
	end)

	local mute = Ui.button("Sound", "♪", UDim2.new(1, -16, 0, 10), UDim2.fromOffset(44, 44), Vector2.new(1, 0), Ui.Panel, gui, 28)
	mute.Activated:Connect(function()
		mute.BackgroundColor3 = if Sounds.toggle() then Ui.Panel else Ui.Grey
	end)

	-- THE RACE
	race = Ui.group("RaceInfo", UDim2.new(), UDim2.fromScale(1, 1), Vector2.zero, gui)
	race.Visible = false
	clock = Ui.text("Clock", "2:00", UDim2.new(0.5, -110, 0, 4), UDim2.fromOffset(220, 60), 58, race)
	meters = Ui.text("Meters", "0m", UDim2.new(0.5, -110, 0, 60), UDim2.fromOffset(220, 40), 38, race, Ui.Yellow)
	zone = Ui.text("Zone", "", UDim2.new(0.5, -160, 0, 98), UDim2.fromOffset(320, 26), 22, race)

	danger = Ui.box("Husatron", UDim2.new(0.5, 0, 0, 130), UDim2.fromOffset(360, 28), TOP, Ui.Panel, race, 14)
	dangerFill = Instance.new("Frame")
	dangerFill.Size = UDim2.fromScale(0.04, 1)
	dangerFill.BorderSizePixel = 0
	Ui.round(dangerFill, 14)
	dangerFill.Parent = danger
	dangerWords = Ui.text("Words", "", UDim2.new(), UDim2.fromScale(1, 1), 18, danger)

	standings = Ui.group("Standings", UDim2.new(0, 18, 0, if touch then 56 else 90), UDim2.fromOffset(290, 170), Vector2.zero, race)
	for i = 1, Config.Bots + 1 do
		local row = Ui.text("Row", "", UDim2.fromOffset(0, (i - 1) * 27), UDim2.new(1, 0, 0, 26), 21, standings)
		row.TextXAlignment = Enum.TextXAlignment.Left
		row.TextWrapped = false
		rows[i] = row
	end

	cards = Ui.group("Cards", UDim2.new(0.5, 0, 1, -16), UDim2.fromOffset(620, 74), Vector2.new(0.5, 1), race)
	local flow = Instance.new("UIListLayout")
	flow.FillDirection = Enum.FillDirection.Horizontal
	flow.HorizontalAlignment = Enum.HorizontalAlignment.Center
	flow.VerticalAlignment = Enum.VerticalAlignment.Bottom
	flow.SortOrder = Enum.SortOrder.LayoutOrder
	flow.Padding = UDim.new(0, 8)
	flow.Parent = cards
	weight = Ui.text("Weight", "0 kg", UDim2.new(0.5, -170, 1, -126), UDim2.fromOffset(160, 30), 26, race)
	speed = Ui.text("Speed", "", UDim2.new(0.5, 10, 1, -126), UDim2.fromOffset(160, 30), 26, race, Color3.fromRGB(130, 220, 255))
	dash = Ui.button("Dash", if touch then "HUSS" else "HUSS\n[Shift]", if touch then UDim2.new(1, -170, 1, -60) else UDim2.new(1, -24, 1, -24), UDim2.fromOffset(110, 110), Vector2.new(1, 1), Ui.Blue, gui, if touch then 30 else 25)
	Ui.round(dash, 55)
	dash.Visible = false
	dash.Activated:Connect(Runner.dash)

	toasts = Ui.group("Toasts", UDim2.new(0.5, 0, 1, -170), UDim2.fromOffset(900, 220), Vector2.new(0.5, 1), gui)
	local pile = Instance.new("UIListLayout")
	pile.VerticalAlignment = Enum.VerticalAlignment.Bottom
	pile.HorizontalAlignment = Enum.HorizontalAlignment.Center
	pile.Parent = toasts

	tip = Ui.box("Tip", UDim2.new(1, -14, 0.5, 40), UDim2.fromOffset(310, 104), Vector2.new(1, 0.5), Ui.Blue, gui, 16)
	Ui.text("Words", "", UDim2.fromOffset(12, 8), UDim2.new(1, -24, 1, -16), 24, tip)
	tip.Visible = false

	center = Ui.text("Center", "", UDim2.new(0.5, -400, 0.32, -60), UDim2.fromOffset(800, 120), 100, gui)
	center.Visible = false

	State.watch(function(state)
		income.Text = `+${Economy.short(state.income)}/s`
	end)
	RunService.Heartbeat:Connect(function(dt)
		local state = State.now
		if not state then
			return
		end
		-- The number rolls toward what you have
		shownMoney += (state.money - shownMoney) * math.min(1, dt * 9)
		if math.abs(shownMoney - state.money) < 1 then
			shownMoney = state.money
		end
		local words = "$" .. Economy.short(shownMoney)
		if money.Text ~= words then
			money.Text = words
		end
		if race.Visible then
			speed.Text = `{math.floor(Runner.speed + 0.5)} speed`
			local left = Runner.dashAt - os.clock()
			dash.BackgroundColor3 = if left > 0 then Ui.Grey else Ui.Blue
		end
	end)
	if RunService:IsStudio() then
		Hud.tests()
	end
end

-- Only in Studio: buttons for trying things out
function Hud.tests()
	local box = Ui.group("Tests", UDim2.new(1, -16, 0, 64), UDim2.fromOffset(150, 300), Vector2.new(1, 0), gui)
	local open = false
	local list = Ui.group("List", UDim2.fromOffset(0, 42), UDim2.new(1, 0, 1, -42), Vector2.zero, box)
	list.Visible = false
	local main = Ui.button("Test", "TEST", UDim2.new(), UDim2.new(1, 0, 0, 36), Vector2.zero, Ui.Purple, box, 20)
	main.Activated:Connect(function()
		open = not open
		list.Visible = open
	end)
	for i, one in { { "10x money", "money" }, { "+5 levels", "levels" }, { "6 brainrots", "brainrots" }, { "Rebirth", "rebirth" }, { "Race +200m", "ahead" }, { "5 seconds left", "hurry" } } do
		Ui.button(one[2], one[1], UDim2.fromOffset(0, (i - 1) * 40), UDim2.new(1, 0, 0, 34), Vector2.zero, Ui.Panel, list, 18).Activated:Connect(function()
			Ask:FireServer("test", one[2])
		end)
	end
end

return Hud
