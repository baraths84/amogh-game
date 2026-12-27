--!strict
-- What people say. You see one bubble, over whoever is talking. If they're off
-- your screen, their words show as a caption instead, never both.
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local Ui = require(script.Parent.Ui)
local Voice = require(script.Parent.Voice)

local FAR = 50 -- further than this, a bubble is easy to miss

local Speech = {}

local caption: Frame
local nameText: TextLabel
local captionText: TextLabel
local over: BillboardGui
local overText: TextLabel
local current = 0
local speaker: BasePart? = nil

local function onScreen(head: BasePart): boolean
	local camera = Workspace.CurrentCamera
	if not camera or (camera.CFrame.Position - head.Position).Magnitude > FAR then
		return false
	end
	local point, visible = camera:WorldToViewportPoint(head.Position)
	local view = camera.ViewportSize
	-- Too close to an edge would cut the bubble off.
	return visible and point.X > view.X * 0.12 and point.X < view.X * 0.88 and point.Y > view.Y * 0.12
end

-- Runs every frame, since you or they may turn away mid-sentence.
function Speech.update()
	local head = speaker
	local seen = head ~= nil and onScreen(head)
	over.Enabled = seen
	caption.Visible = head ~= nil and not seen
end

-- Is a caption up?
function Speech.captioned(): boolean
	return caption.Visible
end

-- Is anyone talking?
function Speech.busy(): boolean
	return speaker ~= nil
end

function Speech.say(who: string, message: string, seconds: number, head: BasePart)
	current += 1
	local id = current
	nameText.Text = string.upper(who)
	captionText.Text = message
	overText.Text = message
	over.Adornee = head
	speaker = head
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
	speaker = nil
	Voice.stop()
	Speech.update()
end

-- How long a line needs to stay up to be read comfortably
function Speech.readingTime(message: string): number
	return 1.6 + #message * 0.05
end

function Speech.start(gui: Instance)
	caption = Ui.frame("Speech", UDim2.new(0.5, 0, 0, 104), UDim2.fromOffset(460, 72), Vector2.new(0.5, 0), gui)
	caption.Visible = false
	nameText = Ui.label("Name", UDim2.fromOffset(18, 6), UDim2.new(1, -36, 0, 18), 14, caption)
	nameText.TextColor3 = Ui.Gold
	captionText = Ui.label("Text", UDim2.fromOffset(18, 25), UDim2.new(1, -36, 0, 44), 17, caption)
	captionText.TextWrapped = true

	-- Sized in pixels, so it's as easy to read from far away as up close
	over = Instance.new("BillboardGui")
	over.Name = "SpeechBubble"
	over.Size = UDim2.fromOffset(330, 104)
	over.SizeOffset = Vector2.new(0, 0.5)
	over.StudsOffsetWorldSpace = Vector3.new(0, 2.3, 0)
	over.LightInfluence = 0
	over.AlwaysOnTop = true
	over.Enabled = false
	local tail = Ui.frame("Tail", UDim2.new(0.5, 0, 1, -16), UDim2.fromOffset(18, 18), Vector2.new(0.5, 0.5), over)
	tail.BackgroundColor3 = Ui.White
	tail.BackgroundTransparency = 0
	tail.Rotation = 45
	Ui.round(tail, 2)
	local bubble = Ui.frame("Bubble", UDim2.fromScale(0, 0), UDim2.new(1, 0, 1, -16), Vector2.zero, over)
	bubble.BackgroundColor3 = Ui.White
	bubble.BackgroundTransparency = 0
	overText = Ui.label("Text", UDim2.fromOffset(14, 8), UDim2.new(1, -28, 1, -16), 20, bubble)
	overText.TextColor3 = Ui.Panel
	overText.TextWrapped = true
	overText.TextScaled = true
	local limit = Instance.new("UITextSizeConstraint")
	limit.MaxTextSize = 20
	limit.Parent = overText
	over.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
end

return Speech
