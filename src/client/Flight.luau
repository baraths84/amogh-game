--!strict
-- Steering while you fly. Look where you want to go and move that way. Holding
-- jump takes you straight up. The server says when a flight starts and ends.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Stats = require(Shared:WaitForChild("Stats"))
local Glow = require(script.Parent.Glow)

local LIFT_SECONDS, LIFT_SPEED = 0.45, 34
local GLIDE_SPEED = 24 -- the fastest you drop after a flight, until you land

local player = Players.LocalPlayer
local flyRemote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Fly") :: RemoteEvent
local velocity = Vector3.zero
local liftUntil = 0
local gliding = false

local Flight = {}

local function stat(name: string): number
	return player:GetAttribute(name) :: number? or 0
end

function Flight.unlocked(): boolean
	return stat("Aura") >= Config.FlyAura
end

local function left(name: string): number
	return math.max(0, stat(name) - Workspace:GetServerTimeNow())
end

-- What the fly button says, and whether it can be pressed
function Flight.label(): (string, boolean)
	local flying, wait = left("Flying"), left("FlyReadyAt")
	if flying > 0 then
		return `LAND\n{math.ceil(flying)}s`, true
	elseif wait > 0 then
		return `FLY\n{math.ceil(wait)}s`, false
	end
	return if UserInputService.TouchEnabled then "FLY" else "FLY (R)", true
end

function Flight.toggle()
	if player:GetAttribute("Flying") then
		flyRemote:FireServer(false)
	elseif Flight.unlocked() and left("FlyReadyAt") == 0 and not player:GetAttribute("Arena") and not player:GetAttribute("Station") then
		flyRemote:FireServer(true)
	end
end

local function steer(humanoid: Humanoid, root: BasePart, elapsed: number)
	local camera = Workspace.CurrentCamera
	local move = humanoid.MoveDirection
	local climb = 0
	if camera and move.Magnitude > 0.1 then
		-- Looking up while moving forward climbs, and looking down dives.
		local look = camera.CFrame.LookVector
		local ahead = Vector3.new(look.X, 0, look.Z)
		if ahead.Magnitude > 0.05 then
			climb = look.Y * move:Dot(ahead.Unit) * 1.2
		end
	end
	if UserInputService:IsKeyDown(Enum.KeyCode.Space) or UserInputService:IsKeyDown(Enum.KeyCode.ButtonA) then
		climb = 0.8
	end
	local goal = Vector3.new(move.X, math.clamp(climb, -1, 1), move.Z) * Config.FlySpeed
	if os.clock() < liftUntil then
		goal = Vector3.new(goal.X, LIFT_SPEED, goal.Z)
	end
	-- Soft edges to the sky
	local at = root.Position
	if at.Y > Config.FlyTop then
		goal = Vector3.new(goal.X, math.min(goal.Y, -8), goal.Z)
	end
	local out = Vector3.new(at.X, 0, at.Z)
	if out.Magnitude > Config.FlyReach and goal:Dot(out) > 0 then
		goal = -out.Unit * 12 + Vector3.new(0, goal.Y, 0)
	end
	velocity = velocity:Lerp(goal, math.min(1, elapsed * 7))
	root.AssemblyLinearVelocity = velocity
end

function Flight.start()
	player:GetAttributeChangedSignal("Flying"):Connect(function()
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if player:GetAttribute("Flying") then
			liftUntil = os.clock() + LIFT_SECONDS
			velocity = Vector3.zero
			if humanoid then
				humanoid:ChangeState(Enum.HumanoidStateType.Freefall)
			end
			if root and root:IsA("BasePart") then
				local color = Stats.auraColor(stat("Aura"), player:GetAttribute("Style") :: string? or "")
				Glow.ripple(root.Position - Vector3.new(0, 2.8, 0), color, 9, 0.7)
				Glow.sparks(root.Position - Vector3.new(0, 2, 0), color, 24, 26)
			end
		else
			gliding = true
		end
	end)
	RunService.PreSimulation:Connect(function(elapsed)
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if not root or not root:IsA("BasePart") or not humanoid then
			return
		end
		if player:GetAttribute("Flying") then
			steer(humanoid, root, elapsed)
		elseif gliding then
			local falling = root.AssemblyLinearVelocity
			if humanoid.FloorMaterial ~= Enum.Material.Air then
				gliding = false
			elseif falling.Y < -GLIDE_SPEED then
				root.AssemblyLinearVelocity = Vector3.new(falling.X, -GLIDE_SPEED, falling.Z)
			end
		end
	end)
end

return Flight
