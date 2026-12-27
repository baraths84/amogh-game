--!strict
-- Rebirth powers that change how you move, and the gates on locked arenas.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Stats = require(Shared:WaitForChild("Stats"))
local Glow = require(script.Parent.Glow)
local Sounds = require(script.Parent.Sounds)

local DASH_REBIRTHS, JUMP_REBIRTHS = 1, 2
local DASH_SECONDS, DASH_SPEED, DASH_COOLDOWN = 0.18, 95, 2

local player = Players.LocalPlayer
local Powers = {}
local hop: () -> ()

local function rebirths(): number
	return player:GetAttribute("Rebirths") :: number? or 0
end

local function body(): (Humanoid?, BasePart?)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	return humanoid, if root and root:IsA("BasePart") then root else nil
end

function Powers.canDash(): boolean
	return rebirths() >= DASH_REBIRTHS
end

local dashReady = 0
function Powers.dash()
	local humanoid, root = body()
	if not Powers.canDash() or not humanoid or not root or os.clock() < dashReady or humanoid.WalkSpeed == 0 or player:GetAttribute("Flying") then
		return
	end
	dashReady = os.clock() + DASH_COOLDOWN
	player:SetAttribute("Dashed", os.clock()) -- for Kairo's lesson
	local way = if humanoid.MoveDirection.Magnitude > 0.1 then humanoid.MoveDirection.Unit else root.CFrame.LookVector
	Glow.ripple(root.Position - Vector3.new(0, 2.8, 0), Color3.new(1, 1, 1), 5, 0.4)
	local ends = os.clock() + DASH_SECONDS
	local connection: RBXScriptConnection
	connection = RunService.PreSimulation:Connect(function()
		if os.clock() >= ends or not root.Parent then
			connection:Disconnect()
			return
		end
		root.AssemblyLinearVelocity = Vector3.new(way.X * DASH_SPEED, 0, way.Z * DASH_SPEED)
	end)
end

-- Jumps you get in the air: one from your aura, and one more from rebirth
local function airJumps(): number
	local fromAura = if (player:GetAttribute("Aura") :: number? or 0) >= Config.DoubleJumpAura then 1 else 0
	return fromAura + (if rebirths() >= JUMP_REBIRTHS then 1 else 0) + (if rebirths() >= Config.CloudRebirths then 1 else 0)
end

local used = 0
local lastGround, lastRequest = 0, 0
UserInputService.JumpRequest:Connect(function()
	local now = os.clock()
	-- This repeats while the button is held, and only a new press counts.
	local fresh = now - lastRequest > 0.1
	lastRequest = now
	local humanoid, root = body()
	if
		not fresh
		or not humanoid
		or not root
		or humanoid.FloorMaterial ~= Enum.Material.Air
		or now - lastGround < 0.12
		or used >= airJumps()
		or player:GetAttribute("Flying")
	then
		return
	end
	used += 1
	player:SetAttribute("AirJumped", os.clock())
	humanoid:ChangeState(Enum.HumanoidStateType.Jumping)
	local color = Stats.auraColor(player:GetAttribute("Aura") :: number? or 0, player:GetAttribute("Style") :: string? or "")
	local feet = root.Position - Vector3.new(0, 3, 0)
	Glow.ripple(feet, color, 6, 0.45)
	Glow.ripple(feet - Vector3.new(0, 0.6, 0), color, 3.5, 0.6, nil, 0.55)
	Glow.sparks(feet, color, 14, 14)
	hop()
end)

local function watchGround()
	local humanoid = body()
	if humanoid and humanoid.FloorMaterial ~= Enum.Material.Air then
		lastGround = os.clock()
		used = 0
	end
end

-- Gates only open on your own screen, once you have the rebirths.
local function openGates()
	local gates = Workspace:WaitForChild("Map"):WaitForChild("Gates")
	for _, arena in Config.Arenas do
		local gate = gates:FindFirstChild(arena.zone)
		if gate and rebirths() >= arena.rebirths then
			gate:Destroy()
		end
	end
end

function Powers.start()
	hop = Sounds.phonk("Jump", player:WaitForChild("PlayerGui"))
	RunService.PreSimulation:Connect(watchGround)
	player:GetAttributeChangedSignal("Rebirths"):Connect(openGates)
	openGates()
end

return Powers
