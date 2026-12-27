--!strict
-- The meditation poses, as rotations for each R15 joint.
export type Arms = "Knees" | "Prayer" | "Open"
export type Pose = { [string]: CFrame }

local function turn(x: number, y: number, z: number): CFrame
	return CFrame.Angles(math.rad(x), math.rad(y), math.rad(z))
end

-- side is -1 for left and 1 for right
local function legs(pose: Pose, name: string, side: number)
	pose[name .. "Hip"] = turn(0, -side * 48, 0) * turn(84, 0, 0) * turn(0, side * 90, 0)
	pose[name .. "Knee"] = turn(-128, 0, 0)
	pose[name .. "Ankle"] = turn(-25, 0, 0)
end

local ARMS: { [Arms]: (pose: Pose, name: string, side: number) -> () } = {
	Knees = function(pose, name, side)
		pose[name .. "Shoulder"] = turn(28, 0, side * 22)
		pose[name .. "Elbow"] = turn(38, 0, 0)
	end,
	Prayer = function(pose, name, side)
		pose[name .. "Shoulder"] = turn(42, 0, side * 4)
		pose[name .. "Elbow"] = turn(0, 0, -side * 62) * turn(62, 0, 0)
	end,
	Open = function(pose, name, side)
		pose[name .. "Shoulder"] = turn(12, 0, side * 72)
		pose[name .. "Elbow"] = turn(0, 0, side * 62)
		pose[name .. "Wrist"] = turn(0, 0, side * 25)
	end,
}

local Poses = {}

-- One palm out, ready to fire an aura blast
Poses.Casting = {
	RightShoulder = turn(88, 0, 0),
	RightElbow = turn(4, 0, 0),
	RightWrist = turn(55, 0, 0),
	LeftShoulder = turn(35, 0, -10),
	LeftElbow = turn(80, 0, 0),
} :: Pose

function Poses.get(arms: Arms): Pose
	local pose: Pose = {
		Waist = turn(if arms == "Open" then 6 else 0, 0, 0),
		Neck = turn(if arms == "Open" then 14 else -10, 0, 0),
	}
	local sides: { [string]: number } = { Left = -1, Right = 1 }
	for name, side in sides do
		legs(pose, name, side)
		ARMS[arms](pose, name, side)
	end
	return pose
end

return Poses
