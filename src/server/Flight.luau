--!strict
-- Flying. The server decides who may fly and for how long. The player's own
-- screen does the steering, in src/client/Flight.luau.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Stats = require(Shared:WaitForChild("Stats"))
local Zones = require(Shared:WaitForChild("Zones"))
local Combat = require(script.Parent.Combat)
local Sessions = require(script.Parent.Sessions)

local map = Workspace:WaitForChild("Map")
local zoneFolder = map:WaitForChild("Zones")
local flyRemote = Sessions.remote("Fly") -- true to take off, false to land early

local mapOnly = RaycastParams.new()
mapOnly.FilterType = Enum.RaycastFilterType.Include
mapOnly.FilterDescendantsInstances = { map }

local Flight = {}
Flight.Start = CFrame.new(0, 5, 0) -- where everyone starts

function Flight.land(player: Player, session: Sessions.Session)
	session.flyUntil = 0
	session.flyReady = os.clock() + Config.FlyCooldown
	player:SetAttribute("Flying", nil)
	player:SetAttribute("FlyReadyAt", Workspace:GetServerTimeNow() + Config.FlyCooldown)
end

flyRemote.OnServerEvent:Connect(function(player: Player, wants: unknown)
	local session = Sessions.all[player]
	local root = Sessions.rootOf(player)
	if not session or not root then
		return
	end
	local now = os.clock()
	if wants ~= true then
		if session.flyUntil > 0 then
			Flight.land(player, session)
		end
		return
	end
	local seconds = Stats.flySeconds(session.data.aura, session.data.top)
	if seconds == 0 or session.flyUntil > 0 or now < session.flyReady or session.station or Combat.fighterOf(player) or player:GetAttribute("World") == "Under" then
		return
	end
	local onGround = Workspace:Raycast(root.Position, Vector3.new(0, -12, 0), mapOnly) ~= nil
	session.tookOff = if onGround then root.CFrame else nil
	session.flyUntil = now + seconds
	player:SetAttribute("Flying", Workspace:GetServerTimeNow() + seconds)
end)

-- Where falling off an island puts you. A flight that ended over a gap goes back
-- to where it began.
function Flight.rescue(session: Sessions.Session): (CFrame, string)
	local spot = session.tookOff
	if spot and os.clock() < session.flyReady + Config.FlyCooldown then
		session.tookOff = nil
		return spot, "Out of aura! Back to where you took off"
	end
	return Flight.Start, "Whoops! Back to the start island"
end

-- Flying over a gate doesn't open it.
local function lockedOut(position: Vector3, rebirths: number): string?
	local zone = Zones.at(zoneFolder, position)
	for _, arena in Config.Arenas do
		if arena.zone == zone and rebirths < arena.rebirths then
			return `{arena.name} unlocks at rebirth {arena.rebirths}`
		end
	end
	return nil
end

function Flight.start()
	task.spawn(function()
		while true do
			task.wait(0.1)
			for _, player in Players:GetPlayers() do
				local session = Sessions.all[player]
				local root = Sessions.rootOf(player)
				if not session then
					continue
				end
				if session.flyUntil > 0 and (os.clock() >= session.flyUntil or not root or session.station or Combat.fighterOf(player)) then
					Flight.land(player, session)
				end
				local locked = root and lockedOut(root.Position, session.data.top)
				if root and locked then
					if session.flyUntil > 0 then
						Flight.land(player, session)
					end
					root.AssemblyLinearVelocity = Vector3.zero;
					(player.Character :: Model):PivotTo(session.tookOff or Flight.Start)
					Sessions.notify(player, locked, Color3.fromRGB(255, 200, 70))
				end
			end
		end
	end)
end

return Flight
