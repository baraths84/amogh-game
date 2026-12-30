--!strict
-- What Barath drew for the basketball court: a round purple x2 button with a ring that runs out,
-- and HUSS! +1 that floats up at the hoop with every ball that goes in.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local Hud = require(script.Parent.Hud)
local Sounds = require(script.Parent.Sounds)
local Ui = require(script.Parent.Ui)

local Ask = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Ask") :: RemoteEvent
local RULES = Config.Double
local SIZE = 176
local PURPLE, INK, YELLOW, GOLD = Color3.fromRGB(150, 44, 236), Color3.fromRGB(12, 8, 18), Color3.fromRGB(255, 222, 74), Color3.fromRGB(240, 196, 62)

local CourtButton = {}
local button: TextButton
local halves: { { box: Frame, spin: UIGradient, late: boolean } } = {}
local left, wait = 0, RULES.first -- seconds it still shows, and seconds until it comes
local double = 0 -- until when every huss counts twice

-- A basketball, drawn from circles and lines
local function ball(position: UDim2, size: UDim2, parent: Instance)
	local group = Instance.new("CanvasGroup") -- cuts everything off at its round edge
	group.Name = "Ball"
	group.Position, group.Size = position, size
	group.BackgroundColor3 = Color3.fromRGB(240, 124, 44)
	Ui.round(group, 400)
	local square = Instance.new("UIAspectRatioConstraint")
	square.Parent = group
	local function line(x: number, y: number, w: number, h: number, turn: number)
		local one = Instance.new("Frame")
		one.AnchorPoint = Vector2.new(0.5, 0.5)
		one.Position, one.Size, one.Rotation = UDim2.fromScale(x, y), UDim2.fromScale(w, h), turn
		one.BackgroundColor3, one.BorderSizePixel = INK, 0
		one.Parent = group
	end
	line(0.5, 0.5, 0.05, 1.2, 14)
	line(0.5, 0.5, 1.2, 0.05, 14)
	for _, s in { -1, 1 } do
		local arc = Instance.new("Frame")
		arc.AnchorPoint = Vector2.new(0.5, 0.5)
		arc.Position, arc.Size = UDim2.fromScale(0.5 + s * 0.52, 0.5 + s * 0.12), UDim2.fromScale(0.72, 0.86)
		arc.BackgroundTransparency = 1
		Ui.round(arc, 400)
		Ui.edge(arc, 3, INK)
		arc.Parent = group
	end
	local shine = Ui.box("Shine", UDim2.fromScale(0.3, 0.24), UDim2.fromScale(0.2, 0.12), Vector2.new(0.5, 0.5), Color3.fromRGB(255, 214, 170), group, 40)
	shine.Rotation = -30
	local rim = shine:FindFirstChildOfClass("UIStroke")
	if rim then
		rim:Destroy()
	end
	group.Parent = parent
	-- The black edge can't be inside, or it would be cut off
	local edge = Instance.new("Frame")
	edge.Name = "BallEdge"
	edge.BackgroundTransparency = 1
	edge.Position, edge.Size = position, size
	Ui.round(edge, 400)
	Ui.edge(edge, 3, INK)
	square:Clone().Parent = edge
	edge.Parent = parent
end

function CourtButton.doubled(): boolean
	return os.clock() < double
end

-- How much of the ring is left, from 1 to 0. It runs out clockwise, from the top.
local function ring(share: number)
	local gone = math.clamp(1 - share, 0, 1) * 360
	for _, half in halves do
		half.box.Visible = if half.late then gone < 360 else gone < 180
		half.spin.Rotation = (if half.late then math.max(gone, 180) else gone) + 180
	end
end

