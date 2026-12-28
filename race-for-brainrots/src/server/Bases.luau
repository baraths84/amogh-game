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
local Sessions = require(script.Parent.Sessions)

local Remotes = ReplicatedStorage:WaitForChild("Remotes")

local function rgb(r: number, g: number, b: number): Color3
	return Color3.fromRGB(r, g, b)
end
-- Roblox writes on the top of a part with the words' heads toward its -X side. Turned
-- like this, they read right for someone walking in.
local READ = CFrame.Angles(0, math.pi / 2, 0)
local GREEN, WHITE = rgb(64, 226, 84), rgb(255, 255, 255)
-- wall, floor, trim, carpet, sign
local STYLES = {
	{ wall = rgb(132, 138, 154), floor = rgb(166, 170, 184), trim = rgb(44, 58, 78), carpet = rgb(236, 58, 48), sign = rgb(214, 150, 98) },
	{ wall = rgb(188, 92, 66), floor = rgb(236, 208, 170), trim = rgb(255, 246, 230), carpet = rgb(40, 120, 226), sign = rgb(255, 214, 120) },
	{ wall = rgb(255, 146, 198), floor = rgb(255, 230, 242), trim = rgb(120, 220, 255), carpet = rgb(170, 92, 240), sign = rgb(255, 255, 255) },
	{ wall = rgb(250, 194, 46), floor = rgb(255, 240, 186), trim = rgb(255, 255, 255), carpet = rgb(196, 30, 46), sign = rgb(255, 224, 110) },
	{ wall = rgb(66, 48, 150), floor = rgb(116, 98, 214), trim = rgb(110, 240, 255), carpet = rgb(255, 86, 206), sign = rgb(150, 122, 255) },
}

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
	new.Material = Enum.Material.Plastic
	new.TopSurface = Enum.SurfaceType.Studs
	new.BottomSurface = Enum.SurfaceType.Smooth
	new.CastShadow = size.Y > 3 or size.X > 20
	new.Parent = parent
	return new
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
	label.FontFace = Font.new("rbxasset://fonts/families/FredokaOne.json")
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

-- One storey: floor, corner posts, low walls, windows, slots and pads
local function buildFloor(model: Model, frame: CFrame, floor: number, floors: number, style: any)
	local wide, deep, tall = Plots.Width, Plots.Depth, Plots.FloorHeight
	local top = Plots.FloorTop + (floor - 1) * tall
	part(model, frame, "Floor", Vector3.new(0, top - 0.5, 0), Vector3.new(wide, 1, deep), style.floor, true)
	for _, x in { -1, 1 } do
		for _, z in { -1, 1 } do
			part(model, frame, "Pillar", Vector3.new(x * (wide / 2 - 1.2), top + (tall - 1) / 2, z * (deep / 2 - 1.2)), Vector3.new(2.4, tall - 1, 2.4), style.wall, true)
		end
		-- The wall by the stairs has a gap for the door
		local doorZ = if x < 0 and floor >= 2 then Plots.door(floor) else nil
		local spans = { { -deep / 2 + 2.4, deep / 2 - 2.4 } }
		if doorZ then
			spans = { { -deep / 2 + 2.4, doorZ - 3.5 }, { doorZ + 3.5, deep / 2 - 2.4 } }
		end
		for _, span in spans do
			local long, middle = span[2] - span[1], (span[1] + span[2]) / 2
			part(model, frame, "LowWall", Vector3.new(x * (wide / 2 - 0.6), top + 1.5, middle), Vector3.new(1.2, 3, long), style.trim, true)
			local glass = part(model, frame, "Window", Vector3.new(x * (wide / 2 - 0.6), top + 7, middle), Vector3.new(0.4, 8, long), rgb(200, 236, 255), true)
			glass.Material = Enum.Material.Glass
			glass.Transparency = 0.7
			glass.CastShadow = false
		end
		part(model, frame, "TopWall", Vector3.new(x * (wide / 2 - 0.6), top + tall - 2, 0), Vector3.new(1.2, 2, deep - 4.8), style.trim, true)
	end
	part(model, frame, "BackWall", Vector3.new(0, top + (tall - 1) / 2, deep / 2 - 0.6), Vector3.new(wide - 4.8, tall - 1, 1.2), style.trim, true)
	if floor > 1 then
		part(model, frame, "Rail", Vector3.new(0, top + 1.2, -deep / 2 + 0.6), Vector3.new(wide - 4.8, 2.4, 1), style.wall, true)
	else
		part(model, frame, "Carpet", Vector3.new(0, top + 0.08, 0), Vector3.new(10, 0.16, deep), style.carpet, false)
	end
	if floor == floors then
		part(model, frame, "Roof", Vector3.new(0, top + tall - 0.5, 0), Vector3.new(wide + 4, 1.4, deep + 4), style.wall, true)
	end
end

