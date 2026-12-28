--!strict
-- How your own character moves. In a race you build up speed, sharp turns cost
-- some, Q or the DASH button jumps you sideways, and brainrots weigh you down.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Economy = require(Shared:WaitForChild("Economy"))
local Sounds = require(script.Parent.Sounds)
local State = require(script.Parent.State)

type Patch = { x: number, z: number, wide: number, deep: number }

local Runner = {}
Runner.racing = false
Runner.held = false -- can't move yet, during 3, 2, 1
Runner.share = 1 -- what's left of your speed after the weight
Runner.speed = 0 -- right now, for the screen
Runner.dashAt = 0 -- when you can dash again
Runner.flying = false -- being flung

local slow: { Patch }, boosts: { Patch } = {}, {}
local pace, boostUntil, dashUntil = 0, 0, 0
local dashWay, lastWay = Vector3.zero, Vector3.zero

local function body(): (BasePart?, Humanoid?)
	local character = Players.LocalPlayer.Character
	if not character then
		return nil, nil
	end
	return character:FindFirstChild("HumanoidRootPart") :: BasePart?, character:FindFirstChildOfClass("Humanoid")
end
Runner.body = body

local function over(patches: { Patch }, at: Vector3): boolean
	for _, patch in patches do
		if ((at.X - patch.x) / patch.wide) ^ 2 + ((at.Z - patch.z) / patch.deep) ^ 2 < 1 then
			return true
		end
	end
	return false
end

function Runner.weigh(kinds: { string })
	local state = State.now
	Runner.share = Economy.weightShare(Economy.weights(kinds), if state then state.strength else 0)
end

function Runner.dash()
	local root, humanoid = body()
	local now = os.clock()
	if not root or not humanoid or not Runner.racing or Runner.held or Runner.flying or now < Runner.dashAt then
		return
	end
	local way = humanoid.MoveDirection
	if way.Magnitude < 0.1 then
		way = root.CFrame.LookVector
	end
	dashWay = Vector3.new(way.X, 0, way.Z).Unit
	dashUntil, Runner.dashAt = now + 0.16, now + Config.DashWait
	Sounds.play("Whoosh", 0.7, 1.5)
end

-- Tumbles through the air to where the Husatron threw you
function Runner.fling(toD: number, toX: number, done: () -> ())
	local root, humanoid = body()
	if not root or not humanoid then
		return
	end
	Runner.flying = true
	humanoid.PlatformStand = true
	local from, started = root.Position, os.clock()
	local to = Vector3.new(toX, 3.2, -toD)
	local height = 24 + (from - to).Magnitude * 0.12
	local spinX, spinZ = 5 + math.random(3), (math.random() - 0.5) * 8
	local loop: RBXScriptConnection
	loop = RunService.PreSimulation:Connect(function()
		local share = math.min(1, (os.clock() - started) / Config.Husatron.FlingSeconds)
		if not root.Parent then
			loop:Disconnect()
			Runner.flying = false
			return
		end
		local at = from + (to - from) * share + Vector3.new(0, math.sin(share * math.pi) * height, 0)
		local left = (1 - share) * math.pi
		root.CFrame = CFrame.new(at) * CFrame.Angles(left * spinX, 0, left * spinZ)
		root.AssemblyLinearVelocity, root.AssemblyAngularVelocity = Vector3.zero, Vector3.zero
		if share >= 1 then
			loop:Disconnect()
			humanoid.PlatformStand = false
			humanoid:ChangeState(Enum.HumanoidStateType.GettingUp)
			Runner.flying = false
			pace = 0
			done()
		end
	end)
end

function Runner.reset()
	pace, boostUntil, dashUntil, Runner.dashAt = 0, 0, 0, 0
end

function Runner.start()
	local track = Workspace:WaitForChild("Map"):WaitForChild("Track")
	for _, patch in track:WaitForChild("Slow"):GetChildren() do -- lying cylinders, so Y and Z are across
		local part = patch :: BasePart
		table.insert(slow, { x = part.Position.X, z = part.Position.Z, wide = part.Size.Y / 2, deep = part.Size.Z / 2 })
	end
	for _, pad in track:WaitForChild("Boost"):GetChildren() do
		local part = pad :: BasePart
		table.insert(boosts, { x = part.Position.X, z = part.Position.Z, wide = part.Size.X * 0.7, deep = part.Size.Z * 0.6 })
	end
	UserInputService.InputBegan:Connect(function(input, used)
		if not used and (input.KeyCode == Enum.KeyCode.Q or input.KeyCode == Enum.KeyCode.LeftShift or input.KeyCode == Enum.KeyCode.ButtonB) then
			Runner.dash()
		end
	end)
	RunService.PreSimulation:Connect(function(dt)
		local root, humanoid = body()
		local state = State.now
		if not root or not humanoid or not state or Runner.flying then
			return
		end
		local now = os.clock()
		if not Runner.racing then
			humanoid.WalkSpeed = math.clamp(state.runSpeed, 24, 44) -- the plaza is no place to go too fast
			Runner.speed = humanoid.WalkSpeed
			return
		end
		if Runner.held then
			humanoid.WalkSpeed, Runner.speed, pace = 0, 0, 0
			return
		end
		local way = humanoid.MoveDirection
		if way.Magnitude > 0.1 then
			local turn = lastWay.Magnitude > 0.1 and way.X * lastWay.X + way.Z * lastWay.Z or 1
			pace = math.min(1, pace + dt * 1.1)
			if turn < 0.3 then
				pace = math.min(pace, 0.35) -- turning around
			end
			lastWay = lastWay:Lerp(way, math.min(1, dt * 10))
		else
			pace = math.max(0, pace - dt * 3)
		end
		local grounded = root.Position.Y < 6
		if grounded and over(boosts, root.Position) then
			if now > boostUntil then
				Sounds.play("Boost")
			end
			boostUntil = now + Config.BoostSeconds
			pace = 1
		end
		local speed = state.runSpeed * Runner.share * (0.55 + 0.45 * pace)
		if now < boostUntil then
			speed *= Config.BoostTimes
		elseif grounded and over(slow, root.Position) then
			speed *= Config.SlowTimes
		end
		humanoid.WalkSpeed = speed
		Runner.speed = if way.Magnitude > 0.1 then speed else 0
		if now < dashUntil then
			local push = dashWay * (Config.DashStuds / 0.16)
			root.AssemblyLinearVelocity = Vector3.new(push.X, root.AssemblyLinearVelocity.Y, push.Z)
		end
	end)
end

return Runner
