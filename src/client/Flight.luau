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
local Chrome = require(script.Parent.Chrome)
local Glow = require(script.Parent.Glow)

local LIFT_SECONDS, LIFT_SPEED = 0.5, 38
local GLIDE_SPEED = 24 -- the fastest you drop after a flight that ends over a gap
local CLEARANCE = 4 -- the closest your middle gets to the ground in flight
local JUMP_HOLD = 0.2 -- a held jump button asks again at least this often

type Engine = { folder: Folder, push: LinearVelocity, turn: AlignOrientation }

local player = Players.LocalPlayer
local flyRemote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Fly") :: RemoteEvent
local velocity = Vector3.zero
local liftUntil = 0
local lastJump = 0
local gliding = false
local engine: Engine? = nil
local controls: any = nil
local tell: (string) -> ()

local mapOnly = RaycastParams.new()
mapOnly.FilterType = Enum.RaycastFilterType.Include
mapOnly.FilterDescendantsInstances = { Workspace:WaitForChild("Map") }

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

-- How the fly button should look
function Flight.button(): Chrome.PowerState
	local flying, wait = left("Flying"), left("FlyReadyAt")
	if flying > 0 then
		return { word = "LAND", seconds = flying, share = flying / Stats.flySeconds(stat("Aura"), stat("Top")), active = true }
	elseif wait > 0 then
		return { word = "FLY", seconds = wait, share = wait / Config.FlyCooldown }
	end
	return { word = "FLY" }
end

-- Takes off or lands. If you can't fly right now, it says why.
function Flight.toggle()
	if player:GetAttribute("Flying") then
		flyRemote:FireServer(false)
	elseif player:GetAttribute("World") == "Under" then
		tell("There's no sky to fly in down here. You can't fly in the Under")
	elseif not Flight.unlocked() then
		tell(`You need {Config.FlyAura} aura to fly. You have {Stats.format(stat("Aura"))}`)
	elseif player:GetAttribute("Arena") then
		tell("You can't fly during a fight")
	elseif player:GetAttribute("Station") then
		tell("Finish your workout first, then fly")
	elseif left("FlyReadyAt") > 0 then
		tell(`Your wings are recharging. {math.ceil(left("FlyReadyAt"))}s to go`)
	else
		flyRemote:FireServer(true)
	end
end

local function cutEngine()
	if engine then
		engine.folder:Destroy()
		engine = nil
	end
end

-- The forces that hold you up. Setting your speed alone isn't enough, because
-- a character standing on the ground pulls itself back down.
local function startEngine(root: BasePart): Engine
	cutEngine()
	local folder = Instance.new("Folder")
	folder.Name = "FlightEngine"
	local hold = Instance.new("Attachment")
	hold.Name = "FlightHold"
	hold.Parent = root
	folder.Destroying:Connect(function()
		hold:Destroy()
	end)
	local push = Instance.new("LinearVelocity")
	push.Attachment0 = hold
	push.RelativeTo = Enum.ActuatorRelativeTo.World
	push.VelocityConstraintMode = Enum.VelocityConstraintMode.Vector
	push.MaxForce = root.AssemblyMass * 900 -- strong enough to steer, too weak to push through walls
	push.VectorVelocity = Vector3.new(0, LIFT_SPEED, 0)
	push.Parent = folder
	local turn = Instance.new("AlignOrientation")
	turn.Mode = Enum.OrientationAlignmentMode.OneAttachment
	turn.Attachment0 = hold
	turn.MaxTorque = math.huge
	turn.Responsiveness = 18
	turn.CFrame = root.CFrame.Rotation
	turn.Parent = folder
	folder.Parent = root
	local new = { folder = folder, push = push, turn = turn }
	engine = new
	return new
end

-- The way you're steering, flat along the ground
local function heading(humanoid: Humanoid, camera: Camera): Vector3
	local move = humanoid.MoveDirection
	if move.Magnitude > 0.1 or not controls then
		return move
	end
	-- Straight from the keys or thumbstick, in case your character isn't told
	local ok, raw = pcall(function(): Vector3
		return controls:GetMoveVector()
	end)
	if not ok or raw.Magnitude < 0.1 then
		return Vector3.zero
	end
	local world = camera.CFrame:VectorToWorldSpace(raw)
	local flat = Vector3.new(world.X, 0, world.Z)
	return if flat.Magnitude > 0.05 then flat.Unit * math.min(1, raw.Magnitude) else Vector3.zero
