--!strict
-- Text that floats up in the world and fades, like "+2 AURA" or "-14".
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Ui = require(script.Parent.Ui)

local RISE = TweenInfo.new(1.1, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

type Card = { gui: BillboardGui, text: TextLabel, anchor: BasePart? }

local Popup = {}
-- Cards are used again and again: a fight shows several a second, and making new
-- ones each time is slow on phones.
local free: { Card } = {}

local function newCard(): Card
	local gui = Instance.new("BillboardGui")
	gui.Name = "Popup"
	gui.Size = UDim2.fromScale(2.2, 0.6)
	gui.LightInfluence = 0
	gui.ResetOnSpawn = false
	local text = Instance.new("TextLabel")
	text.Size = UDim2.fromScale(1, 1)
	text.BackgroundTransparency = 1
	text.FontFace = Ui.Font
	text.TextScaled = true
	text.Parent = gui
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	return { gui = gui, text = text, anchor = nil }
end

local function show(card: Card, message: string, color: Color3)
	local gui, text = card.gui, card.text
	gui.StudsOffset = Vector3.new((if math.random() < 0.5 then -1 else 1) * (3.2 + math.random()), 0.5, 0) -- beside, never over
	text.Text = message
	text.TextColor3 = color
	text.TextTransparency, text.TextStrokeTransparency = 0, 0.3
	gui.Enabled = true
	TweenService:Create(gui, RISE, { StudsOffset = gui.StudsOffset + Vector3.new(0, 2.5, 0) }):Play()
	TweenService:Create(text, RISE, { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
	task.delay(1.2, function()
		gui.Enabled = false
		gui.Adornee = nil
		table.insert(free, card)
	end)
end

function Popup.over(part: BasePart, message: string, color: Color3)
	local card = table.remove(free) or newCard()
	card.gui.Adornee = part
	show(card, message, color)
end

function Popup.world(at: Vector3, message: string, color: Color3)
	local card = table.remove(free) or newCard()
	local anchor = card.anchor
	if not anchor then
		local new = Instance.new("Part")
		new.Name = "PopupAnchor"
		new.Size = Vector3.new(0.2, 0.2, 0.2)
		new.Transparency = 1
		new.Anchored = true
		new.CanCollide = false
		new.CanQuery = false
		new.CanTouch = false
		new.Parent = Workspace
		card.anchor, anchor = new, new
	end
	(anchor :: BasePart).Position = at + Vector3.new(0, 2, 0)
	card.gui.Adornee = anchor
	show(card, message, color)
end

return Popup
