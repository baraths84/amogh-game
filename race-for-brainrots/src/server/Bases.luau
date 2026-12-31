--!strict
-- Builds each player's base, puts brainrots on its slots, and makes the pads
-- work: green pads pay out, and the COLLECT ZONE takes in what you won.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Brainrots = require(Shared:WaitForChild("Brainrots"))
local Config = require(Shared:WaitForChild("Config"))
local Economy = require(Shared:WaitForChild("Economy"))
local Plots = require(Shared:WaitForChild("Plots"))
local Skins = require(Shared:WaitForChild("Skins"))
local Storms = require(Shared:WaitForChild("Storms"))
local Sessions = require(script.Parent.Sessions)

local Remotes = ReplicatedStorage:WaitForChild("Remotes")

local function rgb(r: number, g: number, b: number): Color3
	return Color3.fromRGB(r, g, b)
end
-- Roblox writes on the top of a part with the words' heads toward its -X side. Turned
-- like this, they read right for someone walking in.
local READ = CFrame.Angles(0, math.pi / 2, 0)
local GREEN, WHITE, RIM = rgb(64, 226, 84), rgb(255, 255, 255), rgb(78, 84, 100)
local folder = Workspace:FindFirstChild("Bases") or Instance.new("Folder")
folder.Name = "Bases"
folder.Parent = Workspace

local Bases = {}
local models: { [number]: Model } = {}
local owners: { [number]: Player } = {}

local function part(parent: Instance, frame: CFrame, name: string, at: Vector3, size: Vector3, color: Color3, solid: boolean): Part
	local new = Instance.new("Part")
	new.Name = name
	new.Anchored = true
	new.CanCollide = solid
	new.CanTouch = false
	new.Size = size
	new.CFrame = frame * CFrame.new(at.X, at.Y, at.Z)
	new.Color = color
	new.Material = Enum.Material.SmoothPlastic -- flat and clean
	new.TopSurface = Enum.SurfaceType.Smooth
	new.BottomSurface = Enum.SurfaceType.Smooth
	new.CastShadow = false -- a roof's shadow made everything inside grey
	new.Parent = parent
	return new
end

-- Classic studs on every side. Roblox only draws them on Plastic.
local function studs(one: BasePart)
	one.Material = Enum.Material.Plastic
	for _, side in { "TopSurface", "BottomSurface", "LeftSurface", "RightSurface", "FrontSurface", "BackSurface" } do
		(one :: any)[side] = Enum.SurfaceType.Studs
	end
end

-- Gives the walls and the floor what they're made of
local function dress(model: Model, style: Skins.Skin)
	for _, one in model:GetChildren() do
		local made = if one.Name == "Floor" then style.floorMade elseif one.Name == "Pillar" or one.Name == "Roof" or one.Name == "Landing" or one.Name == "Step" then style.wallMade elseif one.Name == "LowWall" or one.Name == "TopWall" or one.Name == "BackWall" then style.trimMade else nil
		if made then
			(one :: BasePart).Material = (Enum.Material :: any)[made]
			if made == "Plastic" then
				studs(one :: BasePart)
			end
		end
	end
end

local function words(on: BasePart, face: Enum.NormalId, text: string, color: Color3): TextLabel
	local gui = Instance.new("SurfaceGui")
	gui.Face = face
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 40
	gui.LightInfluence = 0
	local label = Instance.new("TextLabel")
	label.Name = "Words"
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.FontFace = Font.new("rbxasset://fonts/families/Montserrat.json", Enum.FontWeight.Heavy)
	label.TextScaled = true
	label.TextColor3 = color
	label.Text = text
	local line = Instance.new("UIStroke")
	line.Thickness = 4
	line.Color = rgb(24, 20, 30)
	line.Parent = label
	label.Parent = gui
	gui.Parent = on
	return label
end

-- Invisible attachment point for the owner's local YOUR BASE waypoint.
local function waypoint(model: Model, frame: CFrame)
	local sign = part(model, frame, "Sign", Vector3.new(0, Plots.FloorTop + 5.4, -Plots.Depth / 2), Vector3.one, WHITE, false)
	sign.Transparency = 1
	sign.CanQuery = false
end