end

local function steer(humanoid: Humanoid, root: BasePart, elapsed: number)
	local camera = Workspace.CurrentCamera
	local now = os.clock()
	-- In this state your character applies no forces of its own.
	if humanoid:GetState() ~= Enum.HumanoidStateType.Physics then
		humanoid:ChangeState(Enum.HumanoidStateType.Physics)
	end
	local running = engine
	local using: Engine = if running and running.folder.Parent == root then running else startEngine(root)
	if not camera then
		return
	end

	local move = heading(humanoid, camera)
	local climb = 0
	if move.Magnitude > 0.1 then
		-- Looking up while moving forward climbs, and looking down dives.
		local look = camera.CFrame.LookVector
		local ahead = Vector3.new(look.X, 0, look.Z)
		if ahead.Magnitude > 0.05 then
			climb = look.Y * move:Dot(ahead.Unit) * 1.2
		end
	end
	if now - lastJump < JUMP_HOLD or UserInputService:IsKeyDown(Enum.KeyCode.Space) then
		climb = 0.8
	end
	local goal = Vector3.new(move.X, math.clamp(climb, -1, 1), move.Z) * Config.FlySpeed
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
	-- Skims over the ground instead of scraping along it
	local floor = Workspace:Raycast(at, Vector3.new(0, -CLEARANCE, 0), mapOnly)
	if floor then
		velocity = Vector3.new(velocity.X, math.max(velocity.Y, (CLEARANCE - (at.Y - floor.Position.Y)) * 8), velocity.Z)
	end
	if now < liftUntil then
		velocity = Vector3.new(velocity.X, LIFT_SPEED, velocity.Z)
	end
	using.push.VectorVelocity = velocity
	local face = if move.Magnitude > 0.1 then move else root.CFrame.LookVector
	face = Vector3.new(face.X, 0, face.Z)
	if face.Magnitude > 0.05 then
		using.turn.CFrame = CFrame.lookAt(Vector3.zero, face)
	end
end

local function body(): (Humanoid?, BasePart?)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	return character and character:FindFirstChildOfClass("Humanoid"), if root and root:IsA("BasePart") then root else nil
end

-- notify shows a message at the top of the screen
function Flight.start(notify: (string) -> ())
	tell = notify
	task.spawn(function()
		pcall(function()
			local module = player:WaitForChild("PlayerScripts"):WaitForChild("PlayerModule", 20)
			controls = if module then (require :: any)(module):GetControls() else nil
		end)
	end)
	UserInputService.JumpRequest:Connect(function()
		lastJump = os.clock()
	end)
	player:GetAttributeChangedSignal("Flying"):Connect(function()
		local humanoid, root = body()
		if player:GetAttribute("Flying") then
			liftUntil = os.clock() + LIFT_SECONDS
			velocity = Vector3.zero
			if root then
				local color = Stats.auraColor(stat("Aura"), player:GetAttribute("Style") :: string? or "")
				Glow.ripple(root.Position - Vector3.new(0, 2.8, 0), color, 9, 0.7)
				Glow.sparks(root.Position - Vector3.new(0, 2, 0), color, 24, 26)
			end
		else
			cutEngine()
			gliding = true
			if humanoid and humanoid.Health > 0 then
				humanoid:ChangeState(Enum.HumanoidStateType.Freefall)
			end
		end
	end)
	RunService.PreSimulation:Connect(function(elapsed)
		local humanoid, root = body()
		if not root or not humanoid or humanoid.Health <= 0 then
			cutEngine()
			return
		end
		if player:GetAttribute("Flying") then
			steer(humanoid, root, elapsed)
		elseif gliding and not player:GetAttribute("Slamming") then
			local falling = root.AssemblyLinearVelocity
			if humanoid.FloorMaterial ~= Enum.Material.Air then
				gliding = false
			elseif falling.Y < -GLIDE_SPEED and not Workspace:Raycast(root.Position, Vector3.new(0, -200, 0), mapOnly) then
				root.AssemblyLinearVelocity = Vector3.new(falling.X, -GLIDE_SPEED, falling.Z)
			end
		end
	end)
end

return Flight