function CourtButton.start()
	button = Instance.new("TextButton")
	button.Name = "Double"
	button.Text, button.AutoButtonColor = "", false
	button.AnchorPoint = Vector2.new(0.5, 0.5)
	button.Position, button.Size = UDim2.fromScale(0.66, 0.55), UDim2.fromOffset(SIZE, SIZE)
	button.BackgroundColor3 = INK
	button.Visible = false
	Ui.round(button, SIZE)
	-- The yellow ring is two halves. Each shows a part of the same circle.
	for _, late in { false, true } do
		local clip = Instance.new("Frame")
		clip.Name = if late then "RingLeft" else "RingRight"
		clip.BackgroundTransparency, clip.ClipsDescendants = 1, true
		clip.Position, clip.Size = UDim2.fromScale(if late then 0 else 0.5, 0), UDim2.fromScale(0.5, 1)
		local circle = Instance.new("Frame")
		circle.Name = "Circle"
		circle.BackgroundTransparency = 1
		circle.Position, circle.Size = UDim2.new(if late then 0 else -1, 9, 0, 9), UDim2.new(2, -18, 1, -18)
		Ui.round(circle, SIZE)
		local line = Ui.edge(circle, 6, YELLOW)
		local spin = Instance.new("UIGradient")
		spin.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.499, 0), NumberSequenceKeypoint.new(0.5, 1), NumberSequenceKeypoint.new(1, 1) })
		spin.Parent = line
		circle.Parent = clip
		clip.Parent = button
		table.insert(halves, { box = clip, spin = spin, late = late })
	end
	local face = Ui.box("Face", UDim2.fromScale(0.5, 0.5), UDim2.fromOffset(SIZE - 28, SIZE - 28), Vector2.new(0.5, 0.5), PURPLE, button, SIZE);
	(face:FindFirstChildOfClass("UIStroke") :: UIStroke).Color = INK
	Ui.studs(face, PURPLE, SIZE - 28, SIZE - 28, 20)
	ball(UDim2.fromScale(0.33, 0.1), UDim2.fromScale(0.36, 0.36), face)
	local words = Ui.text("Words", "x2", UDim2.fromScale(0.1, 0.44), UDim2.fromScale(0.8, 0.46), 64, face)
	words.Rotation = -6
	local line = words:FindFirstChildOfClass("UIStroke")
	if line then
		line.Color, line.Thickness = Color3.fromRGB(42, 14, 82), 6
	end
	local scale = Instance.new("UIScale")
	scale.Parent = button
	button.Parent = Hud.gui
	button.Activated:Connect(function()
		if left > 0 then
			left, wait = 0, RULES.every
			double = os.clock() + RULES.seconds
			button.Visible = false
			Ask:FireServer("double")
			Sounds.play("Win", 0.8, 1.2)
			Hud.toast(`x2 Huss for {RULES.seconds} seconds!`, "good")
		end
	end)
	local on = false
	RunService.Heartbeat:Connect(function(dt)
		local training = game:GetService("Players").LocalPlayer:GetAttribute("Trained") ~= nil and Hud.free()
		if not training then
			if on then
				on, left, wait = false, 0, RULES.first
				button.Visible = false
			end
			return
		end
		on = true
		if left > 0 then
			left -= dt
			ring(left / RULES.shows)
			scale.Scale = 1.02 + math.sin(os.clock() * 5) * 0.02
			if left <= 0 then
				button.Visible, wait = false, RULES.every
			end
		elseif not CourtButton.doubled() then
			wait -= dt
			if wait <= 0 then
				left = RULES.shows
				ring(1)
				button.Visible = true
				Sounds.play("Pop")
			end
		end
	end)
end

-- One ball went in: HUSS! and +1, up and away
function CourtButton.scored(at: Vector3)
	Sounds.huss()
	local spot = Instance.new("Attachment")
	spot.Position = at + Vector3.new(0, 0.6, 0)
	spot.Parent = Workspace.Terrain
	local board = Instance.new("BillboardGui")
	board.Name = "HussPop"
	board.Size = UDim2.fromScale(7, 4.4)
	board.StudsOffset = Vector3.new(2.4, 0, 0)
	board.LightInfluence, board.AlwaysOnTop, board.MaxDistance = 0, true, 90
	local group = Instance.new("CanvasGroup")
	group.Size = UDim2.fromScale(1, 1)
	group.BackgroundTransparency = 1
	local huss = Ui.text("Huss", "HUSS!", UDim2.fromScale(0.1, 0.02), UDim2.fromScale(0.88, 0.5), 60, group, GOLD)
	local plus = Ui.text("Plus", if CourtButton.doubled() then "+2" else "+1", UDim2.fromScale(0.42, 0.5), UDim2.fromScale(0.42, 0.46), 60, group, GOLD)
	huss.TextScaled, plus.TextScaled = true, true
	ball(UDim2.fromScale(0.12, 0.5), UDim2.fromScale(0.29, 0.46), group)
	group.Parent = board
	board.Parent = spot
	local rise = TweenInfo.new(1.5, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	TweenService:Create(spot, rise, { Position = at + Vector3.new(0, 4.4, 0) }):Play()
	TweenService:Create(group, TweenInfo.new(0.7, Enum.EasingStyle.Quad, Enum.EasingDirection.In, 0, false, 0.8), { GroupTransparency = 1 }):Play()
	task.delay(1.6, function()
		spot:Destroy()
	end)
end

return CourtButton
