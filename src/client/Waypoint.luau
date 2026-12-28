--!strict
-- An arrow to whatever your goal is, whenever the goal is somewhere you can walk to.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Ways = require(Shared:WaitForChild("Ways"))
local Arrows = require(script.Parent.Arrows)

local FLOOR = 0.5
local JOIN = 22 -- this near a walk, you just step onto it
local THERE = 14 -- close enough to stop pointing

export type Goal = { at: Vector3, way: string? } -- way is the walk to it, from src/shared/Ways.luau

local player = Players.LocalPlayer
local Waypoint = {}
local shown = false

local function flat(at: Vector3): Vector3
	return Vector3.new(at.X, FLOOR, at.Z)
end

local function corners(name: string): { Vector3 }
	local list = {}
	for i, corner in Ways[name] do
		list[i] = Vector3.new(corner[1], FLOOR, corner[2])
	end
	return list
end

-- The spot on a walk nearest to somewhere: how far off it is, where, and which corner comes next
local function nearest(walk: { Vector3 }, to: Vector3): (number, Vector3, number)
	local best, spot, following = math.huge, walk[1], 1
	for i = 1, #walk - 1 do
		local step = walk[i + 1] - walk[i]
		local along = math.clamp((to - walk[i]):Dot(step) / math.max(0.01, step:Dot(step)), 0, 1)
		local at = walk[i] + step * along
		local gap = (to - at).Magnitude
		if gap < best then
			best, spot, following = gap, at, i + 1
		end
	end
	return best, spot, following
end

-- The corners from here to the end of a walk. From another island, it goes back
-- along that island's own walk until the two meet.
function Waypoint.route(here: Vector3, name: string): { Vector3 }
	local walk = corners(name)
	local points = { here }
	local gap = nearest(walk, here)
	if gap > JOIN then
		local best, mine, back = gap, nil :: { Vector3 }?, 1
		for other in Ways do
			local list = corners(other)
			local off, _, following = nearest(list, here)
			if off < best then
				best, mine, back = off, list, following - 1
			end
		end
		for i = back, 1, -1 do
			if not mine or (nearest(walk, points[#points])) < 6 then
				break
			end
			table.insert(points, mine[i])
		end
	end
	local _, spot, following = nearest(walk, points[#points])
	table.insert(points, spot)
	for i = following, #walk do
		table.insert(points, walk[i])
	end
	return points
end

-- Call a few times a second. nil hides the arrow.
function Waypoint.update(goal: Goal?)
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if not goal or not root or not root:IsA("BasePart") or (flat(goal.at) - flat(root.Position)).Magnitude < THERE then
		if shown then
			shown = false
			Arrows.hide()
		end
		return
	end
	shown = true
	local here = flat(root.Position)
	local points = if goal.way then Waypoint.route(here, goal.way) else { here }
	table.insert(points, flat(goal.at))
	Arrows.update(points, goal.at + Vector3.new(0, 9, 0))
end

function Waypoint.showing(): boolean
	return shown
end

return Waypoint
