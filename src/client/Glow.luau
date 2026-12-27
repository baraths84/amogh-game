--!strict
-- Building blocks for every glowing effect.
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

export type Ring = { anchor: BasePart, radius: number }

local Glow = {}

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

function Glow.orb(color: Color3, parent: Instance): BasePart
	local new = Glow.hidden("Orb", parent)
	new.Shape = Enum.PartType.Ball
	new.Size = Vector3.new(0.5, 0.5, 0.5)
	new.Material = Enum.Material.Neon
	new.Color = color
	new.Transparency = 0
	local trail = Instance.new("Trail")
	trail.Attachment0 = Glow.attach(new, CFrame.new(0, 0.18, 0))
	trail.Attachment1 = Glow.attach(new, CFrame.new(0, -0.18, 0))
	trail.Color = ColorSequence.new(color)
	trail.LightEmission = 1
	trail.Lifetime = 0.35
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

-- A flat glowing disc that spreads out and fades
function Glow.ripple(at: Vector3, color: Color3, radius: number, seconds: number)
	local disc = Glow.hidden("Ripple", Workspace)
	disc.Shape = Enum.PartType.Cylinder
	disc.Material = Enum.Material.Neon
	disc.Color = color
	disc.Transparency = 0.35
	disc.Size = Vector3.new(0.12, 1, 1)
	disc.CFrame = CFrame.new(at) * CFrame.Angles(0, 0, math.pi / 2)
	TweenService:Create(disc, TweenInfo.new(seconds, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Size = Vector3.new(0.12, radius * 2, radius * 2),
		Transparency = 1,
	}):Play()
	task.delay(seconds + 0.1, function()
		disc:Destroy()
	end)
end

-- Changes the color of effects that already exist
function Glow.recolor(anchor: Instance, color: Color3)
	for _, item in anchor:GetDescendants() do
		if item:IsA("Beam") or item:IsA("Trail") then
			item.Color = ColorSequence.new(color)
		elseif item:IsA("BasePart") and item.Transparency < 1 then
			item.Color = color
		end
	end
end

return Glow
