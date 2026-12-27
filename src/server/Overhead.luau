--!strict
-- The nametag, aura count and glow that everyone sees on a character.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Stats = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Stats"))

local Overhead = {}

local function label(name: string, y: number, height: number, parent: Instance): TextLabel
	local text = Instance.new("TextLabel")
	text.Name = name
	text.BackgroundTransparency = 1
	text.Position = UDim2.fromScale(0, y)
	text.Size = UDim2.fromScale(1, height)
	text.Font = Enum.Font.GothamBold
	text.TextScaled = true
	text.TextColor3 = Color3.new(1, 1, 1)
	text.TextStrokeTransparency = 0.4
	text.Parent = parent
	return text
end

function Overhead.attach(player: Player, character: Model)
	local head = character:WaitForChild("Head", 10)
	local root = character:WaitForChild("HumanoidRootPart", 10)
	local humanoid = character:WaitForChild("Humanoid", 10)
	if not (head and root and humanoid) then
		return
	end
	(humanoid :: Humanoid).DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None

	local tag = Instance.new("BillboardGui")
	tag.Name = "NameTag"
	tag.Size = UDim2.fromScale(7, 2)
	tag.StudsOffset = Vector3.new(0, 2.4, 0)
	tag.MaxDistance = 120
	label("Aura", 0, 0.45, tag)
	label("PlayerName", 0.45, 0.55, tag).Text = player.DisplayName
	tag.Parent = head

	local particles = Instance.new("ParticleEmitter")
	particles.Name = "AuraParticles"
	particles.Speed = NumberRange.new(2, 4)
	particles.Lifetime = NumberRange.new(0.8, 1.4)
	particles.SpreadAngle = Vector2.new(180, 180)
	particles.LightEmission = 1
	particles.Rate = 0
	particles.Parent = root

	local light = Instance.new("PointLight")
	light.Name = "AuraLight"
	light.Range = 12
	light.Brightness = 0
	light.Parent = root

	Overhead.refresh(character, player:GetAttribute("Aura") :: number? or 0)
end

function Overhead.refresh(character: Model, aura: number)
	local tier = Stats.auraTier(aura)
	local text = character:FindFirstChild("Aura", true)
	if text and text:IsA("TextLabel") then
		text.Text = `{tier.name} • {Stats.format(aura)} Aura`
		text.TextColor3 = tier.color
	end
	local particles = character:FindFirstChild("AuraParticles", true)
	if particles and particles:IsA("ParticleEmitter") then
		particles.Rate = tier.rate
		particles.Color = ColorSequence.new(tier.color)
	end
	local light = character:FindFirstChild("AuraLight", true)
	if light and light:IsA("PointLight") then
		light.Color = tier.color
		light.Brightness = if tier.rate > 0 then 2 else 0
	end
end

return Overhead