local function buildFloor(model: Model, frame: CFrame, floor: number, floors: number, style: Skins.Skin)
	local wide, deep, tall = Plots.Width, Plots.Depth, Plots.FloorHeight
	local top = Plots.FloorTop + (floor - 1) * tall
	local w, d = wide / 2 - 0.6, deep / 2 - 0.6
	local postColor = if style.id=="classic" then rgb(26,115,170) else style.wall
	local railColor = if style.id=="classic" then rgb(37,221,238) else style.trim
	local bulbs = {rgb(255,55,65),rgb(255,222,64),rgb(42,248,140),rgb(120,195,255)}
	local count = 0
	local function ornament(at:Vector3,size:Vector3,color:Color3,glow:boolean)
		local ball = part(model,frame,"Bauble",at,size,color,false)
		ball.Shape = Enum.PartType.Ball
		ball.CanQuery = false
		ball.Material = if glow then Enum.Material.Neon else Enum.Material.SmoothPlastic
	end
	for _,side in {-1,1} do
		local root = Vector3.new(side*(w-2.2),0,d-2.6)
		part(model,frame,"Trunk",root+Vector3.new(0,1,0),Vector3.new(1,2,1),rgb(102,60,35),false)
		for k=0,3 do
			local r = 4.8-k*.91
			local at = root+Vector3.new(0,2+k*1.3,0)
			local layer = part(model,frame,"Fir",at,Vector3.new(r,1.65,r),rgb(13,106+k*10,79),false)
			layer.CFrame *= CFrame.Angles(0,k*.39,0)
			local snow = part(model,frame,"Snow",at+Vector3.new(0,.83,0),Vector3.new(r+.04,.22,r+.04),WHITE,false)
			snow.CFrame *= CFrame.Angles(0,k*.39,0)
			for j=0,3 do
				local a = j*math.pi/2+k*.39
				ornament(at+Vector3.new(math.sin(a),0,math.cos(a))*r*.53,Vector3.one*.58,bulbs[1+(j+k)%4],true)
			end
		end
		ornament(root+Vector3.new(0,7.3,0),Vector3.one*1.25,bulbs[2],true)
	end
	local function timber(name: string, at: Vector3, size: Vector3, color: Color3)
		local beam = part(model, frame, name, at, size, color, true)
		beam.Material = if style.id=="stealth" then Enum.Material.Metal else Enum.Material.Wood
		if name=="FencePost" then
			count += 1
			local cap = at+Vector3.new(0,size.Y/2+.09,0)
			part(model,frame,"Snow",cap,Vector3.new(1.1,.25,1.1),WHITE,false)
			ornament(cap+Vector3.new(0,.4,0),Vector3.one*.66,bulbs[(count-1)%4+1],true)
		elseif at.Y>3 then
			part(model,frame,"Snow",at+Vector3.new(0,.27,0),size*Vector3.new(1,.36,1),WHITE,false)
		end
	end
	local function run(sideways: boolean, fixed: number, first: number, last: number)
		local function point(v: number, y: number): Vector3
			return if sideways then Vector3.new(v, top + y, fixed) else Vector3.new(fixed, top + y, v)
		end
		local length = last - first
		local bays = math.ceil(length / 8)
		for i = 0, bays do
			local v = first + length * i / bays
			if not sideways or math.abs(v) < w - 0.01 then
				local h, width = 3.9, 0.85
				timber("FencePost", point(v, h / 2), Vector3.new(width, h, width), postColor)
			end
		end
		local size = if sideways then Vector3.new(length, 0.48, 0.34) else Vector3.new(0.34, 0.48, length)
		for _, y in { 0.8, 2, 3.2 } do
			timber("FenceRail", point((first + last) / 2, y), size, railColor)
		end
	end
	run(false, w, -d, d)
	run(true, d, -w, w)
	if floor == 1 then
		run(false, -w, -d, d)
		run(true, -d, -w, -6)
		run(true, -d, 6, w)
	end
end

