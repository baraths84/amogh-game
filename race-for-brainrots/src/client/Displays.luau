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
local Rig = require(script.Parent.Rig)
local Ui = require(script.Parent.Ui)

local MOVING = 90 -- studs. Farther ones stand still, which costs nothing
-- Bases can get very tall, so only the brainrots nearest to you are drawn
local phone = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
local MOST, REACH = if phone then 30 else 80, if phone then 110 else 220
local PER_LOOK = 8 -- new ones at a time, so nothing stutters

type Shown = { slab: BasePart, kind: string, rig: Rig.Rig, at: CFrame, seed: number }

local Displays = {}
local shown: { [BasePart]: Shown } = {}
local slabs: { [BasePart]: boolean } = {} -- every open slot in every base

local function tag(kind: string, income: number, height: number, parent: BasePart): BillboardGui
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
	line(one.name, 0.02, 0.34, Ui.White)
	line(one.rarity, 0.36, 0.29, Brainrots.RarityById[one.rarity].color)
	line(`${Economy.short(income)}/s`, 0.66, 0.31, Ui.Money)
	gui.Parent = parent
	return gui
end
Displays.tag = tag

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
		shown[slab] = nil
		local label = slab:FindFirstChild("Tag")
		if label then
			label:Destroy()
		end
	end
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
	tag(kind, slab:GetAttribute("Income") :: number? or 0, rig.height, slab)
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
			local words = `${Economy.short(income)}/s`
			local last = lines[#lines] :: TextLabel
			if last.Text ~= words then
				last.Text = words
			end
		end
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
	if owner ~= Players.LocalPlayer.UserId then
		local button = base:WaitForChild("UpgradeButton", 10)
		local prompt = button and button:WaitForChild("Prompt", 10) :: ProximityPrompt?
		if prompt then
			prompt.Enabled = false -- only the owner sees it
		end
	end
end

function Displays.start()
	local bases = Workspace:WaitForChild("Bases")
	bases.ChildAdded:Connect(onBase)
	for _, base in bases:GetChildren() do
		task.spawn(onBase, base)
	end
	-- The shopkeepers
	local map = Workspace:WaitForChild("Map")
	local keepers: { { rig: Rig.Rig, at: CFrame } } = {}
	for i, name in { "SpeedShop", "StrengthShop" } do
		local spot = map:WaitForChild(name):WaitForChild("Keeper") :: BasePart
		local rig = Rig.new(Looks.racer(if i == 1 then 1 else 9), Workspace, 1.35)
		table.insert(keepers, { rig = rig, at = CFrame.new(spot.Position) * CFrame.Angles(0, math.pi, 0) })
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
				Rig.pose(one.rig, one.at, Rig.idle(time + one.seed))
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
