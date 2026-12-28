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
local popRemote = Sessions.remote("Pop") -- true for a pop, "gold" for a gold one, false for a bubble that got away
local leaveRemote = Sessions.remote("LeaveMat")
local users: { [string]: Player } = {}

local REACH = 2.6 -- from the middle of a mat, a little past its edge
local SETTLE = 0.2 -- how long you stand still before a set starts

local function matAt(position: Vector3): BasePart?
	for _, mat in mats:GetChildren() do
		if
			mat:IsA("BasePart")
			and math.abs(mat.Position.X - position.X) < REACH
			and math.abs(mat.Position.Z - position.Z) < REACH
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
	session.matSince = nil
	session.lastPop = os.clock()
	session.strengthCombo = 0
	character:PivotTo(CFrame.new(mat.Position.X, root.Position.Y, mat.Position.Z) * mat.CFrame.Rotation)
	root.Anchored = true
	player:SetAttribute("Meditating", false)
	player:SetAttribute("Station", mat.Name)
	Sessions.publish(player)
end

-- moving is true if you walked off. After any other ending you have to take a
-- step before the next set starts, or it would start again right away.
local function finish(player: Player, session: Session, moving: boolean)
	local station = session.station
	if not station then
		return
	end
	users[station] = nil
	session.station = nil
	session.matRest = not moving
	session.matSince = nil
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
		if humanoid and humanoid.MoveDirection.Magnitude > 0.1 then
			finish(player, session, true)
		elseif
			not root
			or not humanoid
			or root ~= session.stationRoot
			or Combat.fighterOf(player)
			or not matAt(root.Position)
			or os.clock() - session.lastPop > Config.GymIdleSeconds
		then
			finish(player, session, false)
		end
		return
	end
	local mat = root and matAt(root.Position)
	if not root or not mat or not humanoid then
		session.matSince = nil
		session.matRest = false
		session.matTold = false
	elseif humanoid.MoveDirection.Magnitude > 0.1 or Combat.fighterOf(player) or Sessions.flying(player) then
		session.matSince = nil
		session.matRest = false
	elseif not session.matRest then
		local since = session.matSince or os.clock()
		session.matSince = since
		if os.clock() - since < SETTLE then
			return
		elseif not users[mat.Name] then
			begin(player, session, root, mat)
		elseif not session.matTold then
			session.matTold = true -- it still starts by itself once the mat is free
			Sessions.notify(player, "Someone is using that. Try another mat")
		end
	end
end

popRemote.OnServerEvent:Connect(function(player: Player, popped: unknown)
	local session = Sessions.all[player]
	if not session or not session.station then
		return
	end
	if popped ~= true and popped ~= "gold" then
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
	-- Gold bubbles only come every so often, whatever the player's screen says
	session.sinceGold += 1
	local gold = popped == "gold" and session.sinceGold >= Config.Gold.every
	if gold then
		session.sinceGold = 0
	end
	Sessions.addStrength(session, Config.StrengthPerPop * Stats.training(session.strengthCombo) * (if gold then Config.Gold.times else 1))
	Sessions.publish(player)
end)

leaveRemote.OnServerEvent:Connect(function(player: Player)
	local session = Sessions.all[player]
	if session then
		finish(player, session, false)
	end
end)

local Gym = {}

-- Ends your set, so something else can move you
function Gym.leave(player: Player)
	local session = Sessions.all[player]
	if session then
		finish(player, session, false)
	end
end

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
