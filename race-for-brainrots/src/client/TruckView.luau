--!strict
-- Draws the truck on the road nearest to you, and notices when it hits you.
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

function TruckView.start()
	local rig: Rig.Rig? = nil
	local honked, hitAt = false, 0
	RunService.PreRender:Connect(function()
		local root = Runner.body()
		local at: number?, way, n = nil, 1, 1
		if root and Runner.racing then
			local d = -root.Position.Z
			n = Trucks.nearest(d)
			if math.abs(Trucks.road(n) - d) < SEEN then
				at, way = Trucks.at(n, Workspace:GetServerTimeNow())
			end
		end
		if not root or not at then
			if rig then
				Rig.remove(rig)
				rig = nil
			end
			honked = false
			return
		end
		local x = at :: number
		local now = rig or Rig.new(Looks.get("lorry"), Workspace, SIZE)
		rig = now
		-- It is drawn driving toward -X
		Rig.pose(now, CFrame.new(x, math.abs(math.sin(x * 0.3)) * 0.15, -Trucks.road(n)) * CFrame.Angles(0, if way > 0 then math.pi else 0, 0), {})
		local gap = -root.Position.Z - Trucks.road(n)
		if not honked and math.abs(gap) < 130 then
			honked = true
			Sounds.play("Honk", 1 - math.abs(gap) / 190)
		end
		if math.abs(gap) < Trucks.Wide / 2 + 1.2 and math.abs(root.Position.X - x) < Trucks.Long / 2 + 1 and root.Position.Y < 15 and not Runner.flying and not Runner.held and os.clock() > hitAt + 1 then
			hitAt = os.clock()
			Ask:FireServer("truck", n)
		end
	end)
end

return TruckView
