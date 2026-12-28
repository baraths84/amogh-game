--!strict
-- Building blocks for every glowing effect.
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

export type Ring = { anchor: BasePart, radius: number }

local Glow = {}

Glow.lite = false -- the lighter effects phones get (src/client/Lite.luau)
Glow.soft = false -- fewer effects, and with Glow.off none at all (src/client/Effects.luau)
Glow.off = false

function Glow.hidden(name: string, parent: Instance): Part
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

-- A part you can see. round squashes a ball to fit the size.
function Glow.solid(name: string, size: Vector3, color: Color3, parent: Instance, round: boolean): Part
	local part = Glow.hidden(name, parent)
	part.Size = size
	part.Color = color
	part.Transparency = 0
	part.Material = Enum.Material.SmoothPlastic
	if round then
		local mesh = Instance.new("SpecialMesh")
		mesh.MeshType = Enum.MeshType.Sphere
		mesh.Parent = part
	end
	return part
end

function Glow.attach(parent: Instance, where: CFrame): Attachment
	local attachment = Instance.new("Attachment")
	attachment.CFrame = where
	attachment.Parent = parent
	return attachment
end

function Glow.beam(from: Attachment, to: Attachment, color: Color3, width: number, curve: number, parent: Instance): Beam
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
function Glow.ring(radius: number, color: Color3, parent: Instance): Ring
	local anchor = Glow.hidden("Ring", parent)
	local points = {}
	for i = 0, 3 do
		local angle = i * math.pi / 2
		points[i + 1] = Glow.attach(
			anchor,
			CFrame.new(math.cos(angle) * radius, 0, math.sin(angle) * radius) * CFrame.Angles(0, -(angle + math.pi / 2), 0)
		)
	end
	for i = 1, 4 do
		Glow.beam(points[i], points[i % 4 + 1], color, 0.22, radius * 0.5523, anchor)
	end
	return { anchor = anchor, radius = radius }
end

-- An orb with a trail behind it. size is 0.5 and life is 0.35 unless given.
function Glow.orb(color: Color3, parent: Instance, size: number?, life: number?): BasePart
	local wide = size or 0.5
	local new = Glow.hidden("Orb", parent)
	new.Shape = Enum.PartType.Ball
	new.Size = Vector3.new(wide, wide, wide)
	new.Material = Enum.Material.Neon
	new.Color = color
	new.Transparency = 0
	local trail = Instance.new("Trail")
	trail.Attachment0 = Glow.attach(new, CFrame.new(0, wide * 0.36, 0))
	trail.Attachment1 = Glow.attach(new, CFrame.new(0, -wide * 0.36, 0))
	trail.Color = ColorSequence.new(color)
	trail.LightEmission = 1
	trail.Lifetime = life or 0.35
	trail.WidthScale = NumberSequence.new(1, 0)
	trail.Transparency = NumberSequence.new(0.2, 1)
	trail.Parent = new
	return new
end

-- Energy wings, drawn on an anchor that sits behind the player
function Glow.wings(color: Color3, parent: Instance): BasePart
	local back = Glow.hidden("Wings", parent)
	for _, side in { -1, 1 } do
		for feather = 1, 5 do
			local lift = math.rad(65 - feather * 22)
			local length = 6.5 - feather * 0.6
			local root = Glow.attach(back, CFrame.new(side * 0.3, 0, 0) * CFrame.Angles(0, 0, if side > 0 then lift else math.pi - lift))
			local tip = Glow.attach(
				back,
				CFrame.new(side * math.cos(lift) * length, math.sin(lift) * length - 1.5, 0.8)
					* CFrame.Angles(0, 0, if side > 0 then lift - 0.9 else math.pi - lift + 0.9)
			)
			Glow.beam(root, tip, color, 0.6, length * 0.3, back).Width1 = 0.05
		end
	end
	return back
end

