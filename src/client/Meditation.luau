--!strict
-- How everyone's aura looks: floating meditation, effects while moving, and the
-- raised arms of aura fighting. This only changes looks. The server decides who
-- is meditating and what it earns.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Poses = require(Shared:WaitForChild("Poses"))
local Stats = require(Shared:WaitForChild("Stats"))
local Glow = require(script.Parent.Glow)

local VIEW_DISTANCE = 150
local DETAIL_DISTANCE = 80 -- past this, only the simpler effects show
local DRAGON_REBIRTHS = 3
local RAINBOW_REBIRTHS = 4

type Joint = Motor6D | AnimationConstraint
type Effects = { -- while meditating
	folder: Folder,
	rings: { Glow.Ring },
	orbs: { BasePart },
	bolts: { { Attachment } },
	back: BasePart?,
	pillar: BasePart?,
	nextBolt: number,
	floor: BasePart, -- sparkles rise from here
	shell: BasePart?,
	lotus: { BasePart },
	sigil: BasePart?,
	climbers: { BasePart }, -- lights that spiral upward
	rocks: { BasePart },
	halo: BasePart?,
	nextWave: number,
}
type Motion = { -- while moving
	folder: Folder,
	trails: { Trail },
	trailPoints: { Attachment },
	bolts: { { Attachment } },
	back: BasePart?,
	dragon: { BasePart },
	jet: BasePart, -- sparkles stream from here in flight
	stream: ParticleEmitter,
	fire: BasePart, -- energy burns up from here
	flames: { ParticleEmitter },
	outline: Highlight,
	lastRipple: Vector3,
	nextBolt: number,
}
type View = {
	character: Model,
	joints: { [string]: Joint },
	blend: number, -- 0 is standing, 1 is fully meditating
	near: boolean,
	look: string, -- changes when the effects need rebuilding
	effects: Effects?,
	motion: Motion?,
	nextColor: number,
}

local views: { [Player]: View } = {}

-- Each rank adds something: a lotus, then a star on the floor, spiralling lights
-- and a second lotus, floating rocks, and finally a halo.
local function buildEffects(tier: Config.AuraTier, rank: number, color: Color3, near: boolean): Effects
	local look = tier.meditation
	local folder = Instance.new("Folder")
	folder.Name = "Meditation"
	local floor = Glow.hidden("Floor", folder)
	floor.Size = Vector3.new(7, 0.4, 7)
	local effects: Effects = {
		folder = folder,
		rings = {},
		orbs = {},
		bolts = {},
		back = nil,
		pillar = nil,
		nextBolt = 0,
		floor = floor,
		shell = nil,
		lotus = {},
		sigil = nil,
		climbers = {},
		rocks = {},
		halo = nil,
		nextWave = 0,
	}
	if near then
		Glow.motes(floor, color, 4 + rank * 4)
		Glow.blaze(floor, color, math.min(1, rank / 6))
		if rank >= 2 then
			effects.shell = Glow.shell(color, 7, 0.9, folder)
			table.insert(effects.lotus, Glow.lotus(math.min(5 + rank, 10), 3.4 + rank * 0.15, color, folder))
			local light = Instance.new("PointLight")
			light.Color = color
			light.Range = 10 + rank
			light.Brightness = 0.8
			light.Parent = floor
		end
		if rank >= 3 then
			effects.sigil = Glow.sigil(4.6 + rank * 0.2, color, folder)
		end
		if rank >= 4 then
			table.insert(effects.lotus, Glow.lotus(8, 2.2, color:Lerp(Color3.new(1, 1, 1), 0.45), folder))
			for _ = 1, math.min(rank - 2, 4) do
				table.insert(effects.climbers, Glow.orb(color, folder, 0.4, 0.9))
			end
		end
		if rank >= 5 then
			for i = 1, 7 do
				local rock = Glow.hidden("Rock", folder)
				rock.Transparency = 0
				rock.Material = Enum.Material.Slate
				rock.Color = Color3.fromRGB(150, 124, 118)
				rock.Size = Vector3.new(0.6 + i % 3 * 0.3, 0.5 + i % 2 * 0.3, 0.7)
				table.insert(effects.rocks, rock)
			end
		end
		if rank >= 6 then
			effects.halo = Glow.halo(1.7, color:Lerp(Color3.new(1, 1, 1), 0.3), folder)
		end
	end
	for i = 1, look.rings do
		table.insert(effects.rings, Glow.ring(2.6 + i * 0.7, color, folder))
	end
	for _ = 1, look.orbs do
		table.insert(effects.orbs, Glow.orb(color, folder))
	end
	for _ = 1, look.lightning do
		table.insert(effects.bolts, Glow.bolt(color, folder))
	end
	if look.wings then
		effects.back = Glow.wings(color, folder)
		local pillar = Glow.hidden("Pillar", folder)
		pillar.Shape = Enum.PartType.Cylinder
		pillar.Material = Enum.Material.Neon
		pillar.Color = color
		pillar.Transparency = 0.85
		effects.pillar = pillar
	end
	folder.Parent = Workspace
	return effects
