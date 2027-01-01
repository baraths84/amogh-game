--!strict
-- Draws the brainrots standing in everybody's base, their names, and the money
-- on the green pads.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Brainrots = require(Shared:WaitForChild("Brainrots"))
local Plots = require(Shared:WaitForChild("Plots"))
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

type Shown = { slab: BasePart, kind: string, rig: Rig.Rig, at: CFrame, seed: number, index: number, capacity: number, flying: boolean }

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
function Displays.eggTag(height: number, parent: BasePart, rarity: string, timed: boolean?): BillboardGui
	local fantastic, secret = rarity == "Fantastic", rarity == "Secret"
	local title = if fantastic then "Fantastic Mystery Egg" elseif secret then "Secret Mystery Egg" else "Mystery Egg"
	local color = if fantastic then Color3.fromRGB(255,209,48) elseif secret then Color3.fromRGB(221,239,255) else Ui.Yellow
	local gui = Instance.new("BillboardGui")
	gui.Name = "Mystery"
	gui.Size = if timed then UDim2.fromScale(4.7,1.75) else UDim2.fromScale(if fantastic or secret then 13 else 7,1.45)
	gui.StudsOffsetWorldSpace = Vector3.new(0, height + 1.35, 0)
	gui.LightInfluence = 0
	local label = Ui.text("Title", title, UDim2.new(), UDim2.fromScale(1, if timed then 0.5 else 1), 20, gui, color)
	label.TextScaled = true
	if fantastic then
		local at = Instance.new("Attachment")
		at.Position = Vector3.new(0, height * 0.5, 0)
		at.Parent = parent
		local light = Instance.new("PointLight")
		light.Brightness, light.Range, light.Color = 1.1, height * 1.6, color
		light.Parent = at
		local dust = Instance.new("ParticleEmitter")
		dust.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		dust.Color = ColorSequence.new(Color3.fromRGB(255,249,160), Color3.fromRGB(255,163,10))
		dust.LightEmission = 1
		dust.Lifetime = NumberRange.new(0.65,1.15)
		dust.Rate = if timed then 18 else 34
		dust.Speed = NumberRange.new(height * 0.38, height * 0.78)
		dust.SpreadAngle = Vector2.new(180,180)
		dust.RotSpeed = NumberRange.new(-95,95)
		dust.Size = NumberSequence.new({NumberSequenceKeypoint.new(0,0),NumberSequenceKeypoint.new(0.6,height*0.24),NumberSequenceKeypoint.new(1,0)})
		dust.Parent = at
	end
	gui.Parent = parent
	return gui
end

function Displays.trackTag(rig:Rig.Rig,rarity:string,carried:number):TextLabel
	local gui=Displays.eggTag(rig.height,rig.spot,rarity)
	gui.Size=UDim2.fromScale(if rarity=="Fantastic" or rarity=="Secret" then 12 else 8,2.55)
	gui.MaxDistance=55
	gui.StudsOffsetWorldSpace=Vector3.new(0,rig.height+1.7,0)
	local title=gui:FindFirstChild("Title") :: TextLabel
	title.Size=UDim2.fromScale(1,.54)
	local text=""
	local clock=Ui.text("DespawnTime",text,UDim2.fromScale(0,.54),UDim2.fromScale(1,.46),21,gui,Ui.White)
	clock.TextScaled=true
	return clock
end

-- A nest stays visible until the server awards its brainrot.
local function watchNests(bases: Instance)
	type Nest = { rig: Rig.Rig, clock: TextLabel, size: number, last: Vector3? }
	local active: {[BasePart]: Nest} = {}
	local function refresh()
		local now = Workspace:GetServerTimeNow()
		for pad, entry in active do
			if not pad:IsDescendantOf(bases) or pad:GetAttribute("Diameter") ~= entry.size then
				Rig.remove(entry.rig)
				active[pad] = nil
			end
		end
		for _, base in bases:GetChildren() do
			local group = base:FindFirstChild("Incubating")
			if not group then continue end
			for _, pad in group:GetChildren() do
				if not pad:IsA("BasePart") then continue end
				local kind, size, ready = pad:GetAttribute("Species"), pad:GetAttribute("Diameter"), pad:GetAttribute("Ready")
				if not kind or not size or not ready then continue end
				local entry = active[pad]
				if not entry then
					local shell = Looks.eggKey(kind)
					local rig = Rig.new(Looks.get(shell), pad, Looks.fit(shell, size, size * 0.95))
					local gui = Displays.eggTag(rig.height, rig.spot, Brainrots.ById[kind].rarity, true)
					gui.MaxDistance = 84
					gui.AlwaysOnTop = true
					gui.Size = UDim2.fromScale(4.8,2.1)
					gui.StudsOffsetWorldSpace = Vector3.new(0,rig.height+1.65,0)
					local clock = Ui.text("Countdown", "", UDim2.fromScale(0,0.5), UDim2.fromScale(1,0.5), 20, gui, Ui.White)
					clock.TextScaled = true
					entry = {rig = rig, clock = clock, size = size, last = nil}
					active[pad] = entry
				end
				local left = math.max(0, math.ceil(ready - now))
				entry.clock.Text = if left > 0 then (if left >= 3600 then string.format("%d:%02d:%02d", math.floor(left/3600), math.floor(left/60)%60, left%60) else string.format("%d:%02d", math.floor(left/60), left%60)) elseif pad:GetAttribute("Locked") then "Locked" else "Ready!"
				entry.clock.TextColor3 = if left>0 then Ui.White elseif pad:GetAttribute("Locked") then Ui.Yellow else Ui.Money
				local page = pad:GetAttribute("Page")
				if page and page ~= "" then entry.clock.Text ..= "  ·  " .. page end
				if entry.last ~= pad.Position then
					entry.last = pad.Position
					Rig.pose(entry.rig, CFrame.new(pad.Position + Vector3.new(0,0.09,0)), {})
				end
			end
		end
	end
	task.spawn(function()
		while bases.Parent do
			refresh()
			task.wait(0.25)
		end
	end)
