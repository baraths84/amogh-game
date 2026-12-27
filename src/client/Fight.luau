--!strict
-- Your aura powers: aiming, blasting, bursting, shielding, and how they look.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Stats = require(Shared:WaitForChild("Stats"))
local Glow = require(script.Parent.Glow)
local Popup = require(script.Parent.Popup)

local player = Players.LocalPlayer
local remotes = ReplicatedStorage:WaitForChild("Remotes")
local fireRemote = remotes:WaitForChild("Fire") :: RemoteEvent
local burstRemote = remotes:WaitForChild("Burst") :: RemoteEvent
local shieldRemote = remotes:WaitForChild("Shield") :: RemoteEvent
local boltRemote = remotes:WaitForChild("Bolt") :: RemoteEvent
local burstFxRemote = remotes:WaitForChild("BurstFx") :: RemoteEvent

local mapOnly = RaycastParams.new()
mapOnly.FilterType = Enum.RaycastFilterType.Include
mapOnly.FilterDescendantsInstances = { Workspace:WaitForChild("Map") }

type Target = { key: string, position: Vector3 }

local Fight = {}

local function stat(name: string): number
	return player:GetAttribute(name) :: number? or 0
end

function Fight.active(): boolean
	return player:GetAttribute("Arena") ~= nil
end

local function enemies(): { Target }
	local arena, team = player:GetAttribute("Arena"), player:GetAttribute("Team")
	local found: { Target } = {}
	for _, bot in Workspace:WaitForChild("Bots"):GetChildren() do
		if bot:GetAttribute("Arena") == arena and bot:GetAttribute("Team") ~= team then
			table.insert(found, { key = bot.Name, position = bot:GetAttribute("Position") :: Vector3 })
		end
	end
	for _, other in Players:GetPlayers() do
		local root = other.Character and other.Character:FindFirstChild("HumanoidRootPart")
		if
			other ~= player
			and other:GetAttribute("Arena") == arena
			and other:GetAttribute("Team") ~= team
			and root
			and root:IsA("BasePart")
		then
			table.insert(found, { key = "p" .. other.UserId, position = root.Position })
		end
	end
	return found
end

-- An orb of aura that flies from one place to another
local function drawBolt(from: Vector3, to: Vector3, seconds: number, color: Color3)
	local orb = Glow.orb(color, Workspace)
	orb.Name = "Blast"
	orb.Size = Vector3.new(1.1, 1.1, 1.1)
	orb.CFrame = CFrame.new(from)
	TweenService:Create(orb, TweenInfo.new(seconds, Enum.EasingStyle.Linear), { Position = to }):Play()
	task.delay(seconds, function()
		Glow.ripple(to, color, 2.2, 0.25)
		orb:Destroy()
	end)
end

local lastShot = 0
function Fight.blast()
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local camera = Workspace.CurrentCamera
	if not Fight.active() or not root or not root:IsA("BasePart") or not camera then
		return
	end
	if os.clock() - lastShot < Config.BlastSeconds then
		return
	end
	lastShot = os.clock()

	-- Aim where the mouse points. On a phone or controller, aim ahead and
	-- lock on more easily.
	local mouse = UserInputService.MouseEnabled
	local view = camera.ViewportSize
	local point = if mouse then UserInputService:GetMouseLocation() else Vector2.new(view.X / 2, view.Y / 2)
	local ray = camera:ViewportPointToRay(point.X, point.Y)
	local direction = ray.Direction.Unit
	local best: Target? = nil
	local bestAngle = math.rad(if mouse then 9 else 40)
	for _, target in enemies() do
		local offset = target.position - ray.Origin
		local angle = math.acos(math.clamp(direction:Dot(offset.Unit), -1, 1))
		local reach = target.position - root.Position
		if
			angle < bestAngle
			and reach.Magnitude <= Config.BlastRange
			and not Workspace:Raycast(root.Position, reach, mapOnly)
		then
			best, bestAngle = target, angle
		end
	end

	local color = Stats.auraColor(stat("Aura"), player:GetAttribute("Style") :: string? or "")
	local from = root.Position + Vector3.new(0, 1, 0)
	if best then
		drawBolt(from, best.position, 0.1, color)
		Popup.world(best.position, `-{math.floor(Stats.damage(stat("Strength"), stat("Rebirths")))}`, Color3.fromRGB(255, 235, 120))
		fireRemote:FireServer(best.key, best.position)
	else
		local far = ray.Origin + direction * 80
		drawBolt(from, far, 0.15, color)
		fireRemote:FireServer("", far)
	end
end

function Fight.burst()
	if Fight.active() and stat("Charge") >= 100 then
		burstRemote:FireServer()
	end
end

local shieldReady = 0
function Fight.shield()
	if Fight.active() and os.clock() >= shieldReady then
		shieldReady = os.clock() + Config.ShieldCooldown
		shieldRemote:FireServer()
	end
end

function Fight.shieldWait(): number
	return math.max(0, shieldReady - os.clock())
end

local bubbles: { [Player]: BasePart } = {}
function Fight.updateShields()
	for _, other in Players:GetPlayers() do
		local root = other.Character and other.Character:FindFirstChild("HumanoidRootPart")
		local bubble = bubbles[other]
		if other:GetAttribute("Shielded") and root and root:IsA("BasePart") then
			if not bubble then
				bubble = Glow.hidden("ShieldBubble", Workspace);
				(bubble :: Part).Shape = Enum.PartType.Ball
				bubble.Material = Enum.Material.Neon
				bubble.Color = Color3.fromRGB(120, 220, 255)
				bubble.Transparency = 0.7
				bubble.Size = Vector3.new(8, 8, 8)
				bubbles[other] = bubble
			end
			bubble.CFrame = CFrame.new(root.Position)
		elseif bubble then
			bubble:Destroy()
			bubbles[other] = nil
		end
	end
end

function Fight.start()
	boltRemote.OnClientEvent:Connect(drawBolt)
	burstFxRemote.OnClientEvent:Connect(function(at: Vector3, radius: number, color: Color3)
		for i = 0, 2 do
			task.delay(i * 0.08, function()
				Glow.ripple(at + Vector3.new(0, i - 2, 0), color, radius, 0.5)
			end)
		end
	end)
	Players.PlayerRemoving:Connect(function(other)
		if bubbles[other] then
			bubbles[other]:Destroy()
			bubbles[other] = nil
		end
	end)
end

return Fight
