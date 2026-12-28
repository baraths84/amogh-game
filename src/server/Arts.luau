--!strict
-- The later aura powers: teleport, slam and clone. The server decides who may
-- use them and what they hit. How they look is in src/client/Arts.luau.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Skills = require(Shared:WaitForChild("Skills"))
local Tour = require(Shared:WaitForChild("Tour"))
local Combat = require(script.Parent.Combat)
local Flight = require(script.Parent.Flight)
local Gym = require(script.Parent.Gym)
local Sessions = require(script.Parent.Sessions)

local LANDED = 5 -- your middle is this close to the ground once you've hit it
local MOVED = 25 -- nobody falls this far between two looks
local SLAM_SECONDS = 3 -- the longest a dive can take
local SMALLEST = 0.35 -- how big a slam is after the shortest fall

local BLINK_GAP = 1.5
local blinked: { [Player]: number } = {}
local blinkRemote = Sessions.remote("Blink") -- which stop of the tutorial, by number
local warpRemote = Sessions.remote("Warp") -- which place, by number
local afkRemote = Sessions.remote("GoAfk") -- to the AFK Island, whatever your aura
local slamRemote = Sessions.remote("Slam")
local cloneRemote = Sessions.remote("Clone")
local warpFxRemote = Sessions.remote("WarpFx") -- who, from, to
local slamFxRemote = Sessions.remote("SlamFx") -- who, where, size from 0 to 1

local mapOnly = RaycastParams.new()
mapOnly.FilterType = Enum.RaycastFilterType.Include
mapOnly.FilterDescendantsInstances = { Workspace:WaitForChild("Map") }

local Arts = {}

-- Everything the powers have in common. Returns nil if you can't use one now.
local function ready(player: Player, aura: number, readyAt: string?): (Sessions.Session?, BasePart?)
	local session = Sessions.all[player]
	local root = Sessions.rootOf(player)
	local fighter = Combat.fighterOf(player)
	if
		not session
		or not root
		or session.data.aura < aura
		or session.station
		or (fighter and fighter.frozen)
		or (readyAt and Workspace:GetServerTimeNow() < (player:GetAttribute(readyAt) :: number? or 0))
	then
		return nil, nil
	end
	return session, root
end

local function recharge(player: Player, readyAt: string, seconds: number)
	player:SetAttribute(readyAt, Workspace:GetServerTimeNow() + seconds)
end

local function travel(player: Player, session: Sessions.Session, root: BasePart, place: { x: number, y: number, z: number })
	if session.flyUntil > 0 then
		Flight.land(player, session)
	end
	session.tookOff = nil
	session.slamUntil = 0
	player:SetAttribute("Slamming", nil)
	local from, to = root.Position, Vector3.new(place.x, place.y, place.z)
	root.AssemblyLinearVelocity = Vector3.zero;
	(player.Character :: Model):PivotTo(CFrame.new(to) * root.CFrame.Rotation)
	warpFxRemote:FireAllClients(player, from, to)
end

-- Kairo's tutorial takes you from place to place. Never out of a fight.
blinkRemote.OnServerEvent:Connect(function(player: Player, number: unknown)
	local stop = if type(number) == "number" then Tour.Stops[number] else nil
	local session, root = Sessions.all[player], Sessions.rootOf(player)
	local now = os.clock()
	if not stop or not session or not root or Combat.fighterOf(player) or now < (blinked[player] or 0) + BLINK_GAP then
		return
	end
	blinked[player] = now
	Gym.leave(player)
	travel(player, session, root, { x = stop.spot[1], y = 3.6, z = stop.spot[2] })
	local at = Vector3.new(stop.spot[1], 3.6, stop.spot[2]);
	(player.Character :: Model):PivotTo(CFrame.lookAt(at, Vector3.new(stop.look[1], 3.6, stop.look[2])))
end)
Players.PlayerRemoving:Connect(function(player: Player)
	blinked[player] = nil
end)

warpRemote.OnServerEvent:Connect(function(player: Player, number: unknown)
	local session, root = ready(player, Config.WarpAura, "WarpReadyAt")
	local place = if type(number) == "number" then Skills.Places[number] else nil
	if session and root and place and session.data.top >= place.rebirths and not Combat.fighterOf(player) then
		recharge(player, "WarpReadyAt", Config.WarpCooldown)
		travel(player, session, root, place)
	end
end)

afkRemote.OnServerEvent:Connect(function(player: Player)
	local session, root = ready(player, 0)
	for _, place in Skills.Places do
		if place.name == "AFK Island" and session and root and not Combat.fighterOf(player) then
			travel(player, session, root, place)
		end
	end
end)

slamRemote.OnServerEvent:Connect(function(player: Player)
	local session, root = ready(player, Config.SlamAura)
	if not session or not root or session.slamUntil > 0 then
		return
	end
	local below = Workspace:Raycast(root.Position, Vector3.new(0, -200, 0), mapOnly)
	if not below or root.Position.Y - below.Position.Y < Config.SlamHeight then
		return
	end
	if session.flyUntil > 0 then
		Flight.land(player, session)
	end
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

-- Watches how far someone falls. Diving, landing after a flight and any long
-- fall all end in a slam. It only hurts rivals once you have the slam's aura.
local function falling(player: Player, session: Sessions.Session)
	local root = Sessions.rootOf(player)
	if not root then
		session.peak, session.flew, session.slamUntil = nil, false, 0
		player:SetAttribute("Slamming", nil)
		return
	end
	local height = root.Position.Y
	if math.abs(height - session.lastHeight) > MOVED then
		session.peak, session.flew = nil, false -- teleported, not fallen
	end
	session.lastHeight = height
	if session.flyUntil > 0 then
		session.peak, session.flew = height, true
		return
	end
	local below = Workspace:Raycast(root.Position, Vector3.new(0, -LANDED, 0), mapOnly)
	local dived = session.slamUntil > 0
	if not below then
		session.peak = math.max(session.peak or height, height)
		if dived and os.clock() >= session.slamUntil then
			session.slamUntil = 0
			player:SetAttribute("Slamming", nil)
		end
		return
	end
	local fell = (session.peak or height) - height
	if dived or fell >= Config.SlamFall or (session.flew and session.peak) then
		slamFxRemote:FireAllClients(player, below.Position, if dived then 1 else math.clamp(fell / Config.SlamFull, SMALLEST, 1))
		if session.data.aura >= Config.SlamAura then
			Combat.slam(player)
		end
	end
	session.peak, session.flew, session.slamUntil = nil, false, 0
	if dived then
		player:SetAttribute("Slamming", nil)
	end
end

function Arts.start()
	task.spawn(function()
		while true do
			task.wait(0.05)
			for player, session in Sessions.all do
				falling(player, session)
			end
		end
	end)
end

return Arts
