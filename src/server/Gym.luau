--!strict
-- The Iron Gym. Stop on a mat to start a set, pop bubbles to do reps, and walk
-- off to finish. The bubbles are drawn on the player's own screen, so the server
-- limits how fast pops can count.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Stats = require(Shared:WaitForChild("Stats"))
local Combat = require(script.Parent.Combat)
local Sessions = require(script.Parent.Sessions)

type Session = Sessions.Session

local mats = Workspace:WaitForChild("Map"):WaitForChild("Equipment")
local popRemote = Sessions.remote("Pop") -- true for a pop, false for a bubble that got away
local leaveRemote = Sessions.remote("LeaveMat")
local users: { [string]: Player } = {}

local function matAt(position: Vector3): BasePart?
	for _, mat in mats:GetChildren() do
		if
			mat:IsA("BasePart")
			and math.abs(mat.Position.X - position.X) < 2.2
			and math.abs(mat.Position.Z - position.Z) < 2.2
			and position.Y < 8
		then
			return mat
		end
	end
	return nil
end

local function begin(player: Player, session: Session, root: BasePart, mat: BasePart)
	local character = player.Character
	if not character then
		return
	end
	users[mat.Name] = player
	session.station = mat.Name
	session.stationRoot = root
	session.onMat = true
	session.lastPop = os.clock()
	session.strengthCombo = 0
	character:PivotTo(CFrame.new(mat.Position.X, root.Position.Y, mat.Position.Z) * mat.CFrame.Rotation)
	root.Anchored = true
	player:SetAttribute("Meditating", false)
	player:SetAttribute("Station", mat.Name)
	Sessions.publish(player)
end

local function finish(player: Player, session: Session)
	local station = session.station
	if not station then
		return
	end
	users[station] = nil
	session.station = nil
	session.strengthCombo = 0
	session.stillFor = 0
	if session.stationRoot then
		session.stationRoot.Anchored = false
		session.stationRoot = nil
	end
	player:SetAttribute("Station", nil)
	Sessions.publish(player)
end

local function check(player: Player, session: Session)
	local root = Sessions.rootOf(player)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if session.station then
		if
			not root
			or not humanoid
			or root ~= session.stationRoot
			or humanoid.MoveDirection.Magnitude > 0.1
			or Combat.fighterOf(player)
			or not matAt(root.Position)
			or os.clock() - session.lastPop > Config.GymIdleSeconds
		then
			finish(player, session)
		end
		return
	end
	local mat = root and matAt(root.Position)
	if not root or not mat or not humanoid then
		session.onMat = false
	elseif not session.onMat and humanoid.MoveDirection.Magnitude <= 0.1 and not Combat.fighterOf(player) then
		if users[mat.Name] then
			session.onMat = true
			Sessions.notify(player, "Someone is using that. Try another mat")
		else
			begin(player, session, root, mat)
		end
	end
end

popRemote.OnServerEvent:Connect(function(player: Player, popped: unknown)
	local session = Sessions.all[player]
	if not session or not session.station then
		return
	end
	if popped ~= true then
		session.strengthCombo = session.strengthCombo // 2
		player:SetAttribute("StrengthCombo", session.strengthCombo)
		return
	end
	local now = os.clock()
	local limit = Config.MaxPopsPerSecond
	local fast = session.strengthCombo > 0 and now - session.strengthComboAt <= Config.FastPopSeconds
	session.popTokens = math.min(limit, session.popTokens + (now - session.lastPop) * limit)
	session.lastPop = now
	if session.popTokens < 1 then
		return
	end
	session.popTokens -= 1
	session.strengthCombo += if fast then 2 else 1
	session.strengthComboAt = now
	session.data.pops += 1
	Sessions.addStrength(session, Config.StrengthPerPop * Stats.training(session.strengthCombo))
	Sessions.publish(player)
end)

leaveRemote.OnServerEvent:Connect(function(player: Player)
	local session = Sessions.all[player]
	if session then
		finish(player, session)
	end
end)

local Gym = {}

function Gym.start()
	task.spawn(function()
		while true do
			task.wait(0.1)
			for name, player in users do
				if not Sessions.all[player] then
					users[name] = nil -- they left the game
				end
			end
			for player, session in Sessions.all do
				check(player, session)
			end
		end
	end)
end

return Gym
