--!strict
-- The guide who shows new players around. It wears the avatar and name of one of
-- your Roblox friends, and is Josh until that loads or if you have none. Everyone
-- has their own guide, who walks at their pace.
local Workspace = game:GetService("Workspace")

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Tour = require(Shared:WaitForChild("Tour"))
local Friends = require(script.Parent.Friends)
local People = require(script.Parent.People)
local Speech = require(script.Parent.Speech)
local Ui = require(script.Parent.Ui)

local WAIT_DISTANCE = 26 -- he stops if you fall this far behind
local GROUND = 0.5

local LOOK: People.Look = {
	skin = Color3.fromRGB(222, 178, 142),
	hair = Color3.fromRGB(74, 50, 36),
	top = Color3.fromRGB(62, 92, 150),
	trim = Color3.fromRGB(228, 226, 216),
	legs = Color3.fromRGB(44, 48, 62),
	shoes = Color3.fromRGB(200, 198, 190),
	style = "Short",
	outfit = "Hoodie",
	shorts = false,
	scale = 1,
}

local Josh = {}
local person: People.Person
local called = "Josh"
local settled = false -- stays the same person once the first tour begins
local tag: BillboardGui
local nameText: TextLabel
local pose = People.idle(0)
local prompt: ProximityPrompt
local position = Vector3.new(Tour.Home[1], GROUND, Tour.Home[2])
local facing = Vector3.new(0, 0, 1)
local path: { Vector3 } = {}
local stride = 0
local talkingUntil = 0
local ground: RaycastParams

function Josh.name(): string
	return called
end

function Josh.position(): Vector3
	return position
end

function Josh.arrived(): boolean
	return #path == 0
end

function Josh.walk(corners: { { number } })
	path = {}
	for _, corner in corners do
		table.insert(path, Vector3.new(corner[1], GROUND, corner[2]))
	end
end

function Josh.goHome()
	path = {}
	position = Vector3.new(Tour.Home[1], GROUND, Tour.Home[2])
	facing = Vector3.new(0, 0, 1)
end

-- Says a line, and returns how long it takes to read
function Josh.say(message: string): number
	local seconds = Speech.readingTime(message)
	talkingUntil = os.clock() + seconds
	Speech.say(called, message, seconds + 0.4, person.head)
	return seconds
end

function Josh.setTalk(action: string?)
	prompt.Enabled = action ~= nil
	settled = settled or action == nil
	prompt.ActionText = action or ""
end

local function flat(v: Vector3): Vector3
	return Vector3.new(v.X, 0, v.Z)
end

-- Becomes one of your friends, if one has loaded in time
local function befriend()
	local friend = Friends.borrow("Guide")
	local body = friend and People.wear("Josh", friend.model, 1)
	if not friend or not body then
		return
	end
	settled = true
	tag.Parent = body.head
	prompt.Parent = body.torso
	person.folder:Destroy()
	person = body
	called = friend.name
	nameText.Text = called
	prompt.ObjectText = called
end

-- Runs every frame
function Josh.update(elapsed: number, playerAt: Vector3?)
	if not settled and Friends.free("Guide") then
		befriend()
	end
	local toPlayer = if playerAt then flat(playerAt - position) else Vector3.zero
	local target = path[1]
	local pace = 0
	if target and playerAt and toPlayer.Magnitude < WAIT_DISTANCE then
		-- Jog when you're right behind him, so sprinters aren't held up
		local speed = if toPlayer.Magnitude < 9 then 25 else 15
		local step = flat(target - position)
		if step.Magnitude <= speed * elapsed + 0.1 then
			position = Vector3.new(target.X, position.Y, target.Z)
			table.remove(path, 1)
		else
			position += step.Unit * (speed * elapsed)
			facing = facing:Lerp(step.Unit, math.min(1, elapsed * 10))
		end
		pace = speed
		stride += speed * elapsed * 0.5
	elseif toPlayer.Magnitude > 1 and toPlayer.Magnitude < 60 then
		facing = facing:Lerp(toPlayer.Unit, math.min(1, elapsed * 6))
	end
	if facing.Magnitude < 0.1 then
		facing = Vector3.new(0, 0, 1) -- he turned exactly halfway round
	end

	local hit = Workspace:Raycast(Vector3.new(position.X, 5, position.Z), Vector3.new(0, -8, 0), ground)
	local floor = if hit then hit.Position.Y else GROUND
	local at = Vector3.new(position.X, floor, position.Z)
	local base = CFrame.lookAt(at, at + facing)
	local now = os.clock()
	local goal = if pace > 0 then People.stride(stride, pace, 1, 0) else People.idle(0)
	if pace == 0 and now < talkingUntil then
		-- He talks with his hands.
		goal.rightArm = 0.9 + math.sin(now * 3) * 0.2
		goal.rightElbow = 1 + math.sin(now * 6) * 0.3
		goal.leftArm = 0.3 + math.sin(now * 2.3) * 0.15
		goal.leftElbow = 0.9
		goal.nod = math.sin(now * 4) * 0.06
	end
	pose = People.blend(pose, goal, math.min(1, elapsed * 12))
	local parts, places = {}, {}
	People.place(person, base, pose, parts, places)
	People.move(parts, places)
end

function Josh.start(onTalk: () -> ())
	person = People.build("Josh", LOOK)

	tag = Instance.new("BillboardGui")
	tag.Name = "JoshTag"
	tag.Size = UDim2.fromScale(4, 1)
	tag.StudsOffset = Vector3.new(0, 1.5, 0)
	tag.LightInfluence = 0
	tag.MaxDistance = 90
	nameText = Ui.label("Text", UDim2.fromScale(0, 0), UDim2.fromScale(1, 1), 20, tag)
	nameText.Text = called
	nameText.TextScaled = true
	nameText.TextStrokeTransparency = 0.4
	tag.Parent = person.head

	prompt = Instance.new("ProximityPrompt")
	prompt.ObjectText = called
	prompt.RequiresLineOfSight = false
	prompt.MaxActivationDistance = 12
	prompt.Enabled = false
	prompt.Triggered:Connect(function()
		onTalk()
	end)
	prompt.Parent = person.torso

	ground = RaycastParams.new()
	ground.FilterType = Enum.RaycastFilterType.Include
	ground.FilterDescendantsInstances = { Workspace:WaitForChild("Map") }
end

return Josh
