--!strict
-- Winter along the track: snow instead of grass, and on top of the walls. The safe zone and the
-- first valley are built the way they look (scripts/plaza.py).
-- Config.Winter turns it on and off. The falling snow is in SnowView.luau.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))

local SNOW = Color3.fromRGB(180, 195, 216) -- soft, not glaring
local FRESH = Color3.fromRGB(212, 222, 237)
local COLORS: { [string]: Color3 } = {
	WallTop = FRESH, SideTop = FRESH, WallFoot = Color3.fromRGB(164, 180, 204),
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
		elseif one.Name == "Ground" and one:IsA("BasePart") and one.Color.G > one.Color.R * 1.1 and one.Color.G > one.Color.B * 1.25 then
			one.Color = SNOW -- the green valleys too
		end
	end
end

return Winter
