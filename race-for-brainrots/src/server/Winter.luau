--!strict
-- Winter on the whole map: snow instead of grass, on top of the walls and along the track.
-- Config.Winter turns it on and off. The falling snow is in SnowView.luau.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))

local SNOW = Color3.fromRGB(222, 231, 242) -- soft, not glaring
local FRESH = Color3.fromRGB(240, 245, 251)
local COLORS: { [string]: Color3 } = {
	Grass = SNOW, WallTop = FRESH, SideTop = FRESH, WallFoot = Color3.fromRGB(206, 218, 234),
	Chevron = Color3.fromRGB(58, 132, 226), -- white arrows can't be seen on snow
}

local Winter = {}
function Winter.start()
	if not Config.Winter then
		return
	end
	local map = Workspace:WaitForChild("Map")
	for _, one in map:GetDescendants() do
		if one:IsA("BasePart") and COLORS[one.Name] then
			one.Color = COLORS[one.Name]
		end
	end
	-- Little heaps of fresh snow on the ground of the safe zone, always in the same places
	local random = Random.new(7)
	local folder = Instance.new("Folder")
	folder.Name = "Snow"
	for i = 1, 110 do
		local size = 1.2 + random:NextNumber() ^ 2 * 5
		local heap = Instance.new("Part")
		heap.Name = "SnowSpeck"
		heap.Shape = Enum.PartType.Cylinder
		heap.Anchored, heap.CanCollide, heap.CanTouch, heap.CanQuery, heap.CastShadow = true, false, false, false, false
		heap.Material = Enum.Material.SmoothPlastic
		heap.Color = Color3.fromRGB(248, 251, 255)
		heap.Size = Vector3.new(0.06, size, size)
		heap.CFrame = CFrame.new(random:NextNumber() * 660 - 330, 0.02 + i % 3 * 0.01, 24 + random:NextNumber() * 300) * CFrame.Angles(0, 0, math.pi / 2)
		heap.Parent = folder
	end
	folder.Parent = map
end

return Winter
