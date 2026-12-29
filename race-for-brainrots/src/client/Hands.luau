--!strict
-- Puts both arms of a character up in the air, to hold a pile of brainrots over its head.
-- Works on top of whatever the avatar's own animation does. Only this screen sees it.
local RunService = game:GetService("RunService")

type Joint = { what: any, name: string } -- a Motor6D, or an AnimationConstraint on newer avatars
type Holder = { joints: { Joint }, up: number, wants: boolean, lift: number }

local Hands = {}
local holders: { [Instance]: Holder } = setmetatable({}, { __mode = "k" }) :: any
local NAMES = {
	LeftShoulder = true, RightShoulder = true, LeftElbow = true, RightElbow = true, LeftWrist = true, RightWrist = true,
	["Left Shoulder"] = true, ["Right Shoulder"] = true, -- the old blocky avatars
}

local function find(model: Instance): { Joint }
	local out: { Joint } = {}
	for _, one in model:GetDescendants() do
		if NAMES[one.Name] and (one:IsA("Motor6D") or one:IsA("AnimationConstraint")) then
			table.insert(out, { what = one, name = one.Name })
		end
	end
	return out
end

-- Arms up or down. It can be called every frame.
function Hands.hold(model: Instance, wants: boolean)
	local holder = holders[model]
	if not holder then
		if not wants then
			return
		end
		holder = { joints = find(model), up = 0, wants = true, lift = 0 }
		holders[model] = holder
	end
	if wants and not holder.wants and holder.up <= 0 then
		holder.joints = find(model) -- they may have changed clothes
	end
	holder.wants = wants
end

-- The arms push up for a moment, when something new lands on them
function Hands.push(model: Instance)
	local holder = holders[model]
	if holder then
		holder.lift = 1
	end
end

-- How far the arms are up, from 0 to 1
function Hands.up(model: Instance): number
	local holder = holders[model]
	return if holder then holder.up else 0
end

-- The turn of one joint with the arm all the way up
local function raised(name: string, dip: number): CFrame
	local side = if string.sub(name, 1, 1) == "L" then -1 else 1
	if name == "Left Shoulder" or name == "Right Shoulder" then
		return CFrame.Angles(0, 0, side * math.rad(170 - dip * 20))
	elseif string.find(name, "Shoulder") then
		return CFrame.Angles(math.rad(168 - dip * 14), 0, 0) * CFrame.Angles(0, 0, side * math.rad(-10))
	elseif string.find(name, "Elbow") then
		return CFrame.Angles(math.rad(10 + dip * 40), 0, 0)
	end
	return CFrame.Angles(math.rad(-70), 0, 0) -- palms flat under the pile
end

function Hands.start()
	-- After the avatar's own animation, and before the parts move
	RunService.PreSimulation:Connect(function(dt)
		for model, holder in holders do
			if not model.Parent then
				holders[model] = nil
				continue
			end
			holder.up = math.clamp(holder.up + (if holder.wants then dt else -dt) * 6, 0, 1)
			holder.lift = math.max(0, holder.lift - dt * 4)
			if holder.up <= 0 then
				continue
			end
			local share = holder.up * holder.up * (3 - 2 * holder.up)
			for _, joint in holder.joints do
				if joint.what.Parent then
					joint.what.Transform = joint.what.Transform:Lerp(raised(joint.name, math.sin(holder.lift * math.pi)), share)
				end
			end
		end
	end)
end

return Hands
