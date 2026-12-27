--!strict
-- Shows everyone's meditation: the floating pose, and effects that grow with aura.
-- This only changes how characters look. The server decides who is meditating.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Poses = require(Shared:WaitForChild("Poses"))
local Stats = require(Shared:WaitForChild("Stats"))

local VIEW_DISTANCE = 150

type Joint = Motor6D | AnimationConstraint
type Ring = { anchor: BasePart, radius: number }
type Effects = {
	folder: Folder,
	tier: Config.AuraTier,
	rings: { Ring },
	orbs: { BasePart },
	bolts: { { Attachment } },
	back: BasePart?,
	pillar: BasePart?,
	nextBolt: number,
}
type View = {
	character: Model,
	joints: { [string]: Joint },
	blend: number, -- 0 is standing, 1 is fully meditating
	effects: Effects?,
}

local views: { [Player]: View } = {}

local function hidden(name: string, parent: Instance): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Size = Vector3.new(0.2, 0.2, 0.2)
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Transparency = 1
	part.Parent = parent
	return part
end

local function attach(parent: Instance, where: CFrame): Attachment
	local attachment = Instance.new("Attachment")
	attachment.CFrame = where
	attachment.Parent = parent
	return attachment
end

local function beam(from: Attachment, to: Attachment, color: Color3, width: number, curve: number, parent: Instance): Beam
	local new = Instance.new("Beam")
	new.Attachment0 = from
	new.Attachment1 = to
	new.Color = ColorSequence.new(color)
	new.LightEmission = 1
	new.LightInfluence = 0
	new.FaceCamera = true
	new.Width0 = width
	new.Width1 = width
	new.CurveSize0 = curve
	new.CurveSize1 = curve
	new.Transparency = NumberSequence.new(0.1)
	new.Parent = parent
	return new
end

-- A glowing circle made of four curved beams
local function ring(radius: number, color: Color3, parent: Instance): Ring
	local anchor = hidden("Ring", parent)
	local points = {}
	for i = 0, 3 do
		local angle = i * math.pi / 2
		points[i + 1] = attach(
			anchor,
			CFrame.new(math.cos(angle) * radius, 0, math.sin(angle) * radius) * CFrame.Angles(0, -(angle + math.pi / 2), 0)
		)
	end
	for i = 1, 4 do
		beam(points[i], points[i % 4 + 1], color, 0.22, radius * 0.5523, anchor)
	end
	return { anchor = anchor, radius = radius }
end

local function orb(color: Color3, parent: Instance): BasePart
	local new = hidden("Orb", parent)
	new.Shape = Enum.PartType.Ball
	new.Size = Vector3.new(0.5, 0.5, 0.5)
	new.Material = Enum.Material.Neon
	new.Color = color
	new.Transparency = 0
	local trail = Instance.new("Trail")
	trail.Attachment0 = attach(new, CFrame.new(0, 0.18, 0))
	trail.Attachment1 = attach(new, CFrame.new(0, -0.18, 0))
	trail.Color = ColorSequence.new(color)
	trail.LightEmission = 1
	trail.Lifetime = 0.35
	trail.Transparency = NumberSequence.new(0.2, 1)
	trail.Parent = new
	return new
end

local function buildEffects(tier: Config.AuraTier): Effects
	local look = tier.meditation
	local folder = Instance.new("Folder")
	folder.Name = "Meditation"
	local effects: Effects = {
		folder = folder,
		tier = tier,
		rings = {},
		orbs = {},
		bolts = {},
		back = nil,
		pillar = nil,
		nextBolt = 0,
	}

	for i = 1, look.rings do
		table.insert(effects.rings, ring(2.6 + i * 0.7, tier.color, folder))
	end
	for _ = 1, look.orbs do
		table.insert(effects.orbs, orb(tier.color, folder))
	end
	for _ = 1, look.lightning do
		local anchor = hidden("Bolt", folder)
		local points = {}
		for i = 1, 5 do
			points[i] = attach(anchor, CFrame.new(0, i, 0))
			if i > 1 then
				beam(points[i - 1], points[i], tier.color:Lerp(Color3.new(1, 1, 1), 0.5), 0.16, 0, anchor)
			end
		end
		table.insert(effects.bolts, points)
	end
	if look.wings then
		local back = hidden("Wings", folder)
		for _, side in { -1, 1 } do
			for feather = 1, 5 do
				local lift = math.rad(65 - feather * 22)
				local length = 6.5 - feather * 0.6
				local root = attach(back, CFrame.new(side * 0.3, 0, 0) * CFrame.Angles(0, 0, if side > 0 then lift else math.pi - lift))
				local tip = attach(
					back,
					CFrame.new(side * math.cos(lift) * length, math.sin(lift) * length - 1.5, 0.8)
						* CFrame.Angles(0, 0, if side > 0 then lift - 0.9 else math.pi - lift + 0.9)
				)
				local new = beam(root, tip, tier.color, 0.6, length * 0.3, back)
				new.Width1 = 0.05
			end
		end
		effects.back = back

		local pillar = hidden("Pillar", folder)
		pillar.Shape = Enum.PartType.Cylinder
		pillar.Material = Enum.Material.Neon
		pillar.Color = tier.color
		pillar.Transparency = 0.85
		effects.pillar = pillar
	end
	folder.Parent = Workspace
	return effects
end