-- Stairs up the outside to this floor's door, with a landing. From floor 4 on they go
-- back and forth in two lanes, so nobody bumps into the stairs above.
local function buildStairs(model: Model, frame: CFrame, floor: number, floors: number, style: any)
	local from = Plots.FloorTop + (floor - 2) * Plots.FloorHeight
	local x = -Plots.Width / 2 - 3.6
	local outer = x - 7.2
	local landing = Plots.door(floor)
	local startZ, endZ = -36, -14
	if floor > 2 then
		startZ, endZ = if floor % 2 == 1 then -6 else 12, if floor % 2 == 1 then 12 else -6
	end
	local lane = if floor > 2 and floor % 2 == 0 then outer else x
	-- Wide enough for both lanes where someone changes from one to the other
	local both = floor > 2 and (floor % 2 == 0 or floor < floors)
	local landingX, landingWide, edge = if both then (x + outer) / 2 else x, if both then 14.4 else 7.2, if both then outer else x
	local steps = 14
	for step = 1, steps do
		local z = startZ + (endZ - startZ) * (step - 0.5) / steps
		local height = Plots.FloorHeight * step / steps
		part(model, frame, "Step", Vector3.new(lane, from + height - 0.5, z), Vector3.new(7, 1, math.abs(endZ - startZ) / steps + 0.6), style.wall, true)
	end
	part(model, frame, "Landing", Vector3.new(landingX, from + Plots.FloorHeight - 0.5, landing), Vector3.new(landingWide, 1, 8.4), style.wall, true)
	part(model, frame, "StairRail", Vector3.new(edge - 3.4, from + Plots.FloorHeight + 1.4, landing), Vector3.new(0.4, 2.8, 8.4), style.trim, true)
	part(model, frame, "StairPost", Vector3.new(edge - 2.6, (from + Plots.FloorHeight) / 2, landing + 3), Vector3.new(1.4, from + Plots.FloorHeight - 1, 1.4), style.wall, true)
end

