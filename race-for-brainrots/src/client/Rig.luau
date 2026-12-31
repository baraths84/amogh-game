--!strict
-- Turns a drawing from Looks.luau into parts, and moves its arms, legs and other
-- groups around their joints. Everything here exists only on this screen.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Smooth = require(Shared:WaitForChild("Smooth"))
local Looks = require(Shared:WaitForChild("Looks"))

export type Rig = {
	folder: Model,
	parts: { BasePart },
	places: { CFrame },
	groups: { string },
	joints: { [string]: Vector3 },
	height: number,
	out: { CFrame },
	shade: Part?,
	line: Highlight?,
	tint: Color3?, -- for a smooth one whose picture can't take a color itself
	due: number?, -- when it moves next, see Rig.due
	spot: Part, -- invisible and upright, at its feet. Name tags hang from it.
}
export type Pose = { [string]: CFrame }

local Rig = {}
local LIFT = 0.12 -- so soles stand on the grass and not in it

function Rig.new(look: Looks.Look, parent: Instance, scale: number): Rig
	local folder = Instance.new("Model")
	folder.Name = "Rig"
	-- Roblox turns a tag's height together with the part it hangs from. Most pieces are
	-- turned on their side, so tags on those ended up beside the feet, half in the ground.
	local spot = Instance.new("Part")
	spot.Name = "Spot"
	spot.Anchored, spot.CanCollide, spot.CanTouch, spot.CanQuery, spot.CastShadow = true, false, false, false, false
	spot.Transparency = 1
	spot.Size = Vector3.new(0.2, 0.2, 0.2)
	spot.CFrame = CFrame.new(0, 2000, 0) -- out of sight until it has a place
	local rig: Rig = { folder = folder, parts = {}, places = {}, groups = {}, joints = {}, height = look.height * scale, out = {}, spot = spot }
	for name, joint in look.joints do
		rig.joints[name] = joint * scale
	end
	for _, piece in look.pieces do
		local model = if piece.mesh then Smooth.get(piece.mesh) else nil
		local part = if model then model:Clone() :: BasePart else Instance.new(if piece.shape == "Wedge" then "WedgePart" else "Part") :: BasePart
		if model and piece.color ~= Color3.new(1, 1, 1) then
			local skin = part:FindFirstChildOfClass("SurfaceAppearance")
			if skin then
				skin.Color = piece.color
			else
				rig.tint = piece.color
			end
		end
		if piece.shape == "Cylinder" then
			(part :: Part).Shape = Enum.PartType.Cylinder
		elseif piece.shape == "Ball" then
			local mesh = Instance.new("SpecialMesh")
			mesh.MeshType = Enum.MeshType.Sphere
			mesh.Parent = part
		end
		part.Anchored = true
		part.CanCollide = false
		part.CanTouch = false
		part.CFrame = spot.CFrame
		part.CanQuery = false
		part.CastShadow = false
		part.Size = piece.size * scale
		part.Color = piece.color
		part.Material = (Enum.Material :: any)[piece.material]
		part.Transparency = piece.clear
		if not model then
			part.TopSurface = Enum.SurfaceType.Smooth
			part.BottomSurface = Enum.SurfaceType.Smooth
		end
		part.Parent = folder
		table.insert(rig.parts, part)
		table.insert(rig.places, CFrame.new(piece.place.Position * scale) * piece.place.Rotation)
		table.insert(rig.groups, piece.group)
	end
	if look.glow then -- a soft light around it
		local light = Instance.new("PointLight")
		light.Color, light.Range, light.Brightness, light.Shadows = look.glow, 7 * scale + 6, 1.6, false
		light.Parent = spot
	end
	spot.Parent = folder
	table.insert(rig.parts, spot)
	table.insert(rig.places, CFrame.new(0, 0.1, 0))
	table.insert(rig.groups, "root")
	folder.Parent = parent
	return rig
end

-- Puts it at root, standing on root's position and facing where root looks
function Rig.pose(rig: Rig, root: CFrame, pose: Pose)
	root *= CFrame.new(0, LIFT, 0)
	local ground = root
	if pose.whole then -- everything it is moves, shoes too, but not the things it throws
		root *= pose.whole
	end
	local frames: { [string]: CFrame } = {}
	local body = pose.body
	local base = root
	if body then -- the body carries everything but the legs along
		local joint = rig.joints.body
		base = root * CFrame.new(joint) * body * CFrame.new(-joint)
	end
	for i, group in rig.groups do
		local frame = frames[group]
		if not frame then
			local turn, joint = pose[group], rig.joints[group]
			local from = if string.sub(group, 1, 3) == "act" then ground elseif group == "root" or string.sub(group, 1, 3) == "leg" then root else base
			frame = if turn and joint and group ~= "body" then from * CFrame.new(joint) * turn * CFrame.new(-joint) else from
			frames[group] = frame
		end
		rig.out[i] = frame * rig.places[i]
	end
	if rig.folder:IsDescendantOf(Workspace) then
		Workspace:BulkMoveTo(rig.parts, rig.out, Enum.BulkMoveMode.FireCFrameChanged)
	else
		for i, part in rig.parts do
			part.CFrame = rig.out[i]
		end
	end
