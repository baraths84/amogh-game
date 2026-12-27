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
local Bots = require(script.Parent.Bots)
local Glow = require(script.Parent.Glow)
local Popup = require(script.Parent.Popup)
local Sounds = require(script.Parent.Sounds)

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

type Target = { key: string, position: Vector3, shielded: boolean }

local YELLOW, BLUE = Color3.fromRGB(255, 235, 120), Color3.fromRGB(120, 220, 255)
local blastSound: Sound, hitSound: Sound, hurtSound: Sound, burstSound: Sound, shieldSound: Sound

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
			table.insert(found, {
				key = bot.Name,
				position = bot:GetAttribute("Position") :: Vector3,
				shielded = bot:GetAttribute("Shielded") == true,
			})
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
			table.insert(found, { key = "p" .. other.UserId, position = root.Position, shielded = other:GetAttribute("Shielded") == true })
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

-- A slightly different pitch each time, so repeats don't grate
local function play(sound: Sound, pitch: number)
	sound.PlaybackSpeed = pitch * (0.94 + math.random() * 0.12)
	sound:Play()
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
	play(blastSound, 0.7)
	if best then
		drawBolt(from, best.position, 0.1, color)
		if best.shielded then
			Popup.world(best.position, "BLOCKED", BLUE)
		else
			Popup.world(best.position, `-{math.floor(Stats.damage(stat("Strength"), stat("Rebirths")))}`, YELLOW)
			play(hitSound, 1.3)
		end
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
		play(shieldSound, 0.5)
	end
end

function Fight.shieldWait(): number
	return math.max(0, shieldReady - os.clock())
end

-- Shows a bubble around everyone who is blocking.
local bubbles: { [Instance]: BasePart } = {}
function Fight.updateShields()
	local blocking: { [Instance]: Vector3 } = {}
	for _, other in Players:GetPlayers() do
		local root = other.Character and other.Character:FindFirstChild("HumanoidRootPart")
		if other:GetAttribute("Shielded") and root and root:IsA("BasePart") then
			blocking[other] = root.Position
		end
	end
	for _, bot in Workspace:WaitForChild("Bots"):GetChildren() do
		local position = Bots.position(bot)
		if bot:GetAttribute("Shielded") and position then
			blocking[bot] = position
		end
	end
	for owner, position in blocking do
		local bubble = bubbles[owner]
		if not bubble then
			local new = Glow.hidden("ShieldBubble", Workspace)
			new.Shape = Enum.PartType.Ball
			new.Material = Enum.Material.Neon
			new.Color = BLUE
			new.Transparency = 0.7
			new.Size = Vector3.new(8, 8, 8)
			bubbles[owner] = new
			bubble = new
		end
		bubble.CFrame = CFrame.new(position)
	end
	for owner, bubble in table.clone(bubbles) do
		if not blocking[owner] then
			bubble:Destroy()
			bubbles[owner] = nil
		end
	end
end

function Fight.start()
	local gui = player:WaitForChild("PlayerGui")
	blastSound = Sounds.new("electronicpingshort", 0.12, gui)
	hitSound = Sounds.new("Kerplunk", 0.2, gui)
	hurtSound = Sounds.new("splat", 0.2, gui)
	burstSound = Sounds.new("collide", 0.35, gui)
	shieldSound = Sounds.new("electronicpingshort", 0.25, gui)
	local health = stat("Health")
	player:GetAttributeChangedSignal("Health"):Connect(function()
		if Fight.active() and stat("Health") < health then
			play(hurtSound, 0.9)
		end
		health = stat("Health")
	end)
	boltRemote.OnClientEvent:Connect(drawBolt)
	burstFxRemote.OnClientEvent:Connect(function(at: Vector3, radius: number, color: Color3)
		local camera = Workspace.CurrentCamera
		if camera and (camera.CFrame.Position - at).Magnitude < 90 then
			play(burstSound, 0.7)
		end
		for i = 0, 2 do
			task.delay(i * 0.08, function()
				Glow.ripple(at + Vector3.new(0, i - 2, 0), color, radius, 0.5)
			end)
		end
	end)
end

return Fight
