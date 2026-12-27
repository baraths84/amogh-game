--!strict
-- Josh, who shows new players around. Everyone has their own Josh, so he can
-- walk with each player at their own pace.
local Workspace = game:GetService("Workspace")

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Tour = require(Shared:WaitForChild("Tour"))
local Glow = require(script.Parent.Glow)
local Speech = require(script.Parent.Speech)
local Ui = require(script.Parent.Ui)

local WAIT_DISTANCE = 26 -- he stops if you fall this far behind
local GROUND = 0.5

type Piece = { part: BasePart, joint: Vector3, offset: Vector3, limb: string? }

local SKIN, HOODIE, TRIM = Color3.fromRGB(222, 178, 142), Color3.fromRGB(62, 92, 150), Color3.fromRGB(228, 226, 216)
local JEANS, SHOES, HAIR = Color3.fromRGB(44, 48, 62), Color3.fromRGB(200, 198, 190), Color3.fromRGB(74, 50, 36)

local Josh = {}
local pieces: { Piece } = {}
local head: BasePart
local prompt: ProximityPrompt
local position = Vector3.new(Tour.Home[1], GROUND, Tour.Home[2])
local facing = Vector3.new(0, 0, 1)
local path: { Vector3 } = {}
local stride = 0
local talkingUntil = 0
local ground: RaycastParams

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
	Speech.say("Josh", message, seconds + 0.4, head)
	return seconds
end

function Josh.setTalk(action: string?)
	prompt.Enabled = action ~= nil
	prompt.ActionText = action or ""
end

local function flat(v: Vector3): Vector3
	return Vector3.new(v.X, 0, v.Z)
end

-- Runs every frame
function Josh.update(elapsed: number, playerAt: Vector3?)
	local toPlayer = if playerAt then flat(playerAt - position) else Vector3.zero
	local target = path[1]
	local walking = false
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
		walking = true
		stride += speed * elapsed * 0.55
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
	local swing = if walking then math.sin(stride) * 0.75 else 0
	local now = os.clock()
	local wave = if now < talkingUntil and not walking then 1.1 + math.sin(now * 7) * 0.25 else -swing * 0.8
	for _, piece in pieces do
		local angle = if piece.limb == "LeftLeg"
			then swing
			elseif piece.limb == "RightLeg" then -swing
			elseif piece.limb == "LeftArm" then -swing * 0.8
			elseif piece.limb == "RightArm" then (if walking then swing * 0.8 else math.max(0, wave))
			else 0
		piece.part.CFrame = base * CFrame.new(piece.joint) * CFrame.Angles(angle, 0, 0) * CFrame.new(piece.offset)
	end
end

function Josh.start(onTalk: () -> ())
	local folder = Instance.new("Folder")
	folder.Name = "Josh"
	local function add(name: string, joint: Vector3, offset: Vector3, size: Vector3, color: Color3, limb: string?): BasePart
		local part = Glow.hidden(name, folder)
		part.Transparency = 0
		part.CastShadow = true
		part.Material = Enum.Material.SmoothPlastic
		part.Size = size
		part.Color = color
		table.insert(pieces, { part = part, joint = joint, offset = offset, limb = limb })
		return part
	end
	for name, side in { Left = -1, Right = 1 } :: { [string]: number } do
		local hip, shoulder = Vector3.new(side * 0.5, 2.2, 0), Vector3.new(side * 1.45, 4, 0)
		add(name .. "Leg", hip, Vector3.new(0, -0.95, 0), Vector3.new(0.92, 1.9, 0.95), JEANS, name .. "Leg")
		add(name .. "Shoe", hip, Vector3.new(0, -2.02, -0.12), Vector3.new(0.96, 0.36, 1.25), SHOES, name .. "Leg")
		add(name .. "Sleeve", shoulder, Vector3.new(0, -0.65, 0), Vector3.new(0.86, 1.6, 0.95), HOODIE, name .. "Arm")
		add(name .. "Cuff", shoulder, Vector3.new(0, -1.5, 0), Vector3.new(0.9, 0.2, 1), TRIM, name .. "Arm")
		add(name .. "Hand", shoulder, Vector3.new(0, -1.8, 0), Vector3.new(0.78, 0.45, 0.8), SKIN, name .. "Arm")
		add("Eye", Vector3.new(side * 0.28, 5.12, -0.61), Vector3.zero, Vector3.new(0.16, 0.28, 0.05), JEANS)
		add("Cord", Vector3.new(side * 0.25, 3.8, -0.53), Vector3.zero, Vector3.new(0.08, 0.7, 0.06), TRIM)
	end
	local torso = add("Torso", Vector3.new(0, 3.25, 0), Vector3.zero, Vector3.new(2, 2.1, 1.02), HOODIE)
	add("Pocket", Vector3.new(0, 2.65, -0.53), Vector3.zero, Vector3.new(1.2, 0.6, 0.08), Color3.fromRGB(52, 78, 128))
	add("Hood", Vector3.new(0, 4.2, 0.45), Vector3.zero, Vector3.new(1.5, 0.6, 0.6), HOODIE)
	head = add("Head", Vector3.new(0, 5, 0), Vector3.zero, Vector3.new(1.2, 1.25, 1.2), SKIN)
	add("Smile", Vector3.new(0, 4.76, -0.61), Vector3.zero, Vector3.new(0.45, 0.09, 0.05), JEANS)
	add("Hair", Vector3.new(0, 5.7, 0.05), Vector3.zero, Vector3.new(1.32, 0.4, 1.36), HAIR)
	add("HairBack", Vector3.new(0, 5.3, 0.6), Vector3.zero, Vector3.new(1.32, 0.9, 0.24), HAIR)
	add("Fringe", Vector3.new(0.18, 5.55, -0.62), Vector3.zero, Vector3.new(0.85, 0.26, 0.14), HAIR)

	local tag = Instance.new("BillboardGui")
	tag.Name = "JoshTag"
	tag.Size = UDim2.fromScale(4, 1)
	tag.StudsOffset = Vector3.new(0, 1.5, 0)
	tag.LightInfluence = 0
	tag.MaxDistance = 90
	local name = Ui.label("Text", UDim2.fromScale(0, 0), UDim2.fromScale(1, 1), 20, tag)
	name.Text = "Josh"
	name.TextScaled = true
	name.TextStrokeTransparency = 0.4
	tag.Parent = head

	prompt = Instance.new("ProximityPrompt")
	prompt.ObjectText = "Josh"
	prompt.RequiresLineOfSight = false
	prompt.MaxActivationDistance = 12
	prompt.Enabled = false
	prompt.Triggered:Connect(function()
		onTalk()
	end)
	prompt.Parent = torso

	ground = RaycastParams.new()
	ground.FilterType = Enum.RaycastFilterType.Include
	ground.FilterDescendantsInstances = { Workspace:WaitForChild("Map") }
	folder.Parent = Workspace
end

return Josh