-- Lightning made of straight beams. Glow.strike moves its points.
function Glow.bolt(color: Color3, parent: Instance): { Attachment }
	local anchor = Glow.hidden("Bolt", parent)
	local points = {}
	for i = 1, 5 do
		points[i] = Glow.attach(anchor, CFrame.new(0, i, 0))
		if i > 1 then
			Glow.beam(points[i - 1], points[i], color:Lerp(Color3.new(1, 1, 1), 0.5), 0.16, 0, anchor)
		end
	end
	return points
end

function Glow.strike(points: { Attachment }, from: Vector3, to: Vector3)
	for i, point in points do
		local along = (i - 1) / (#points - 1)
		local wobble = if along > 0 and along < 1 then 1.8 else 0
		local jitter = Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * wobble
		point.WorldPosition = from:Lerp(to, along) + jitter
	end
end

-- A flat glowing disc that spreads out and fades. axis is the way it faces, up
-- unless given. faint is how see-through it starts.
function Glow.ripple(at: Vector3, color: Color3, radius: number, seconds: number, axis: Vector3?, faint: number?)
	local disc = Glow.hidden("Ripple", Workspace)
	disc.Shape = Enum.PartType.Cylinder
	disc.Material = Enum.Material.Neon
	disc.Color = color
	disc.Transparency = if Glow.off then 0.8 else faint or 0.35
	disc.Size = Vector3.new(0.12, 1, 1)
	disc.CFrame = if axis and axis.Magnitude > 0.01
		then CFrame.lookAt(at, at + axis) * CFrame.Angles(0, math.pi / 2, 0)
		else CFrame.new(at) * CFrame.Angles(0, 0, math.pi / 2)
	TweenService:Create(disc, TweenInfo.new(seconds, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Size = Vector3.new(0.12, radius * 2, radius * 2),
		Transparency = 1,
	}):Play()
	task.delay(seconds + 0.1, function()
		disc:Destroy()
	end)
end

-- A soft see-through ball
function Glow.shell(color: Color3, size: number, faint: number, parent: Instance): BasePart
	local new = Glow.hidden("Shell", parent)
	new.Shape = Enum.PartType.Ball
	new.Material = Enum.Material.Neon
	new.Color = color
	new.Transparency = faint
	new.Size = Vector3.new(size, size, size)
	return new
end

-- A ball of light that swells and fades
function Glow.swell(at: Vector3, color: Color3, size: number, seconds: number, faint: number)
	local ball = Glow.shell(color, size * 0.25, faint, Workspace)
	ball.CFrame = CFrame.new(at)
	TweenService:Create(ball, TweenInfo.new(seconds, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Size = Vector3.new(size, size, size),
		Transparency = 1,
	}):Play()
	task.delay(seconds + 0.1, function()
		ball:Destroy()
	end)
end

local function sparkles(color: Color3, parent: Instance): ParticleEmitter
	local new = Instance.new("ParticleEmitter")
	new.Color = ColorSequence.new(color:Lerp(Color3.new(1, 1, 1), 0.4), color)
	new.LightEmission = 0.45
	new.LightInfluence = 0
	new.Transparency = NumberSequence.new(0.2, 1)
	new.Parent = parent
	return new
end

-- Sparkles that drift up from a part for as long as it exists
function Glow.motes(part: Instance, color: Color3, rate: number): ParticleEmitter
	local new = sparkles(color, part)
	new.Size = NumberSequence.new(0.26, 0)
	new.Lifetime = NumberRange.new(1.2, 2.4)
	new.Speed = NumberRange.new(1.5, 4)
	new.SpreadAngle = Vector2.new(12, 12)
	new.Rate = rate * (if Glow.soft then 0.25 else 0.5)
	return new
end

-- Roblox's own soft puff of smoke. Lit up and tinted, it looks like living energy.
local PUFF = "rbxassetid://3845808160"

local function puffs(color: Color3, parent: Instance, size: number): ParticleEmitter
	local new = Instance.new("ParticleEmitter")
	new.Texture = PUFF
	new.Color = ColorSequence.new(color:Lerp(Color3.new(1, 1, 1), 0.35), color)
	new.LightInfluence = 0
	new.Rotation = NumberRange.new(0, 360)
	new.RotSpeed = NumberRange.new(-50, 50)
	new.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, size * 0.45),
		NumberSequenceKeypoint.new(0.35, size),
		NumberSequenceKeypoint.new(1, size * 0.2),
	})
	new.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.2, 0.7),
		NumberSequenceKeypoint.new(1, 1),
	})
	new.Parent = parent
	return new