end

-- Should this one move in this frame? Near ones always do. Far ones move less often, and ones
-- behind the camera only now and then, which nobody sees and saves a phone most of the work.
local phone = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
function Rig.due(rig: Rig, at: Vector3): boolean
	local now = os.clock()
	if now < (rig.due or 0) then
		return false
	end
	local camera = Workspace.CurrentCamera
	local wait = 0
	if camera then
		local way = at - camera.CFrame.Position
		local far = way.Magnitude
		if far > 30 and way:Dot(camera.CFrame.LookVector) < 0 then
			wait = 0.25
		elseif far > 160 then
			wait = 0.1
		elseif far > 80 then
			wait = if phone then 0.05 else 0.03
		elseif far > 40 and phone then
			wait = 0.03
		end
	end
	rig.due = now + wait
	return true
end

-- Legs and arms swinging. phase goes up as it runs, power is 0 to 1.
function Rig.run(phase: number, power: number): Pose
	local swing = math.sin(phase) * power
	return {
		legL = CFrame.Angles(swing, 0, 0),
		legR = CFrame.Angles(-swing, 0, 0),
		armL = CFrame.Angles(-swing * 0.9, 0, 0),
		armR = CFrame.Angles(swing * 0.9, 0, 0),
		body = CFrame.new(0, math.abs(math.cos(phase)) * 0.35 * power, 0) * CFrame.Angles(-0.12 * power, 0, math.sin(phase) * 0.05 * power),
		spin = CFrame.Angles(0, phase * 0.5, 0),
	}
end

-- Three balls that go from hand to hand: over in an arc, and back low. The numbers are where they
-- rest in the drawing.
local function juggled(time: number, which: number): CFrame
	local share = (time * 0.75 + which / 3) % 1
	local x, y = 0, 0
	if share < 0.72 then
		local t = share / 0.72
		x, y = 1.6 - t * 3.2, math.sin(t * math.pi) * 1.7
	else
		local t = (share - 0.72) / 0.28
		x, y = -1.6 + t * 3.2, -math.sin(t * math.pi) * 0.25
	end
	return CFrame.new(x - (which - 2) * 1.3, y - (if which == 2 then 1 else 0.1), 0)
end

-- Hopping on the spot, like something very pleased with itself
function Rig.idle(time: number): Pose
	local hop = math.abs(math.sin(time * 2.6))
	return {
		body = CFrame.new(0, hop * 0.3, 0) * CFrame.Angles(0, 0, math.sin(time * 2.6) * 0.07),
		armL = CFrame.Angles(0, 0, -hop * 0.35),
		armR = CFrame.Angles(0, 0, hop * 0.35),
		flame = CFrame.new(0, 0, hop * 0.3),
		nod = CFrame.Angles(0, math.sin(time * 1.7) * 0.16, math.sin(time * 2.6) * 0.06),
		jug1 = juggled(time, 1), jug2 = juggled(time, 2), jug3 = juggled(time, 3),
	}
end

local phone = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled

-- The line stays just as thick far away, where it would cover a small brainrot
function Rig.outline(rig: Rig, far: number)
	local line = rig.line
	if line and line.Enabled ~= (far < 120) then
		line.Enabled = far < 120
	end
end

-- For the ones that stand somewhere: a dark line all around, and a soft shadow underneath
function Rig.ground(rig: Rig, at: CFrame, wide: number, always: boolean?)
	if always or not phone then -- many big outlines are a lot of work for a phone
		local line = Instance.new("Highlight")
		line.FillTransparency = if rig.tint then 0.55 else 1
		line.FillColor = rig.tint or Color3.new(1, 1, 1)
		line.OutlineColor = Color3.fromRGB(22, 20, 32)
		line.DepthMode = Enum.HighlightDepthMode.Occluded
		line.Adornee = rig.folder
		line.Parent = rig.folder
		rig.line = line
	end
	local shade = Instance.new("Part")
	shade.Name = "Shade"
	shade.Shape = Enum.PartType.Cylinder
	shade.Anchored, shade.CanCollide, shade.CanTouch, shade.CanQuery, shade.CastShadow = true, false, false, false, false
	shade.Color = Color3.fromRGB(20, 30, 40)
	shade.Material = Enum.Material.SmoothPlastic
	shade.Transparency = 0.65
	shade.Size = Vector3.new(0.06, wide, wide)
	shade.CFrame = at * CFrame.new(0, 0.05, 0) * CFrame.Angles(0, 0, math.pi / 2)
	shade.Parent = rig.folder.Parent -- not in the outline
	rig.shade = shade
end

function Rig.remove(rig: Rig)
	if rig.shade then
		rig.shade:Destroy()
	end
	rig.folder:Destroy()
end

return Rig
