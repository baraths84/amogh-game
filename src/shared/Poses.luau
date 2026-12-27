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

-- Leaning into the wind with both arms swept back
Poses.Flying = {
	Root = turn(-62, 0, 0),
	Waist = turn(-6, 0, 0),
	Neck = turn(48, 0, 0),
	LeftShoulder = turn(-32, 0, -16),
	RightShoulder = turn(-32, 0, 16),
	LeftElbow = turn(8, 0, 0),
	RightElbow = turn(8, 0, 0),
	LeftHip = turn(-6, 0, -4),
	RightHip = turn(14, 0, 4),
	LeftKnee = turn(-12, 0, 0),
	RightKnee = turn(-48, 0, 0),
	LeftAnkle = turn(-30, 0, 0),
	RightAnkle = turn(-30, 0, 0),
} :: Pose

-- Floating upright, when a flier isn't moving
Poses.Hovering = {
	LeftShoulder = turn(10, 0, -34),
	RightShoulder = turn(10, 0, 34),
	LeftElbow = turn(30, 0, 0),
	RightElbow = turn(30, 0, 0),
	LeftHip = turn(4, 0, 0),
	RightHip = turn(30, 0, 0),
	LeftKnee = turn(-10, 0, 0),
	RightKnee = turn(-55, 0, 0),
	LeftAnkle = turn(-25, 0, 0),
	RightAnkle = turn(-25, 0, 0),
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

local function blend(from: number, to: number, amount: number): number
	return from + (to - from) * amount
end

-- Gym exercises. effort runs from 0 (resting) to 1 (the hard part of the rep).
-- Each one sets the left and right limbs, then the body.
local EXERCISES: { [string]: (pose: Pose, effort: number, rightTurn: boolean) -> () } = {
	Squat = function(pose, effort)
		local hip, shin = 92 * effort, 26 * effort
		for name, side in { Left = -1, Right = 1 } :: { [string]: number } do
			pose[name .. "Hip"] = turn(hip, 0, side * 8)
			pose[name .. "Knee"] = turn(-hip - shin, 0, 0)
			pose[name .. "Ankle"] = turn(shin, 0, 0)
			pose[name .. "Shoulder"] = turn(-10, 0, side * 48)
			pose[name .. "Elbow"] = turn(140, 0, 0)
		end
		pose.Waist = turn(-28 * effort, 0, 0)
		pose.Neck = turn(20 * effort, 0, 0)
		-- Sink and lean back just enough to keep the feet where they are
		local down = 0.82 * (1 - math.cos(math.rad(hip))) + 0.93 * (1 - math.cos(math.rad(shin)))
		local back = 0.82 * math.sin(math.rad(hip)) - 0.93 * math.sin(math.rad(shin))
		pose.Root = CFrame.new(0, -down, back)
	end,
	Bench = function(pose, effort)
		for name, side in { Left = -1, Right = 1 } :: { [string]: number } do
			pose[name .. "Hip"] = turn(-6, 0, side * 14)
			pose[name .. "Knee"] = turn(-78, 0, 0)
			pose[name .. "Ankle"] = turn(-6, 0, 0)
			pose[name .. "Shoulder"] = turn(blend(88, 38, effort), 0, side * blend(8, 34, effort))
			pose[name .. "Elbow"] = turn(blend(4, 88, effort), 0, 0)
		end
		pose.Waist = turn(0, 0, 0)
		pose.Neck = turn(0, 0, 0)
		pose.Root = CFrame.new(0, 0.45, 1.3) * turn(90, 0, 0)
	end,
	Pullup = function(pose, effort)
		local upper, fore = blend(155, 68, effort), blend(150, 172, effort)
		for name, side in { Left = -1, Right = 1 } :: { [string]: number } do
			pose[name .. "Hip"] = turn(12, 0, 0)
			pose[name .. "Knee"] = turn(-55, 0, 0)
			pose[name .. "Shoulder"] = turn(0, 0, side * upper)
			pose[name .. "Elbow"] = turn(0, 0, side * (fore - upper))
		end
		pose.Waist = turn(6 * effort, 0, 0)
		pose.Neck = turn(16, 0, 0)
		-- The hands stay on the bar, so the body moves instead
		local reach = -0.73 * math.cos(math.rad(upper)) - 0.76 * math.cos(math.rad(fore))
		pose.Root = CFrame.new(0, 2.6 - reach, 0)
	end,
	Curl = function(pose, effort)
		for name, side in { Left = -1, Right = 1 } :: { [string]: number } do
			pose[name .. "Hip"] = turn(0, 0, side * 6)
			pose[name .. "Shoulder"] = turn(blend(4, 22, effort), 0, side * 10)
			pose[name .. "Elbow"] = turn(blend(14, 128, effort), 0, 0)
		end
		pose.Waist = turn(4 * effort, 0, 0)
	end,
	Bag = function(pose, effort, rightTurn)
		for name, side in { Left = -1, Right = 1 } :: { [string]: number } do
			local punch = if (side == 1) == rightTurn then effort else 0
			pose[name .. "Shoulder"] = turn(blend(42, 90, punch), 0, side * blend(12, -6, punch))
			pose[name .. "Elbow"] = turn(blend(118, 4, punch), 0, 0)
			pose[name .. "Hip"] = turn(if side == -1 then 16 else -14, 0, side * 5)
			pose[name .. "Knee"] = turn(-14, 0, 0)
		end
		pose.Waist = turn(-6, (if rightTurn then 1 else -1) * 26 * effort, 0)
	end,
}

function Poses.exercise(kind: string, effort: number, rightTurn: boolean): Pose
	local pose: Pose = {}
	EXERCISES[kind](pose, effort, rightTurn)
	return pose
end

return Poses
