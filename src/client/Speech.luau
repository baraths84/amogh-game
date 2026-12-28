--!strict
-- What people say, in one box at the bottom of your own screen, with who's
-- talking on top. Pressing it goes straight to the next line. In the gym it moves
-- up, clear of the bubbles.
local Players = game:GetService("Players")
local Ui = require(script.Parent.Ui)
local Voice = require(script.Parent.Voice)

local WIDTH, HEIGHT = 560, 96
local LETTERS = 60 -- a second

local player = Players.LocalPlayer
local Speech = {}

local box: Frame
local tab: Frame
local nameText: TextLabel
local words: TextLabel
local window: ViewportFrame
local faces: { [string]: Model } = {}
local current = 0
local began = 0
local talking = false
local presses = 0 -- how often the box was pressed

-- Runs every frame: the words write themselves out.
function Speech.update()
	box.Visible = talking
	if talking then
		words.MaxVisibleGraphemes = math.floor((os.clock() - began) * LETTERS)
		local health = box.Parent and box.Parent:FindFirstChild("Health")
		box.Position = if player:GetAttribute("Station")
			then UDim2.new(0.5, 0, 0, 104 + HEIGHT)
			elseif health and health:IsA("Frame") and health.Visible then UDim2.new(0.5, 0, 1, health.Position.Y.Offset - 14) -- in a fight, clear of your health
			else UDim2.new(0.5, 0, 1, -84)
	end
end

-- Is anyone talking?
function Speech.busy(): boolean
	return talking
end

-- The face shown beside someone's words. It's a copy of them, looking at you.
function Speech.face(who: string, from: Instance, head: BasePart)
	local model = Instance.new("Model")
	model.Name = who
	for _, part in from:GetChildren() do
		if part:IsA("BasePart") and (part.Position - head.Position).Magnitude < 1.9 then
			part:Clone().Parent = model
		end
	end
	model:SetAttribute("Look", head.CFrame * CFrame.new(0.7, 0.15, -3.6))
	model:SetAttribute("At", head.Position)
	faces[who] = model
end

function Speech.say(who: string, message: string, seconds: number)
	current += 1
	local id = current
	nameText.Text = who .. ":"
	tab.Size = UDim2.fromOffset(34 + #who * 13, 30)
	words.Text = message
	words.MaxVisibleGraphemes = 0
	window:ClearAllChildren()
	local face = faces[who]
	window.Visible = face ~= nil
	words.Position = UDim2.fromOffset(if face then 112 else 22, 18)
	words.Size = UDim2.new(1, if face then -132 else -44, 1, -28)
	if face then
		local camera = Instance.new("Camera")
		camera.FieldOfView = 34
		camera.CFrame = CFrame.lookAt((face:GetAttribute("Look") :: CFrame).Position, face:GetAttribute("At") :: Vector3)
		camera.Parent = window
		window.CurrentCamera = camera
		face:Clone().Parent = window
	end
	began = os.clock()
	talking = true
	Speech.update()
	Voice.say(who, message)
	task.delay(seconds, function()
		local cap = os.clock() + 4
		while id == current and Voice.speaking() and os.clock() < cap do
			task.wait(0.1)
		end
		if id == current then
			Speech.stop()
		end
	end)
end

function Speech.stop()
	current += 1
	talking = false
	Voice.stop()
	Speech.update()
end

-- Waits while a line is read. A press on the box ends the wait.
function Speech.wait(seconds: number)
	local before, stop = presses, os.clock() + seconds
	while presses == before and os.clock() < stop do
		task.wait(0.05)
	end
end

function Speech.presses(): number
	return presses
end

-- How long a line needs to stay up to be read comfortably
function Speech.readingTime(message: string): number
	return 1.8 + #message * 0.055
end

function Speech.start(gui: Instance)
	box = Ui.frame("Speech", UDim2.new(0.5, 0, 1, -84), UDim2.fromOffset(WIDTH, HEIGHT), Vector2.new(0.5, 1), gui)
	box.BackgroundColor3 = Ui.Paper
	box.BackgroundTransparency = 0
	box.Visible = false
	box.ZIndex = 69 -- over any open window, so nothing he says is missed
	Ui.outline(box, Ui.Ink)
	window = Instance.new("ViewportFrame")
	window.Name = "Face"
	window.Position = UDim2.new(0, 8, 1, -8)
	window.AnchorPoint = Vector2.new(0, 1)
	window.Size = UDim2.fromOffset(94, 108)
	window.BackgroundTransparency = 1
	window.Ambient = Color3.fromRGB(190, 180, 190)
	window.LightColor = Color3.fromRGB(255, 236, 214)
	window.LightDirection = Vector3.new(0.4, -1, 0.8)
	window.ZIndex = 70
	window.Parent = box
	tab = Ui.frame("Tab", UDim2.fromOffset(112, 2), UDim2.fromOffset(112, 30), Vector2.new(0, 0.5), box)
	tab.BackgroundColor3 = Ui.Red
	tab.BackgroundTransparency = 0
	tab.ZIndex = 71
	Ui.round(tab, 8)
	Ui.outline(tab, Ui.Ink)
	nameText = Ui.label("Name", UDim2.fromOffset(0, 0), UDim2.fromScale(1, 1), 20, tab)
	nameText.ZIndex = 72
	words = Ui.label("Text", UDim2.fromOffset(112, 18), UDim2.new(1, -132, 1, -28), 21, box)
	words.TextColor3 = Ui.Ink
	words.TextWrapped = true
	words.TextXAlignment = Enum.TextXAlignment.Left
	words.ZIndex = 70
	words.TextScaled = true
	local limit = Instance.new("UITextSizeConstraint")
	limit.MaxTextSize = 21
	limit.Parent = words
	local more = Ui.label("More", UDim2.new(1, -12, 1, -3), UDim2.fromOffset(200, 16), 13, box)
	more.AnchorPoint = Vector2.new(1, 1)
	more.Text, more.TextColor3, more.TextTransparency = "TAP TO CONTINUE  >", Ui.Ink, 0.3
	more.TextXAlignment = Enum.TextXAlignment.Right
	more.ZIndex = 71
	local press = Instance.new("TextButton")
	press.Name = "Press"
	press.Size = UDim2.fromScale(1, 1)
	press.BackgroundTransparency = 1
	press.Text = ""
	press.ZIndex = 73
	press.Activated:Connect(function()
		presses += 1
		Speech.stop()
	end)
	press.Parent = box
end

return Speech
