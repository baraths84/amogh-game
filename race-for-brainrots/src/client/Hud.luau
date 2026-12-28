--!strict
-- What's always on screen: your money, your speed, the pictures to tap (Shop, Index, Rebirth and
-- Trade on the left; Strength, Join Race and Speed on the right), and during a race the clock, distance, weight, speed, standings and the Husatron.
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
local Items = require(Shared:WaitForChild("Items"))
local Storms = require(Shared:WaitForChild("Storms"))
local Runner = require(script.Parent.Runner)
local Sounds = require(script.Parent.Sounds)
local State = require(script.Parent.State)
local Ui = require(script.Parent.Ui)

local Ask = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Ask") :: RemoteEvent
local touch = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
local TIP_Y = if touch then -60 else 40 -- above the buttons on a phone

local Hud = {}
Hud.gui = nil :: any
Hud.onButton = {} :: { [string]: () -> () }

local TOP, LEFT = Vector2.new(0.5, 0), Vector2.new(0, 0.5)
local gui: ScreenGui
local purse: Frame, pace: TextLabel, money: TextLabel, income: TextLabel
local side: Frame, go: Frame
local race: Frame, clock: TextLabel, place: TextLabel
local cards: Frame, weight: TextLabel, speed: TextLabel, dash: TextButton, hold: TextButton
local offered: ProximityPrompt? = nil
local danger: Frame, dangerFill: Frame
local standings: Frame
local rows: { TextLabel } = {}
local toasts: Frame, tip: Frame, center: TextLabel
local shownMoney = 0

