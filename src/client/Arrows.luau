--!strict
-- Shows the way: a ribbon of aura along the ground with arrows gliding down it,
-- and a pillar of light with a bobbing arrow over the place you're going.
local Workspace = game:GetService("Workspace")
local Glow = require(script.Parent.Glow)
local Ui = require(script.Parent.Ui)

local rgb = Color3.fromRGB
local ORANGE, GOLD, INK = Ui.Orange, rgb(255, 214, 110), rgb(18, 26, 58)
local COUNT = 12 -- arrows on the ground
local SPACING = 4.5
local START = 4 -- the trail begins this far from you
local SPEED = 7
local FADE = 9 -- arrows fade in and out over this distance
local HIDDEN = CFrame.new(0, -500, 0)
local FLAT_RING = CFrame.Angles(0, 0, math.pi / 2)

type Chevron = { faces: { BasePart }, backs: { BasePart } }

local mapOnly = RaycastParams.new()
mapOnly.FilterType = Enum.RaycastFilterType.Include
mapOnly.FilterDescendantsInstances = { Workspace:WaitForChild("Map") }

local Arrows = {}
local folder: Folder? = nil
local ribbon: { BasePart } = {}
local chevrons: { Chevron } = {}
local markers: { Chevron } = {}
local pillar: Part
local core: Part
local ring: Glow.Ring
local rings: { BasePart } = {}
local tag: BillboardGui
local tagText: TextLabel
local floors: { [string]: number } = {} -- the map never moves, so each spot is only measured once

local function bar(name: string, size: Vector3, color: Color3, faint: number, parent: Instance): Part
	local new = Glow.hidden(name, parent)
	new.Size = size
	new.Color = color
	new.Material = Enum.Material.Neon
	new.Transparency = faint
	return new
end

-- An arrowhead: two bright bars on two dark ones, so it stands out on any floor
local function chevron(name: string, width: number, length: number, thick: number, parent: Instance): Chevron
	local new: Chevron = { faces = {}, backs = {} }
	for side = 1, 2 do
		new.faces[side] = bar(name, Vector3.new(width, thick, length), ORANGE, 0, parent)
		local back = bar(name .. "Back", Vector3.new(width * 1.75, thick * 0.6, length + width * 0.8), INK, 0.2, parent)
		back.Material = Enum.Material.SmoothPlastic
		new.backs[side] = back
	end
	return new
end

local function build()
	local new = Instance.new("Folder")
	new.Name = "GuideArrows"
	for i = 1, COUNT do
		ribbon[i] = bar("Ribbon", Vector3.new(1, 0.05, SPACING), GOLD, 0.7, new)
		chevrons[i] = chevron("Trail", 0.55, 2, 0.12, new)
	end
	for i = 1, 2 do
		markers[i] = chevron("Pointer", 0.7, 2.6, 0.7, new)
	end
	pillar = bar("Marker", Vector3.new(46, 3, 3), ORANGE, 0.86, new) -- lying on its side, as cylinders do
	pillar.Shape = Enum.PartType.Cylinder
	core = bar("MarkerCore", Vector3.new(46, 0.7, 0.7), GOLD, 0.55, new)
	core.Shape = Enum.PartType.Cylinder
	Glow.motes(pillar, GOLD, 5)
	ring = Glow.ring(3.4, ORANGE, new)
	for i = 1, 2 do
		local wave = bar("Wave", Vector3.new(0.08, 1, 1), ORANGE, 1, new)
		wave.Shape = Enum.PartType.Cylinder
		rings[i] = wave
	end
	tag = Instance.new("BillboardGui")
	tag.Name = "Distance"
	tag.Size = UDim2.fromOffset(120, 34)
	tag.StudsOffsetWorldSpace = Vector3.new(0, 4.6, 0)
	tag.LightInfluence = 0
	tag.AlwaysOnTop = true
	tagText = Ui.label("Text", UDim2.fromScale(0, 0), UDim2.fromScale(1, 1), 22, tag)
	tagText.TextColor3 = GOLD
	local ink = Instance.new("UIStroke")
	ink.Thickness = 2.5
	ink.Color = INK
	ink.Parent = tagText
	tag.Parent = markers[1].faces[1]
	new.Parent = Workspace
	folder = new
end

function Arrows.hide()
	if folder then
		folder:Destroy()
		folder = nil
		table.clear(ribbon)
		table.clear(chevrons)
		table.clear(markers)
		table.clear(rings)
	end
end

-- Just above whatever you'd walk on here. Railings and roofs don't count.
local function onFloor(at: Vector3): Vector3
	local x, z = math.round(at.X), math.round(at.Z)
	local key = `{x},{z}`
	local height = floors[key]
	if not height then
		local hit = Workspace:Raycast(Vector3.new(x, 5, z), Vector3.new(0, -8, 0), mapOnly)
		height = if hit and hit.Position.Y < 1.6 then hit.Position.Y else 0.5
		floors[key] = height
	end
	return Vector3.new(at.X, height + 0.22, at.Z)