function Bases.expand(session: Sessions.Session, level: number)
	local data,player=session.data,session.player
	if session.race or data.baseLevel~=level then return end
	local cost=Config.BasePrices[level+1]
	if not cost then return end
	local slots=Economy.slots(level)
		if not Sessions.pay(session, cost) then
			Sessions.note(player, `Need ${Economy.short(cost-data.money)} more`, "bad")
			return
		end
		data.baseLevel += 1
		local best = nil
		for _, item in data.items do
			if not item.slot and (not best or Sessions.earns(session,item.kind,item.level) > Sessions.earns(session,best.kind,best.level)) then best = item end
		end
		if best then best.slot = Sessions.freeSlot(session) end
		Bases.build(session)
		Sessions.note(player, `Base upgraded! {slots+1} capacity`, "good")
end

local function upgradeSign(model: Model, frame: CFrame, session: Sessions.Session)
	local data = session.data
	local level = data.baseLevel
	local cost = Config.BasePrices[level + 1]
	local x, z = 14, -Plots.Depth/2 - 1.1
	local post = part(model, frame, "UpgradePost", Vector3.new(x, 1.6, z), Vector3.new(0.63, 3.2, 0.62), rgb(87,47,25), false)
	post.Material = Enum.Material.Wood
	local board = part(model, frame, "UpgradeBase", Vector3.new(x, 4, z), Vector3.new(9.6,3.6,0.55), rgb(19,25,44), false)
	local slots = Economy.slots(level)
	for _,face in {Enum.NormalId.Front,Enum.NormalId.Back} do
		local title = words(board,face,"Upgrade Pen",WHITE)
		title.Size = UDim2.fromScale(.94,.28)
		title.Position = UDim2.fromScale(.03,.04)
		local lv = title:Clone()
		lv.Text = if cost then `Level {slots} > Level {slots+1}` else `Level {slots} • MAX`
		lv.TextColor3 = rgb(116,255,55)
		lv.Position,lv.Size = UDim2.fromScale(.05,.34),UDim2.fromScale(.9,.23)
		lv.Parent = title.Parent
		local price = title:Clone()
		price.Position,price.Size = UDim2.fromScale(.07,.61),UDim2.fromScale(.86,.32)
		price.BackgroundTransparency = 0
		price.BackgroundColor3 = if cost then rgb(223,27,41) else rgb(14,154,80)
		price.Text = if cost then `+1    ${Economy.short(cost)}` else "MAX"
		price.Parent = title.Parent
	end
	if not cost then return end
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "Expand"
	prompt.ObjectText = `Base • {slots} equipped max`
	prompt.ActionText = `+1 Capacity   ${Economy.short(cost)}`
	prompt.HoldDuration = 0.65
	prompt.UIOffset = Vector2.new(0,85)
	prompt.MaxActivationDistance = 9
	prompt.RequiresLineOfSight = false
	prompt.Triggered:Connect(function(player)
		if player ~= session.player or Sessions.all[player] ~= session or models[session.plot] ~= model or session.race or data.baseLevel ~= level then return end
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		if not root or not root:IsA("BasePart") or (root.Position-board.Position).Magnitude > 13 then return end
		Bases.expand(session,level)
	end)
	prompt.Parent = board
end

function Bases.build(session: Sessions.Session)
	local data = session.data
	local look = `{data.skin}/{data.baseLevel}`
	if session.built == look then
		return
	end
	local old = models[session.plot]
	local style = Skins.ById[data.skin]
	local frame = Plots.place(session.plot)
	local model = Instance.new("Model")
	model.Name = `Base{session.plot}`
	model:SetAttribute("Owner", session.player.UserId)
	session.player:SetAttribute("Plot", session.plot)
	buildFloor(model, frame, 1, 1, style)
	upgradeSign(model, frame, session)
	dress(model, style)
	-- The green mat in front
	part(model, frame, "CollectRim", Vector3.new(0, 0.12, Plots.CollectZone.Z), Vector3.new(17, 0.24, 11.6), WHITE, false)
	local mat = part(model, frame, "CollectMat", Vector3.new(0, 0.2, Plots.CollectZone.Z), Vector3.new(10.2, 0.3, 15.6), GREEN, false)
	mat.CFrame *= READ
	words(mat, Enum.NormalId.Top, "HOME", WHITE)
	waypoint(model, frame)
	local warp = part(model,frame,"ValleyShortcut",Vector3.new(0,.12,-46),Vector3.new(6,.24,13),rgb(18,120,230),false)
	warp.CFrame *= READ
	words(warp,Enum.NormalId.Top,"HUSS VALLEY ➜",WHITE)
	for _,side in {-1,1} do
		part(model,frame,"FastLane",Vector3.new(side*6.55,.15,-46),Vector3.new(.22,.23,6),rgb(72,251,255),false).Material = Enum.Material.Neon
	end
	-- These invisible anchors replicate only the equipped roster.
	local roster = Instance.new("Folder")
	roster.Name, roster.Parent = "Slots", model
	local most = Economy.slots(data.baseLevel)
	for index = 1, most do
		local point = part(roster,frame,`Slot{index}`,Vector3.new(0,1,0),Vector3.one,WHITE,false)
		point.Transparency, point.CanQuery = 1,false
		point:SetAttribute("Open",true)
		point:SetAttribute("Index",index)
		point:SetAttribute("Capacity",most)
	end
	models[session.plot] = model
	Bases.show(session)
	model.Parent = folder
	session.built = look
	if old then
		old:Destroy()
	end
