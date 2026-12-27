--!strict
-- The later aura powers: teleport, slam and clone. The server decides who may
-- use them and what they hit. How they look is in src/client/Arts.luau.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Skills = require(Shared:WaitForChild("Skills"))
local Combat = require(script.Parent.Combat)
local Flight = require(script.Parent.Flight)
local Sessions = require(script.Parent.Sessions)

local LANDED = 5 -- your middle is this close to the ground once you've hit it
local SLAM_SECONDS = 3 -- the longest a dive can take

local warpRemote = Sessions.remote("Warp") -- which place, by number
local slamRemote = Sessions.remote("Slam")
local cloneRemote = Sessions.remote("Clone")
local warpFxRemote = Sessions.remote("WarpFx") -- who, from, to
local slamFxRemote = Sessions.remote("SlamFx") -- who, where

local mapOnly = RaycastParams.new()
mapOnly.FilterType = Enum.RaycastFilterType.Include
mapOnly.FilterDescendantsInstances = { Workspace:WaitForChild("Map") }

local Arts = {}

-- Everything the powers have in common. Returns nil if you can't use one now.
local function ready(player: Player, aura: number, readyAt: string): (Sessions.Session?, BasePart?)
	local session = Sessions.all[player]
	local root = Sessions.rootOf(player)
	local fighter = Combat.fighterOf(player)
	if
		not session
		or not root
		or session.data.aura < aura
		or session.station
		or (fighter and fighter.frozen)
		or Workspace:GetServerTimeNow() < (player:GetAttribute(readyAt) :: number? or 0)
	then
		return nil, nil
	end
	return session, root
end

local function recharge(player: Player, readyAt: string, seconds: number)
	player:SetAttribute(readyAt, Workspace:GetServerTimeNow() + seconds)
end

warpRemote.OnServerEvent:Connect(function(player: Player, number: unknown)
	local session, root = ready(player, Config.WarpAura, "WarpReadyAt")
	local place = if type(number) == "number" then Skills.Places[number] else nil
	if not session or not root or not place or session.data.rebirths < place.rebirths or Combat.fighterOf(player) then
		return
	end
	if session.flyUntil > 0 then
		Flight.land(player, session)
	end
	session.tookOff = nil
	session.slamUntil = 0
	player:SetAttribute("Slamming", nil)
	recharge(player, "WarpReadyAt", Config.WarpCooldown)
	local from, to = root.Position, Vector3.new(place.x, place.y, place.z)
	root.AssemblyLinearVelocity = Vector3.zero;
	(player.Character :: Model):PivotTo(CFrame.new(to) * root.CFrame.Rotation)
	warpFxRemote:FireAllClients(player, from, to)
end)

slamRemote.OnServerEvent:Connect(function(player: Player)
	local session, root = ready(player, Config.SlamAura, "SlamReadyAt")
	if not session or not root then
		return
	end
	local below = Workspace:Raycast(root.Position, Vector3.new(0, -200, 0), mapOnly)
	if not below or root.Position.Y - below.Position.Y < Config.SlamHeight then
		return
	end
	if session.flyUntil > 0 then
		Flight.land(player, session)
	end
	recharge(player, "SlamReadyAt", Config.SlamCooldown)
	session.slamUntil = os.clock() + SLAM_SECONDS
	player:SetAttribute("Slamming", true)
end)

cloneRemote.OnServerEvent:Connect(function(player: Player)
	local session, root = ready(player, Config.CloneAura, "CloneReadyAt")
	if not session or not root or session.flyUntil > 0 then
		return
	end
	recharge(player, "CloneReadyAt", Config.CloneSeconds + Config.CloneCooldown)
	session.cloneUntil = os.clock() + Config.CloneSeconds
	Combat.decoy(player, root.Position, Config.CloneSeconds)
	player:SetAttribute("CloneUntil", Workspace:GetServerTimeNow() + Config.CloneSeconds)
end)

function Arts.start()
	task.spawn(function()
		while true do
			task.wait(0.05)
			for player, session in Sessions.all do
				if session.slamUntil == 0 then
					continue
				end
				local root = Sessions.rootOf(player)
				local below = root and Workspace:Raycast(root.Position, Vector3.new(0, -LANDED, 0), mapOnly)
				if below or not root or os.clock() >= session.slamUntil then
					session.slamUntil = 0
					player:SetAttribute("Slamming", nil)
				end
				if below then
					slamFxRemote:FireAllClients(player, below.Position)
					Combat.slam(player)
				end
			end
		end
	end)
end

return Arts
