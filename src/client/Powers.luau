--!strict
-- Rebirth powers that change how you move, and the gates on locked arenas.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local Glow = require(script.Parent.Glow)

local DASH_REBIRTHS, JUMP_REBIRTHS = 1, 2
local DASH_SECONDS, DASH_SPEED, DASH_COOLDOWN = 0.18, 95, 2

local player = Players.LocalPlayer
local Powers = {}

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
	if not Powers.canDash() or not humanoid or not root or os.clock() < dashReady or humanoid.WalkSpeed == 0 then
		return
	end
	dashReady = os.clock() + DASH_COOLDOWN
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

local usedJump = false
local leftGround = 0
UserInputService.JumpRequest:Connect(function()
	local humanoid, root = body()
	if not humanoid or not root then
		return
	end
	if humanoid.FloorMaterial ~= Enum.Material.Air then
		usedJump = false
		leftGround = os.clock()
	elseif rebirths() >= JUMP_REBIRTHS and not usedJump and os.clock() - leftGround > 0.25 then
		-- JumpRequest repeats while the key is held, so wait a moment first.
		usedJump = true
		humanoid:ChangeState(Enum.HumanoidStateType.Jumping)
		Glow.ripple(root.Position - Vector3.new(0, 3, 0), Color3.new(1, 1, 1), 5, 0.4)
	end
end)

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
	player:GetAttributeChangedSignal("Rebirths"):Connect(openGates)
	openGates()
end

return Powers
