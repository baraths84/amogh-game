--!strict
-- What's always on screen, laid out like Barath's design: money at the top, square buttons on both
-- sides, speed and Friend Boost at the bottom left, the disaster at the bottom right, and during a race the clock, distance, weight, speed, standings and the Husatron.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SocialService = game:GetService("SocialService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Brainrots = require(Shared:WaitForChild("Brainrots"))
local Config = require(Shared:WaitForChild("Config"))
local Economy = require(Shared:WaitForChild("Economy"))
local Looks = require(Shared:WaitForChild("Looks"))
local Items = require(Shared:WaitForChild("Items"))
local Storms = require(Shared:WaitForChild("Storms"))
local Round = require(script.Parent.Round)
local Runner = require(script.Parent.Runner)
local Sounds = require(script.Parent.Sounds)
local State = require(script.Parent.State)
local Ui = require(script.Parent.Ui)

local Ask = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Ask") :: RemoteEvent

-- Fingers, or a keyboard? It follows what they use right now, so the big round buttons for
-- fingers are never there on a computer.
local function fingers(): boolean
	return UserInputService.PreferredInput == Enum.PreferredInput.Touch
end
local touch = fingers()
local arrange: () -> ()

local Hud = {}
Hud.gui = nil :: any
-- How to hold something: "Hold E", or the round button for fingers
function Hud.touch(): boolean
	return touch
end
function Hud.holds(): string
	return if touch then "Hold the button" else "Hold E"
end
-- How to huss: Q, or the button for fingers
function Hud.husses(): string
	return if touch then "Tap HUSS" else "Press Q to HUSS"
end
function Hud.bats(): string
	return if touch then "Equip Bat and tap" else "Equip Bat and press F"
end
Hud.onButton = {} :: { [string]: () -> () }

local TILE = 78 -- how big the square buttons are
local corner = UDim2.new(1, -11, 1, -12) -- where the first disaster square is
local TOP, LEFT = Vector2.new(0.5, 0), Vector2.new(0, 0.5)
local gui: ScreenGui
local goal: Frame
local caption: Frame, aim: Frame, big: TextLabel
local live: { GuiObject } = {}
local purse: Frame, pace: TextLabel, muscle: TextLabel, money: TextLabel, income: TextLabel
local side: Frame, go: Frame, low: Frame
local race: Frame, clock: TextLabel, place: TextLabel
local huss: Round.Round
local lineUp = function() end
local cards: Frame, weight: TextLabel, speed: TextLabel, dash: TextButton, left: TextLabel, tell: TextButton, sprint: TextButton, hold: TextButton
local pills: Frame
local offered: ProximityPrompt? = nil
local danger: Frame, dangerFill: Frame
local standings: Frame
local rows: { TextLabel } = {}
local toasts: Frame, center: TextLabel, gift: Frame
local shownMoney = 0

-- Lighter at the top, like the numbers on a price tag
local function green(label: TextLabel)
	local shade = Instance.new("UIGradient")
	shade.Color = ColorSequence.new(Color3.fromRGB(160, 255, 100), Color3.fromRGB(84, 226, 48))
	shade.Rotation = 90
	shade.Parent = label
end

-- One of the square buttons on the left or right
local function tile(name: string, words: string, picture: string, y: number, color: Color3, parent: Instance, size: number?): TextButton
	local new = Ui.tile(name, words, picture, UDim2.fromOffset(0, y), size or TILE, color, parent)
	new.Activated:Connect(function()
		local act = Hud.onButton[name]
		if act then
			act()
		end
	end)
	return new
end

local function time(seconds: number): string
	local whole = math.max(0, math.ceil(seconds))
	return string.format("%d:%02d", whole // 60, whole % 60)
end

-- What to do next, in big words under your money
local quiet = false
-- Hides the money and the goal line, for something worth looking at
function Hud.quiet(on: boolean)
	quiet = on
	purse.Visible = not on and not race.Visible
	goal.Visible = not on and not race.Visible and goal:GetAttribute("On") == true
end

-- "Press Q!", or the HUSS button gets bigger on a phone
local pressing = false
function Hud.press(on: boolean)
	if on == pressing then
		return
	end
	pressing = on
	big.Visible = on
	big.Text = if touch then "TAP HUSS!" else "PRESS  Q!"
	if not touch then
		return
	end
	huss.scale.Scale = if on then 0.95 else 0.68
end

-- Nothing on the screen but the world, for a scene
function Hud.movie(on: boolean)
	gui.Enabled = not on
	local top = gui.Parent and gui.Parent:FindFirstChild("Top")
	if top then
		(top :: ScreenGui).Enabled = not on
	end
	pcall(function()
		GuiService.TouchControlsEnabled = not on
	end)
	ProximityPromptService.Enabled = not on
end

-- Up to three big lines at the top of the screen, about something that is being shown. They're on
-- the screen itself, so they always fit. Give nothing to take them away.
export type Line = { words: string, color: Color3, rainbow: boolean? }
function Hud.caption(lines: { Line }?)
	caption.Visible = lines ~= nil
	for i = 1, 3 do
		local label = caption:FindFirstChild(`Line{i}`) :: TextLabel
		local one = lines and lines[i]
		label.Text = if one then one.words else ""
		label.TextColor3 = if one then one.color else Ui.White;
		(label:FindFirstChild("Rainbow") :: UIGradient).Enabled = one ~= nil and one.rainbow == true
	end
end

-- A small bar for something they're working on: what, how far, and a line that fills up.
-- Give nothing to take it away.
function Hud.aim(what: string?, color: Color3?, detail: string?, share: number?)
	aim.Visible = what ~= nil
	if what then
		local left, right = aim:FindFirstChild("What") :: TextLabel, aim:FindFirstChild("Detail") :: TextLabel
		left.Text, left.TextColor3, right.Text = what, color or Ui.White, detail or "";
		((aim:FindFirstChild("Bar") :: Frame):FindFirstChild("Fill") :: Frame).Size = UDim2.fromScale(math.clamp(share or 0, 0.03, 1), 1)
	end
end

-- It goes away by itself after a while, unless it has to stay until they've done it
local GOAL_SECONDS = 8
local goalSet = 0
function Hud.goal(words: string?, stays: boolean?)
	local label = goal:FindFirstChild("Words") :: TextLabel
	if words and words == label.Text then
		goal.Visible = goal:GetAttribute("On") == true and not race.Visible and not quiet
		return -- it's there, or it has been
	end
	goalSet += 1
	local mine = goalSet
	if words and not stays then
		task.delay(GOAL_SECONDS, function()
			if goalSet == mine then
				goal.Visible = false
				goal:SetAttribute("On", false)
			end
		end)
	end
	goal.Visible = words ~= nil and not race.Visible and not quiet
	goal:SetAttribute("On", words ~= nil)
	label.Text = words or ""
end

function Hud.quieted(): boolean
	return quiet
end

-- News sits lower while a window is open, so it doesn't cover the prices
-- and higher over the speech box
local windowed, lifted = false, -170
local function settle()
	toasts.Position = UDim2.new(0.5, 0, 1, if windowed then -4 else lifted)
end
function Hud.window(on: boolean)
	windowed = on
	settle()
end
-- Is there no window open?
function Hud.free(): boolean
	return not windowed
end
function Hud.lift(y: number)
	if y ~= lifted then
		lifted = y
		settle()
	end
end

-- Dark in the middle, gone at the ends
local function fade(strip: Frame)
	local shade = Instance.new("UIGradient")
	shade.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.25, 0.4), NumberSequenceKeypoint.new(0.75, 0.4), NumberSequenceKeypoint.new(1, 1) })
	shade.Parent = strip
