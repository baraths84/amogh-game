--!strict
-- Draws the brainrots standing in everybody's base, their names, and the money
-- on the green pads.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Brainrots = require(Shared:WaitForChild("Brainrots"))
local Economy = require(Shared:WaitForChild("Economy"))
local Looks = require(Shared:WaitForChild("Looks"))
local Storms = require(Shared:WaitForChild("Storms"))
local Rig = require(script.Parent.Rig)
local Acts = require(script.Parent.Acts)
local Hud = require(script.Parent.Hud)
local Sounds = require(script.Parent.Sounds)
local State = require(script.Parent.State)
local Ui = require(script.Parent.Ui)

local Ask = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Ask") :: RemoteEvent
local MOVING = 90 -- studs. Farther ones stand still, which costs nothing
-- Bases can get very tall, so only the brainrots nearest to you are drawn
local phone = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
local MOST, REACH = if phone then 30 else 80, if phone then 110 else 220
local PER_LOOK = 8 -- new ones at a time, so nothing stutters

type Board = { part: BasePart, price: TextLabel, levels: TextLabel, prompt: ProximityPrompt }
type Shown = { slab: BasePart, kind: string, rig: Rig.Rig, at: CFrame, seed: number, board: Board? }

local Displays = {}
local shown: { [BasePart]: Shown } = {}
local slabs: { [BasePart]: boolean } = {} -- every open slot in every base

local function rank(kind: string, level: number): string
	return (if Brainrots.ById[kind].limited then "LIMITED" else Brainrots.ById[kind].rarity) .. (if level > 1 then `  Lv {level}` else "")
end

local function tag(kind: string, income: number, height: number, parent: BasePart, level: number?): BillboardGui
	local one = Brainrots.ById[kind]
	local gui = Instance.new("BillboardGui")
	gui.Name = "Tag"
	gui.Size = UDim2.fromScale(7.4, 3)
	gui.StudsOffsetWorldSpace = Vector3.new(0, height + 2.4, 0)
	gui.MaxDistance = 36
	gui.LightInfluence = 0
	local function line(words: string, y: number, tall: number, color: Color3)
		local label = Ui.text("Line", words, UDim2.fromScale(0, y), UDim2.fromScale(1, tall), 20, gui, color)
		label.TextScaled = true
	end
	local _, mutation = Storms.split(kind)
	line(one.name, 0, 0.3, if mutation then Storms.ById[mutation].color else Ui.White)
	line(rank(kind, level or 1), 0.3, 0.27, Brainrots.RarityById[one.rarity].color)
	line(`${Economy.rate(income)}/s`, 0.57, 0.43, Ui.Money)
	gui.Parent = parent
	return gui
end
Displays.tag = tag

-- A little red clock with the seconds something has left, over its tag
function Displays.clock(height: number, parent: BasePart): TextLabel
	local red = Color3.fromRGB(255, 64, 58)
	local gui = Instance.new("BillboardGui")
	gui.Name = "Clock"
	gui.Size = UDim2.fromScale(5, 1.3)
	gui.StudsOffsetWorldSpace = Vector3.new(0, height + 4.8, 0)
	gui.MaxDistance = 130
	gui.LightInfluence = 0
	local function piece(name: string, at: UDim2, size: UDim2, color: Color3, on: Instance): Frame
		local frame = Instance.new("Frame")
		frame.Name = name
		frame.AnchorPoint = Vector2.new(0.5, 0.5)
		frame.Position, frame.Size = at, size
		frame.BackgroundColor3 = color
		frame.BorderSizePixel = 0
		frame.Parent = on
		return frame
	end
	local function round(on: Instance)
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0.5, 0)
		corner.Parent = on
	end
	local rim = piece("Rim", UDim2.fromScale(0.17, 0.5), UDim2.fromScale(0.24, 0.92), Color3.fromRGB(20, 12, 14), gui)
	round(rim)
	local face = piece("Face", UDim2.fromScale(0.5, 0.5), UDim2.fromScale(0.82, 0.82), red, rim)
	round(face)
	round(piece("Middle", UDim2.fromScale(0.5, 0.5), UDim2.fromScale(0.68, 0.68), Ui.White, face))
	piece("Hand", UDim2.fromScale(0.5, 0.36), UDim2.fromScale(0.1, 0.34), red, face)
	piece("Hand", UDim2.fromScale(0.6, 0.52), UDim2.fromScale(0.28, 0.1), red, face)
	local label = Ui.text("Time", "", UDim2.fromScale(0.32, 0), UDim2.fromScale(0.68, 1), 20, gui, red)
	label.TextScaled = true
	label.TextXAlignment = Enum.TextXAlignment.Left
	gui.Parent = parent
	return label
