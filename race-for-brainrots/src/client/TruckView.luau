--!strict
-- Draws the trucks on the road nearest to you with the lights that warn for them, and notices when one hits you.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Looks = require(Shared:WaitForChild("Looks"))
local Trucks = require(Shared:WaitForChild("Trucks"))
local Rig = require(script.Parent.Rig)
local Runner = require(script.Parent.Runner)
local Sounds = require(script.Parent.Sounds)

local Ask = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Ask") :: RemoteEvent
local SIZE = 5.4
local SEEN = 520 -- studs

local TruckView = {}

-- The light that falls out of the tunnel before a truck does
local function beam(): Part
	local new = Instance.new("Part")
	new.Name = "TruckLight"
	new.Anchored, new.CanCollide, new.CanTouch, new.CanQuery, new.CastShadow = true, false, false, false, false
	new.Material = Enum.Material.Neon
	new.Color = Color3.fromRGB(255, 226, 120)
	new.Size = Vector3.new(34, 0.1, 7)
	new.Transparency = 1
	new.Parent = Workspace
	return new
end

function TruckView.start()
	local rigs: { Rig.Rig? } = {}
	local beams = { beam(), beam() }
	local honkAt, hitAt = 0, 0
	RunService.PreRender:Connect(function()
		local root = Runner.body()
		local now, clock = Workspace:GetServerTimeNow(), os.clock()
		local d = if root then -root.Position.Z else 0
		local n = Trucks.nearest(d)
		local seen = root ~= nil and Runner.racing and math.abs(Trucks.road(n) - d) < SEEN
		for lane = 1, 2 do
			local truck = if seen then Trucks.on(n, lane, now) else nil
			local rig = rigs[lane]
			local middle = Trucks.lane(n, lane)
			local warning = if seen then Trucks.warning(n, lane, now) else 0
			beams[lane].Transparency = 1 - warning * 0.75
			if warning > 0 then
				beams[lane].CFrame = CFrame.new((if lane == 1 then -1 else 1) * 50, 0.24, -middle)
			end
			if not root or not truck then
				if rig then
					Rig.remove(rig)
					rigs[lane] = nil
				end
				continue
			end
			local drawn = rig or Rig.new(Looks.get("lorry"), Workspace, SIZE)
			rigs[lane] = drawn
			local x = truck.x
			-- It is drawn driving toward -X
			Rig.pose(drawn, CFrame.new(x, math.abs(math.sin(x * 0.3)) * 0.15, -middle) * CFrame.Angles(0, if truck.way > 0 then math.pi else 0, 0), {})
			local gap = math.abs(d - middle)
			local side = (root.Position.X - x) * truck.way -- how far they're in front of it
			if gap < 60 and side > 0 and side < 90 and clock > honkAt then
				honkAt = clock + 3
				Sounds.play("Honk", 1 - gap / 80)
			end
			if gap < Trucks.Wide / 2 + 1.2 and math.abs(side) < Trucks.Long / 2 + 1 and root.Position.Y < 15 and not Runner.flying and not Runner.held and clock > hitAt + 1 then
				hitAt = clock
				Ask:FireServer("truck", n)
			end
		end
	end)
end

return TruckView