end

-- A base nobody lives in yet, so the row is never bare
function Bases.empty(plot: number)
	local style, frame = Skins.ById.classic, Plots.place(plot)
	local model = Instance.new("Model")
	model.Name = `Base{plot}`
	buildFloor(model, frame, 1, 1, style)
	models[plot] = model
	model.Parent = folder
end

function Bases.start()
	for plot = 1, Plots.Count do
		if not models[plot] then
			Bases.empty(plot)
		end
	end
end

-- Writes what stands on each slot, for every screen to draw
-- Low nest pads on the carpet, separate from the earning slots.
local function nests(model: Model, session: Sessions.Session)
	local group = model:FindFirstChild("Incubating")
	if not group then
		group = Instance.new("Folder")
		group.Name = "Incubating"
		group.Parent = model
	end
	local pending = session.data.incubating
	local frame = Plots.place(session.plot)
	-- Cycle larger batches so every timer stays readable even with a full base.
	local pages = math.max(1, math.ceil(#pending/14))
	local page = math.floor(Workspace:GetServerTimeNow()/9) % pages
	local offset = page * 14
	local size, step = 4.15, 6.6
	local keep: {[string]: boolean} = {}
	for i = 1, math.min(14, #pending - offset) do
		local egg = pending[i + offset]
		local key = "Nest" .. tostring(egg.id)
		keep[key] = true
		local pad = group:FindFirstChild(key) :: Part?
		local row = math.floor((i - 1) / 2)
		local x = if i % 2 == 1 then -2.55 else 2.55
		local z = -20 + row * step
		if not pad then
			pad = part(group, frame, key, Vector3.new(x, 1.26, z), Vector3.new(0.18,size,size), rgb(59,43,78), false)
			pad.Shape = Enum.PartType.Cylinder
			pad.CanQuery = false
			pad:SetAttribute("Ready", egg.ready)
			pad:SetAttribute("Species", egg.kind)
		end
		pad.Size = Vector3.new(0.18,size,size)
		pad.CFrame = frame * CFrame.new(x, Plots.FloorTop + 0.26, z) * CFrame.Angles(0,0,math.pi/2)
		pad:SetAttribute("Locked",egg.locked==true)
		pad:SetAttribute("Diameter", size)
		pad:SetAttribute("Page", if pages > 1 then `{page+1}/{pages}` else "")
	end
	for _, old in group:GetChildren() do
		if not keep[old.Name] then old:Destroy() end
	end
end

function Bases.hatch(session: Sessions.Session, id: number)
	if session.race then return end
	local data = session.data
	local batch = {}
	local slot = nil
	local now = Workspace:GetServerTimeNow()
	local room = Economy.room(data.rebirths) - #data.items
	local keep = {}
	local full = false
	for _,egg in data.incubating do
		if (id==0 or id==egg.id) and now>=egg.ready and not egg.locked then
			if room>0 then
				room -= 1
				table.insert(batch,egg.kind)
				continue
			end
			full = true
		end
		table.insert(keep,egg)
	end
	if full then Sessions.note(session.player,"Storage full. Extra eggs kept.","bad") end
	if #batch==0 then return end
	data.incubating = keep
	local new = data.found[Storms.split(batch[1])] == nil -- the first one of its kind gets the whole screen
	for _,kind in batch do
		local item = Sessions.give(session,kind)
		slot = if item then item.slot else nil
	end
	session.dirty = true
	Bases.show(session)
	if #batch==1 then
		Remotes.Race:FireClient(session.player,"eggReady",batch[1],slot,true,new)
	else
		Remotes.Race:FireClient(session.player,"grown",batch)
	end
end

function Bases.show(session: Sessions.Session)
	local model = models[session.plot]
	local slots = model and model:FindFirstChild("Slots")
	if not slots then
		return
	end
	nests(model :: Model, session)
	local used = Sessions.bySlot(session)
	local bonus = Sessions.bonus(session)
	for index = 1, Economy.slots(session.data.baseLevel) do
		local slab = slots:FindFirstChild(`Slot{index}`)
		if slab then
			local item = used[index]
			slab:SetAttribute("Kind", if item then item.kind else nil)
			slab:SetAttribute("Money", if item then math.floor(item.cash) else nil)
			slab:SetAttribute("Income", if item then Sessions.earns(session, item.kind, item.level) * bonus else nil)
			slab:SetAttribute("Level", if item then item.level else nil)
		end
	end
end

-- Gives a player the first empty base
function Bases.claim(player: Player): number
	local index = 1
	while owners[index] do
		index += 1
	end
	if index>Plots.Count then return 0 end
	owners[index] = player
	return index
end

function Bases.release(session: Sessions.Session)
	owners[session.plot] = nil
	local model = models[session.plot]
	models[session.plot] = nil
	if model then
		model:Destroy()
	end
	if session.plot <= Plots.Count then
		Bases.empty(session.plot)
	end
end

-- On someone's COLLECT ZONE, looking into their base. This is where they spawn.
function Bases.home(plot: number): CFrame
	local frame = Plots.place(plot)
	local at = frame * CFrame.new(Plots.CollectZone + Vector3.new(0, 3.8, 0))
	return CFrame.lookAt(at.Position, (frame * CFrame.new(0, 3.8, 0)).Position)
end

-- Just inside, looking at where the big egg comes down
function Bases.inside(plot: number): CFrame
	local frame = Plots.place(plot)
	return CFrame.lookAt((frame * CFrame.new(0, 4.8, -12)).Position, (frame * CFrame.new(0, 4.8, 0)).Position)
end

-- Just outside someone's COLLECT ZONE, looking at their base
function Bases.front(plot: number): CFrame
	local frame = Plots.place(plot)
	local at = frame * CFrame.new(0, 3.5, Plots.CollectZone.Z - 20)
	return CFrame.lookAt(at.Position, (frame * CFrame.new(0, 3.5, 0)).Position)
end

-- Settle old pad balances once, then pay directly to the owner.
function Bases.grow(session: Sessions.Session, seconds: number, plain: boolean?)
	local total = Sessions.income(session,plain) * seconds
	for _, item in session.data.items do
		if item.cash > 0 then
			total += item.cash
			item.cash = 0
		end
	end
	if total > 0 then Sessions.earn(session,total) end
end

-- Checks what a player is standing on. at is where their feet are.
function Bases.shortcut(session:Sessions.Session, at:Vector3):boolean
	local p = Plots.place(session.plot):PointToObjectSpace(at)
	return math.abs(p.X)<6.5 and math.abs(p.Z+46)<3.1 and p.Y>0 and p.Y<7 and #session.data.holding==0 and session.data.egg~=1
end

function Bases.placeEgg(session: Sessions.Session,index:any,count:any)
	local data=session.data
	if session.race or data.egg==1 or count~=#data.holding then return end
	if type(index)~="number" or index%1~=0 or not data.holding[index] then return end
	local char=session.player.Character
	local root=char and char:FindFirstChild("HumanoidRootPart")
	if not root or not root:IsA("BasePart") then return end
	local pos=Plots.place(session.plot):PointToObjectSpace(root.Position)
	if math.abs(pos.X)>=Plots.Width/2 or math.abs(pos.Z)>=Plots.Depth/2 or pos.Y<0 or pos.Y>11 then return end
	local timed=Sessions.deposit(session,index)
	Bases.show(session)
	Remotes.Race:FireClient(session.player,"home",timed)
end

return Bases

