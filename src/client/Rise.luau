--!strict
-- What happens when aura goes up. Small gains pull lights into you. A new rank,
-- or a big number, sends up a pillar that players nearby see too.
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Stats = require(Shared:WaitForChild("Stats"))
local Glow = require(script.Parent.Glow)
local Sounds = require(script.Parent.Sounds)

local SMALL_EVERY = 0.8
local VIEW_DISTANCE = 120
local MILESTONES = { Config.FormAura, Config.DoubleJumpAura, Config.FlyAura, Config.WarpAura, Config.SlamAura, Config.CloneAura, 5000, 10000, 25000, 50000, 100000, 250000, 1000000 }

local player = Players.LocalPlayer
local Rise = {}
local nextSmall = 0
local counter: UIScale
local deep: () -> ()

local function rootOf(who: Player): BasePart?
	local root = who.Character and who.Character:FindFirstChild("HumanoidRootPart")
	return if root and root:IsA("BasePart") then root else nil
end

local function colorOf(who: Player): Color3
	return Stats.auraColor(who:GetAttribute("Aura") :: number? or 0, who:GetAttribute("Style") :: string? or "")
end

local function bounce(size: number)
	counter.Scale = size
	TweenService:Create(counter, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
end

-- Lights curl in from around you and sink into your chest.
local function small(root: BasePart, color: Color3)
	for i = 1, 4 do
		local orb = Glow.orb(color, Workspace, 0.2, 0.25)
		orb.Name = "AuraIn"
		local angle, started = i * math.pi / 2 + math.random(), os.clock()
		task.spawn(function()
			while root.Parent do
				local along = (os.clock() - started) / (0.45 + i * 0.03)
				if along >= 1 then
					break
				end
				local out = 4.5 * (1 - along * along)
				local turn = angle + along * 2.6
				orb.CFrame = CFrame.new(root.Position + Vector3.new(math.cos(turn) * out, -2 + along * 2.4, math.sin(turn) * out))
				task.wait()
			end
			orb:Destroy()
		end)
	end
	task.delay(0.5, function()
		if root.Parent then
			Glow.swell(root.Position, color, 3.4, 0.35, 0.88)
		end
	end)
end

local function big(root: BasePart, color: Color3)
	local floor = root.Position - Vector3.new(0, 2.8, 0)
	local pillar = Glow.hidden("RisePillar", Workspace)
	pillar.Shape = Enum.PartType.Cylinder
	pillar.Material = Enum.Material.Neon
	pillar.Color = color
	pillar.Transparency = 0.75
	pillar.Size = Vector3.new(2, 9, 9)
	pillar.CFrame = CFrame.new(floor) * CFrame.Angles(0, 0, math.pi / 2)
	TweenService:Create(pillar, TweenInfo.new(1.3, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), {
		Size = Vector3.new(90, 1.5, 1.5),
		CFrame = CFrame.new(floor + Vector3.new(0, 45, 0)) * CFrame.Angles(0, 0, math.pi / 2),
		Transparency = 1,
	}):Play()
	task.delay(1.4, function()
		pillar:Destroy()
	end)
	for i = 0, 5 do -- rings climbing up around you
		task.delay(i * 0.1, function()
			Glow.ripple(floor + Vector3.new(0, i * 1.7, 0), color, 8 - i * 0.8, 0.8, nil, 0.45)
		end)
	end
	Glow.sparks(root.Position, color, 40, 30)
	Glow.blast(root.Position, color, 6)
	local fire = Glow.hidden("RiseFire", Workspace)
	fire.Size = Vector3.new(6, 0.4, 6)
	fire.CFrame = CFrame.new(floor)
	local flames = Glow.blaze(fire, color, 0.4)
	task.delay(0.9, function()
		for _, emitter in flames do
			emitter.Enabled = false
		end
		task.wait(1)
		fire:Destroy()
	end)
	Glow.ripple(floor, color, 18, 1.2, nil, 0.6)
end

local function passed(before: number, after: number): boolean
	if Stats.auraTier(before) ~= Stats.auraTier(after) then
		return true
	end
	for _, mark in MILESTONES do
		if before < mark and after >= mark then
			return true
		end
	end
	return false
end

local function watch(who: Player)
	local last = who:GetAttribute("Aura") :: number?
	who:GetAttributeChangedSignal("Aura"):Connect(function()
		local aura = who:GetAttribute("Aura") :: number? or 0
		local before = last
		last = aura
		local root, camera = rootOf(who), Workspace.CurrentCamera
		if not before or aura <= before or not root or not camera or who:GetAttribute("Station") then
			return
		end
		if (camera.CFrame.Position - root.Position).Magnitude > VIEW_DISTANCE then
			return
		end
		if passed(before, aura) then
			big(root, colorOf(who))
			if who == player then
				bounce(1.3)
				deep()
			end
		elseif who == player and math.floor(aura) > math.floor(before) and os.clock() >= nextSmall then
			nextSmall = os.clock() + SMALL_EVERY
			small(root, colorOf(who))
			bounce(1.1)
		end
	end)
end

-- panel is the part of the display that shows your aura
function Rise.start(panel: GuiObject)
	counter = Instance.new("UIScale")
	counter.Parent = panel
	deep = Sounds.phonk("Deep", player:WaitForChild("PlayerGui"))
	Players.PlayerAdded:Connect(watch)
	for _, who in Players:GetPlayers() do
		watch(who)
	end
end

return Rise
