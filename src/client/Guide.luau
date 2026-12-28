--!strict
-- The tutorial: the opening animation, then a choice between learning the basics
-- with Kairo, a quick look at every place, or neither. New players get it once.
-- After that, Kairo hands out daily missions, and can give the tour again.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local Tour = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Tour"))
local Arrows = require(script.Parent.Arrows)
local Film = require(script.Parent.Film)
local Glow = require(script.Parent.Glow)
local Icons = require(script.Parent.Icons)
local Intro = require(script.Parent.Intro)
local Kairo = require(script.Parent.Kairo)
local Lands = require(script.Parent.Lands)
local Speech = require(script.Parent.Speech)
local Ui = require(script.Parent.Ui)
local Voice = require(script.Parent.Voice)

local ARROW_HEIGHT = 0.5
local AURA = Color3.fromRGB(255, 176, 74)
local CHOICES = {
	{ id = "Basics", icon = "Strength", name = "TEACH ME", about = "Learn the basics with Kairo. About 3 minutes", color = Ui.Red },
	{ id = "Quick", icon = "Warp", name = "QUICK TOUR", about = "See every place. Half a minute", color = Ui.Blue },
	{ id = "Skip", icon = "Wing", name = "SKIP", about = "Just let me play", color = Ui.Panel },
}
local HELLOS = {
	"Back for more? Here's what I've got for you today.",
	"There you are! Three missions, fresh every day.",
	"Your aura's looking strong. Ready to work?",
}

local player = Players.LocalPlayer
local sparkRemote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Spark") :: RemoteEvent
local tutorialRemote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Tutorial") :: RemoteEvent
local map = Workspace:WaitForChild("Map")

local Guide = {}
local run = 0 -- goes up whenever the tour starts or stops, so an old one knows to quit
local active = false
local opening = false -- is the animation playing?
local rehearsed = false -- are his lines being made already?
local started = false
local status: string? = nil
local route: { Vector3 } = {} -- the corners you still have to pass
local over: Vector3? = nil -- what the big arrow points at
local skipButton: TextButton
local skipIntroButton: TextButton
local skipScale: UIScale
local pointer: TextLabel
local pointerHome: Instance -- the main buttons
local confirmUntil = 0
local choices: Frame
local chosen: string? = nil -- "Basics", "Quick" or "Skip"
local pointing = 0
local firstGoal = false -- the tutorial just ended, and there's one thing to aim for

local function playerAt(): Vector3?
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	return if root and root:IsA("BasePart") then root.Position else nil
end

local function ground(x: number, z: number): Vector3
	return Vector3.new(x, ARROW_HEIGHT, z)
end

local function distanceTo(place: Vector3): number
	local here = playerAt()
	return if here then Vector3.new(here.X - place.X, 0, here.Z - place.Z).Magnitude else math.huge
end

local function stat(name: string): number
	return player:GetAttribute(name) :: number? or 0
end

local function wording(line: { text: string, touch: string? }): string
	local text = if UserInputService.TouchEnabled and line.touch then line.touch else line.text
	return (string.gsub(text, "{guide}", function()
		return Kairo.name()
	end))
end

local function endTour()
	run += 1
	active = false
	opening = false
	rehearsed = false
	status = nil
	route = {}
	over = nil
	pointer.Visible = false
	choices.Visible = false
	Arrows.hide()
	Intro.stop()
	Speech.stop()
	Voice.forget()
	Kairo.goHome()
	Kairo.setTalk("Missions")
end

-- Has every line of the tour made ahead of time, in the order he says them
local function rehearse()
	local function ready(line: { text: string, touch: string? }?)
		if line then
			Voice.prepare(Kairo.name(), wording(line))
		end
	end
	if stat("Sparked") == 0 then
		ready(Tour.Welcome)
		for _, line in Tour.Hello do
			ready(line)
		end
		ready(Tour.Spark.goal)
		ready(Tour.Spark.praise)
	else
		ready(Tour.Again)
	end
	for _, stop in Tour.Stops do
		ready(stop.walk)
		for _, line in stop.lines do
			ready(line)
		end
		ready(stop.goal)
		ready(stop.praise)
		if stop == Tour.Stops[1] and stat("Sparked") == 0 then
			ready(Tour.Friend.before)
			ready(Tour.Friend.after)
		end
	end
	Lands.rehearseGlimpse()
	ready(Tour.Last)
end