end

local function padWords(pad: BasePart, words: string)
	local gui = pad:FindFirstChild("Money")
	if not gui then
		local new = Instance.new("SurfaceGui")
		new.Name = "Money"
		new.Face = Enum.NormalId.Top
		new.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		new.PixelsPerStud = 30
		new.LightInfluence = 0
		local label = Ui.text("Words", "", UDim2.fromScale(0.04, 0.25), UDim2.fromScale(0.92, 0.5), 40, new)
		label.TextScaled = true
		new.Parent = pad
		gui = new
	end
	((gui :: Instance):FindFirstChild("Words") :: TextLabel).Text = words
end

local function drop(slab: BasePart)
	local old = shown[slab]
	if old then
		Rig.remove(old.rig)
		if old.board then
			old.board.part:Destroy()
		end
		shown[slab] = nil
		local label = slab:FindFirstChild("Tag")
		if label then
			label:Destroy()
		end
	end
end

-- The orange button in front of a brainrot of yours. Tap it, or hold E.
local function board(slab: BasePart, inward: number): Board
	local side, index = slab:GetAttribute("Side") :: number? or 1, slab:GetAttribute("Index") :: number
	local new = Instance.new("Part")
	new.Name = "LevelButton"
	new.Anchored, new.CanCollide, new.CanTouch, new.CastShadow = true, false, false, false
	new.Material = Enum.Material.SmoothPlastic
	new.Size = Vector3.new(6.8, 2.5, 0.5)
	-- On the edge of the slot by the carpet, leaning back so you can read it from above
	new.CFrame = slab.CFrame * CFrame.new(-side * 3.5, 1.2, 0) * CFrame.Angles(0, inward, 0) * CFrame.Angles(0.6, 0, 0)
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 40
	gui.LightInfluence = 0
	local function label(name: string, x: number, y: number, wide: number, tall: number, color: Color3): TextLabel
		local text = Ui.text(name, "", UDim2.fromScale(x, y), UDim2.fromScale(wide, tall), 40, gui, color)
		text.TextScaled = true
		return text
	end
	-- An arrow up
	for _, one in { { 0.115, 0.56, 9, 52, 0 }, { 0.075, 0.36, 9, 36, 45 }, { 0.155, 0.36, 9, 36, -45 } } do
		local bar = Instance.new("Frame")
		bar.Name = "Arrow"
		bar.AnchorPoint = Vector2.new(0.5, 0.5)
		bar.Position, bar.Size = UDim2.fromScale(one[1], one[2]), UDim2.fromOffset(one[3], one[4])
		bar.Rotation = one[5]
		bar.BorderSizePixel = 0
		bar.BackgroundColor3 = Ui.White
		bar.Parent = gui
	end
	local cost = label("Price", 0.22, 0.04, 0.75, 0.52, Ui.White)
	local levels = label("Levels", 0.22, 0.57, 0.75, 0.36, Ui.Money)
	gui.Parent = new
	local function buy()
		Ask:FireServer("level", index)
	end
	local click = Instance.new("ClickDetector")
	click.MaxActivationDistance = 22
	click.MouseClick:Connect(buy)
	click.Parent = new
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "Level"
	prompt.ActionText = "Level up"
	prompt.KeyboardKeyCode = Enum.KeyCode.E
	prompt.HoldDuration = 0.3
	prompt.MaxActivationDistance = 8
	prompt.RequiresLineOfSight = false
	prompt.PromptShown:Connect(function()
		Hud.offer(prompt, "HOLD TO\nLEVEL UP")
	end)
	prompt.PromptHidden:Connect(function()
		Hud.offer(nil)
	end)
	prompt.Triggered:Connect(buy)
	prompt.Parent = new
	new.Parent = slab
	return { part = new, price = cost, levels = levels, prompt = prompt }