-- One of the big pictures on the left or right
local function iconButton(name: string, words: string, picture: string, x: number, y: number, size: number, parent: Instance, most: number)
	Ui.icon(name, words, picture, UDim2.fromOffset(x, y), size, parent, most).Activated:Connect(function()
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
	tip.Position = UDim2.new(1, 330, 0.5, TIP_Y)
	TweenService:Create(tip, TweenInfo.new(0.5, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Position = UDim2.new(1, -14, 0.5, TIP_Y) }):Play()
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
			Ui.text("Toss", "X", UDim2.new(1, -24, 0, -6), UDim2.fromOffset(28, 28), 20, card, Color3.fromRGB(255, 120, 110))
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
	local going = seconds <= Config.RaceSeconds
	clock.Visible, place.Visible, danger.Visible = going, going, going -- not during 3, 2, 1, where it would cover the sign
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
	place.Text = `{math.floor(count)}m  {name}`
	place.TextColor3 = color:Lerp(Ui.White, 0.55)
end

-- How close the Husatron is, in meters: a thin bar that fills up and turns red
function Hud.husatron(gap: number)
	local near = 1 - math.clamp(gap / 60, 0, 1)
	dangerFill.Size = UDim2.new(math.max(0.04, near), 0, 1, 0)
	dangerFill.BackgroundColor3 = Ui.Green:Lerp(Ui.Red, near)
end

export type Row = { name: string, meters: number, you: boolean, home: boolean? }
function Hud.standings(list: { Row })
	for i, label in rows do
		local row = list[i]
		label.Visible = row ~= nil
		if row then
			label.Text = `{i}. {row.name}  {math.floor(row.meters)}m{if row.home then "  HOME" else ""}`
			label.TextColor3 = if row.you then Ui.Yellow else Ui.White
		end
	end
end

function Hud.racing(on: boolean)
	race.Visible, side.Visible, go.Visible = on, not on, not on
	dash.Visible = on
	hold.Visible = false
	purse.Visible = not on
	center.Visible = false
	tip.Visible = false
end

-- Something you can hold E at, or nil. Phones get a big button for it.
function Hud.offer(what: ProximityPrompt?, words: string?)
	if offered and offered ~= what then
		offered:InputHoldEnd()
	end
	offered = what
	Ui.say(hold, words or "")
	hold.Visible = what ~= nil and touch
end

-- 950, 9500, 12.5K
function Hud.number(value: number): string
	value = math.floor(value + 0.5)
	return if value >= 10000 then Economy.short(value) else tostring(value)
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
			local size = gui.AbsoluteSize -- the screen without the bar at the top
			if size.Y > 0 then
				scale.Scale = math.clamp(math.min(size.X / 1280, size.Y / 720), 0.42, 1.5)
			end
		end
	end
	fit()
	RunService.Heartbeat:Connect(fit)

	-- Money, bottom left, or higher up on a phone so the thumbstick has room
	purse = Ui.group("Purse", if touch then UDim2.new(0, 14, 0, 56) else UDim2.new(0, 24, 1, -14), UDim2.fromOffset(420, 140), if touch then Vector2.zero else Vector2.new(0, 1), gui)
	pace = Ui.text("Speed", "", UDim2.new(), UDim2.new(1, 0, 0, 50), 44, purse, Color3.fromRGB(110, 230, 255))
	money = Ui.text("Money", "$0", UDim2.fromOffset(0, 50), UDim2.new(1, 0, 0, 60), 58, purse, Ui.Money)
	income = Ui.text("Income", "", UDim2.fromOffset(2, 110), UDim2.new(1, 0, 0, 28), 22, purse, Ui.White)
	for _, label in { pace, money, income } do
		label.TextXAlignment = Enum.TextXAlignment.Left
	end
	for _, label in { pace, money } do
		label.FontFace = Font.new(Ui.Font.Family, Enum.FontWeight.Regular, Enum.FontStyle.Italic)
	end

	-- Left: Slow Mode, and four pictures two by two, no wider than "Speed: 20" below them
	side = Ui.group("Side", UDim2.new(0, 24, 0.5, if touch then 24 else 20), UDim2.fromOffset(161, 164), LEFT, gui)
	for i, one in { { "Shop", "basket" }, { "Index", "book" }, { "Rebirth", "rebirth" }, { "Trade", "trade" } } do
		iconButton(one[1], string.upper(one[1]), one[2], (i - 1) % 2 * 89, (i - 1) // 2 * 92, 72, side, 19)
	end
	Ui.text("SlowWords", "Slow Mode", UDim2.fromOffset(-4, -92), UDim2.fromOffset(130, 30), 24, side)
	local switch = Ui.button("SlowMode", "", UDim2.fromOffset(4, -60), UDim2.fromOffset(100, 44), Vector2.zero, Ui.Grey, side)
	Ui.round(switch, 22)
	local knob = Ui.box("Knob", UDim2.fromOffset(4, 4), UDim2.fromOffset(36, 36), Vector2.zero, Ui.White, switch, 18)
	switch.Activated:Connect(function()
		Runner.slow = not Runner.slow
		switch.BackgroundColor3 = if Runner.slow then Ui.Green else Ui.Grey
		TweenService:Create(knob, TweenInfo.new(0.15), { Position = UDim2.fromOffset(if Runner.slow then 60 else 4, 4) }):Play()
	end)

	-- Right: the race, with a shop on each side
	go = Ui.group("Go", UDim2.new(1, -28, 0.5, if touch then -48 else 44), UDim2.fromOffset(126, 354), Vector2.new(1, 0.5), gui)
	iconButton("Speed", "SPEED", "shoe", 15, 0, 96, go, 22)
	iconButton("Race", "JOIN RACE", "flag", 0, 112, 126, go, 22)
	iconButton("Strength", "STRENGTH", "dumbbell", 15, 256, 96, go, 22)
	Hud.onButton.Race = function()
		Ask:FireServer("race")
	end

	local mute = Ui.button("Sound", "♪", UDim2.new(1, -16, 0, 10), UDim2.fromOffset(44, 44), Vector2.new(1, 0), Ui.Panel, gui, 28)
	mute.Activated:Connect(function()
		mute.BackgroundColor3 = if Sounds.toggle() then Ui.Panel else Ui.Grey
	end)

	-- What's left of anything from the shop, next to the sound button
	local boosts = Ui.text("Boosts", "", UDim2.new(1, -330, 0, 8), UDim2.fromOffset(258, 108), 20, gui, Ui.Yellow)
	boosts.TextXAlignment, boosts.TextYAlignment = Enum.TextXAlignment.Right, Enum.TextYAlignment.Top
	RunService.Heartbeat:Connect(function()
		local state = State.now
		if not state then
			return
		end
		local lines = {}
		local at = Workspace:GetAttribute("StormAt") :: number?
		if at then
			local here = Storms.ById[tostring(Workspace:GetAttribute("Storm") or Workspace:GetAttribute("StormSoon"))]
			table.insert(lines, `{if here then here.storm else "Calamity in"} {time(at - Workspace:GetServerTimeNow())}`)
		end
		for _, key in { "juice", "bat" } do
			local left = state.boosts[key] - (os.clock() - state.boostsAt)
			if left > 0 then
				table.insert(lines, `{Items.BoostNames[key]} {time(left)}`)
			end
		end
		if state.helmets > 0 then
			table.insert(lines, `Bonk Helmet x{state.helmets}`)
		end
		local words = table.concat(lines, "\n")
		if boosts.Text ~= words then
			boosts.Text = words
		end
	end)

	-- THE RACE
	race = Ui.group("RaceInfo", UDim2.new(), UDim2.fromScale(1, 1), Vector2.zero, gui)
	race.Visible = false
	-- Small and at the very top, so it never covers what's ahead
	clock = Ui.text("Clock", "3:00", UDim2.new(0.5, -60, 0, 0), UDim2.fromOffset(120, 32), 30, race)
	place = Ui.text("Place", "", UDim2.new(0.5, -160, 0, 31), UDim2.fromOffset(320, 20), 17, race)
	danger = Ui.box("Husatron", UDim2.new(0.5, 0, 0, 55), UDim2.fromOffset(150, 8), TOP, Ui.Panel, race, 4)
	dangerFill = Instance.new("Frame")
	dangerFill.Size = UDim2.fromScale(0.04, 1)
	dangerFill.BorderSizePixel = 0
	Ui.round(dangerFill, 4)
	dangerFill.Parent = danger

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
	dash = Ui.button("Dash", if touch then "HUSS" else "HUSS\n[Shift]", if touch then UDim2.new(1, -224, 1, -50) else UDim2.new(1, -24, 1, -24), UDim2.fromOffset(110, 110), Vector2.new(1, 1), Ui.Blue, gui, if touch then 30 else 25)
	Ui.round(dash, 55)
	dash.Visible = false
	dash.Activated:Connect(Runner.dash)
	-- Phones get a big button to hold. It shows up next to a brainrot or a shop.
	hold = Ui.button("Hold", "HOLD TO\nPICK UP", UDim2.new(1, -214, 1, -176), UDim2.fromOffset(130, 130), Vector2.new(1, 1), Ui.Green, gui, 25)
	Ui.round(hold, 65)
	hold.Visible = false
	local finger: InputObject? = nil
	hold.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
			finger = input
			if offered then
				offered:InputHoldBegin()
			end
		end
	end)
	UserInputService.InputEnded:Connect(function(input)
		if input == finger then
			finger = nil
			if offered then
				offered:InputHoldEnd()
			end
		end
	end)

	toasts = Ui.group("Toasts", UDim2.new(0.5, 0, 1, -170), UDim2.fromOffset(900, 220), Vector2.new(0.5, 1), gui)
	toasts.ZIndex = 9 -- also in front of the windows
	local pile = Instance.new("UIListLayout")
	pile.VerticalAlignment = Enum.VerticalAlignment.Bottom
	pile.HorizontalAlignment = Enum.HorizontalAlignment.Center
	pile.Parent = toasts

	tip = Ui.box("Tip", UDim2.new(1, -14, 0.5, TIP_Y), UDim2.fromOffset(310, 104), Vector2.new(1, 0.5), Ui.Blue, gui, 16)
	Ui.text("Words", "", UDim2.fromOffset(12, 8), UDim2.new(1, -24, 1, -16), 24, tip)
	tip.Visible = false

	center = Ui.text("Center", "", UDim2.new(0.5, -400, 0.32, -60), UDim2.fromOffset(800, 120), 100, gui)
	center.Visible = false

	State.watch(function(state)
		pace.Text = `Speed: {Hud.number(state.speedShown)}`
		income.Text = `+${Economy.rate(state.income)}/s`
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
			speed.Text = `{Hud.number(Runner.speed * (state.speedShown / state.runSpeed))} speed`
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
	local box = Ui.group("Tests", UDim2.new(1, -16, 0, 104), UDim2.fromOffset(150, 300), Vector2.new(1, 0), gui)
	local open = false
	local list = Ui.group("List", UDim2.fromOffset(0, 42), UDim2.new(1, 0, 1, -42), Vector2.zero, box)
	list.Visible = false
	local main = Ui.button("Test", "TEST", UDim2.new(), UDim2.new(1, 0, 0, 36), Vector2.zero, Ui.Purple, box, 20)
	main.Activated:Connect(function()
		open = not open
		list.Visible = open
	end)
	for i, one in { { "10x money", "money" }, { "+5 levels", "levels" }, { "6 brainrots", "brainrots" }, { "Rebirth", "rebirth" }, { "Race +200m", "ahead" }, { "5 seconds left", "hurry" }, { "Next calamity", "storm" }, { "Huss Pack", "boosts" }, { "Next huss sound", "huss" } } do
		Ui.button(one[2], one[1], UDim2.fromOffset(0, (i - 1) * 40), UDim2.new(1, 0, 0, 34), Vector2.zero, Ui.Panel, list, 18).Activated:Connect(function()
			if one[2] == "huss" then
				Hud.toast(Sounds.nextHuss(), "info")
				return
			end
			Ask:FireServer("test", one[2])
		end)
	end
end

return Hud