local function animate(effects: Effects, center: Vector3, ground: number, facing: CFrame, blend: number)
	local now = os.clock()
	for i, item in effects.rings do
		local anchor = item.anchor
		if i == 1 then
			-- The first ring lies on the floor under you
			anchor.CFrame = CFrame.new(center.X, ground + 0.4, center.Z) * CFrame.Angles(0, now, 0)
		else
			anchor.CFrame = CFrame.new(center) * CFrame.Angles(now * (0.6 + i * 0.2), now * 0.8, i * 1.1)
		end
	end
	local count = #effects.orbs
	for i, item in effects.orbs do
		local angle = now * 1.8 + i * math.pi * 2 / count
		local radius = (3.2 + (i % 2) * 0.8) * blend
		item.CFrame = CFrame.new(
			center.X + math.cos(angle) * radius,
			center.Y + math.sin(now * 2.2 + i * 1.7) * 1.4,
			center.Z + math.sin(angle) * radius
		)
	end
	if now >= effects.nextBolt then
		effects.nextBolt = now + 0.07
		for _, points in effects.bolts do
			local angle = math.random() * math.pi * 2
			local from = center + Vector3.new(math.cos(angle) * 1.2, math.random() * 2, math.sin(angle) * 1.2)
			local to = Vector3.new(center.X + math.cos(angle) * 5, ground + 0.3, center.Z + math.sin(angle) * 5)
			for i, point in points do
				local along = (i - 1) / (#points - 1)
				local wobble = if along > 0 and along < 1 then 0.9 else 0
				local jitter = Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * wobble * 2
				point.WorldPosition = from:Lerp(to, along) + jitter
			end
		end
	end
	if effects.back then
		local flap = 1 + math.sin(now * 2) * 0.06
		effects.back.CFrame = CFrame.new(center) * facing * CFrame.new(0, 1.2 * flap, 0.8)
	end
	if effects.pillar then
		local width = (6 + math.sin(now * 3) * 0.4) * blend
		effects.pillar.Size = Vector3.new(70, width, width)
		effects.pillar.CFrame = CFrame.new(center.X, ground + 35, center.Z) * CFrame.Angles(0, 0, math.pi / 2)
	end
end

local function clear(view: View)
	if view.effects then
		view.effects.folder:Destroy()
		view.effects = nil
	end
end

-- Characters can use either kind of joint, and both are posed the same way.
local function findJoints(character: Model): { [string]: Joint }
	local joints = {}
	for _, item in character:GetDescendants() do
		if item:IsA("Motor6D") or item:IsA("AnimationConstraint") then
			joints[item.Name] = item :: Joint
		end
	end
	return joints
end

local function pulseTag(character: Model, tier: Config.AuraTier)
	local tag = character:FindFirstChild("NameTag", true)
	local glow = tag and tag:FindFirstChild("GlowStroke", true)
	if tag and tag:IsA("BillboardGui") and glow and glow:IsA("UIStroke") then
		local wave = (math.sin(os.clock() * 3) + 1) / 2
		glow.Transparency = 0.35 + wave * 0.35
		tag.Brightness = 1.5 + (if tier.rate > 0 then 1.5 else 0.5) * (1 - wave)
	end
end

local function pose(player: Player, view: View, humanoid: Humanoid, root: BasePart, elapsed: number)
	local character = view.character
	local tier = Stats.auraTier(player:GetAttribute("Aura") :: number? or 0)
	local camera = Workspace.CurrentCamera
	local near = camera ~= nil and (camera.CFrame.Position - root.Position).Magnitude < VIEW_DISTANCE
	if near then
		pulseTag(character, tier)
	end

	-- Moving or jumping breaks the pose straight away, without waiting for the server.
	local still = humanoid.MoveDirection.Magnitude < 0.1 and root.AssemblyLinearVelocity.Magnitude < 2
	local active = near and still and player:GetAttribute("Meditating") == true and humanoid.Health > 0
	view.blend = if active then math.min(1, view.blend + elapsed / 0.6) else math.max(0, view.blend - elapsed / 0.2)
	if view.blend <= 0 then
		clear(view)
		return
	end

	if not view.joints.Root then
		view.joints = findJoints(character) -- the body was still loading
	end
	local look = tier.meditation
	local ease = view.blend * view.blend * (3 - 2 * view.blend)
	local bob = if look.hover > 0 then math.sin(os.clock() * 1.6) * 0.25 else 0
	local lift = look.hover + bob - humanoid.HipHeight * 0.62
	for name, target in Poses.get(look.arms) do
		local joint = view.joints[name]
		if joint then
			joint.Transform = joint.Transform:Lerp(target, ease)
		end
	end
	local rootJoint = view.joints.Root
	if rootJoint then
		rootJoint.Transform = rootJoint.Transform:Lerp(CFrame.new(0, lift, 0), ease)
	end

	local effects = view.effects
	if not effects or effects.tier ~= tier then
		clear(view)
		effects = buildEffects(tier)
		view.effects = effects
	end
	local ground = root.Position.Y - root.Size.Y / 2 - humanoid.HipHeight
	animate(effects :: Effects, root.Position + Vector3.new(0, lift * ease, 0), ground, root.CFrame.Rotation, ease)
end

local function update(player: Player, elapsed: number)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local view: View? = views[player]
	if not character or not humanoid or not root or not root:IsA("BasePart") then
		if view then
			clear(view)
			views[player] = nil
		end
		return
	end
	if not view or view.character ~= character then
		if view then
			clear(view)
		end
		local fresh: View = { character = character, joints = findJoints(character), blend = 0, effects = nil }
		view = fresh
		views[player] = fresh
	end
	pose(player, view :: View, humanoid, root, elapsed)
end

local Meditation = {}

function Meditation.start()
	-- PreSimulation runs after Roblox's own animations, so our pose wins.
	RunService.PreSimulation:Connect(function(elapsed)
		for _, player in Players:GetPlayers() do
			update(player, elapsed)
		end
	end)
	Players.PlayerRemoving:Connect(function(player)
		if views[player] then
			clear(views[player])
			views[player] = nil
		end
	end)
end

return Meditation