end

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

local function walk(one: Shown, now: number)
	local route = one.at * Plots.roam(one.index, one.capacity, now)
	local phase = now * 4.5 + one.seed
	local pose = Rig.idle(phase * 0.55)
	if one.flying then
		route *= CFrame.new(0,1.35+0.44*math.sin(phase*0.54),0)
		pose.armL = CFrame.Angles(0,0,-0.6-math.sin(phase*1.5)*0.55)
		pose.armR = CFrame.Angles(0,0,0.6+math.sin(phase*1.5)*0.55)
	else
		for joint, turn in Rig.run(phase,0.52) do pose[joint] = turn end
	end
	Rig.pose(one.rig,route,pose)
end

local function stand(slab: BasePart, kind: string)
	local index = slab:GetAttribute("Index") :: number
	local order = Brainrots.RarityById[Brainrots.ById[kind].rarity].order
	local rig = Rig.new(Looks.get(kind), slab, Looks.fit(kind,4.6+order*0.31,6.1))
	local plain = Storms.split(kind)
	local fly = ({bee=true,phoenix=true,ghost=true,owl=true,parrot=true,crow=true,ufo=true,dragon=true,eggphoenix=true,eggriffin=true,balloon=true,cloud=true}) :: {[string]:boolean}
	local one: Shown = {slab=slab, kind=kind, rig=rig, at=CFrame.new(slab.Position.X,0,slab.Position.Z), seed=index*1.7, index=index, capacity=slab:GetAttribute("Capacity") :: number, flying=fly[plain]==true}
	shown[slab] = one
	walk(one,Workspace:GetServerTimeNow())
	local gui = tag(kind,slab:GetAttribute("Income") or 0,rig.height,rig.spot,slab:GetAttribute("Level"))
	gui.Size = UDim2.fromScale(5.4,2.25)
	gui.MaxDistance = 32
end

-- Draws the ones that came near and takes away the ones that are far now
local function look(from: Vector3)
	local calm = not Hud.quieted() -- big words on the screen already say who it is
	for _, one in shown do
		local gui = one.rig.spot:FindFirstChild("Tag") :: BillboardGui?
		if gui and gui.Enabled ~= calm then
			gui.Enabled = calm
		end
	end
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
	local old = shown[slab]
	if not old then return end
	local kind = slab:GetAttribute("Kind")
	if old.kind ~= kind then
		drop(slab)
		if kind then stand(slab,kind) end
		return
	end
	local gui = old.rig.spot:FindFirstChild("Tag")
	if gui then
		local lines = gui:GetChildren()
		local level = lines[2] :: TextLabel
		local pay = lines[3] :: TextLabel
		level.Text = rank(old.kind, slab:GetAttribute("Level") or 1)
		pay.Text = `${Economy.rate(slab:GetAttribute("Income") or 0)}/s`
	end
end

local function onSlab(slab: BasePart)
	if string.sub(slab.Name, 1, 4) ~= "Slot" then
		return
	end
	if not slab:GetAttribute("Open") then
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
	if owner ~= Players.LocalPlayer.UserId then
		local board = base:FindFirstChild("UpgradeBase")
		local prompt = board and board:FindFirstChild("Expand")
		if prompt and prompt:IsA("ProximityPrompt") then prompt.Enabled = false end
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
	local bases = Workspace:WaitForChild("Bases")
	watchNests(bases)
	bases.ChildAdded:Connect(onBase)
	for _, base in bases:GetChildren() do
		task.spawn(onBase, base)
	end
	-- The shopkeepers
	local map = Workspace:WaitForChild("Map")
	local keepers: { { rig: Rig.Rig, at: CFrame } } = {}
	for i, name in { "ItemShop", "SellShop", "Upgrades" } do
		local spot = map:WaitForChild(name):WaitForChild("Keeper") :: BasePart
		local rig = Rig.new(Looks.racer(({ 5, 3, 1 })[i]), Workspace, 1.35)
		table.insert(keepers, { rig = rig, at = spot.CFrame * CFrame.Angles(0, math.pi, 0) })
	end
	-- The upgrade stand is right at the start of the track, where the Husatron comes by. While you
	-- race it's gone, only on your screen.
	task.spawn(function()
		local player, stand = Players.LocalPlayer, map:WaitForChild("Upgrades")
		local away = false
		local homes: { [BasePart]: CFrame } = {}
		local function set()
			local racing = player:GetAttribute("Racing") == true
			if racing ~= away then
				away = racing
				for _, part in stand:GetDescendants() do
					if part:IsA("BasePart") then
						homes[part] = homes[part] or part.CFrame
						part.CFrame = homes[part] + Vector3.new(if racing then 4000 else 0, 0, 0)
					end
				end
				keepers[3].rig.folder.Parent = if racing then nil else Workspace
			end
		end
		player:GetAttributeChangedSignal("Racing"):Connect(set)
		set()
	end)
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
			if far < MOVING and Rig.due(one.rig, one.at.Position) then
				walk(one,Workspace:GetServerTimeNow())
			end
		end
		for i, keeper in keepers do
			if (keeper.at.Position - from).Magnitude < 160 and Rig.due(keeper.rig, keeper.at.Position) then
				local pose = Rig.idle(time * 0.7 + i)
				pose.armR = CFrame.Angles(0, 0, 2.4 + math.sin(time * 6) * 0.3) -- waves at everyone
				Rig.pose(keeper.rig, keeper.at, pose)
			end
		end
	end)
end

return Displays
