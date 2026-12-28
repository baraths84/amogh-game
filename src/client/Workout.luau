--!strict
-- Working out in the Iron Gym: the bubbles you pop, what the coach says, and
-- everyone's lifting animation. The server decides how much strength it earns.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Lettering = require(Shared:WaitForChild("Lettering"))
local Poses = require(Shared:WaitForChild("Poses"))
local Stats = require(Shared:WaitForChild("Stats"))
local Glow = require(script.Parent.Glow)
local People = require(script.Parent.People)
local Sounds = require(script.Parent.Sounds)
local Speech = require(script.Parent.Speech)
local Ui = require(script.Parent.Ui)

local BUBBLE_SIZE = 96
local REP_SECONDS = 0.42
local FULL = Color3.fromRGB(255, 122, 92) -- bubbles with a full combo
local AUTO_POP_AFTER = 0.5 -- for the Auto Train pass
local FIRST_TALK_SECONDS = 2.8
local VIEW_DISTANCE = 150

type Joint = Motor6D | AnimationConstraint
type Bubble = { gold: boolean, button: TextButton, ring: Frame, born: number, life: number }
type Prop = { part: BasePart, offset: CFrame, hand: string? }
type Lifter = {
	station: string,
	kind: string,
	character: Model,
	joints: { [string]: Joint },
	folder: Folder,
	props: { Prop },
	pops: number,
	repAt: number,
	rightTurn: boolean,
	blend: number,
}

local player = Players.LocalPlayer
local remotes = ReplicatedStorage:WaitForChild("Remotes")
local popRemote = remotes:WaitForChild("Pop") :: RemoteEvent
local leaveRemote = remotes:WaitForChild("LeaveMat") :: RemoteEvent
local map = Workspace:WaitForChild("Map")
local weights = map:WaitForChild("Weights")
local coachSpot = map:WaitForChild("Coach"):WaitForChild("Spot") :: BasePart
local coach: People.Person

local Workout = {}

-- The coach ------------------------------------------------------------------

local function say(message: string, seconds: number)
	Speech.say("Coach", message, seconds)
end

local COACH: People.Look = {
	skin = Color3.fromRGB(176, 128, 98),
	hair = Color3.fromRGB(70, 46, 34),
	eyes = Color3.fromRGB(120, 84, 50),
	top = Color3.fromRGB(44, 46, 58),
	trim = Color3.fromRGB(150, 48, 44),
	legs = Color3.fromRGB(34, 34, 42),
	shoes = Color3.fromRGB(200, 198, 190),
	style = "Cap",
	outfit = "Vest",
	shorts = false,
	scale = 1.12,
}

-- He stands behind the front desk with his arms folded.
local function moveCoach()
	local camera = Workspace.CurrentCamera
	if camera and (camera.CFrame.Position - coachSpot.Position).Magnitude > 120 then
		return
	end
	local pose = People.idle(3)
	pose.leftArm, pose.rightArm = 0.6, 0.68
	pose.leftElbow, pose.rightElbow, pose.spread = 1.7, 1.55, -0.16
	local parts, places = {}, {}
	People.place(coach, coachSpot.CFrame, pose, parts, places)
	People.move(parts, places)
end

-- Bubbles --------------------------------------------------------------------

local area: Frame
local dim: ScreenGui
local title: TextLabel
local count: TextLabel
local bonus: TextLabel
local speed: TextLabel
local hiddenWhileTraining: { GuiObject } = {}
local popTimes: { number } = {}
local hit: () -> () -- the phonk hit that every pop plays
local sinceGold = 0 -- pops since the last gold bubble
local streak = 0 -- bubbles popped without missing one
local bubbles: { Bubble } = {}
local nextBubble = 0
local myStation: string? = nil
local bestSaid = 0 -- the highest combo the coach has praised this set
local ownRep = false -- animate your own rep now, without waiting for the server

local function combo(): number
	return player:GetAttribute("StrengthCombo") :: number? or 0
end

-- Slides from the first value to the second as your combo fills up
local function byCombo(range: { number }): number
	return range[1] + (range[2] - range[1]) * math.min(1, combo() / Config.MaxCombo)
