--!strict
-- The nametag, aura count and glow that everyone sees on a character.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Items = require(Shared:WaitForChild("Items"))
local Lettering = require(Shared:WaitForChild("Lettering"))
local Stats = require(Shared:WaitForChild("Stats"))

local Overhead = {}

local function label(name: string, y: number, height: number, parent: Instance): TextLabel
	local text = Instance.new("TextLabel")
	text.Name = name
	text.BackgroundTransparency = 1
	text.Position = UDim2.fromScale(0, y)
	text.Size = UDim2.fromScale(1, height)
	text.FontFace = Font.new("rbxasset://fonts/families/Kalam.json", Enum.FontWeight.Bold)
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
	tag.Size = UDim2.fromScale(10, 3.6)
	tag.StudsOffset = Vector3.new(0, 3.2, 0)
	tag.LightInfluence = 0 -- so the glow shows at any time of day
	tag.MaxDistance = 250
	-- The aura count is chrome lettering over a thick soft outline in the aura's
	-- color, which looks like a glow. Each player's screen makes GlowStroke pulse.
	label("Title", 0, 0.24, tag).Text = ""
	local glow = label("AuraGlow", 0.24, 0.4, tag)
	glow.TextStrokeTransparency = 1
	local stroke = Instance.new("UIStroke")
	stroke.Name = "GlowStroke"
	stroke.Thickness = 6
	stroke.Transparency = 0.5
	stroke.Parent = glow
	local aura = Instance.new("Frame")
	aura.Name = "Aura"
	aura.BackgroundTransparency = 1
	aura.Position = glow.Position
	aura.Size = glow.Size
	aura.ZIndex = 2
	aura.Parent = tag
	Lettering.write("", nil, aura, Vector2.new(0.008, 0.09))
	label("PlayerName", 0.64, 0.36, tag).Text = player.DisplayName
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

	Overhead.refresh(character, player)
end

function Overhead.refresh(character: Model, player: Player)
	local aura = player:GetAttribute("Aura") :: number? or 0
	local tier = Stats.auraTier(aura)
	local color = Stats.auraColor(aura, player:GetAttribute("Style") :: string? or "")
	local training = player:GetAttribute("Station") ~= nil -- no aura while working out
	local message = `{Stats.format(aura)} AURA`
	local letters = character:FindFirstChild("Aura", true)
	if letters and letters:IsA("Frame") then
		letters.Visible = not training
		Lettering.set(letters, message)
	end
	local glow = character:FindFirstChild("AuraGlow", true)
	if glow and glow:IsA("TextLabel") then
		glow.Visible = not training
		glow.Text = message
		glow.TextColor3 = color
	end
	local titleLabel = character:FindFirstChild("Title", true)
	if titleLabel and titleLabel:IsA("TextLabel") then
		local title = Items.find(player:GetAttribute("Title") :: string? or "")
		local vip = player:GetAttribute("Vip") == true
		titleLabel.Text = (if vip then "[VIP] " else "") .. (if title then title.name else "")
		titleLabel.TextColor3 = if title and not vip then title.color else Color3.fromRGB(255, 215, 70)
	end
	local stroke = character:FindFirstChild("GlowStroke", true)
	if stroke and stroke:IsA("UIStroke") then
		stroke.Color = color
	end
	local particles = character:FindFirstChild("AuraParticles", true)
	if particles and particles:IsA("ParticleEmitter") then
		particles.Rate = if training then 0 else tier.rate
		particles.Color = ColorSequence.new(color)
	end
	local light = character:FindFirstChild("AuraLight", true)
	if light and light:IsA("PointLight") then
		light.Color = color
		light.Brightness = if tier.rate > 0 and not training then 0.7 else 0
	end
end

return Overhead