end

-- What the creator writes to everyone: a gold box at the top, for a while
local heralds = 0
local function herald(words: string)
	heralds += 1
	local mine = heralds
	local old = gui:FindFirstChild("Herald")
	if old then
		old:Destroy()
	end
	local box = Ui.box("Herald", UDim2.new(0.5, 0, 0, 96), UDim2.fromOffset(600, 104), Vector2.new(0.5, 0), Color3.fromRGB(206, 142, 22), gui, 16)
	box.ZIndex = 10
	Ui.solid(box, 6, 104)
	Ui.text("From", "CREATOR", UDim2.fromOffset(10, 4), UDim2.new(1, -20, 0, 28), 22, box, Ui.Yellow)
	Ui.fit(Ui.text("Words", words, UDim2.fromOffset(14, 32), UDim2.new(1, -28, 1, -42), 27, box), 27)
	Ui.bounce(box)
	Sounds.play("Win", 0.8)
	task.delay(5 + #words * 0.05, function()
		if heralds == mine then
			box:Destroy()
		end
	end)
end

local TONES = { info = Ui.White, good = Ui.Money, bad = Color3.fromRGB(255, 120, 110), big = Ui.Yellow }
-- A line of news that floats up and fades
function Hud.toast(words: string, tone: string?)
	if tone == "creator" then
		herald(words)
		return
	end
	local strip = Instance.new("Frame") -- dark behind the words, so they can be read over anything
	strip.Name = "Strip"
	strip.Size = UDim2.new(1, 0, 0, if tone == "big" then 40 else 30)
	strip.BackgroundColor3, strip.BorderSizePixel = Color3.new(0, 0, 0), 0
	fade(strip)
	strip.Parent = toasts
	local label = Ui.text("Toast", words, UDim2.new(), UDim2.fromScale(1, 1), if tone == "big" then 29 else 23, strip, TONES[tone or "info"] or Ui.White)
	label.TextWrapped = false
	local list = toasts:GetChildren()
	if #list > 5 then
		for _, old in list do
			if old:IsA("Frame") then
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
		strip:Destroy()
	end)
end

-- Big words in the middle: 3, 2, 1, GO, BONK
function Hud.shout(words: string, color: Color3, seconds: number)
	if race.Visible and words ~= "GO!" and not tonumber(words) then return end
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

-- Something soft and dark over the whole screen, for a teleport
local curtain: Frame? = nil
function Hud.cover(seconds: number)
	local new = curtain
	if not new then
		local screen = Instance.new("ScreenGui")
		screen.Name, screen.IgnoreGuiInset, screen.ResetOnSpawn, screen.DisplayOrder = "Curtain", true, false, 20
		screen.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
		new = Instance.new("Frame")
		new.Name, new.Size, new.BorderSizePixel, new.BackgroundColor3, new.BackgroundTransparency = "Dark", UDim2.fromScale(1, 1), 0, Color3.fromRGB(38, 24, 66), 1
		new.Parent = screen
		curtain = new
	end
	TweenService:Create(new :: Frame, TweenInfo.new(seconds), { BackgroundTransparency = 0 }):Play()
	task.delay(seconds + 1.5, function() -- never stays, whatever happens
		Hud.uncover(0.3)
	end)
end
function Hud.uncover(seconds: number)
	if curtain then
		TweenService:Create(curtain, TweenInfo.new(seconds), { BackgroundTransparency = 1 }):Play()
	end