function Bases.build(session: Sessions.Session)
	local data = session.data
	local look = `{data.tier}/{data.rebirths}`
	if session.built == look then
		return
	end
	local old = models[session.plot]
	local style = STYLES[data.tier]
	local frame = Plots.place(session.plot)
	local model = Instance.new("Model")
	model.Name = `Base{session.plot}`
	model:SetAttribute("Owner", session.player.UserId)
	local open = Economy.floors(data.rebirths)
	for floor = 1, #open do
		buildFloor(model, frame, floor, #open, style)
		if floor > 1 then
			buildStairs(model, frame, floor, #open, style)
		end
	end
	-- The green mat in front
	part(model, frame, "CollectRim", Vector3.new(0, 0.12, Plots.CollectZone.Z), Vector3.new(17, 0.24, 11.6), WHITE, false)
	local mat = part(model, frame, "CollectMat", Vector3.new(0, 0.2, Plots.CollectZone.Z), Vector3.new(10.2, 0.3, 15.6), GREEN, false)
	mat.CFrame *= READ
	mat.TopSurface = Enum.SurfaceType.Smooth
	words(mat, Enum.NormalId.Top, "COLLECT\nZONE", WHITE)
	part(model, frame, "Step", Vector3.new(0, 0.25, -Plots.Depth / 2 - 0.4), Vector3.new(11, 0.5, 1), style.carpet, true)
	-- The name sign, hanging over the front
	local sign = part(model, frame, "Sign", Vector3.new(0, 12.6, -Plots.Depth / 2 - 2.6), Vector3.new(28, 6, 0.8), style.sign, false)
	sign.TopSurface = Enum.SurfaceType.Smooth
	words(sign, Enum.NormalId.Front, `{session.player.DisplayName}'s Base`, WHITE)
	for _, side in { -1, 1 } do
		part(model, frame, "Hook", Vector3.new(side * 9, 15.2, -Plots.Depth / 2 - 2.2), Vector3.new(0.5, 1.6, 0.5), style.trim, false)
	end
	-- The yellow button at the end of the carpet
	local button = part(model, frame, "UpgradeButton", Vector3.new(0, Plots.FloorTop + 0.4, Plots.Button.Z), Vector3.new(4, 0.8, 4), rgb(255, 214, 40), false)
	button.Material = Enum.Material.Neon
	button.Shape = Enum.PartType.Ball
	button.Size = Vector3.new(3, 3, 3)
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "Prompt"
	prompt.HoldDuration = 0.4
	prompt.MaxActivationDistance = 12
	prompt.RequiresLineOfSight = false
	local price = Economy.basePrice(data.tier)
	prompt.ObjectText = if price then Config.BaseTiers[data.tier + 1].name else Config.BaseTiers[data.tier].name
	prompt.ActionText = if price then `Upgrade ${Economy.short(price)}` else "Best base!"
	prompt.Enabled = price ~= nil
	prompt.Parent = button
	local player = session.player
	prompt.Triggered:Connect(function(who: Player)
		if who == player and Bases.onUpgrade then
			Bases.onUpgrade(session)
		end
	end)
	-- Slots and their pads. Screens read the attributes and draw the rest.
	local slots = Instance.new("Folder")
	slots.Name = "Slots"
	slots.Parent = model
	local count = Economy.slots(data.rebirths)
	local index = 1
	while true do
		local spot = Plots.spot(index)
		if spot.floor > #open then
			break
		end
		local isOpen = index <= count
		local slab = part(slots, frame, `Slot{index}`, spot.slot + Vector3.new(0, 0.2, 0), Vector3.new(7.6, 0.4, 7.6), if isOpen then rgb(206, 212, 226) else rgb(82, 84, 96), false)
		slab:SetAttribute("Index", index)
		slab:SetAttribute("Open", isOpen)
		slab:SetAttribute("Side", spot.side)
		if isOpen then
			local pad = part(slots, frame, `Pad{index}`, spot.pad + Vector3.new(0, 0.15, 0), Vector3.new(Plots.PadSize, 0.3, Plots.PadSize), GREEN, false)
			pad.CFrame *= READ
			pad:SetAttribute("Index", index)
		end
		index += 1
	end
	models[session.plot] = model
	Bases.show(session)
	model.Parent = folder
	session.built = look
	if old then
		old:Destroy()
	end
end

-- A base nobody lives in yet, so the half circle is never bare
function Bases.empty(plot: number)
	local style, frame = STYLES[1], Plots.place(plot)
	local model = Instance.new("Model")
	model.Name = `Base{plot}`
	buildFloor(model, frame, 1, 1, style)
	for index = 1, Config.FirstFloorSlots do
		local spot = Plots.spot(index)
		part(model, frame, "Slab", spot.slot + Vector3.new(0, 0.2, 0), Vector3.new(7.6, 0.4, 7.6), rgb(206, 212, 226), false)
		part(model, frame, "Mat", spot.pad + Vector3.new(0, 0.15, 0), Vector3.new(Plots.PadSize, 0.3, Plots.PadSize), GREEN, false)
	end
	local sign = part(model, frame, "Sign", Vector3.new(0, 12.6, -Plots.Depth / 2 - 2.6), Vector3.new(28, 6, 0.8), style.sign, false)
	sign.TopSurface = Enum.SurfaceType.Smooth
	words(sign, Enum.NormalId.Front, "Empty Base", WHITE)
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
function Bases.show(session: Sessions.Session)
	local model = models[session.plot]
	local slots = model and model:FindFirstChild("Slots")
	if not slots then
		return
	end
	local used = Sessions.bySlot(session)
	local bonus = Sessions.bonus(session)
	for index = 1, Economy.slots(session.data.rebirths) do
		local slab = slots:FindFirstChild(`Slot{index}`)
		if slab then
			local item = used[index]
			slab:SetAttribute("Kind", if item then item.kind else nil)
			slab:SetAttribute("Money", if item then math.floor(item.cash) else nil)
			slab:SetAttribute("Income", if item then Brainrots.ById[item.kind].income * bonus else nil)
		end
	end
end

-- Gives a player the first empty base
function Bases.claim(player: Player): number
	local index = 1
	while owners[index] do
		index += 1
	end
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

-- Just outside someone's COLLECT ZONE, looking at their base
function Bases.front(plot: number): CFrame
	local frame = Plots.place(plot)
	local at = frame * CFrame.new(0, 3.5, Plots.CollectZone.Z - 20)
	return CFrame.lookAt(at.Position, (frame * CFrame.new(0, 3.5, 0)).Position)
end

-- Adds a stretch of income to everything on a slot
function Bases.grow(session: Sessions.Session, seconds: number)
	local bonus = Sessions.bonus(session)
	for _, item in session.data.items do
		if item.slot then
			item.cash += Brainrots.ById[item.kind].income * bonus * seconds
		end
	end
end

-- Checks what a player is standing on. at is where their feet are.
function Bases.stand(session: Sessions.Session, at: Vector3)
	local spot = (Plots.place(session.plot):Inverse() * CFrame.new(at.X, at.Y, at.Z)).Position
	local zone, size = Plots.CollectZone, Plots.CollectSize
	if #session.data.holding > 0 and math.abs(spot.X - zone.X) < size.X / 2 and math.abs(spot.Z - zone.Z) < size.Z / 2 and spot.Y < size.Y then
		local kinds = session.data.holding
		Sessions.deposit(session)
		Bases.show(session)
		Remotes.Race:FireClient(session.player, "home", kinds)
		return
	end
	if math.abs(spot.X) > Plots.Width / 2 or math.abs(spot.Z) > Plots.Depth / 2 then
		return
	end
	for index, item in Sessions.bySlot(session) do
		local pad = Plots.spot(index).pad
		if item.cash >= 1 and math.abs(spot.X - pad.X) < Plots.PadSize / 2 + 0.6 and math.abs(spot.Z - pad.Z) < Plots.PadSize / 2 + 0.6 and spot.Y > pad.Y - 1.5 and spot.Y < pad.Y + 6 then
			local amount = Sessions.cashIn(session, item)
			Remotes.Race:FireClient(session.player, "cash", index, amount)
			local model = models[session.plot]
			local slab = model and (model :: any).Slots:FindFirstChild(`Slot{index}`)
			if slab then
				slab:SetAttribute("Money", 0)
			end
		end
	end
end

Bases.onUpgrade = nil :: ((Sessions.Session) -> ())?

return Bases
