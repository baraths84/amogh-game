--!strict
-- A small wooden sign near where you start, with today's theme. New players don't
-- see it until they've rebirthed once.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Days = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Days"))
local Ui = require(script.Parent.Ui)

local WOOD = Color3.fromRGB(96, 58, 42)

local Festival = {}
local player = Players.LocalPlayer
local shown: Model? = nil

local function part(name: string, size: Vector3, where: CFrame, parent: Instance): Part
	local new = Instance.new("Part")
	new.Name = name
	new.Size = size
	new.CFrame = where
	new.Color = WOOD
	new.Material = Enum.Material.SmoothPlastic
	new.Anchored = true
	new.Parent = parent
	return new
end

local function update()
	if shown then
		shown:Destroy()
		shown = nil
	end
	local sign = Days.find(Workspace:GetAttribute("Event") :: string?)
	if not sign or (player:GetAttribute("Top") :: number? or 0) < 1 then
		return
	end
	local model = Instance.new("Model")
	model.Name = "FestivalSign"
	local at = CFrame.new(13, 0.4, 14) * CFrame.Angles(0, math.pi - 0.45, 0) -- beside the start, facing it
	for side = -1, 1, 2 do
		part("Post", Vector3.new(0.5, 6, 0.5), at * CFrame.new(side * 3.6, 3, 0.1), model)
	end
	part("Roof", Vector3.new(9.4, 0.4, 1.6), at * CFrame.new(0, 6.2, 0), model)
	local board = part("Board", Vector3.new(7.4, 3, 0.4), at * CFrame.new(0, 4.2, 0), model)
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Front
	gui.CanvasSize = Vector2.new(740, 300)
	gui.Parent = board
	for i, text in { sign.title, sign.line } do
		local label = Instance.new("TextLabel")
		label.Position = UDim2.fromScale(0.04, if i == 1 then 0.08 else 0.52)
		label.Size = UDim2.fromScale(0.92, if i == 1 then 0.42 else 0.38)
		label.BackgroundTransparency = 1
		label.FontFace = Ui.Font
		label.TextScaled = true
		label.Text = text
		label.TextColor3 = if i == 1 then sign.color else Color3.fromRGB(255, 244, 224)
		label.Parent = gui
	end
	model.Parent = Workspace
	shown = model
end

function Festival.start()
	Workspace:GetAttributeChangedSignal("Event"):Connect(update)
	player:GetAttributeChangedSignal("Top"):Connect(update)
	update()
end

return Festival
