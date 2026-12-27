--!strict
-- Speech bubbles: one on your screen, and one over whoever is talking.
local Players = game:GetService("Players")
local Ui = require(script.Parent.Ui)

local Speech = {}

local bubble: Frame
local nameText: TextLabel
local bubbleText: TextLabel
local over: BillboardGui
local overText: TextLabel
local current = 0

function Speech.say(who: string, message: string, seconds: number, head: BasePart)
	current += 1
	local id = current
	nameText.Text = string.upper(who)
	bubbleText.Text = message
	overText.Text = message
	over.Adornee = head
	bubble.Visible = true
	over.Enabled = true
	task.delay(seconds, function()
		if id == current then
			Speech.stop()
		end
	end)
end

function Speech.stop()
	current += 1
	bubble.Visible = false
	over.Enabled = false
end

-- How long a line needs to stay up to be read comfortably
function Speech.readingTime(message: string): number
	return 1.6 + #message * 0.05
end

function Speech.start(gui: Instance)
	bubble = Ui.frame("Speech", UDim2.new(0.5, 0, 0, 150), UDim2.fromOffset(540, 78), Vector2.new(0.5, 0), gui)
	bubble.BackgroundColor3 = Ui.White
	bubble.BackgroundTransparency = 0
	bubble.Visible = false
	local tail = Ui.frame("Tail", UDim2.new(0, 60, 1, 0), UDim2.fromOffset(22, 22), Vector2.new(0.5, 0.5), bubble)
	tail.BackgroundColor3 = Ui.White
	tail.BackgroundTransparency = 0
	tail.Rotation = 45
	nameText = Ui.label("Name", UDim2.fromOffset(18, 6), UDim2.new(1, -36, 0, 18), 14, bubble)
	nameText.TextColor3 = Color3.fromRGB(170, 60, 60)
	nameText.TextXAlignment = Enum.TextXAlignment.Left
	bubbleText = Ui.label("Text", UDim2.fromOffset(18, 25), UDim2.new(1, -36, 0, 48), 20, bubble)
	bubbleText.TextColor3 = Ui.Panel
	bubbleText.TextXAlignment = Enum.TextXAlignment.Left
	bubbleText.TextWrapped = true

	over = Instance.new("BillboardGui")
	over.Name = "SpeechBubble"
	over.Size = UDim2.fromScale(11, 2.4)
	over.StudsOffset = Vector3.new(0, 3.4, 0)
	over.LightInfluence = 0
	over.MaxDistance = 70
	over.Enabled = false
	overText = Ui.label("Text", UDim2.fromScale(0, 0), UDim2.fromScale(1, 1), 20, over)
	overText.BackgroundColor3 = Ui.White
	overText.BackgroundTransparency = 0
	overText.TextColor3 = Ui.Panel
	overText.TextScaled = true
	Ui.round(overText, 12)
	over.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
end

return Speech
