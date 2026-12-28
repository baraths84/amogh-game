--!strict
-- Reads the track out of Workspace.Map once, so racers know what to run around.
-- d is always how many studs past the start line something is.
local Workspace = game:GetService("Workspace")
local Config = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Config"))

export type Block = { x: number, d: number, wide: number, deep: number }

local Course = {}
Course.blocks = {} :: { Block } -- things in the way, nearest to the start first
Course.boosts = {} :: { Block }
Course.vips = {} :: { Block } -- the V.I.P rooms

function Course.read()
	local track = Workspace:WaitForChild("Map"):WaitForChild("Track")
	for _, model in track:WaitForChild("Obstacles"):GetChildren() do
		local hit = model:FindFirstChild("Hit") :: BasePart?
		if hit then
			table.insert(Course.blocks, { x = hit.Position.X, d = -hit.Position.Z, wide = hit.Size.X, deep = hit.Size.Z })
		end
	end
	table.sort(Course.blocks, function(a, b)
		return a.d < b.d
	end)
	for _, room in track:WaitForChild("Vip"):GetChildren() do
		if room.Name == "Zone" then
			local part = room :: BasePart
			table.insert(Course.vips, { x = part.Position.X, d = -part.Position.Z, wide = part.Size.X, deep = part.Size.Z })
		end
	end
	table.sort(Course.vips, function(a, b)
		return a.d < b.d
	end)
	for _, pad in track:WaitForChild("Boost"):GetChildren() do
		local part = pad :: BasePart
		table.insert(Course.boosts, { x = part.Position.X, d = -part.Position.Z, wide = part.Size.X, deep = part.Size.Z })
	end
end

-- The first block at or past d
local function first(d: number): number
	local low, high = 1, #Course.blocks + 1
	while low < high do
		local middle = (low + high) // 2
		if Course.blocks[middle].d < d then
			low = middle + 1
		else
			high = middle
		end
	end
	return low
end

-- Where to steer so that nothing is in the way soon, or nil if it's clear
function Course.dodge(x: number, d: number): number?
	for i = first(d - 3), #Course.blocks do
		local block = Course.blocks[i]
		if block.d > d + 30 then
			break
		end
		local room = block.wide / 2 + 3
		if math.abs(x - block.x) < room then
			local side = if x >= block.x then 1 else -1
			if math.abs(block.x + side * room) > Config.TrackHalfWidth - 3 then
				side = -side
			end
			return block.x + side * (room + 1)
		end
	end
	return nil
end

-- True if nothing stands here
function Course.clear(x: number, d: number, space: number): boolean
	for i = first(d - 12), #Course.blocks do
		local block = Course.blocks[i]
		if block.d > d + 12 then
			break
		end
		if math.abs(x - block.x) < block.wide / 2 + space and math.abs(d - block.d) < block.deep / 2 + space then
			return false
		end
	end
	return true
end

-- Which V.I.P room this is in, if any
function Course.vip(x: number, d: number): number?
	for i, room in Course.vips do
		if math.abs(d - room.d) < room.deep / 2 + 1 and math.abs(x - room.x) < room.wide / 2 + 1.5 then
			return i
		end
	end
	return nil
end

-- Standing against the door of one
function Course.vipDoor(x: number, d: number): boolean
	for _, room in Course.vips do
		if math.abs(d - room.d) < 7 and x > room.x - room.wide / 2 - 7 then
			return true
		end
	end
	return false
end

function Course.onBoost(x: number, d: number, slack: number): boolean
	for _, pad in Course.boosts do
		if math.abs(d - pad.d) < pad.deep / 2 + slack and math.abs(x - pad.x) < pad.wide / 2 + slack then
			return true
		end
	end
	return false
end

return Course