end

local function remove(bubble: Bubble)
	local index = table.find(bubbles, bubble)
	if index then
		table.remove(bubbles, index)
	end
end

-- Counts every bubble in a row: 1 COMBO, 2 COMBO, 3 COMBO...
local function showStreak(at: UDim2, gold: boolean)
	local pop = Ui.frame("ComboPop", at, UDim2.fromOffset(300, 64), Vector2.new(0.5, 0.5), area)
	pop.BackgroundTransparency = 1
	pop.ZIndex = 20
	pop.Rotation = math.random(-6, 6)
	Lettering.write(if gold then `GOLD! {Config.Gold.times}x` else `{streak} COMBO`, nil, pop, Vector2.new(-0.012, 0.09))
	local size = Instance.new("UIScale")
	size.Scale = 0.4
	size.Parent = pop
	local out = TweenInfo.new(0.16, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
	TweenService:Create(size, out, { Scale = math.min(1.35, 0.9 + streak * 0.02) }):Play()
	local rise = TweenInfo.new(0.55, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	TweenService:Create(pop, rise, { Position = at - UDim2.fromOffset(0, 60) }):Play()
	task.delay(0.55, function()
		pop:Destroy()
	end)
end

local function pop(bubble: Bubble)
	if not table.find(bubbles, bubble) then
		return
	end
	remove(bubble)
	popRemote:FireServer(if bubble.gold then "gold" else true)
	sinceGold = if bubble.gold then 0 else sinceGold + 1
	ownRep = true
	local now = os.clock()
	table.insert(popTimes, now)
	hit()
	streak += 1
	showStreak(bubble.button.Position, bubble.gold)
	bubble.ring.Visible = false
	local burst = TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	TweenService:Create(bubble.button, burst, {
		Size = UDim2.fromOffset(BUBBLE_SIZE * 1.5, BUBBLE_SIZE * 1.5),
		BackgroundTransparency = 1,
	}):Play()
	task.delay(0.2, function()
		bubble.button:Destroy()
	end)
end

-- Somewhere that doesn't cover another bubble, if there's room
local function freeSpot(): (number, number)
	local x, y = 0, 0
	for _ = 1, 12 do
		x, y = math.random() * 640 - 320, math.random() * 135 - 95
		local clear = true
		for _, other in bubbles do
			local at = other.button.Position
			if math.sqrt((at.X.Offset - x) ^ 2 + (at.Y.Offset - y) ^ 2) < BUBBLE_SIZE * 1.25 then
				clear = false
			end
		end
		if clear then
			break
		end
	end
	return x, y
end

local function addBubble()
	local x, y = freeSpot()
	local gold = sinceGold >= Config.Gold.every - 1
	for _, other in bubbles do
		gold = gold and not other.gold -- one at a time
	end
	local color = if gold then Ui.Gold elseif combo() >= Config.MaxCombo then FULL else Color3.fromRGB(120, 190, 235)
	local button =
		Ui.button("Bubble", UDim2.new(0.5, x, 0.5, y), UDim2.fromOffset(BUBBLE_SIZE, BUBBLE_SIZE), Vector2.new(0.5, 0.5), color, area)
	button.AutoButtonColor = false
	button.BackgroundTransparency = 0.25
	button.Text = if gold then `{Config.Gold.times}x` else ""
	button.TextSize = 30
	Ui.round(button, BUBBLE_SIZE)
	local shine = Ui.frame("Shine", UDim2.fromScale(0.3, 0.28), UDim2.fromScale(0.22, 0.16), Vector2.new(0.5, 0.5), button)
	shine.BackgroundColor3 = Ui.White
	shine.BackgroundTransparency = 0.25
	shine.Rotation = -35
	-- This circle closes in, and the bubble is gone when it touches
	local ring = Ui.frame("Ring", UDim2.fromScale(0.5, 0.5), UDim2.fromScale(1.8, 1.8), Vector2.new(0.5, 0.5), button)
	ring.BackgroundTransparency = 1
	Ui.round(ring, BUBBLE_SIZE)
	local stroke = Instance.new("UIStroke")
	stroke.Color = color
	stroke.Thickness = 3
	stroke.Parent = ring
	local bubble: Bubble = { button = button, ring = ring, gold = gold, born = os.clock(), life = byCombo(Config.Bubbles.life) }
	button.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			pop(bubble)
		end
	end)
	table.insert(bubbles, bubble)
end

local function clearBubbles()
	for _, bubble in bubbles do
		bubble.button:Destroy()
	end
	table.clear(bubbles)
end

-- The workout screen: the room dims, the menus go away, and the camera turns to
-- face you. Everything goes back when the set ends.
local function showScreen(station: string?)
	local on = station ~= nil
	dim.Enabled = on
	area.Visible = on
	for _, item in hiddenWhileTraining do
		item.Visible = not on
	end
	table.clear(popTimes)
	local camera = Workspace.CurrentCamera
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if station then
		title.Text = string.upper(Config.Exercises[string.match(station, "%a+") or ""] or "")
	end
	if camera and station and root and root:IsA("BasePart") then
		camera.CameraType = Enum.CameraType.Scriptable
		-- From the front, but from the side at the heavy bags, which hang in front of you
		-- (the first from the left, since a barbell stands to its right)
		local bag = string.match(station, "^Bag") ~= nil
		local from = (root.CFrame * (if bag then CFrame.new(if station == "Bag1" then -7 else 7, 2.6, 0.6) else CFrame.new(3.4, 3.2, -7.6))).Position
		local goal = CFrame.lookAt(from, root.Position + Vector3.new(0, 0.6, 0))
		TweenService:Create(camera, TweenInfo.new(0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { CFrame = goal }):Play()
	elseif camera then
		camera.CameraType = Enum.CameraType.Custom
	end
end

local function updateScreen(now: number)
	while popTimes[1] and now - popTimes[1] > 3 do
		table.remove(popTimes, 1)
	end
	local current = combo()
	count.Text = if streak > 0 then "" else "POP THE BUBBLES" -- each pop shows its own number
	bonus.Text = `{string.format("%.1f", Stats.training(current))}x strength`
	speed.Text = `{string.format("%.1f", #popTimes / 3)} pops a second`
end

local function beginSet()
	bestSaid = 0
	streak = 0
	if (player:GetAttribute("Pops") :: number? or 0) == 0 then
		say("Hmm. Interesting, a first timer.", FIRST_TALK_SECONDS)
		nextBubble = os.clock() + FIRST_TALK_SECONDS
		task.delay(FIRST_TALK_SECONDS, function()
			if myStation then
				say("Pop the bubbles as fast as you can!", 4)
			end
		end)
	else
		Speech.stop() -- whatever Kairo was saying can wait
		nextBubble = os.clock() + 0.5
	end
end

function Workout.active(): boolean
	return player:GetAttribute("Station") ~= nil
end

function Workout.leave()
	if Workout.active() then
		leaveRemote:FireServer()
	end
end

function Workout.popOldest()
	if bubbles[1] then
		pop(bubbles[1])
	end
end

-- Runs many times a second
function Workout.update()
	local station = player:GetAttribute("Station") :: string?
	if station ~= myStation then
		myStation = station
		clearBubbles()
		showScreen(station)
		if station then
			beginSet()
		end
	end
	if not station then
		return
	end
	local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if humanoid and humanoid.MoveDirection.Magnitude > 0.1 then
		Workout.leave()
	end

	local now = os.clock()
	for _, bubble in table.clone(bubbles) do
		local age = now - bubble.born
		if age >= bubble.life then
			remove(bubble)
			bubble.button:Destroy()
			popRemote:FireServer(false)
			streak = 0
		else
			local size = 1.8 - 0.8 * age / bubble.life
			bubble.ring.Size = UDim2.fromScale(size, size)
			if player:GetAttribute("AutoTrain") == true and age > AUTO_POP_AFTER then
				pop(bubble)
			end
		end
	end
	if now >= nextBubble and #bubbles < Config.Bubbles.most then
		nextBubble = now + byCombo(Config.Bubbles.every)
		addBubble()
	end
	updateScreen(now)
	if combo() >= Config.MaxCombo and bestSaid < Config.MaxCombo then
		bestSaid = Config.MaxCombo
		say("Full combo! That's 3x. Don't stop!", 3)
	end
end

-- Lifting --------------------------------------------------------------------

local lifters: { [Player]: Lifter } = {}
local bagHomes: { [BasePart]: CFrame } = {}

local function setWeights(station: string, hidden: boolean)
	for _, weight in weights:GetChildren() do
		if weight.Name == station and weight:IsA("BasePart") then
			weight.Transparency = if hidden then 1 else 0
		end
	end
end

local function addProp(lifter: Lifter, size: Vector3, offset: CFrame, color: Color3, hand: string?)
	local part = Glow.hidden("Weight", lifter.folder)
	part.Shape = Enum.PartType.Cylinder
	part.Material = Enum.Material.Metal
	part.Color = color
	part.Size = size
	part.Transparency = 0
	table.insert(lifter.props, { part = part, offset = offset, hand = hand })
end

local CHROME, IRON, LEATHER = Color3.fromRGB(142, 146, 156), Color3.fromRGB(32, 34, 42), Color3.fromRGB(84, 32, 34)

local function buildProps(lifter: Lifter)
	if lifter.kind == "Squat" or lifter.kind == "Bench" then
		addProp(lifter, Vector3.new(7, 0.22, 0.22), CFrame.new(), CHROME)
		for _, side in { -1, 1 } do
			addProp(lifter, Vector3.new(0.5, 2, 2), CFrame.new(side * 2.7, 0, 0), IRON)
			addProp(lifter, Vector3.new(0.3, 1.6, 1.6), CFrame.new(side * 3.1, 0, 0), LEATHER)
		end
	elseif lifter.kind == "Curl" then
		for _, hand in { "LeftHand", "RightHand" } do
			addProp(lifter, Vector3.new(1.1, 0.24, 0.24), CFrame.new(), CHROME, hand)
			for _, side in { -1, 1 } do
				addProp(lifter, Vector3.new(0.4, 0.9, 0.9), CFrame.new(side * 0.6, 0, 0), IRON, hand)
			end
		end
	end
end

local function drop(who: Player)
	local lifter = lifters[who]
	if lifter then
		lifters[who] = nil
		lifter.folder:Destroy()
		if lifter.kind ~= "Bag" then
			setWeights(lifter.station, false)
		end
	end
end

local function bodyPart(character: Model, name: string): BasePart?
	local found = character:FindFirstChild(name)
	return if found and found:IsA("BasePart") then found else nil
end

local function placeProps(lifter: Lifter, root: BasePart)
	local character = lifter.character
	local bar: CFrame? = nil
	if lifter.kind == "Squat" then
		local torso = bodyPart(character, "UpperTorso")
		bar = if torso then torso.CFrame * CFrame.new(0, 0.75, 0.6) else nil
	elseif lifter.kind == "Bench" then
		local left, right = bodyPart(character, "LeftHand"), bodyPart(character, "RightHand")
		bar = if left and right then CFrame.new((left.Position + right.Position) * 0.5) * root.CFrame.Rotation else nil
	end
	for _, prop in lifter.props do
		local hand = if prop.hand then bodyPart(character, prop.hand) else nil
		local base = if hand then hand.CFrame else bar
		if base then
			prop.part.CFrame = base * prop.offset
		end
	end
end

local function swingBag(lifter: Lifter, root: BasePart, effort: number)
	for _, bag in weights:GetChildren() do
		if bag.Name == lifter.station and bag:IsA("BasePart") then
			local home = bagHomes[bag] or bag.CFrame
			bagHomes[bag] = home
			bag.CFrame = CFrame.new(root.CFrame.LookVector * (0.7 * effort)) * home
		end
	end
end

local function lift(who: Player, elapsed: number)
	local station = who:GetAttribute("Station") :: string?
	local character = who.Character
	local root = character and bodyPart(character, "HumanoidRootPart")
	local camera = Workspace.CurrentCamera
	if
		not station
		or not character
		or not root
		or not camera
		or (camera.CFrame.Position - root.Position).Magnitude > VIEW_DISTANCE
	then
		drop(who)
		return
	end
	local pops = who:GetAttribute("Pops") :: number? or 0
	local current = lifters[who]
	if not current or current.station ~= station or current.character ~= character then
		drop(who)
		local folder = Instance.new("Folder")
		folder.Name = "Workout"
		local joints = {}
		for _, item in character:GetDescendants() do
			if item:IsA("Motor6D") or item:IsA("AnimationConstraint") then
				joints[item.Name] = item :: Joint
			end
		end
		current = {
			station = station,
			kind = string.match(station, "%a+") or "",
			character = character,
			joints = joints,
			folder = folder,
			props = {},
			pops = pops,
			repAt = -100,
			rightTurn = true,
			blend = 0,
		} :: Lifter
		buildProps(current)
		folder.Parent = Workspace
		lifters[who] = current
		if current.kind ~= "Bag" then
			setWeights(station, true)
		end
	end
	local lifter = current :: Lifter

	local now = os.clock()
	local wantsRep = if who == player then ownRep else pops > lifter.pops
	if wantsRep and now - lifter.repAt >= REP_SECONDS * 0.6 then
		lifter.repAt = now
		lifter.rightTurn = not lifter.rightTurn
	end
	if who == player then
		ownRep = false
	end
	lifter.pops = pops
	local effort = math.sin(math.pi * math.clamp((now - lifter.repAt) / REP_SECONDS, 0, 1))
	lifter.blend = math.min(1, lifter.blend + elapsed / 0.3)
	for name, target in Poses.exercise(lifter.kind, effort, lifter.rightTurn) do
		local joint = lifter.joints[name]
		if joint then
			joint.Transform = joint.Transform:Lerp(target, lifter.blend)
		end
	end
	placeProps(lifter, root)
	if lifter.kind == "Bag" then
		swingBag(lifter, root, effort)
	end
end

-- hide is the rest of the display that the workout screen covers
function Workout.start(gui: Instance, hide: { GuiObject })
	hiddenWhileTraining = hide
	-- On its own layer, so it reaches the very edges of the screen
	dim = Instance.new("ScreenGui")
	dim.Name = "WorkoutDim"
	dim.IgnoreGuiInset = true
	dim.DisplayOrder = -1
	dim.ResetOnSpawn = false
	dim.Enabled = false
	local shade = Ui.frame("Shade", UDim2.fromScale(0, 0), UDim2.fromScale(1, 1), Vector2.zero, dim)
	shade.BackgroundTransparency = 0.45
	dim.Parent = player:WaitForChild("PlayerGui")
	area = Ui.frame("Bubbles", UDim2.fromScale(0, 0), UDim2.fromScale(1, 1), Vector2.zero, gui)
	area.BackgroundTransparency = 1
	area.Visible = false
	title = Ui.label("Title", UDim2.new(0.5, -300, 0, 56), UDim2.fromOffset(600, 36), 26, area)
	count = Ui.label("Count", UDim2.new(0.5, -300, 1, -272), UDim2.fromOffset(600, 60), 34, area)
	count.TextStrokeTransparency = 0.2
	bonus = Ui.label("Bonus", UDim2.new(0.5, -300, 1, -216), UDim2.fromOffset(290, 24), 19, area)
	bonus.TextColor3 = Ui.Gold
	speed = Ui.label("Speed", UDim2.new(0.5, 10, 1, -216), UDim2.fromOffset(290, 24), 19, area)
	hit = Sounds.phonk("Pop", gui)
	coach = People.build("CoachBody", COACH)
	-- PreSimulation runs after Roblox's own animations, so our pose wins.
	RunService.PreSimulation:Connect(function(elapsed)
		moveCoach()
		for _, who in Players:GetPlayers() do
			lift(who, elapsed)
		end
	end)
	Players.PlayerRemoving:Connect(drop)
end

return Workout