end

-- Dim, drifting smoke
function Glow.mist(part: Instance, color: Color3, rate: number, size: number): ParticleEmitter
	local new = puffs(color, part, size)
	new.LightEmission = 0.25
	new.Lifetime = NumberRange.new(0.9, 1.7)
	new.Speed = NumberRange.new(0.6, 2)
	new.SpreadAngle = Vector2.new(35, 35)
	new.Rate = rate * (if Glow.soft then 0.25 else 0.5)
	return new
end

-- Aura that burns upward around a part: tall licks of energy, and thin streaks
-- of light racing through them. power is 0 to 1.
function Glow.blaze(part: Instance, color: Color3, power: number): { ParticleEmitter }
	local licks = puffs(color, part, 1.6 + power * 1.5)
	licks.Name = "Licks"
	licks.LightEmission = 0.45
	licks.Lifetime = NumberRange.new(0.45, 0.95)
	licks.Speed = NumberRange.new(5 + power * 3, 8 + power * 7)
	licks.SpreadAngle = Vector2.new(9, 9)
	licks.Squash = NumberSequence.new(0.5, 1.6)
	licks.RotSpeed = NumberRange.new(0)
	licks.Rotation = NumberRange.new(-12, 12)
	licks.Rate = (10 + power * 16) * (if Glow.lite then 0.5 else 1)
	local streaks = sparkles(color, part)
	streaks.Name = "Streaks"
	streaks.Orientation = Enum.ParticleOrientation.VelocityParallel
	streaks.Squash = NumberSequence.new(2.4)
	streaks.Size = NumberSequence.new(0.5 + power * 0.5, 0)
	streaks.Lifetime = NumberRange.new(0.4, 0.8)
	streaks.Speed = NumberRange.new(8 + power * 4, 14 + power * 10)
	streaks.SpreadAngle = Vector2.new(5, 5)
	streaks.Rate = (5 + power * 12) * (if Glow.lite then 0.4 else 1)
	return { licks, streaks }
end

-- One burst of energy: a cloud that rolls outward, with streaks flying from it
function Glow.blast(at: Vector3, color: Color3, size: number)
	local anchor = Glow.hidden("Blast", Workspace)
	anchor.CFrame = CFrame.new(at)
	local cloud = puffs(color, anchor, size)
	cloud.LightEmission = 0.5
	cloud.Lifetime = NumberRange.new(0.3, 0.65)
	cloud.Speed = NumberRange.new(size, size * 3)
	cloud.Drag = 4
	cloud.SpreadAngle = Vector2.new(180, 180)
	cloud.Rate = 0
	cloud:Emit(if Glow.off then 0 elseif Glow.lite then 5 else 12)
	local streaks = sparkles(color, anchor)
	streaks.Orientation = Enum.ParticleOrientation.VelocityParallel
	streaks.Squash = NumberSequence.new(2.6)
	streaks.Size = NumberSequence.new(size * 0.35, 0)
	streaks.Lifetime = NumberRange.new(0.2, 0.45)
	streaks.Speed = NumberRange.new(size * 5, size * 9)
	streaks.Drag = 3
	streaks.SpreadAngle = Vector2.new(180, 180)
	streaks.Rate = 0
	streaks:Emit(if Glow.off then 0 elseif Glow.lite then 6 else 14)
	task.delay(0.8, function()
		anchor:Destroy()
	end)
end

