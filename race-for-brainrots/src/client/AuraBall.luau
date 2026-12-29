--!strict
-- An aura spark as a thing you can see: a glowing ball with lightning in it. Don Voltino holds one,
-- and throws it at whoever gets a new spark. VoltView.luau says where it is.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Auras = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Auras"))

local BITS, BOLTS = 4, 3 -- pieces that circle around it, and small lightnings on it
local AWAY = CFrame.new(0, -500, 0)

export type Ball = { folder: Model, core: Part, shell: Part, bits: { Part }, bolts: { Part }, trail: Trail, sparks: ParticleEmitter, light: PointLight, jump: number, at: Vector3 }

local AuraBall = {}
local random = Random.new()

local function part(parent: Instance, name: string, shape: Enum.PartType, color: Color3, clear: number): Part
	local new = Instance.new("Part")
	new.Name = name
	new.Shape = shape
	new.Anchored = true
	new.CanCollide, new.CanTouch, new.CanQuery, new.CastShadow = false, false, false, false
	new.Material = Enum.Material.Neon
	new.Color, new.Transparency, new.CFrame = color, clear, AWAY
	new.Parent = parent
	return new
end

function AuraBall.new(aura: Auras.Aura): Ball
	local folder = Instance.new("Model")
	folder.Name = "AuraBall"
	local core = part(folder, "Core", Enum.PartType.Ball, aura.light, 0)
	local shell = part(folder, "Shell", Enum.PartType.Ball, aura.main, 0.55)
	local bits, bolts = {}, {}
	for i = 1, BITS do
		bits[i] = part(folder, "Bit", Enum.PartType.Block, if i % 2 == 0 then aura.dark else aura.main, 0)
	end
	for i = 1, BOLTS do
		bolts[i] = part(folder, "Bolt", Enum.PartType.Block, aura.light, 0)
	end
	local top, low = Instance.new("Attachment"), Instance.new("Attachment")
	top.Position, low.Position = Vector3.new(0, 0.9, 0), Vector3.new(0, -0.9, 0)
	top.Parent, low.Parent = core, core
	local trail = Instance.new("Trail")
	trail.Attachment0, trail.Attachment1 = top, low
	trail.Color = ColorSequence.new(aura.light, aura.main)
	trail.Transparency = NumberSequence.new(0.1, 1)
	trail.WidthScale = NumberSequence.new(1, 0)
	trail.Lifetime, trail.LightEmission, trail.LightInfluence, trail.FaceCamera = 0.55, 0.7, 0, true
	trail.Enabled = false
	trail.Parent = core
	local sparks = Instance.new("ParticleEmitter")
	sparks.Color = ColorSequence.new(aura.light, aura.main)
	sparks.Size, sparks.Lifetime = NumberSequence.new(0.45, 0), NumberRange.new(0.4, 0.7)
	sparks.Speed, sparks.SpreadAngle, sparks.Rate = NumberRange.new(2, 5), Vector2.new(180, 180), 10
	sparks.LightEmission, sparks.LightInfluence = 1, 0
	sparks.Parent = core
	local light = Instance.new("PointLight")
	light.Color, light.Range, light.Brightness, light.Shadows = aura.main, 12, 1.6, false
	light.Parent = core
	folder.Parent = Workspace
	return { folder = folder, core = core, shell = shell, bits = bits, bolts = bolts, trail = trail, sparks = sparks, light = light, jump = 0, at = Vector3.zero }
end

-- at is its middle, size is 1 in his hand
function AuraBall.put(ball: Ball, at: Vector3, size: number, time: number)
	local beat = 1 + math.sin(time * 6) * 0.06
	ball.core.Size = Vector3.one * 1.15 * size * beat
	ball.shell.Size = Vector3.one * 1.9 * size / beat
	ball.core.CFrame, ball.shell.CFrame = CFrame.new(at), CFrame.new(at)
	for i, bit in ball.bits do
		local turn = time * 4 + i * math.pi * 2 / #ball.bits
		bit.Size = Vector3.new(0.2, 0.55, 0.2) * size
		bit.CFrame = CFrame.new(at + Vector3.new(math.cos(turn) * 1.5, math.sin(turn + i) * 0.7, math.sin(turn) * 1.5) * size) * CFrame.Angles(time * 3, turn, 0.6)
	end
	if time >= ball.jump then -- the lightning on it finds new places
		ball.jump = time + 0.12
		for _, bolt in ball.bolts do
			local way = CFrame.Angles(random:NextNumber(0, 6), random:NextNumber(0, 6), 0)
			bolt.Size = Vector3.new(0.13, 0.13, random:NextNumber(0.7, 1.2)) * size
			bolt.CFrame = CFrame.new(at) * way * CFrame.new(0, 0, -1.05 * size) * CFrame.Angles(random:NextNumber(0.6, 1.6), 0, 0)
		end
	else
		for _, bolt in ball.bolts do
			bolt.CFrame += at - ball.at
		end
	end
	ball.at = at
end

function AuraBall.remove(ball: Ball)
	ball.folder:Destroy()
end

return AuraBall