end

-- Each rank adds something: a trail, then ripples underfoot, a double trail,
-- lightning, and finally wings.
local function buildMotion(character: Model, rank: number, color: Color3, rebirths: number, start: Vector3, near: boolean): Motion
	local folder = Instance.new("Folder")
	folder.Name = "AuraMotion"
	local jet = Glow.hidden("Jet", folder)
	jet.Size = Vector3.new(1.6, 0.4, 1.6)
	local stream = Glow.motes(jet, color, 34)
	stream.EmissionDirection = Enum.NormalId.Bottom
	stream.Speed = NumberRange.new(5, 11)
	stream.Enabled = false
	local fire = Glow.hidden("AuraFire", folder)
	fire.Size = Vector3.new(2.6, 0.4, 2.6)
	-- A line of light around the whole body, brighter with rank
	local outline = Instance.new("Highlight")
	outline.Name = "AuraOutline"
	outline.OutlineColor = color
	outline.FillColor = color
	outline.FillTransparency = 1 - math.min(rank, 6) * 0.03
	outline.DepthMode = Enum.HighlightDepthMode.Occluded
	outline.Enabled = rank >= 2
	outline.Adornee = character
	outline.Parent = folder
	local motion: Motion = {
		folder = folder,
		trails = {},
		trailPoints = {},
		bolts = {},
		back = nil,
		dragon = {},
		jet = jet,
		stream = stream,
		fire = fire,
		flames = if near and rank >= 2 then Glow.blaze(fire, color, (rank - 2) / 8) else {},
		outline = outline,
		lastRipple = start,
		nextBolt = 0,
	}
	local count = if rank >= 4 then 2 elseif rank >= 2 then 1 else 0
	for _ = 1, count do
		local anchor = Glow.hidden("TrailAnchor", folder)
		local top, bottom = Glow.attach(anchor, CFrame.new()), Glow.attach(anchor, CFrame.new())
		local trail = Instance.new("Trail")
		trail.Attachment0 = top
		trail.Attachment1 = bottom
		trail.Color = ColorSequence.new(color)
		trail.LightEmission = 1
		trail.LightInfluence = 0
		trail.Lifetime = 0.3 + rank * 0.08
		trail.Transparency = NumberSequence.new(0.35, 1)
		trail.Enabled = false
		trail.Parent = anchor
		table.insert(motion.trails, trail)
		table.insert(motion.trailPoints, top)
		table.insert(motion.trailPoints, bottom)
	end
	if rank >= 5 then
		for _ = 1, rank - 3 do
			table.insert(motion.bolts, Glow.bolt(color, folder))
		end
	end
	if rank >= 6 then
		motion.back = Glow.wings(color, folder)
	end
	if rebirths >= DRAGON_REBIRTHS then
		for i = 1, 14 do
			local piece = Glow.hidden("Dragon", folder)
			piece.Shape = Enum.PartType.Ball
			piece.Material = Enum.Material.Neon
			piece.Color = color
			piece.Transparency = 0
			local size = if i == 1 then 1.1 else 0.85 - i * 0.045
			piece.Size = Vector3.new(size, size, size)
			table.insert(motion.dragon, piece)
		end
	end
	folder.Parent = Workspace
	return motion
