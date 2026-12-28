--!strict
-- The nametag, aura count and glow that everyone sees on a character.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Items = require(Shared:WaitForChild("Items"))
local Lettering = require(Shared:WaitForChild("Lettering"))
local Stats = require(Shared:WaitForChild("Stats"))

-- Heights, in studs. The aura's line grows with how much you have.
local TITLE, NAME, AURA, GAP = 0.85, 1.25, 1.55, 1.1
local WIDE = 6.6 -- times as wide as the aura's line is tall
local PLAIN, MOST = 100, 2.3 -- it grows from this much aura, up to this many times bigger

local MOST_SPARKS = 16 -- a second

local Overhead = {}

-- How many times bigger the number above your head is
function Overhead.size(aura: number): number
	return math.clamp(1 + 0.22 * math.log10(math.max(aura, 1) / PLAIN), 1, MOST)
end

-- Makes room for a bigger number. The name stays just above your head.
local function resize(tag: BillboardGui, aura: number, height: number)
	local line = AURA * Overhead.size(aura)
	local tall = TITLE + line + NAME
	tag.Size = UDim2.fromScale(math.max(10, line * WIDE), tall)
	tag.StudsOffsetWorldSpace = Vector3.new(0, height + GAP + tall / 2, 0)
	for _, row in { { "Title", 0, TITLE }, { "AuraGlow", TITLE, line }, { "Aura", TITLE, line }, { "PlayerName", TITLE + line, NAME } } :: { { any } } do
		local item = tag:FindFirstChild(row[1])
		if item and item:IsA("GuiObject") then
			item.Position = UDim2.fromScale(0, row[2] / tall)
			item.Size = UDim2.fromScale(1, row[3] / tall)
		end
	end
end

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
	tag.LightInfluence = 0 -- so the glow shows at any time of day
	tag.MaxDistance = 180
	tag.AlwaysOnTop = true -- so auras, flames and pets never cover it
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
	-- It hangs from the root, because Roblox swaps the head for a new one while an
	-- avatar loads, and anything on the old head is lost.
	tag:SetAttribute("Height", math.max(1.5, (head :: BasePart).Position.Y - (root :: BasePart).Position.Y))
	tag.Parent = root

	local particles = Instance.new("ParticleEmitter")
	particles.Name = "AuraParticles"
	particles.Speed = NumberRange.new(2, 4)
	particles.Lifetime = NumberRange.new(0.8, 1.4)
	particles.SpreadAngle = Vector2.new(180, 180)
	-- Small, soft and see-through, so a big aura never hides the player in it
	particles.LightEmission = 0.25
	particles.Size = NumberSequence.new(0.32, 0)
	particles.Transparency = NumberSequence.new(0.35, 1)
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
	local root = character:FindFirstChild("HumanoidRootPart")
	local tag = root and root:FindFirstChild("NameTag")
	if not tag or not tag:IsA("BillboardGui") then
		return -- still being made
	end
	local arena = player:GetAttribute("Arena") :: string?
	tag.Enabled = not (arena and string.sub(arena, 1, 7) == "Opening") -- nothing over your head in the opening fight
	resize(tag, aura, tag:GetAttribute("Height") :: number)
	local letters = tag:FindFirstChild("Aura")
	if letters and letters:IsA("Frame") then
		Lettering.set(letters, message)
	end
	local glow = tag:FindFirstChild("AuraGlow")
	if glow and glow:IsA("TextLabel") then
		glow.Visible = not training -- the number stays, but nothing glows during a workout
		glow.Text = message
		glow.TextColor3 = color
	end
	local titleLabel = tag:FindFirstChild("Title")
	if titleLabel and titleLabel:IsA("TextLabel") then
		local title = Items.find(player:GetAttribute("Title") :: string? or "")
		local vip = player:GetAttribute("Vip") == true
		titleLabel.Text = (if vip then "[VIP] " else "") .. (if title then title.name else "")
		titleLabel.TextColor3 = if title and not vip then title.color else Color3.fromRGB(255, 215, 70)
	end
	local stroke = tag:FindFirstChild("GlowStroke", true)
	if stroke and stroke:IsA("UIStroke") then
		stroke.Color = color
	end
	local particles = character:FindFirstChild("AuraParticles", true)
	if particles and particles:IsA("ParticleEmitter") then
		particles.Rate = if training then 0 else math.min(MOST_SPARKS, tier.rate * 0.4)
		particles.Color = ColorSequence.new(color)
	end
	local light = character:FindFirstChild("AuraLight", true)
	if light and light:IsA("PointLight") then
		light.Color = color
		light.Brightness = if tier.rate > 0 and not training then 0.7 else 0
	end
end

return Overhead
