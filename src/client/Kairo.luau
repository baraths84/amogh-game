--!strict
-- Kairo, the aura ninja who shows new players around. He is our own character.
-- Everyone has their own Kairo, who walks at their pace.
local Workspace = game:GetService("Workspace")

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Tour = require(Shared:WaitForChild("Tour"))
local Glow = require(script.Parent.Glow)
local People = require(script.Parent.People)
local Speech = require(script.Parent.Speech)
local Ui = require(script.Parent.Ui)

local WAIT_DISTANCE = 26 -- he stops if you fall this far behind
local GROUND = 0.5

local TEAL, INDIGO = Color3.fromRGB(80, 226, 214), Color3.fromRGB(44, 42, 98)
local LOOK: People.Look = {
	skin = Color3.fromRGB(222, 178, 142),
	hair = Color3.fromRGB(38, 32, 58),
	eyes = Color3.fromRGB(64, 206, 200),
	top = INDIGO,
	trim = TEAL,
	legs = Color3.fromRGB(32, 32, 62),
	shoes = Color3.fromRGB(26, 26, 40),
	style = "Topknot",
	outfit = "Ninja",
	shorts = false,
	scale = 1,
}
local SCARF_PIECES, SCARF_GAP = 9, 0.62

local Kairo = {}
local person: People.Person
local NAME = "Kairo"
local scarf: { { part: BasePart, at: Vector3 } } = {}
local ring: Glow.Ring
local orbs: { BasePart } = {}
local pose = People.idle(0)
local prompt: ProximityPrompt
local position = Vector3.new(Tour.Home[1], GROUND, Tour.Home[2])
local facing = Vector3.new(0, 0, 1)
local path: { Vector3 } = {}
local stride = 0
local talkingUntil = 0
local ground: RaycastParams

function Kairo.name(): string
	return NAME
end

function Kairo.position(): Vector3
	return position
end

function Kairo.arrived(): boolean
	return #path == 0
end

function Kairo.walk(corners: { { number } })
	path = {}
	for _, corner in corners do
		table.insert(path, Vector3.new(corner[1], GROUND, corner[2]))
	end
end

-- Teleports him, with a puff of light at both ends
function Kairo.appear(x: number, z: number)
	Glow.sparks(position + Vector3.new(0, 3, 0), TEAL, 18, 16)
	path = {}
	position = Vector3.new(x, GROUND, z)
	Glow.ripple(position + Vector3.new(0, 0.3, 0), TEAL, 9, 0.8, nil, 0.4)
	Glow.sparks(position + Vector3.new(0, 3, 0), TEAL, 18, 16)
end

function Kairo.goHome()
	path = {}
	position = Vector3.new(Tour.Home[1], GROUND, Tour.Home[2])
	facing = Vector3.new(0, 0, 1)
end

-- Says a line, and returns how long it takes to read
function Kairo.say(message: string): number
	local seconds = Speech.readingTime(message)
	talkingUntil = os.clock() + seconds
	Speech.say(NAME, message, seconds + 0.4)
	return seconds
end

function Kairo.setTalk(action: string?)
	prompt.Enabled = action ~= nil
	prompt.ActionText = action or ""
end

local function flat(v: Vector3): Vector3
	return Vector3.new(v.X, 0, v.Z)
end

-- His scarf trails behind him, and his aura swirls around his feet.
local function flourish(base: CFrame, elapsed: number, parts: { BasePart }, places: { CFrame })
	local now = os.clock()
	local previous = (base * CFrame.new(0.35, 4.15, 0.6)).Position
	for i, piece in scarf do
		-- Each piece drifts back and down, then is pulled along by the one before it.
		local wave = Vector3.new(math.sin(now * 2.6 - i * 0.6) * 0.5, math.sin(now * 3.4 - i * 0.7) * 0.6 - 0.9, 0)
		local at = piece.at + (base:VectorToWorldSpace(wave + Vector3.new(0, 0, 1.6))) * elapsed
		local gap = at - previous
		at = previous + (if gap.Magnitude > 0.01 then gap.Unit else -base.LookVector) * SCARF_GAP
		piece.at = at
		table.insert(parts, piece.part)
		table.insert(places, CFrame.lookAt((previous + at) / 2, at))
		previous = at
	end
	ring.anchor.CFrame = base * CFrame.new(0, 0.25, 0) * CFrame.Angles(0, now * 1.2, 0)
	for i, orb in orbs do
		local angle = now * 2 + i * math.pi * 2 / #orbs
		table.insert(parts, orb)
		table.insert(places, base * CFrame.new(math.cos(angle) * 2.3, 1.6 + math.sin(now * 1.7 + i * 2) * 1.1, math.sin(angle) * 2.3))
	end
end

-- Runs every frame
function Kairo.update(elapsed: number, playerAt: Vector3?)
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
	elseif pace == 0 then
		-- Otherwise he waits with his arms folded.
		goal.leftArm, goal.rightArm = 0.55, 0.62
		goal.leftElbow, goal.rightElbow = 1.75, 1.6
		goal.spread = -0.12
	end
	pose = People.blend(pose, goal, math.min(1, elapsed * 12))
	local parts, places = {}, {}
	People.place(person, base, pose, parts, places)
	flourish(base, elapsed, parts, places)
	People.move(parts, places)
end

function Kairo.start(onTalk: () -> ())
	person = People.build("Kairo", LOOK)
	for i = 1, SCARF_PIECES do
		local piece = Glow.hidden("Scarf", person.folder)
		piece.Material = Enum.Material.Neon
		piece.Color = TEAL:Lerp(INDIGO, i / SCARF_PIECES * 0.55)
		piece.Transparency = 0.05 + i / SCARF_PIECES * 0.35
		piece.Size = Vector3.new(0.72 - i * 0.025, 0.1, SCARF_GAP + 0.12)
		table.insert(scarf, { part = piece, at = position + Vector3.new(0, 4, i * SCARF_GAP) })
	end
	ring = Glow.ring(2.4, TEAL, person.folder)
	for _ = 1, 3 do
		local orb = Glow.orb(TEAL, person.folder)
		orb.Size = Vector3.new(0.34, 0.34, 0.34)
		table.insert(orbs, orb)
	end
	Glow.motes(ring.anchor, TEAL, 7)
	People.ink(person)
	do -- his face, for the box his words are in
		local parts: { BasePart }, places: { CFrame } = {}, {}
		People.place(person, CFrame.new(position), People.idle(0), parts, places)
		for i, part in parts do
			part.CFrame = places[i]
		end
		Speech.face(NAME, person.folder, person.head)
	end

	local tag = Instance.new("BillboardGui")
	tag.Name = "KairoTag"
	tag.Size = UDim2.fromScale(4, 1)
	tag.StudsOffset = Vector3.new(0, 1.5, 0)
	tag.LightInfluence = 0
	tag.MaxDistance = 90
	local nameText = Ui.label("Text", UDim2.fromScale(0, 0), UDim2.fromScale(1, 1), 20, tag)
	nameText.Text = NAME
	nameText.TextScaled = true
	nameText.TextStrokeTransparency = 0.4
	tag.Parent = person.head

	prompt = Instance.new("ProximityPrompt")
	prompt.ObjectText = NAME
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

return Kairo