-- One puff of sparkles in every direction
function Glow.sparks(at: Vector3, color: Color3, count: number, speed: number)
	local anchor = Glow.hidden("Sparks", Workspace)
	anchor.CFrame = CFrame.new(at)
	local new = sparkles(color, anchor)
	new.Size = NumberSequence.new(0.7, 0)
	new.Lifetime = NumberRange.new(0.3, 0.65)
	new.Speed = NumberRange.new(speed * 0.4, speed)
	new.Drag = 3
	new.SpreadAngle = Vector2.new(180, 180)
	new.Rate = 0
	new:Emit(if Glow.off then 0 elseif Glow.soft then math.ceil(count * 0.3) else count)
	task.delay(0.8, function()
		anchor:Destroy()
	end)
end

-- Where attachments go in a flat pattern: out along an angle, with the beam leaving at another
local function spoke(angle: number, radius: number, height: number, leaving: number): CFrame
	return CFrame.new(math.cos(angle) * radius, height, math.sin(angle) * radius) * CFrame.Angles(0, -leaving, 0)
end

-- A flower of light with open petals
function Glow.lotus(petals: number, radius: number, color: Color3, parent: Instance): BasePart
	local anchor = Glow.hidden("Lotus", parent)
	for i = 1, petals do
		local angle = i * math.pi * 2 / petals
		for side = -1, 1, 2 do
			local from = Glow.attach(anchor, spoke(angle, radius * 0.28, 0, angle + side * 0.95))
			local to = Glow.attach(anchor, spoke(angle, radius, radius * 0.16, angle - side * 0.75))
			Glow.beam(from, to, color, 0.2, radius * 0.38, anchor)
		end
	end
	return anchor
end

-- A six-pointed star inside a ring, for the floor
function Glow.sigil(radius: number, color: Color3, parent: Instance): BasePart
	local anchor = Glow.ring(radius, color, parent).anchor
	anchor.Name = "Sigil"
	local points = {}
	for i = 1, 6 do
		points[i] = Glow.attach(anchor, spoke(i * math.pi / 3, radius, 0, 0))
	end
	for i = 1, 6 do
		Glow.beam(points[i], points[(i + 1) % 6 + 1], color, 0.13, 0, anchor)
	end
	return anchor
end

-- A sun of light that hangs behind your head
function Glow.halo(radius: number, color: Color3, parent: Instance): BasePart
	local anchor = Glow.ring(radius, color, parent).anchor
	anchor.Name = "Halo"
	for i = 1, 12 do
		local angle = i * math.pi / 6
		local from = Glow.attach(anchor, spoke(angle, radius * 1.15, 0, angle))
		local to = Glow.attach(anchor, spoke(angle, radius * (if i % 2 == 0 then 1.9 else 1.5), 0, angle))
		Glow.beam(from, to, color, 0.26, 0, anchor).Width1 = 0.03
	end
	return anchor
end

-- Turns down everything in a folder, so the person inside it stays easy to see.
-- Real Roblox adds overlapping lights together, so many faint ones still get bright.
function Glow.calm(folder: Instance)
	for _, item in folder:GetDescendants() do
		if item:IsA("Beam") then
			item.LightEmission = 0.25
			item.Transparency = NumberSequence.new(0.62)
			item.Width0 *= 0.6
			item.Width1 *= 0.6
		elseif item:IsA("Trail") then
			item.LightEmission = 0.25
			item.Transparency = NumberSequence.new(0.6, 1)
		elseif item:IsA("ParticleEmitter") then
			item.LightEmission = 0.2
			item.Transparency = NumberSequence.new(0.45, 1)
		end
	end
end

-- Changes the color of effects that already exist
function Glow.recolor(anchor: Instance, color: Color3)
	for _, item in anchor:GetDescendants() do
		if item:IsA("Beam") or item:IsA("Trail") or item:IsA("ParticleEmitter") then
			item.Color = ColorSequence.new(color)
		elseif item:IsA("PointLight") then
			item.Color = color
		elseif item:IsA("Highlight") then
			item.OutlineColor = color
			item.FillColor = color
		elseif item:IsA("BasePart") and item.Transparency < 1 and item.Name ~= "Rock" then
			item.Color = color
		end
	end
end

return Glow