end

-- Writes the price on it. Orange if you can pay it, brown if not.
local function price(one: Shown)
	local on = one.board
	if not on then
		return
	end
	local level = one.slab:GetAttribute("Level") :: number? or 1
	local cost = Economy.levelPrice(one.kind, level)
	local state = State.now
	on.price.Text = `${Economy.short(cost)}`
	on.levels.Text = `Level {level} > Level {level + 1}`
	on.prompt.ObjectText = on.levels.Text
	on.part.Color = if state and state.money >= cost then Color3.fromRGB(255, 150, 30) else Color3.fromRGB(150, 104, 66)
end

local function stand(slab: BasePart, kind: string)
	local index = slab:GetAttribute("Index") :: number
	-- Rarer ones are bigger, and all of them fit between the slots
	local order = Brainrots.RarityById[Brainrots.ById[kind].rarity].order
	local rig = Rig.new(Looks.get(kind), slab, Looks.fit(kind, 6.4 + order * 0.45, 9))
	-- They look across the carpet, toward whoever walks in
	local inward = if (slab:GetAttribute("Side") :: number? or 1) > 0 then math.pi / 2 else -math.pi / 2
	local at = slab.CFrame * CFrame.new(0, 0.2, 0) * CFrame.Angles(0, inward, 0)
	shown[slab] = { slab = slab, kind = kind, rig = rig, at = at, seed = index * 1.7 }
	Rig.pose(rig, at, {})
	Rig.ground(rig, at, math.min(6.8, Looks.get(kind).wide * rig.height / Looks.get(kind).height * 0.85))
	tag(kind, slab:GetAttribute("Income") :: number? or 0, rig.height, slab, slab:GetAttribute("Level") :: number?)
	if not Brainrots.ById[kind].best and slab.Parent and slab.Parent.Parent and slab.Parent.Parent:GetAttribute("Owner") == Players.LocalPlayer.UserId then
		shown[slab].board = board(slab, inward)
		price(shown[slab])
	end
end

