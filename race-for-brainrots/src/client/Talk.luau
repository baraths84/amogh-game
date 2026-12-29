--!strict
-- The tutorial's speech box at the bottom of the screen: Don Voltino on the left, his name on a
-- dark tag, and what he says in a light bubble. One short line at a time.
-- task is what to do now and stays until it's done. say is on top of it for a few seconds.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Hud = require(script.Parent.Hud)
local Panels = require(script.Parent.Panels)
local Rig = require(script.Parent.Rig)
local Runner = require(script.Parent.Runner)
local Ui = require(script.Parent.Ui)

local player = Players.LocalPlayer
local LETTERS = 45 -- a second
local LOW, HIGH = -14, -158 -- from the bottom: normally, and over what you carry in a race or the buttons of the court
local NAVY, STEEL, LIGHT = Color3.fromRGB(20, 26, 56), Color3.fromRGB(62, 82, 116), Color3.fromRGB(238, 241, 250)
local DOTS = Color3.fromRGB(196, 205, 226)

local Talk = {}
local box: Frame, label: TextLabel
local rig: Rig.Rig
local job: string? = nil
local line: string?, till = nil, 0
local shown: string? = nil
local since = 0

local function plain(name: string, x: number, y: number, w: number, h: number, color: Color3, round: number, parent: Instance, z: number): Frame
	local new = Instance.new("Frame")
	new.Name = name
	new.Position, new.Size = UDim2.fromOffset(x, y), UDim2.fromOffset(w, h)
	new.BackgroundColor3, new.BorderSizePixel, new.ZIndex = color, 0, z
	if round > 0 then
		Ui.round(new, round)
	end
	new.Parent = parent
	return new
end

-- Three little yellow strokes, as if the box just popped up
local function pops(x: number, y: number, turn: number)
	for i, one in { { -15, 5, 20, -34 }, { 0, 0, 24, -4 }, { 15, 6, 18, 28 } } do
		local new = plain(`Pop{i}`, x + one[1] * math.cos(turn), y + one[2] + one[1] * math.sin(turn), 8, one[3], Ui.Yellow, 3, box, 6)
		new.Rotation = one[4] + math.deg(turn)
		Ui.edge(new, 2, NAVY)
	end
end

local function build()
	box = Ui.group("Talk", UDim2.new(0.5, 40, 1, LOW), UDim2.fromOffset(600, 112), Vector2.new(0.5, 1), Hud.gui)
	box.ZIndex = 5
	box.Visible = false
	local plate = plain("Plate", 0, 0, 600, 112, STEEL, 24, box, 1)
	Ui.edge(plate, 4, NAVY)
	plain("Dark", 6, 6, 588, 100, NAVY, 19, box, 2)
	local tail = plain("Tail", 86, 38, 36, 36, LIGHT, 5, box, 3)
	tail.Rotation = 45
	local bubble = plain("Bubble", 96, 13, 491, 86, LIGHT, 15, box, 3)
	bubble.ClipsDescendants = true
	for _, corner in { { 484, 80, -1 }, { 6, 6, 1 } } do -- dots that get smaller away from two corners
		for i = 0, 6 do
			for k = 0, 3 do
				local size = 7 - i * 0.7 - k * 1.2
				if size > 1.2 then
					local dot = plain("Dot", corner[1] + corner[3] * (i * 11 + (k % 2) * 5) - size / 2, corner[2] + corner[3] * k * 9 - size / 2, size, size, DOTS, 4, bubble, 4)
					dot.Rotation = 0
				end
			end
		end
	end
	label = Ui.text("Words", "", UDim2.fromOffset(20, 6), UDim2.new(1, -38, 1, -12), 27, bubble, NAVY)
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.ZIndex = 5;
	(label:FindFirstChildOfClass("UIStroke") :: UIStroke).Enabled = false
	Ui.fit(label, 27)
	local tag = plain("Tag", 112, -25, 172, 36, NAVY, 9, box, 6)
	Ui.edge(tag, 3, STEEL)
	Ui.text("Name", "Don Voltino", UDim2.new(), UDim2.fromScale(1, 1), 23, tag).ZIndex = 7
	pops(568, -16, 0.5)
	pops(80, -6, 0.35)
	local view
	view, rig = Ui.model("voltino", UDim2.fromOffset(-78, -74), UDim2.fromOffset(178, 194), box)
	view.ZIndex = 8
	local camera = view.CurrentCamera :: Camera
	-- Closer, from the front: he is cut off at the box
	camera.CFrame = CFrame.lookAt(Vector3.new(-3.6, 6.3, -10), Vector3.new(0, 5.35, 0))
end

-- What to do now, or nil. It stays.
function Talk.task(words: string?)
	job = words
end

-- Something to know, for so many seconds. 0 takes away what was there.
function Talk.say(words: string, seconds: number)
	line, till = if seconds > 0 then words else nil, os.clock() + seconds
end

function Talk.talking(): boolean
	return job ~= nil or line ~= nil
end

function Talk.start()
	build()
	RunService.PreRender:Connect(function()
		local now = os.clock()
		if line and now > till then
			line = nil
		end
		local words = if Panels.opened() then nil else line or job
		if words ~= shown then
			if words then
				label.Text = words
				since = now
				if not shown then
					Ui.bounce(box)
				end
			end
			shown = words
			box.Visible = words ~= nil
		end
		local high = Runner.racing or player:GetAttribute("Trained") ~= nil
		Hud.lift(if not words then -170 elseif high then -352 else -208)
		if not words then
			return
		end
		box.Position = UDim2.new(0.5, 40, 1, if high then HIGH else LOW)
		local letters = math.floor((now - since) * LETTERS)
		local busy = letters < #words
		label.MaxVisibleGraphemes = if busy then letters else -1
		local wave = math.sin(now * (if busy then 13 else 2.5))
		Rig.pose(rig, CFrame.new(), {
			body = CFrame.new(0, if busy then math.abs(wave) * 0.12 else 0, 0) * CFrame.Angles(0, 0, wave * (if busy then 0.03 else 0.015)),
			armL = if busy then CFrame.Angles(1 + wave * 0.12, 0, -0.35 - wave * 0.12) else nil, -- one hand talks along
		})
	end)
end

return Talk