end

-- Really big news in the middle, softly glowing. After two seconds it moves up out of the way.
local alerted = 0
function Hud.alert(words: string?, color: Color3?)
	alerted += 1
	local mine = alerted
	local label = gui:FindFirstChild("Alert") :: TextLabel
	label.Visible = words ~= nil
	if not words then
		return
	end
	local size = label:FindFirstChildOfClass("UIScale") :: UIScale
	label.Text, label.TextColor3, label.Position, size.Scale = words, Ui.White, UDim2.fromScale(0.5, 0.4), 0.6;
	(label:FindFirstChildOfClass("UIStroke") :: UIStroke).Color = color or Ui.Yellow
	TweenService:Create(size, TweenInfo.new(0.4, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	task.delay(2, function()
		if alerted == mine then
			TweenService:Create(label, TweenInfo.new(0.5), { Position = UDim2.fromScale(0.5, 0.2) }):Play()
			TweenService:Create(size, TweenInfo.new(0.5), { Scale = 0.5 }):Play()
		end
	end)
	task.delay(6, function()
		if alerted == mine then
			label.Visible = false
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
			Ui.model(Looks.eggKey(kind), UDim2.fromScale(0.04, 0.02), UDim2.fromScale(0.92, 0.92), card)
			Ui.text("Toss", "X", UDim2.new(1, -24, 0, -6), UDim2.fromOffset(28, 28), 20, card, Color3.fromRGB(255, 120, 110))
			card.Activated:Connect(function()
				Ask:FireServer("toss", i)
			end)
		end
		card.Parent = cards
	end
	weight.Text = `{Hud.number(Economy.kilos(kinds))} kg`
	weight.TextColor3 = Ui.White:Lerp(Ui.Red, math.clamp((1 - Runner.share) * 1.7, 0, 1))
end

local lastTick = 0
function Hud.clock(seconds: number, total: number)
	-- Until 3, 2, 1 is over there is nothing to tell, and it would only be in the way
	for _, one in live do
		one.Visible = seconds <= total
	end
	local words = time(math.min(seconds, total))
	if clock.Text ~= words then
		clock.Text = words
		clock.TextColor3 = if seconds <= 10 then Color3.fromRGB(255, 120, 110) else Ui.White
		if seconds <= 10 and seconds > 0 and os.clock() - lastTick > 0.5 then
			lastTick = os.clock()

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

function Hud.toggleCarry()
	if race.Visible then cards.Visible = not cards.Visible end
end
function Hud.racing(on: boolean)
	cards.Visible = false
	race.Visible, side.Visible, go.Visible = on, not on, not on
	dash.Visible, tell.Visible = on and touch and Runner.husses > 0, on and not touch and Runner.husses > 0
	sprint.Visible = on or touch -- phones can also hold it in the safe zone
	hold.Visible = false
	purse.Visible, low.Visible = not on, not on
	goal.Visible = not on and goal:GetAttribute("On") == true
	center.Visible = false
end

-- The power-ups that work right now, each with a bar that runs out
local shownPills: { Frame } = {}
function Hud.powers(list: { { name: string, color: Color3, left: number } })
	for i = 1, math.max(#list, #shownPills) do
		local one, pill = list[i], shownPills[i]
		if one and not pill then
			local new = Ui.box("Power", UDim2.new(), UDim2.fromOffset(148, 30), Vector2.zero, one.color, pills, 10)
			new.LayoutOrder = i
			Ui.text("Words", "", UDim2.new(), UDim2.fromScale(1, 1), 19, new)
			shownPills[i], pill = new, new
		end
		if pill then
			pill.Visible = one ~= nil
			if one then
				pill.BackgroundColor3 = one.color
				local words = pill:FindFirstChild("Words") :: TextLabel
				words.Text = `{one.name}  {math.ceil(one.left)}`
			end
		end
	end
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

-- Is there something here to hold E for?
function Hud.offering(): boolean
	return offered ~= nil
end

-- A red bubble on one of the square buttons, with how many things wait there. nil or 0 takes it away.
local bubbles: { [string]: Frame } = {}
function Hud.bubble(name: string, words: string?)
	local bubble = bubbles[name]
	if not words then
		if bubble then
			bubble.Visible = false
		end
		return
	end
	if not bubble then
		local button = go:FindFirstChild(name) or side:FindFirstChild(name)
		if not button then
			return
		end
		bubble = Ui.box("Bubble", UDim2.new(1, -4, 0, 4), UDim2.fromOffset(26, 26), Vector2.new(0.5, 0.5), Ui.Red, button, 13)
		bubble.ZIndex = 6
		Ui.fit(Ui.text("Count", "", UDim2.fromOffset(1, 0), UDim2.new(1, -2, 1, 0), 17, bubble), 17).ZIndex = 7
		bubbles[name] = bubble
	end
	local label = bubble:FindFirstChild("Count") :: TextLabel
	if label.Text ~= words or not bubble.Visible then
		label.Text, bubble.Visible = words, true
		Ui.bounce(bubble)
	end
end

-- 950, 9500, 12.5K
function Hud.number(value: number): string
	value = math.floor(value + 0.5)
	return if value >= 10000 then Economy.short(value) else tostring(value)
end

-- The settings gear, right next to Roblox's own buttons at the top left
local function gear()
	local top = Instance.new("ScreenGui")
	top.Name = "Top"
	top.ResetOnSpawn = false
	top.IgnoreGuiInset = true
	top.DisplayOrder = 2
	top.Parent = gui.Parent
	local new = Instance.new("TextButton")
	new.Name = "Settings"
	new.Text = ""
	new.Size = UDim2.fromOffset(44, 44)
	new.BackgroundColor3, new.BackgroundTransparency = Color3.fromRGB(18, 18, 21), 0.08
	Ui.round(new, 22)
	for i = 0, 3 do -- the teeth
		local bar = Instance.new("Frame")
		bar.AnchorPoint, bar.Position, bar.Size = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5), UDim2.fromOffset(6, 24)
		bar.Rotation = i * 45
		bar.BorderSizePixel = 0
		bar.BackgroundColor3 = Ui.White
		Ui.round(bar, 2)
		bar.Parent = new
	end
	for _, one: any in { { 18, Ui.White }, { 8, Color3.fromRGB(18, 18, 21) } } do
		local disc = Instance.new("Frame")
		disc.AnchorPoint, disc.Position, disc.Size = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5), UDim2.fromOffset(one[1], one[1])
		disc.BorderSizePixel = 0
		disc.BackgroundColor3 = one[2]
		Ui.round(disc, one[1] / 2)
		disc.Parent = new
	end
	new.Activated:Connect(function()
		Ui.bounce(new)
		if Hud.onButton.Settings then
			Hud.onButton.Settings()
		end
	end)
	local function place() -- Roblox says where its own buttons end
		local free = GuiService.TopbarInset
		local left = if free and free.Min.X > 0 then free.Min.X else 164
		new.Position = UDim2.fromOffset(left + 8, if free and free.Max.Y > 0 then free.Min.Y + (free.Height - 44) / 2 else 11)
	end
	place()
	GuiService:GetPropertyChangedSignal("TopbarInset"):Connect(place)
	new.Parent = top
end

-- The creator's own button, next to the gear
function Hud.creator(press: () -> ())
	local top = gui.Parent and gui.Parent:FindFirstChild("Top")
	local gearButton = top and top:FindFirstChild("Settings") :: TextButton?
	if not top or not gearButton then
		return
	end
	local new = Ui.button("Creator", "CREATOR", UDim2.new(), UDim2.fromOffset(112, 40), Vector2.zero, Color3.fromRGB(206, 142, 22), top, 19)
	local function place()
		local at = gearButton.Position
		-- On a phone it's lower, because next to the gear is the line with what to do next. There's no room
		-- for it there with a window, big words or a race on the screen.
		new.Visible = not touch or not (windowed or quiet or caption.Visible or race.Visible)
		new.Position = if touch then UDim2.fromOffset(262, 72) else UDim2.fromOffset(at.X.Offset + 56, at.Y.Offset)
	end
	place()
	RunService.Heartbeat:Connect(place)
	new.Activated:Connect(function()
		press()
	end)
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
				if cards and weight and speed then
					local lift = math.ceil(76 / scale.Scale)
					cards.Position = UDim2.new(0.5, 0, 1, -lift - 8)
					weight.Position = UDim2.new(0.5, -170, 1, -lift - 112)
					speed.Position = UDim2.new(0.5, 10, 1, -lift - 112)
				end
			end
		end
	end
	fit()
	RunService.Heartbeat:Connect(fit)

	-- Money, at the very top in the middle, beside Roblox's own buttons
	purse = Ui.group("Purse", UDim2.new(0.5, 0, 0, -44), UDim2.fromOffset(360, 68), TOP, gui)
	purse.BackgroundTransparency, purse.BackgroundColor3, purse.BorderSizePixel = 0, Color3.new(0, 0, 0), 0 -- signs behind it don't mix with the numbers
	fade(purse)
	money = Ui.text("Money", "$0", UDim2.new(), UDim2.new(1, 0, 0, 44), 44, purse, Ui.White)
	green(money)
	income = Ui.text("Income", "", UDim2.fromOffset(0, 42), UDim2.new(1, 0, 0, 24), 20, purse, Ui.Money)

	-- What to do next
	goal = Ui.group("Goal", UDim2.new(0.5, 0, 0, 27), UDim2.fromOffset(600, 40), TOP, gui)
	goal.BackgroundTransparency, goal.BackgroundColor3, goal.BorderSizePixel = 0, Color3.new(0, 0, 0), 0
	fade(goal)
	Ui.text("Words", "", UDim2.new(), UDim2.fromScale(1, 1), 26, goal)

	-- What is being shown right now
	caption = Ui.group("Caption", UDim2.new(0.5, 0, 0, -30), UDim2.fromOffset(520, 126), TOP, gui)
	caption.BackgroundTransparency, caption.BackgroundColor3, caption.BorderSizePixel = 0, Color3.new(0, 0, 0), 0
	caption.Visible = false
	fade(caption)
	aim = Ui.box("Aim", UDim2.new(0.5, 0, 0, -36), UDim2.fromOffset(380, 58), TOP, Ui.Panel, gui, 14)
	aim.Visible = false
	Ui.text("What", "", UDim2.fromOffset(14, 5), UDim2.fromOffset(210, 28), 22, aim)
	Ui.text("Detail", "", UDim2.new(1, -144, 0, 5), UDim2.fromOffset(130, 28), 19, aim)
	for name, side in { What = Enum.TextXAlignment.Left, Detail = Enum.TextXAlignment.Right } :: { [string]: Enum.TextXAlignment } do
		local label = aim:FindFirstChild(name) :: TextLabel
		label.TextXAlignment = side
		Ui.fit(label, if name == "What" then 22 else 19)
	end
	local bar = Ui.box("Bar", UDim2.fromOffset(14, 38), UDim2.new(1, -28, 0, 11), Vector2.zero, Color3.fromRGB(24, 26, 38), aim, 6)
	Ui.box("Fill", UDim2.new(), UDim2.fromScale(0.1, 1), Vector2.zero, Ui.Money, bar, 6)
	for i, row in { { 2, 50, 44 }, { 52, 36, 30 }, { 88, 34, 28 } } do
		local label = Ui.text(`Line{i}`, "", UDim2.fromOffset(0, row[1]), UDim2.new(1, 0, 0, row[2]), row[3], caption)
		Ui.fit(label, row[3])
		local colors, keys = Instance.new("UIGradient"), {}
		for k, color in Ui.Rainbow do
			keys[k] = ColorSequenceKeypoint.new((k - 1) / (#Ui.Rainbow - 1), color)
		end
		colors.Name, colors.Color, colors.Enabled = "Rainbow", ColorSequence.new(keys), false
		colors.Parent = label
	end

	-- Your speed, bottom left, and under it what friends in your server give you
	-- How wide the words are, in our own size. Roblox measures them in pixels on the screen.
	local function wide(label: TextLabel, whole: number, each: number): number
		local bounds, seen = label.TextBounds, label.AbsoluteSize
		return if bounds and seen and bounds.X > 0 and seen.X > 0 then bounds.X * whole / seen.X else #label.Text * each
	end
	low = Ui.group("Low", UDim2.new(0, 14, 1, 0), UDim2.fromOffset(620, 92), Vector2.new(0, 1), gui)
	Ui.icon("shoe", UDim2.fromOffset(-3, -5), UDim2.fromOffset(60, 60), low)
	pace = Ui.text("Speed", "", UDim2.fromOffset(60, 2), UDim2.fromOffset(200, 48), 44, low, Color3.fromRGB(255, 176, 44))
	local more = Ui.plus("More", UDim2.fromOffset(100, 26), 42, Color3.fromRGB(255, 176, 44), low)
	more.Activated:Connect(function()
		if Hud.onButton.Speed then
			Hud.onButton.Speed()
		end
	end)
	local bell = Ui.icon("dumbbell", UDim2.fromOffset(200, -3), UDim2.fromOffset(56, 56), low)
	muscle = Ui.text("Strength", "", UDim2.fromOffset(260, 2), UDim2.fromOffset(200, 48), 44, low, Color3.fromRGB(255, 176, 44))
	local stronger = Ui.plus("MoreStrength", UDim2.fromOffset(300, 26), 42, Color3.fromRGB(255, 176, 44), low)
	stronger.Activated:Connect(function()
		if Hud.onButton.Strength then
			Hud.onButton.Strength()
		end
	end)
	local friends = Ui.text("Friends", "Friend Boost: +0%", UDim2.fromOffset(2, 56), UDim2.fromOffset(300, 32), 23, low)
	friends.FontFace = Font.new(Ui.Font.Family, Enum.FontWeight.Heavy, Enum.FontStyle.Italic)
	local invite = Ui.plus("Invite", UDim2.fromOffset(250, 72), 28, Color3.fromRGB(120, 222, 66), low)
	invite.Activated:Connect(function()
		local ok, can = pcall(function()
			return SocialService:CanSendGameInviteAsync(Players.LocalPlayer)
		end)
		if ok and can then
			pcall(function()
				SocialService:PromptGameInvite(Players.LocalPlayer)
			end)
		else
			Hud.toast(`Every friend in your server gives you +{math.floor(Config.FriendBoost * 100 + 0.5)}% money!`, "info")
		end
	end)
	for _, label in { pace, muscle, friends } do
		label.TextXAlignment, label.TextWrapped = Enum.TextXAlignment.Left, false
	end
	lineUp = function() -- the plus buttons stand right behind the words
		local x = 60 + wide(pace, 200, 27) + 12
		more.Position = UDim2.fromOffset(x, 26)
		x += 42 + 16
		bell.Position, muscle.Position = UDim2.fromOffset(0, -55), UDim2.fromOffset(60, -51)
		stronger.Position = UDim2.fromOffset(72 + wide(muscle, 200, 22), -27)
		invite.Position = UDim2.fromOffset(2 + wide(friends, 300, 14) + 10, 72)
	end
	pace:GetPropertyChangedSignal("TextBounds"):Connect(lineUp)
	muscle:GetPropertyChangedSignal("TextBounds"):Connect(lineUp)
	muscle:GetPropertyChangedSignal("Text"):Connect(lineUp)
	friends:GetPropertyChangedSignal("TextBounds"):Connect(lineUp)
	pace:GetPropertyChangedSignal("Text"):Connect(lineUp)
	friends:GetPropertyChangedSignal("Text"):Connect(lineUp)
	lineUp()

	-- Plaza navigation
	side = Ui.group("Side",UDim2.new(0,14,.5,0),UDim2.fromOffset(164,176),LEFT,gui)
	local function wideButton(name:string,picture:string,y:number,color:Color3)
		local b = Ui.button(name,name,UDim2.fromOffset(0,y),UDim2.fromOffset(158,56),Vector2.zero,color,side,26)
		Ui.round(b,6)
		local words = b:FindFirstChild("Words") :: TextLabel
		words.Position,words.Size = UDim2.fromOffset(46,0),UDim2.new(1,-50,1,0)
		Ui.fit(words,26)
		Ui.icon(picture,UDim2.fromOffset(6,7),UDim2.fromOffset(42,42),b)
		b.Activated:Connect(function()
			local act = Hud.onButton[name]
			if act then act() end
		end)
		return b
	end
	wideButton("Shop","basket",0,Color3.fromRGB(128,224,32))
	wideButton("Index","book",66,Color3.fromRGB(24,196,244))
	local slow = Ui.button("SlowMode","",UDim2.fromOffset(0,134),UDim2.fromOffset(84,36),Vector2.zero,Ui.Panel,side)
	local knob = Ui.box("Knob",UDim2.fromOffset(4,4),UDim2.fromOffset(36,28),Vector2.zero,Ui.Green,slow,5)
	Ui.text("Mode","Slow Mode",UDim2.fromOffset(90,0),UDim2.fromOffset(110,36),18,slow)
	slow.Activated:Connect(function()
		Runner.slow = not Runner.slow
		knob.Position = UDim2.fromOffset(if Runner.slow then 44 else 4,4)
		slow.BackgroundColor3 = if Runner.slow then Color3.fromRGB(40,130,55) else Ui.Panel
	end)
	local rebirth = wideButton("Rebirth","rebirth",184,Ui.Purple)
	rebirth.Visible = false
	State.watch(function(state)
		rebirth.Visible = state.speedShown >= Config.RebirthSpeed
	end)
	local small = 58
	go = Ui.group("Go",UDim2.new(1,-14,.5,0),UDim2.fromOffset(small,268),Vector2.new(1,.5),gui)
	tile("EggBag","Eggs","shell_egg",0,Ui.Red,go,small)
	tile("Plot","Plot","egg",70,Ui.Orange,go,small)
	tile("Upgrades","Upgrade","dumbbell",140,Ui.Purple,go,small)
	tile("Race","Race","flag",210,Ui.Blue,go,small)
	
	local bigger = Instance.new("UIScale")
	bigger.Parent = go
	Hud.onButton.Race = function()
		Ask:FireServer("race")
	end

	gear()
	-- Stack speed and wallet at bottom left.
	purse.AnchorPoint = Vector2.new(0,1)
	purse.Size = UDim2.fromOffset(252,62)
	money.TextXAlignment,income.TextXAlignment = Enum.TextXAlignment.Left,Enum.TextXAlignment.Left
	Ui.fit(money,37)
	Ui.fit(income,18)
	pace.TextColor3 = Color3.fromRGB(55,240,219)
	bell.Visible,muscle.Visible,stronger.Visible = true,true,false
	muscle.TextColor3 = Color3.fromRGB(255,183,85)
	Ui.fit(muscle,36)
	Ui.fit(pace,36)
	friends.Visible,invite.Visible = false,false

	-- Disasters, only while they last: a square for each with its picture and how long it lasts
	local events: { [string]: { box: TextButton, when: TextLabel, what: TextLabel } } = {}
	for _, storm in Storms.List do
		local event = Instance.new("TextButton")
		event.Name = "Event"
		event.Text = ""
		event.AutoButtonColor = false
		event.AnchorPoint = Vector2.new(1, 1)
		event.Size = UDim2.fromOffset(76, 76)
		event.BackgroundColor3 = storm.color:Lerp(Color3.new(0, 0, 0), 0.25)
		event.BorderSizePixel = 0
		event.Visible = false
		event:SetAttribute("Id", storm.id)
		Ui.round(event, 10)
		Ui.edge(event, 3.5, Color3.new(0, 0, 0)).ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		event.Parent = gui
		Ui.icon(storm.id, UDim2.fromScale(0.11, 0.02), UDim2.fromScale(0.78, 0.78), event)
		local when = Ui.text("When", "", UDim2.new(-0.3, 0, 0.7, 0), UDim2.new(1.6, 0, 0.32, 0), 20, event)
		local what = Ui.text("What", storm.storm, UDim2.new(1, -190, 0, -26), UDim2.fromOffset(190, 24), 18, event, storm.color)
		what.TextXAlignment, what.TextWrapped = Enum.TextXAlignment.Right, false
		event.Activated:Connect(function()
			Hud.toast(`{storm.storm}: {storm.name} brainrots earn {storm.bonus}x money!`, "info")
		end)
		events[storm.id] = { box = event, when = when, what = what }
	end
	-- The blue board over the safe zone says the same
	local signs: { TextLabel } = {}
	task.spawn(function()
		local plaza = Workspace:WaitForChild("Map"):WaitForChild("Plaza", 30)
		local board = plaza and plaza:WaitForChild("EventBoard", 30)
		for _, face in { "Sign", "Behind" } do
			local label = board and (board:WaitForChild(face):WaitForChild("Words") :: TextLabel)
			if label then
				label.RichText = true
				table.insert(signs, label)
			end
		end
	end)

	-- What's left of anything from the shop, at the top right
	local boosts = Ui.text("Boosts", "", UDim2.new(1, -270, 0, 8), UDim2.fromOffset(258, 80), 18, gui, Ui.Yellow)
	boosts.TextXAlignment, boosts.TextYAlignment = Enum.TextXAlignment.Right, Enum.TextYAlignment.Top
	RunService.Heartbeat:Connect(function()
		local state = State.now
		if not state then
			return
		end
		local now = Workspace:GetServerTimeNow()
		local here = Storms.read(Workspace:GetAttribute("Storms"))
		for _, one in events do
			one.box.Visible = false
		end
		for i, one in here do -- three next to each other, the rest above them
			local event = events[one.storm.id]
			event.box.Visible = not race.Visible and not quiet and Hud.free()
			event.box.Position = corner + UDim2.fromOffset((i - 1) % 3 * -86, (i - 1) // 3 * -86)
			event.what.Visible = #here == 1
			local left = time(one.ends - now)
			if event.when.Text ~= left then
				event.when.Text = left
			end
		end
		local at = Workspace:GetAttribute("StormAt") :: number?
		if at then
			local title = if #here > 1 then `{#here} Disasters End in` elseif here[1] then `{here[1].storm.storm} Ends in` else "Disaster Starts in"
			local soon = Storms.ById[tostring(Workspace:GetAttribute("StormSoon"))]
			if soon and #here == 0 then
				title = `{soon.storm} Starts in`
			end
			local words = `<font color="#F03E5C">{title}</font> {time(at - now)}`
			for _, label in signs do
				if label.Text ~= words then
					label.Text = words
				end
			end
		end
		boosts.Visible = not race.Visible and not quiet and Hud.free()
		local lines = {}
		for _, key in { "juice", "bat", "helm", "luck2", "luck4" } do
			local waits = key == "luck2" and state.boosts.luck4 > 0 -- it only starts to run after 4x
			local left = state.boosts[key] - (if waits then 0 else os.clock() - state.boostsAt)
			if waits and left > 0 then
				table.insert(lines, `Then {Items.BoostNames[key]} {time(left)}`)
			elseif left > 0 then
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
	local plate = Ui.group("Plate", UDim2.new(0.5, 0, 0, -44), UDim2.fromOffset(210, 74), TOP, race) -- so signs behind it don't mix with the words
	plate.BackgroundTransparency, plate.BackgroundColor3 = 0.12, Color3.fromRGB(14, 16, 24)
	Ui.round(plate, 12)
	clock = Ui.text("Clock", "3:00", UDim2.new(0.5, -60, 0, -38), UDim2.fromOffset(120, 32), 30, race)
	place = Ui.text("Place", "", UDim2.new(0.5, -160, 0, -7), UDim2.fromOffset(320, 20), 17, race)
	danger = Ui.box("Husatron", UDim2.new(0.5, 0, 0, 17), UDim2.fromOffset(150, 8), TOP, Ui.Panel, race, 4)
	dangerFill = Instance.new("Frame")
	dangerFill.Size = UDim2.fromScale(0.04, 1)
	dangerFill.BorderSizePixel = 0
	Ui.round(dangerFill, 4)
	dangerFill.Parent = danger

	standings = Ui.group("Standings", UDim2.new(0, 18, 0, 90), UDim2.fromOffset(290, 170), Vector2.zero, race)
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
	live = {plate,clock,place,danger}
	standings.Visible, cards.Visible, weight.Visible, speed.Visible = false,false,false,false
	-- Q and Shift. On a phone they stay clear of Roblox's jump button in the corner.
	-- For fingers it's a round button with a guy who runs, for a keyboard a small line that says which key
	huss = Round.new("Dash", "HUSS", gui, true)
	dash = huss.button
	dash.AnchorPoint = Vector2.new(1, 1)
	local many = Ui.box("Left", UDim2.fromScale(0.84, 0.16), UDim2.fromOffset(66, 50), Vector2.new(0.5, 0.5), Ui.Red, dash, 14)
	many.ZIndex = 3
	left = Ui.text("Words", "x1", UDim2.new(), UDim2.fromScale(1, 1), 34, many) -- the husses you have left
	left.ZIndex = 4
	dash.Activated:Connect(Runner.dash)
	tell = Ui.button("DashKey", "Press Q to Huss", UDim2.new(1, -20, 1, -128), UDim2.fromOffset(218, 36), Vector2.new(1, 1), Ui.Purple, gui, 18)
	Ui.round(tell, 10)
	tell.Visible = false
	tell.Activated:Connect(Runner.dash)
	sprint = Ui.button("Sprint", "SPRINT", UDim2.new(), UDim2.fromOffset(110, 110), Vector2.new(1, 1), Ui.Orange, gui, 22)
	Ui.round(sprint, 55)
	local thumb: InputObject? = nil
	sprint.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
			thumb = input
			Runner.sprint(true)
		end
	end)
	UserInputService.InputEnded:Connect(function(input)
		if input == thumb then
			thumb = nil
			Runner.sprint(false)
		end
	end)
	pills = Ui.group("Powers", UDim2.new(0.5, 0, 0, 40), UDim2.fromOffset(640, 32), TOP, race)
	local rowOf = Instance.new("UIListLayout")
	rowOf.FillDirection = Enum.FillDirection.Horizontal
	rowOf.HorizontalAlignment = Enum.HorizontalAlignment.Center
	rowOf.SortOrder = Enum.SortOrder.LayoutOrder
	rowOf.Padding = UDim.new(0, 8)
	rowOf.Parent = pills
	big = Ui.text("Press", "", UDim2.fromScale(0.5, 0.36), UDim2.fromOffset(420, 96), 60, gui, Ui.Yellow)
	big.AnchorPoint, big.Visible = Vector2.new(0.5, 0.5), false
	local news = Ui.text("Alert", "", UDim2.fromScale(0.5, 0.4), UDim2.fromOffset(860, 150), 58, gui)
	news.AnchorPoint, news.Visible = Vector2.new(0.5, 0.5), false
	local glow = news:FindFirstChildOfClass("UIStroke") or Instance.new("UIStroke")
	glow.Thickness, glow.Parent = 6, news
	Instance.new("UIScale").Parent = news
	-- Phones get a big button to hold. It shows up next to a brainrot or a shop.
	hold = Ui.button("Hold", "HOLD TO\nPICK UP", UDim2.new(1, -230, 1, -176), UDim2.fromOffset(130, 130), Vector2.new(1, 1), Ui.Green, gui, 25)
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

	-- The free lucky block a new player waits for
	gift = Ui.box("Gift", UDim2.fromOffset(14, 62), UDim2.fromOffset(236, 62), Vector2.zero, Color3.fromRGB(148, 44, 232), gui, 14)
	Ui.solid(gift, 5, 62)
	Ui.icon("luckyblock", UDim2.fromOffset(6, 3), UDim2.fromOffset(54, 54), gift)
	Ui.text("Words", "FREE LUCKY BLOCK", UDim2.fromOffset(62, 5), UDim2.new(1, -68, 0, 22), 15, gift)
	local soon = Ui.text("Time", "", UDim2.fromOffset(62, 25), UDim2.new(1, -68, 0, 32), 28, gift, Ui.Yellow)
	gift.Visible = false

	center = Ui.text("Center", "", UDim2.new(0.5, -400, 0.32, -60), UDim2.fromOffset(800, 120), 100, gui)
	center.Visible = false

	State.watch(function(state)
		pace.Text = Hud.number(state.speedShown)
		muscle.Text = Hud.number(Economy.might(state.strength))
		friends.Text = `Friend Boost: +{math.floor(state.friendBoost * 100 + 0.5)}%`
		lineUp()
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
		local waits = if state.gift > 0 and state.egg ~= 1 then math.max(0, state.gift - (os.clock() - state.boostsAt)) else 0
		gift.Visible = waits > 0 and state.tips.prizes == true and not race.Visible and not quiet
		if gift.Visible then
			soon.Text = string.format("%d:%02d", math.ceil(waits) // 60, math.ceil(waits) % 60)
		end
		if race.Visible then
			speed.Text = `{Hud.number(Runner.speed * (state.speedShown / state.runSpeed))} speed`
			local now = os.clock()
			local rest = Runner.hussUntil - now
			huss.ring(if rest > 0 then rest / Runner.hussFor else 1)
			local has = rest > 0 or Runner.husses > 0 -- gone when they are used up, back in the next race
			dash.Visible, tell.Visible = has and touch, has and not touch
			left.Text = if rest > 0 then string.format("%.1f", rest) else `x{Runner.husses}`
			Ui.say(tell, if rest > 0 then string.format("HUSS!  %.1f", rest) else `Press Q to Huss  x{Runner.husses}`)
			sprint.BackgroundColor3 = if Runner.sprinting then Ui.Green else Ui.Orange
		end
	end)
	-- Where things are for fingers, and where for a keyboard
	arrange = function()
		local margin = if touch then 210 else 14
		low.Position = UDim2.new(0,margin,1,-32)
		purse.Position = UDim2.new(0,margin,1,-6)
		side.Position = UDim2.new(0,14,.5,if touch then -94 else -24)
		go.Position = UDim2.new(1, -12, 0.5, if touch then -90 else 0)
		bigger.Scale = if touch then 1.08 else 1
		-- In the corner, or as near as it gets to Roblox's jump button
		corner = if touch then UDim2.new(1, -146, 1, -316) else UDim2.new(1, -11, 1, -12)
		boosts.Position = UDim2.new(1, if touch then -336 else -270, 0, 8)
		standings.Position = UDim2.new(0, 18, 0, if touch then 56 else 90)
		for _, one in { sprint } do -- big and round for a thumb, or just a small reminder of the key
			one.Size = if touch then UDim2.fromOffset(110, 110) else UDim2.fromOffset(172, 36)
			Ui.round(one, if touch then 55 else 10);
			(one:FindFirstChild("Words") :: TextLabel).TextSize = if touch then 23 else 18
		end
		dash.Position = UDim2.new(1, -17, 1, -222)
		huss.scale.Scale = 0.68
		sprint.Position = if touch then UDim2.new(1, -224, 1, -50) else UDim2.new(1, -20, 1, -172)
		Ui.say(sprint, if touch then "SPRINT" else "[Shift] SPRINT")
		sprint.Visible = race.Visible or touch
		hold.Visible = offered ~= nil and touch
	end
	arrange()
	RunService.Heartbeat:Connect(function()
		if fingers() ~= touch then
			touch = not touch
			arrange()
		end
	end)
	if RunService:IsStudio() then
		Hud.tests()
	end
end

-- Only in Studio: buttons for trying things out
function Hud.tests()
	local box = Ui.group("Tests", UDim2.new(1, -100, 0, 104), UDim2.fromOffset(150, 300), Vector2.new(1, 0), gui)
	local open = false
	local list = Ui.group("List", UDim2.fromOffset(0, 42), UDim2.new(1, 0, 1, -42), Vector2.zero, box)
	list.Visible = false
	local main = Ui.button("Test", "TEST", UDim2.new(), UDim2.new(1, 0, 0, 36), Vector2.zero, Ui.Purple, box, 20)
	main.Activated:Connect(function()
		open = not open
		list.Visible = open
	end)
	Ui.text("Version", Config.Version, UDim2.fromOffset(0, -26), UDim2.new(1, 0, 0, 24), 18, box, Ui.Yellow)
	for i, one in { { "10x money", "money" }, { "+5 levels", "levels" }, { "6 brainrots", "brainrots" }, { "Rebirth", "rebirth" }, { "Race +200m", "ahead" }, { "5 seconds left", "hurry" }, { "Next disaster", "storm" }, { "Rare spawn", "surprise" }, { "Special race", "special" }, { "Huss Pack", "boosts" }, { "V.I.P on/off", "vip" }, { "Next huss sound", "huss" } } do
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