end

-- Where you'd be after walking this far along the points, and which way you'd face
local function along(points: { Vector3 }, distance: number): (Vector3?, Vector3)
	for i = 1, #points - 1 do
		local step = points[i + 1] - points[i]
		local length = step.Magnitude
		if length > 0.01 then
			if distance <= length then
				return points[i] + step * (distance / length), step * (1 / length)
			end
			distance -= length
		end
	end
	return nil, Vector3.zero
end

-- Puts a chevron somewhere, pointing the way that spot faces
local function place(item: Chevron, where: CFrame, faint: number, parts: { BasePart }, places: { CFrame })
	for side = 1, 2 do
		local sign = if side == 1 then -1 else 1
		local length, thick = item.faces[side].Size.Z, item.faces[side].Size.Y
		local at = where * CFrame.new(sign * length * 0.32, 0, 0) * CFrame.Angles(0, sign * math.pi / 4, 0)
		table.insert(parts, item.faces[side])
		table.insert(places, at)
		table.insert(parts, item.backs[side])
		-- Flat ones lie on their backs. Thick ones are edged all the way round.
		table.insert(places, if thick > 0.3 then at else at * CFrame.new(0, -thick * 0.3, 0))
		item.faces[side].Transparency = faint
		item.backs[side].Transparency = 0.2 + faint * 0.8
	end
end

-- Call every frame. points starts at the player. over is what the big arrow points at.
function Arrows.update(points: { Vector3 }, over: Vector3?)
	if not folder then
		build()
	end
	local now = os.clock()
	local parts, places = {}, {}
	local total = 0
	for i = 1, #points - 1 do
		total += (points[i + 1] - points[i]).Magnitude
	end
	local last = math.min(total, START + COUNT * SPACING)

	for i, item in chevrons do
		local distance = START + (i - 1) * SPACING + now * SPEED % SPACING
		local at, facing = along(points, distance)
		if at and facing.Magnitude > 0 then
			local spot = onFloor(at)
			local edge = math.min(distance - START, last - distance) / FADE
			local glow = math.clamp(edge, 0, 1) * (0.8 + 0.2 * math.sin(now * 5 - i * 0.9))
			place(item, CFrame.lookAt(spot, spot + facing), 1 - glow, parts, places)
		else
			place(item, HIDDEN, 1, parts, places)
		end
		-- The ribbon stays still while the arrows glide along it.
		local from, _ = along(points, START + (i - 1) * SPACING)
		local to, _ = along(points, math.min(START + i * SPACING, total))
		local strip = ribbon[i]
		table.insert(parts, strip)
		if from and to and (to - from).Magnitude > 0.5 then
			local a, b = onFloor(from), onFloor(to)
			strip.Size = Vector3.new(1, 0.05, (b - a).Magnitude)
			strip.Transparency = 0.66 + 0.3 * (i / COUNT) ^ 2
			table.insert(places, CFrame.lookAt((a + b) * 0.5 - Vector3.new(0, 0.1, 0), b - Vector3.new(0, 0.1, 0)))
		else
			table.insert(places, HIDDEN)
		end
	end

	if over then
		local floor = onFloor(over)
		local bob = math.sin(now * 3.2) * 0.5
		-- Pointing straight down, turning slowly
		local where = CFrame.new(over + Vector3.new(0, bob, 0)) * CFrame.Angles(0, now * 1.3, 0) * CFrame.Angles(-math.pi / 2, 0, 0)
		for i, item in markers do
			place(item, where * CFrame.new(0, 0, (i - 1) * 1.5), if i == 1 then 0 else 0.35, parts, places)
		end
		local base = Vector3.new(over.X, over.Y + 24.5, over.Z) -- starts above the arrow, so it never hides who's below
		for _, light in { pillar, core } do
			table.insert(parts, light)
			table.insert(places, CFrame.new(base) * FLAT_RING)
		end
		table.insert(parts, ring.anchor)
		table.insert(places, CFrame.new(floor) * CFrame.Angles(0, now, 0))
		for i, wave in rings do
			local grow = (now * 0.6 + i / 2) % 1
			wave.Size = Vector3.new(0.08, 1 + grow * 8, 1 + grow * 8)
			wave.Transparency = 0.6 + 0.4 * grow
			table.insert(parts, wave)
			table.insert(places, CFrame.new(floor) * FLAT_RING)
		end
		local away = (Vector3.new(over.X, 0, over.Z) - Vector3.new(points[1].X, 0, points[1].Z)).Magnitude
		tag.Enabled = away > 15
		tagText.Text = `{math.floor(away / 5) * 5} studs`
	else
		tag.Enabled = false
		for _, item in markers do
			place(item, HIDDEN, 1, parts, places)
		end
		for _, light in { pillar, core, ring.anchor, rings[1], rings[2] } do
			table.insert(parts, light)
			table.insert(places, HIDDEN)
		end
	end
	Workspace:BulkMoveTo(parts, places, Enum.BulkMoveMode.FireCFrameChanged)
end

return Arrows
