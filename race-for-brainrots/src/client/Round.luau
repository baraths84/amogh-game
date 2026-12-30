--!strict
-- The round purple button Barath drew: a picture, big white words, and a yellow ring that runs out.
-- The one at the court has a basketball, and HUSS in a race has a little blocky guy who runs.
local RunService = game:GetService("RunService")

local Ui = require(script.Parent.Ui)

local PURPLE, INK, YELLOW = Color3.fromRGB(150, 44, 236), Color3.fromRGB(12, 8, 18), Color3.fromRGB(255, 222, 74)
export type Round = { button: TextButton, words: TextLabel, scale: UIScale, ring: (share: number) -> () }

local Round = {}
Round.Size = 176

-- A basketball, drawn from circles and lines
function Round.ball(position: UDim2, size: UDim2, parent: Instance)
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

-- A little blocky guy, seen from the side, who runs for as long as you can see him
function Round.runner(position: UDim2, size: number, parent: Instance)
	local group = Instance.new("Frame")
	group.Name = "Runner"
	group.BackgroundTransparency = 1
	group.AnchorPoint, group.Position, group.Size = Vector2.new(0.5, 0.5), position, UDim2.fromOffset(size, size)
	group.Parent = parent
	local SKIN, SHIRT, SLEEVE, PANTS, SHOE = Color3.fromRGB(255, 206, 84), Color3.fromRGB(38, 150, 250), Color3.fromRGB(24, 112, 206), Color3.fromRGB(74, 196, 78), Color3.fromRGB(236, 60, 60)
	local function block(name: string, wide: number, tall: number, color: Color3): Frame
		return Ui.box(name, UDim2.new(), UDim2.fromScale(wide, tall), Vector2.new(0.5, 0.5), color, group, 4)
	end
	-- Hangs from (x, y) at this many degrees, forward is more. Gives back where it ends.
	local function hang(one: Frame, x: number, y: number, long: number, degrees: number): (number, number)
		local a = math.rad(degrees)
		local dx, dy = math.sin(a) * long, math.cos(a) * long
		one.Position, one.Rotation = UDim2.fromScale(x + dx / 2, y + dy / 2), -degrees
		return x + dx, y + dy
	end
	local streaks = {}
	for i, y in { 0.3, 0.5, 0.68 } do
		local streak = block("Streak", 0.2, 0.045, Color3.new(1, 1, 1))
		local line = streak:FindFirstChildOfClass("UIStroke")
		if line then
			line:Destroy()
		end
		streaks[i] = { bar = streak, y = y }
	end
	-- The far arm and leg first, so they are behind him
	local limbs = {}
	for i = 1, 2 do
		limbs[i] = { shoe = block("Shoe", 0.2, 0.1, SHOE), shin = block("Shin", 0.14, 0.24, PANTS), thigh = block("Thigh", 0.15, 0.24, PANTS), hand = block("Hand", 0.12, 0.2, SKIN), arm = block("Arm", 0.13, 0.2, SLEEVE) }
		if i == 1 then
			limbs[1].body = block("Body", 0.28, 0.34, SHIRT)
			limbs[1].head = block("Head", 0.3, 0.28, SKIN)
			local eye = Ui.box("Eye", UDim2.fromScale(0.74, 0.42), UDim2.fromScale(0.13, 0.26), Vector2.new(0.5, 0.5), INK, limbs[1].head, 2)
			local smile = Ui.box("Smile", UDim2.fromScale(0.72, 0.76), UDim2.fromScale(0.32, 0.1), Vector2.new(0.5, 0.5), INK, limbs[1].head, 2)
			for _, one in { eye, smile } do
				local line = one:FindFirstChildOfClass("UIStroke")
				if line then
					line:Destroy()
				end
			end
		end
	end
	local function pose(t: number)
		local bounce = math.abs(math.sin(t)) * 0.05
		local body, head = limbs[1].body :: Frame, limbs[1].head :: Frame
		body.Position, body.Rotation = UDim2.fromScale(0.52, 0.47 - bounce), 12
		head.Position, head.Rotation = UDim2.fromScale(0.59, 0.18 - bounce), 6
		for i, limb in limbs do
			local swing = math.sin(t + (if i == 1 then math.pi else 0))
			local lift = math.cos(t + (if i == 1 then math.pi else 0))
			local x, y = hang(limb.thigh, 0.48, 0.6 - bounce, 0.19, swing * 58 + 8)
			local shin = swing * 58 - 16 - math.max(0, lift) * 62
			x, y = hang(limb.shin, x, y, 0.2, shin)
			limb.shoe.Position, limb.shoe.Rotation = UDim2.fromScale(x + 0.03, y), -shin * 0.8
			x, y = hang(limb.arm, 0.55, 0.36 - bounce, 0.17, -swing * 55 - 10)
			hang(limb.hand, x, y, 0.17, -swing * 55 + 75)
		end
		for i, streak in streaks do
			local way = (t / 4 + i * 0.37) % 1
			streak.bar.Position = UDim2.fromScale(0.26 - way * 0.3, streak.y)
			streak.bar.BackgroundTransparency = 0.15 + way * 0.85
		end
	end
	pose(1.1)
	return pose
end

-- share is how much of the ring is left, from 1 to 0. It runs out clockwise, from the top.
function Round.new(name: string, text: string, parent: Instance, runs: boolean?): Round
	local SIZE = Round.Size
	local button = Instance.new("TextButton")
	button.Name = name
	button.Text, button.AutoButtonColor = "", false
	button.Size = UDim2.fromOffset(SIZE, SIZE)
	button.BackgroundColor3 = INK
	button.Visible = false
	Ui.round(button, SIZE)
	local halves: { { box: Frame, spin: UIGradient, late: boolean } } = {}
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
	for _, stud in face:GetChildren() do -- a stud over the round edge would stick out
		if stud.Name == "Stud" and stud:IsA("Frame") then
			local x, y = stud.Position.X.Offset + stud.Size.X.Offset / 2 - (SIZE - 28) / 2, stud.Position.Y.Offset + stud.Size.Y.Offset / 2 - (SIZE - 28) / 2
			if x * x + y * y > ((SIZE - 28) / 2 - 9) ^ 2 then
				stud:Destroy()
			end
		end
	end
	if runs then
		local pose = Round.runner(UDim2.fromScale(0.47, 0.35), 94, face)
		RunService.Heartbeat:Connect(function()
			if button.Visible then
				pose(os.clock() * 11)
			end
		end)
	else
		Round.ball(UDim2.fromScale(0.33, 0.1), UDim2.fromScale(0.36, 0.36), face)
	end
	local words = Ui.text("Words", text, UDim2.fromScale(0.06, if runs then 0.68 else 0.44), UDim2.fromScale(0.88, if runs then 0.28 else 0.46), if runs then 40 else 64, face)
	words.Rotation = -6
	local line = words:FindFirstChildOfClass("UIStroke")
	if line then
		line.Color, line.Thickness = Color3.fromRGB(42, 14, 82), 6
	end
	local scale = Instance.new("UIScale")
	scale.Parent = button
	button.Parent = parent
	return { button = button, words = words, scale = scale, ring = function(share)
		local gone = math.clamp(1 - share, 0, 1) * 360
		for _, half in halves do
			half.box.Visible = if half.late then gone < 360 else gone < 180
			half.spin.Rotation = (if half.late then math.max(gone, 180) else gone) + 180
		end
	end }
end

return Round