end

local function animateExtras(effects: Effects, color: Color3, center: Vector3, ground: number, facing: CFrame, blend: number)
	local now = os.clock()
	local under = CFrame.new(center.X, ground, center.Z)
	effects.floor.CFrame = under * CFrame.new(0, 0.3, 0)
	if effects.shell then
		local size = (7 + math.sin(now * 1.6) * 0.5) * blend -- it breathes with you
		effects.shell.Size = Vector3.new(size, size, size)
		effects.shell.CFrame = CFrame.new(center)
	end
	for i, flower in effects.lotus do
		-- The big one spreads over the floor, and the small one holds you up.
		local height = if i == 1 then 0.35 else math.max(0.6, center.Y - ground - 1.6)
		flower.CFrame = under * CFrame.new(0, height, 0) * CFrame.Angles(0, now * (if i == 1 then 0.3 else -0.5), 0)
	end
	if effects.sigil then
		effects.sigil.CFrame = under * CFrame.new(0, 0.25, 0) * CFrame.Angles(0, -now * 0.35, 0)
	end
	local tall = center.Y - ground + 5
	for i, climber in effects.climbers do
		local along = (now * 0.32 + i / #effects.climbers) % 1
		local angle = along * math.pi * 5 + i * math.pi * 2 / #effects.climbers
		local radius = 3 * (1 - along * 0.55) * blend
		climber.CFrame = under * CFrame.new(math.cos(angle) * radius, along * tall, math.sin(angle) * radius)
		climber.Transparency = math.max(0, along * 5 - 4)
	end
	for i, rock in effects.rocks do
		local angle = now * 0.35 + i * math.pi * 2 / #effects.rocks
		local height = (0.6 + i % 3 * 1.3 + math.sin(now * 1.3 + i * 2) * 0.4) * blend
		rock.CFrame = under * CFrame.new(math.cos(angle) * 5.2, height, math.sin(angle) * 5.2) * CFrame.Angles(now * 0.5 + i, now * 0.3, i)
	end
	if effects.halo then
		effects.halo.CFrame = CFrame.new(center) * facing * CFrame.new(0, 2.1, 1) * CFrame.Angles(math.pi / 2, 0, 0) * CFrame.Angles(0, now * 0.4, 0)
	end
	if now >= effects.nextWave and blend >= 1 then
		effects.nextWave = now + 2.8
		Glow.ripple(Vector3.new(center.X, ground + 0.18, center.Z), color, 8, 1.8, nil, 0.72)
	end
end

local function animateEffects(effects: Effects, center: Vector3, ground: number, facing: CFrame, blend: number)
	local now = os.clock()
	for i, item in effects.rings do
		if i == 1 then
			-- The first ring lies on the floor under you
			item.anchor.CFrame = CFrame.new(center.X, ground + 0.4, center.Z) * CFrame.Angles(0, now, 0)
		else
			item.anchor.CFrame = CFrame.new(center) * CFrame.Angles(now * (0.6 + i * 0.2), now * 0.8, i * 1.1)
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
		effects.nextBolt = now + 0.16 -- slow enough not to flicker
		for _, points in effects.bolts do
			local angle = math.random() * math.pi * 2
			Glow.strike(
				points,
				center + Vector3.new(math.cos(angle) * 1.2, math.random() * 2, math.sin(angle) * 1.2),
				Vector3.new(center.X + math.cos(angle) * 5, ground + 0.3, center.Z + math.sin(angle) * 5)
			)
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

local FAR_AWAY = CFrame.new(0, -500, 0)

local function animateMotion(motion: Motion, rank: number, color: Color3, root: BasePart, ground: number, moving: boolean)
	local now = os.clock()
	local center, facing = root.Position, root.CFrame.Rotation
	for i, trail in motion.trails do
		trail.Enabled = moving
		local side = if #motion.trails == 1 then 0 else (i * 2 - 3) * 0.9
		local at = CFrame.new(center) * facing * CFrame.new(side, 0, 0.6)
		motion.trailPoints[i * 2 - 1].WorldPosition = (at * CFrame.new(0, 1, 0)).Position
		motion.trailPoints[i * 2].WorldPosition = (at * CFrame.new(0, -1, 0)).Position
	end
	if rank >= 3 and moving and (center - motion.lastRipple).Magnitude > 7 then
		motion.lastRipple = center
		Glow.ripple(Vector3.new(center.X, ground + 0.15, center.Z), color, 2 + rank * 0.5, 0.6)
		Glow.blast(Vector3.new(center.X, ground + 0.4, center.Z), color, 1 + rank * 0.2)
	end
	if now >= motion.nextBolt then
		motion.nextBolt = now + 0.14
		for _, points in motion.bolts do
			local angle = math.random() * math.pi * 2
			local from = if moving then center else Vector3.new(0, -500, 0)
			local to = if moving
				then Vector3.new(center.X + math.cos(angle) * 4, ground + 0.2, center.Z + math.sin(angle) * 4)
				else from
			Glow.strike(points, from, to)
		end
	end
	if motion.back then
		local flap = math.sin(now * 9) * 0.25
		motion.back.CFrame = if moving then CFrame.new(center) * facing * CFrame.new(0, 1.2 + flap, 0.8) else FAR_AWAY
	end
	for i, piece in motion.dragon do
		local angle = now * 2.6 - i * 0.28
		local radius = 4 + math.sin(angle * 0.5) * 0.6
		piece.CFrame = CFrame.new(
			center.X + math.cos(angle) * radius,
			center.Y + 0.5 + math.sin(angle * 1.5) * 1.6,
			center.Z + math.sin(angle) * radius
		)
	end
end

local function clear(view: View)
	if view.effects then
		view.effects.folder:Destroy()
		view.effects = nil
	end
	if view.motion then
		view.motion.folder:Destroy()
		view.motion = nil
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

local function apply(view: View, pose: Poses.Pose, amount: number)
	for name, target in pose do
		local joint = view.joints[name]
		if joint then
			joint.Transform = joint.Transform:Lerp(target, amount)
		end
	end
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

local function drop(player: Player)
	if views[player] then
		clear(views[player])
		views[player] = nil
	end
end

local function update(player: Player, elapsed: number)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local camera = Workspace.CurrentCamera
	if
		not character
		or not humanoid
		or not root
		or not root:IsA("BasePart")
		or not camera
		or (camera.CFrame.Position - root.Position).Magnitude > VIEW_DISTANCE
		or player:GetAttribute("Station") -- no aura while working out
	then
		drop(player)
		return
	end

	local aura = player:GetAttribute("Aura") :: number? or 0
	local style = player:GetAttribute("Style") :: string? or ""
	local rebirths = player:GetAttribute("Rebirths") :: number? or 0
	local tier, rank = Stats.auraTier(aura)
	local color = Stats.auraColor(aura, style)
	local rainbow = rebirths >= RAINBOW_REBIRTHS and style == ""
	if rainbow then
		color = Color3.fromHSV(os.clock() * 0.15 % 1, 0.75, 1)
	end

	local current = views[player]
	if not current or current.character ~= character then
		drop(player)
		current = {
			character = character,
			joints = findJoints(character),
			blend = 0,
			near = true,
			look = "",
			effects = nil,
			motion = nil,
			nextColor = 0,
		} :: View
		views[player] = current
	end
	local view = current :: View
	-- A little slack, so it doesn't switch back and forth at the edge
	view.near = (camera.CFrame.Position - root.Position).Magnitude < DETAIL_DISTANCE + (if view.near then 10 else 0)
	local look = `{rank}/{style}/{math.min(rebirths, RAINBOW_REBIRTHS)}/{view.near}`
	if view.look ~= look then
		clear(view)
		view.look = look
	end
	if not view.joints.Root then
		view.joints = findJoints(character) -- the body was still loading
	end
	pulseTag(character, tier)

	-- Moving or jumping breaks the pose straight away, without waiting for the server.
	local moving = humanoid.MoveDirection.Magnitude > 0.1 or root.AssemblyLinearVelocity.Magnitude > 2
	local alive = humanoid.Health > 0
	local active = alive and not moving and player:GetAttribute("Meditating") == true
	view.blend = if active then math.min(1, view.blend + elapsed / 0.6) else math.max(0, view.blend - elapsed / 0.2)
	local ground = root.Position.Y - root.Size.Y / 2 - humanoid.HipHeight

	local motion = view.motion
	if not motion then
		motion = buildMotion(character, rank, color, rebirths, root.Position, view.near)
		view.motion = motion
	end
	animateMotion(motion :: Motion, rank, color, root, ground, moving and alive)
	local flying = alive and player:GetAttribute("Flying") ~= nil;
	(motion :: Motion).stream.Enabled = flying;
	(motion :: Motion).jet.CFrame = root.CFrame * CFrame.new(0, -2.4, 1);
	(motion :: Motion).fire.CFrame = CFrame.new(root.Position.X, ground + 0.3, root.Position.Z);
	(motion :: Motion).outline.OutlineTransparency = 0.4 + math.sin(os.clock() * 2.4) * 0.2
	for _, emitter in (motion :: Motion).flames do
		emitter.Enabled = alive and view.blend == 0 -- meditating has its own, bigger fire
	end

	if view.blend > 0 then
		local shape = tier.meditation
		local ease = view.blend * view.blend * (3 - 2 * view.blend)
		local bob = if shape.hover > 0 then math.sin(os.clock() * 1.6) * 0.25 else 0
		local lift = shape.hover + bob - humanoid.HipHeight * 0.62
		apply(view, Poses.get(shape.arms), ease)
		apply(view, { Root = CFrame.new(0, lift, 0) }, ease)
		local effects = view.effects
		if not effects then
			effects = buildEffects(tier, rank, color, view.near)
			view.effects = effects
		end
		local center = root.Position + Vector3.new(0, lift * ease, 0)
		animateEffects(effects :: Effects, center, ground, root.CFrame.Rotation, ease)
		animateExtras(effects :: Effects, color, center, ground, root.CFrame.Rotation, ease)
	else
		if view.effects then
			view.effects.folder:Destroy()
			view.effects = nil
		end
		if flying then
			apply(view, if moving and humanoid.MoveDirection.Magnitude > 0.1 then Poses.Flying else Poses.Hovering, 0.9)
		elseif player:GetAttribute("Arena") then
			apply(view, Poses.Casting, 0.85)
		end
	end

	if rainbow and os.clock() >= view.nextColor then
		view.nextColor = os.clock() + 0.15
		if view.effects then
			Glow.recolor(view.effects.folder, color)
		end
		if view.motion then
			Glow.recolor(view.motion.folder, color)
		end
	end
end

local Meditation = {}

function Meditation.start()
	-- PreSimulation runs after Roblox's own animations, so our pose wins.
	RunService.PreSimulation:Connect(function(elapsed)
		for _, player in Players:GetPlayers() do
			update(player, elapsed)
		end
	end)
	Players.PlayerRemoving:Connect(drop)
end

return Meditation