-- Draws the ones that came near and takes away the ones that are far now
local function look(from: Vector3)
	local near: { { slab: BasePart, far: number } } = {}
	for slab in slabs do
		local far = (slab.Position - from).Magnitude
		if far < REACH and slab:GetAttribute("Kind") then
			table.insert(near, { slab = slab, far = far })
		end
	end
	table.sort(near, function(a, b)
		return a.far < b.far
	end)
	local keep: { [BasePart]: boolean } = {}
	for i = 1, math.min(MOST, #near) do
		keep[near[i].slab] = true
	end
	for slab in table.clone(shown) do
		if not keep[slab] then
			drop(slab)
		end
	end
	local new = 0
	for _, one in near do
		if keep[one.slab] and not shown[one.slab] and new < PER_LOOK then
			new += 1
			stand(one.slab, one.slab:GetAttribute("Kind") :: string)
		end
	end
end

local function draw(slab: BasePart)
	local kind = slab:GetAttribute("Kind") :: string?
	local index = slab:GetAttribute("Index") :: number
	local old = shown[slab]
	if old and old.kind ~= kind then
		drop(slab)
		if kind then
			stand(slab, kind)
		end
	elseif old then -- the same one, but it may earn more now
		local label = slab:FindFirstChild("Tag")
		local income = slab:GetAttribute("Income") :: number? or 0
		if label then
			local lines = label:GetChildren()
			local words = `${Economy.rate(income)}/s`
			local last = lines[#lines] :: TextLabel
			local second = lines[#lines - 1] :: TextLabel
			local name = rank(old.kind, slab:GetAttribute("Level") :: number? or 1)
			if second.Text ~= name then
				second.Text = name
				if old.board then
					Sounds.play("Win", 0.6, 1.2)
				end
			end
			if last.Text ~= words then
				last.Text = words
			end
		end
	end
	if shown[slab] then
		price(shown[slab])
	end
	local pad = slab.Parent and slab.Parent:FindFirstChild(`Pad{index}`) :: BasePart?
	if pad then
		local money = slab:GetAttribute("Money") :: number?
		padWords(pad, if money and money >= 1 then `${Economy.short(money)}` else "")
	end
end

local function lock(slab: BasePart)
	local index, rebirths = slab:GetAttribute("Index") :: number, 0
	while Economy.slots(rebirths) < index do
		rebirths += 1
	end
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromScale(6, 1.6)
	gui.StudsOffsetWorldSpace = Vector3.new(0, 2.4, 0)
	gui.MaxDistance = 60
	local label = Ui.text("Words", `Rebirth {rebirths}`, UDim2.fromScale(0, 0), UDim2.fromScale(1, 1), 20, gui, Ui.Yellow)
	label.TextScaled = true
	gui.Parent = slab
end

local function onSlab(slab: BasePart)
	if string.sub(slab.Name, 1, 4) ~= "Slot" then
		return
	end
	if not slab:GetAttribute("Open") then
		lock(slab)
		return
	end
	local waiting = false
	slab.AttributeChanged:Connect(function()
		if not waiting then -- several change at once, so draw them together
			waiting = true
			task.defer(function()
				waiting = false
				if slab.Parent then
					draw(slab)
				end
			end)
		end
	end)
	slabs[slab] = true
	slab.Destroying:Connect(function()
		slabs[slab] = nil
		drop(slab)
	end)
	draw(slab)
end

-- Words high over your own base that you can see from anywhere
local function mark(base: Instance)
	local sign = base:WaitForChild("Sign", 10) :: BasePart?
	if not sign then
		return
	end
	local gui = Instance.new("BillboardGui")
	gui.Name = "Yours"
	gui.Size = UDim2.fromOffset(150, 34)
	gui.StudsOffsetWorldSpace = Vector3.new(0, 11, 0)
	gui.AlwaysOnTop = true
	gui.LightInfluence = 0
	Ui.text("Words", "YOUR BASE", UDim2.new(), UDim2.fromScale(1, 1), 25, gui, Ui.Yellow)
	gui.Parent = sign
end

local function onBase(base: Instance)
	local owner = base:GetAttribute("Owner")
	if not owner then
		return -- an empty one
	elseif owner == Players.LocalPlayer.UserId then
		task.spawn(mark, base)
	end
	local slots = base:WaitForChild("Slots")
	for _, slab in slots:GetChildren() do
		onSlab(slab :: BasePart)
	end
	slots.ChildAdded:Connect(function(slab)
		onSlab(slab :: BasePart)
	end)
end

function Displays.start()
	State.watch(function()
		for _, one in shown do
			price(one)
		end
	end)
	local bases = Workspace:WaitForChild("Bases")
	bases.ChildAdded:Connect(onBase)
	for _, base in bases:GetChildren() do
		task.spawn(onBase, base)
	end
	-- The shopkeepers
	local map = Workspace:WaitForChild("Map")
	local keepers: { { rig: Rig.Rig, at: CFrame } } = {}
	for i, name in { "SpeedShop", "StrengthShop", "ItemShop", "SellShop" } do
		local spot = map:WaitForChild(name):WaitForChild("Keeper") :: BasePart
		local rig = Rig.new(Looks.racer(({ 1, 9, 5, 3 })[i]), Workspace, 1.35)
		table.insert(keepers, { rig = rig, at = spot.CFrame * CFrame.Angles(0, math.pi, 0) })
	end
	local lookAt = 0
	RunService.PreRender:Connect(function()
		local camera = Workspace.CurrentCamera
		if not camera or Players.LocalPlayer:GetAttribute("Racing") then
			return
		end
		local from, time = camera.CFrame.Position, os.clock()
		if time > lookAt then
			lookAt = time + 0.25
			look(from)
		end
		for _, one in shown do
			local far = (one.at.Position - from).Magnitude
			Rig.outline(one.rig, far)
			if far < MOVING then
				Rig.pose(one.rig, one.at, Acts.pose(one.rig, one.kind, time + one.seed))
			end
		end
		for i, keeper in keepers do
			if (keeper.at.Position - from).Magnitude < 160 then
				local pose = Rig.idle(time * 0.7 + i)
				pose.armR = CFrame.Angles(0, 0, 2.4 + math.sin(time * 6) * 0.3) -- waves at everyone
				Rig.pose(keeper.rig, keeper.at, pose)
			end
		end
	end)
end

return Displays