-- Waits until something is true. Returns false if the tour ended first.
local function waitUntil(id: number, ready: () -> boolean): boolean
	while id == run and not ready() do
		task.wait(0.1)
	end
	return id == run
end

local function pause(id: number, seconds: number): boolean
	local stop = os.clock() + seconds
	return waitUntil(id, function()
		return os.clock() >= stop
	end)
end

local function pointAt(name: string?)
	pointer.Parent = pointerHome
	if name == "Settings" then -- it's in Roblox's top bar, away from the others
		pointer.Parent = player:WaitForChild("PlayerGui"):WaitForChild("TopBar"):WaitForChild("Settings")
		pointer.Position = UDim2.new(0.5, -30, 1, 4)
		pointer.Visible = true
		return
	end
	local button = name and pointerHome:FindFirstChild(name)
	if button and button:IsA("GuiObject") then
		local size = button.Size
		pointer.Position = UDim2.fromOffset(button.Position.X.Offset + size.X.Offset // 2 - 30, button.Position.Y.Offset + size.Y.Offset + 4)
		pointer.Visible = true
	end
end

local function say(id: number, line: Tour.Line): boolean
	pointAt(line.point)
	local finished = pause(id, Kairo.say(wording(line)))
	local cap = os.clock() + 4
	finished = finished and waitUntil(id, function()
		return not Voice.speaking() or os.clock() > cap
	end)
	pointer.Visible = false
	return finished
end

local function nearestPart(folder: Instance, name: string?): Vector3?
	local best: Vector3? = nil
	for _, part in folder:GetChildren() do
		if part:IsA("BasePart") and (not name or part.Name == name) then
			if not best or distanceTo(part.Position) < distanceTo(best) then
				best = part.Position
			end
		end
	end
	return best
end

local function visit(id: number, number: number, stop: Tour.Stop): boolean
	status = `{number}/{#Tour.Stops}  Follow {Kairo.name()} to the {stop.name}`
	Kairo.walk(stop.path)
	Kairo.say(wording(stop.walk))
	route = {}
	for _, corner in stop.path do
		table.insert(route, ground(corner[1], corner[2]))
	end
	local last = route[#route]
	over = last + Vector3.new(0, 9, 0)
	if not waitUntil(id, function()
		return Kairo.arrived() and distanceTo(last) < 20
	end) then
		return false
	end
	route = {}
	over = nil
	status = `{number}/{#Tour.Stops}  {stop.name}`
	for _, line in stop.lines do
		if not say(id, line) then
			return false
		end
	end

	local goal = stop.goal
	if goal and not (goal.seconds and stat(goal.stat) >= goal.need) then
		status = `{number}/{#Tour.Stops}  {wording(goal)}`
		Kairo.say(wording(goal))
		pointAt(goal.point)
		local target: Vector3? = nil
		if goal.mat then
			target = nearestPart(map:WaitForChild("Equipment"))
		elseif goal.zone then
			target = nearestPart(map:WaitForChild("Zones"), goal.zone)
		end
		local giveUp = if goal.seconds then os.clock() + goal.seconds else math.huge
		if target then
			route = { ground(target.X, target.Z) }
			over = Vector3.new(target.X, if goal.mat then 8 else 10, target.Z)
		end
		local before = stat(goal.stat)
		if not waitUntil(id, function()
			-- No need for arrows once you've got there
			if target and distanceTo(target) < 5 or stat(goal.stat) > before then
				route = {}
				over = nil
			end
			return stat(goal.stat) - before >= goal.need or os.clock() > giveUp
		end) then
			return false
		end
		pointer.Visible = false
		route = {}
		over = nil
	end
	return not stop.praise or say(id, stop.praise)
end

-- Kairo hands you a spark of his aura, which is enough for your first power.
local function giveSpark(id: number): boolean
	local from = Kairo.position() + Vector3.new(0, 4, 0)
	local orb = Glow.orb(AURA, Workspace, 1.1, 0.5)
	orb.Name = "Spark"
	local started = os.clock()
	local arrived = waitUntil(id, function()
		local along = math.min(1, (os.clock() - started) / 0.9)
		local to = playerAt() or from
		orb.CFrame = CFrame.new(from:Lerp(to, along) + Vector3.new(0, math.sin(along * math.pi) * 4, 0))
		return along >= 1
	end)
	orb:Destroy()
	if not arrived then
		return false
	end
	sparkRemote:FireServer()
	local goal = Tour.Spark.goal
	status = wording(goal)
	Kairo.say(wording(goal))
	local before = player:GetAttribute("FormReadyAt")
	local giveUp = os.clock() + (goal.seconds or 20)
	if not waitUntil(id, function()
		return player:GetAttribute("FormReadyAt") ~= before or os.clock() > giveUp
	end) then
		return false
	end
	status = nil
	return pause(id, 0.8) and say(id, Tour.Spark.praise)
end

-- Shows the three choices, and waits for one. nil if the tour ended first.
local function choose(id: number, line: Tour.Line): string?
	status = nil
	chosen = nil
	choices.Visible = true
	Kairo.say(wording(line))
	local answered = waitUntil(id, function()
		return chosen ~= nil
	end)
	choices.Visible = false
	return if answered then chosen else nil
end

local function giveQuickTour(id: number)
	Speech.stop()
	Voice.forget()
	status = nil
	Lands.tour(function()
		return id == run
	end)
	if id ~= run then
		return
	end
	endTour()
	tutorialRemote:FireServer("Quick")
	Kairo.say(wording(Tour.Quick))
	firstGoal = stat("Top") == 0
end

local function giveTour(id: number)
	Kairo.setTalk(nil)
	route = {}
	over = nil
	local new = stat("Sparked") == 0
	local choice = choose(id, if new then Tour.Welcome else Tour.Again)
	if choice == "Skip" then
		endTour()
		tutorialRemote:FireServer(false)
		return
	elseif choice == "Quick" then
		giveQuickTour(id)
		return
	elseif not choice then
		return
	end
	status = `{Kairo.name()} is talking`
	for _, line in if new then Tour.Hello else {} do
		if not say(id, line) then
			return
		end
	end
	if new and not giveSpark(id) then
		return
	end
	for number, stop in Tour.Stops do
		if not visit(id, number, stop) then
			return
		end
		if number == 1 and new and player:GetAttribute("Found") == "" then
			if not say(id, Tour.Friend.before) then
				return
			end
			sparkRemote:FireServer("Friend")
			if not pause(id, 1.2) or not say(id, Tour.Friend.after) then
				return
			end
		end
	end
	-- A look at what's still to come, then one thing to do
	status = nil
	Lands.glimpse(function()
		return id == run
	end)
	if id ~= run then
		return
	end
	endTour()
	tutorialRemote:FireServer(true)
	Kairo.say(wording(Tour.Last))
	firstGoal = stat("Top") == 0
end

-- The one thing to aim for right after the tutorial, or nil
function Guide.goal(): string?
	if firstGoal and stat("Aura") >= Config.DoubleJumpAura then
		firstGoal = false
	end
	return if firstGoal and not active then Tour.FirstGoal else nil
end

-- Points at a main button for a few seconds
function Guide.point(name: string, seconds: number)
	pointing += 1
	local mine = pointing
	pointAt(name)
	task.delay(seconds, function()
		if mine == pointing and not active then
			pointer.Visible = false
		end
	end)
end

function Guide.tour()
	run += 1
	active = true
	if not rehearsed then
		rehearse()
	end
	rehearsed = false
	task.spawn(giveTour, run)
end

-- After the animation: an arrow to Kairo
local function meet()
	opening = false
	Intro.stop()
	status = `Talk to {Kairo.name()}`
	local at = Kairo.position()
	route = { ground(at.X, at.Z) }
	over = at + Vector3.new(0, 8.5, 0)
	Kairo.setTalk("Talk")
end

-- The very first time: the animation, then an arrow to Kairo
local function welcome()
	run += 1
	active = true
	local id = run
	Intro.rehearse()
	rehearse()
	rehearsed = true
	opening = true
	task.spawn(function()
		Intro.play(function()
			return id == run and opening
		end, Kairo.name)
		if id == run and opening then
			meet()
		end
	end)
end

local function skip()
	if not active then
		return
	end
	if os.clock() < confirmUntil then
		confirmUntil = 0
		endTour() -- first, so Kairo is free to teach your new power
		tutorialRemote:FireServer(false)
	else
		confirmUntil = os.clock() + 3 -- two taps, so nobody skips by accident
	end
end

local drawn = false
local function drawArrows()
	local here = playerAt()
	if not active or not here or player:GetAttribute("Station") or (#route == 0 and not over) then
		if drawn then
			drawn = false
			Arrows.hide()
		end
		return
	end
	drawn = true
	-- Tick off corners as you pass them, or once you're nearer to the one after
	while #route > 1 and (distanceTo(route[1]) < 9 or distanceTo(route[2]) < (route[2] - route[1]).Magnitude) do
		table.remove(route, 1)
	end
	local points = { ground(here.X, here.Z) }
	for _, corner in route do
		table.insert(points, corner)
	end
	Arrows.update(points, over)
end

-- From the very beginning, animation and all
function Guide.replay()
	endTour()
	Kairo.goHome()
	welcome()
end

-- Is the tutorial on?
function Guide.touring(): boolean
	return active
end

-- Runs a few times a second. Returns the goal to show, or nil when there's no tour.
function Guide.update(scale: number): string?
	if not started and player:GetAttribute("Loaded") then
		started = true
		if stat("Tutorial") == 0 and stat("Rebirths") == 0 then
			welcome()
		else
			Kairo.setTalk("Missions")
		end
	end
	skipScale.Scale = scale
	skipButton.Visible = active and not opening and not choices.Visible and not Film.playing()
	skipIntroButton.Visible = opening
	skipButton.Text = if os.clock() < confirmUntil then "TAP AGAIN TO SKIP" else "SKIP TUTORIAL"
	return status
end

-- menu is the row of lanterns that Kairo points at near the end
-- openMissions shows the day's missions
function Guide.start(menu: Frame, openMissions: () -> ())
	-- Its own layer, so the skip button also shows over the opening animation
	local gui = Instance.new("ScreenGui")
	gui.Name = "TutorialGui"
	gui.DisplayOrder = 5
	gui.ResetOnSpawn = false
	skipScale = Instance.new("UIScale")
	skipScale.Parent = gui
	skipButton = Ui.button("Skip", UDim2.new(1, -14, 0, 14), UDim2.fromOffset(210, 44), Vector2.new(1, 0), Ui.Panel, gui)
	skipButton.TextSize = 17
	skipButton.BackgroundTransparency = 0.15
	skipButton.Visible = false
	skipButton.Activated:Connect(skip)
	-- Only the animation. The tutorial starts right after it.
	skipIntroButton = Ui.button("SkipIntro", UDim2.new(1, -14, 0, 14), UDim2.fromOffset(210, 44), Vector2.new(1, 0), Ui.Panel, gui)
	skipIntroButton.TextSize = 17
	skipIntroButton.Text = "SKIP ANIMATION"
	skipIntroButton.BackgroundTransparency = 0.15
	skipIntroButton.Visible = false
	skipIntroButton.Activated:Connect(function()
		if opening then
			meet()
		end
	end)

	choices = Ui.frame("Choices", UDim2.fromScale(0.5, 0.4), UDim2.fromOffset(620, 226), Vector2.new(0.5, 0.5), gui)
	choices.BackgroundTransparency = 1
	choices.Visible = false
	for i, choice in CHOICES do
		local button = Ui.button(choice.id, UDim2.fromOffset((i - 1) * 210, 0), UDim2.fromOffset(200, 226), Vector2.zero, choice.color, choices)
		button.Text = ""
		Icons.draw(choice.icon, UDim2.fromOffset(100, 62), 92, button)
		local name = Ui.label("Name", UDim2.fromOffset(8, 118), UDim2.fromOffset(184, 34), 24, button)
		name.Text = choice.name
		local about = Ui.label("About", UDim2.fromOffset(12, 152), UDim2.fromOffset(176, 60), 17, button)
		about.Text = choice.about
		about.TextWrapped = true
		about.TextYAlignment = Enum.TextYAlignment.Top
		button.Activated:Connect(function()
			chosen = choice.id
		end)
	end
	gui.Parent = player:WaitForChild("PlayerGui")

	pointerHome = menu
	pointer = Ui.label("Pointer", UDim2.fromOffset(0, 0), UDim2.fromOffset(60, 40), 38, menu)
	pointer.Text = "▲"
	pointer.ZIndex = 9
	pointer.TextColor3 = Ui.Gold
	pointer.TextStrokeTransparency = 0.2
	pointer.Visible = false

	Kairo.start(function()
		if active then
			Guide.tour()
		else
			Kairo.say(HELLOS[math.random(#HELLOS)])
			openMissions()
		end
	end)
	RunService.PreSimulation:Connect(function(elapsed)
		Kairo.update(elapsed, playerAt())
		drawArrows()
	end)
end

return Guide
