--!strict
-- Text that floats up in the world and fades, like "+2 AURA" or "-14".
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Ui = require(script.Parent.Ui)

local RISE = TweenInfo.new(1.1, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

local Popup = {}

function Popup.over(part: BasePart, message: string, color: Color3)
	local gui = Instance.new("BillboardGui")
	gui.Name = "Popup"
	gui.Size = UDim2.fromScale(2.2, 0.6)
	gui.LightInfluence = 0
	gui.StudsOffset = Vector3.new((if math.random() < 0.5 then -1 else 1) * (3.2 + math.random()), 0.5, 0) -- beside, never over
	gui.Adornee = part
	local text = Instance.new("TextLabel")
	text.Size = UDim2.fromScale(1, 1)
	text.BackgroundTransparency = 1
	text.FontFace = Ui.Font
	text.TextScaled = true
	text.Text = message
	text.TextColor3 = color
	text.TextStrokeTransparency = 0.3
	text.Parent = gui
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	TweenService:Create(gui, RISE, { StudsOffset = gui.StudsOffset + Vector3.new(0, 2.5, 0) }):Play()
	TweenService:Create(text, RISE, { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
	task.delay(1.2, function()
		gui:Destroy()
	end)
end

function Popup.world(at: Vector3, message: string, color: Color3)
	local anchor = Instance.new("Part")
	anchor.Name = "PopupAnchor"
	anchor.Size = Vector3.new(0.2, 0.2, 0.2)
	anchor.Position = at + Vector3.new(0, 2, 0)
	anchor.Transparency = 1
	anchor.Anchored = true
	anchor.CanCollide = false
	anchor.CanQuery = false
	anchor.CanTouch = false
	anchor.Parent = Workspace
	Popup.over(anchor, message, color)
	task.delay(1.2, function()
		anchor:Destroy()
	end)
end

return Popup
