--!strict
-- Shared pieces for everything on screen: bright flat boxes, fat round letters,
-- and a thick dark line around it all.
local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Looks = require(Shared:WaitForChild("Looks"))
local Rig = require(script.Parent.Rig)

local function rgb(r: number, g: number, b: number): Color3
	return Color3.fromRGB(r, g, b)
end

local Ui = {
	White = rgb(255, 255, 255),
	Ink = rgb(22, 20, 32),
	Panel = rgb(46, 52, 82),
	Cell = rgb(68, 76, 116),
	Green = rgb(64, 210, 82),
	Red = rgb(240, 66, 62),
	Blue = rgb(52, 146, 246),
	Yellow = rgb(255, 206, 50),
	Purple = rgb(160, 92, 240),
	Orange = rgb(255, 146, 44),
	Grey = rgb(124, 132, 156),
	Money = rgb(110, 255, 120),
}
Ui.Font = Font.new("rbxasset://fonts/families/FredokaOne.json")
Ui.Fat = Font.new("rbxasset://fonts/families/LuckiestGuy.json") -- titles and the names of buttons

function Ui.round(parent: Instance, radius: number)
	local corner = parent:FindFirstChildOfClass("UICorner") or Instance.new("UICorner") -- a second one wouldn't count
	corner.CornerRadius = UDim.new(0, radius)
	corner.Parent = parent
end

function Ui.edge(parent: Instance, thickness: number, color: Color3?)
	local line = Instance.new("UIStroke")
	line.Thickness = thickness
	line.Color = color or Ui.Ink
	line.ApplyStrokeMode = if parent:IsA("TextLabel") or parent:IsA("TextButton") then Enum.ApplyStrokeMode.Contextual else Enum.ApplyStrokeMode.Border
	line.Parent = parent
	return line
end

function Ui.box(name: string, position: UDim2, size: UDim2, anchor: Vector2, color: Color3, parent: Instance, radius: number?): Frame
	local new = Instance.new("Frame")
	new.Name = name
	new.AnchorPoint = anchor
	new.Position = position
	new.Size = size
	new.BackgroundColor3 = color
	new.BorderSizePixel = 0
	Ui.round(new, radius or 12)
	Ui.edge(new, 3)
	new.Parent = parent
	return new
end

-- An empty holder
function Ui.group(name: string, position: UDim2, size: UDim2, anchor: Vector2, parent: Instance): Frame
	local new = Instance.new("Frame")
	new.Name = name
	new.AnchorPoint = anchor
	new.Position = position
	new.Size = size
	new.BackgroundTransparency = 1
	new.Parent = parent
	return new
end

function Ui.text(name: string, words: string, position: UDim2, size: UDim2, textSize: number, parent: Instance, color: Color3?): TextLabel
	local new = Instance.new("TextLabel")
	new.Name = name
	new.Position = position
	new.Size = size
	new.BackgroundTransparency = 1
	new.FontFace = Ui.Font
	new.TextSize = textSize
	new.TextColor3 = color or Ui.White
	new.Text = words
	new.TextWrapped = true
	Ui.edge(new, math.clamp(textSize / 10, 1.5, 4))
	new.Parent = parent
	return new
end

function Ui.button(name: string, words: string, position: UDim2, size: UDim2, anchor: Vector2, color: Color3, parent: Instance, textSize: number?): TextButton
	local new = Instance.new("TextButton")
	new.Name = name
	new.AnchorPoint = anchor
	new.Position = position
	new.Size = size
	new.BackgroundColor3 = color
	new.BorderSizePixel = 0
	new.AutoButtonColor = true
	new.Text = ""
	Ui.round(new, 12)
	local line = Ui.edge(new, 3)
	line.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	local shine = Instance.new("UIGradient") -- lighter at the top
	shine.Color = ColorSequence.new(rgb(255, 255, 255), rgb(196, 196, 206))
	shine.Rotation = 90
	shine.Parent = new
	Ui.text("Words", words, UDim2.new(0, 4, 0, 0), UDim2.new(1, -8, 1, 0), textSize or 24, new)
	new.Parent = parent
	new.Activated:Connect(function()
		Ui.bounce(new)
		if Ui.click then
			Ui.click()
		end
	end)
	return new
end
Ui.click = nil :: (() -> ())?

function Ui.say(button: TextButton, words: string)
	(button:FindFirstChild("Words") :: TextLabel).Text = words
end

-- A big picture with a bold name over its lower edge, and no box
function Ui.icon(name: string, words: string, picture: string, position: UDim2, size: number, parent: Instance, most: number): TextButton
	local new = Instance.new("TextButton")
	new.Name = name
	new.Text = ""
	new.BackgroundTransparency = 1
	new.Position, new.Size = position, UDim2.fromOffset(size, size)
	-- A slightly bigger dark copy behind it makes the outline
	Ui.model(picture, UDim2.fromScale(-0.05, -0.1), UDim2.fromScale(1.1, 1.1), new, true)
	Ui.model(picture, UDim2.fromScale(0, -0.05), UDim2.fromScale(1, 1), new)
	local label = Ui.text("Words", words, UDim2.new(0, 0, 1, -size * 0.32), UDim2.new(1, 0, 0, size * 0.34), 30, new)
	label.FontFace = Ui.Fat
	label.TextScaled = true -- needs TextWrapped to stay on: turning that off turns this off too
	local limit = Instance.new("UITextSizeConstraint") -- so buttons side by side have words of one size
	limit.MaxTextSize = most
	limit.Parent = label
	new.Parent = parent
	new.Activated:Connect(function()
		Ui.bounce(new)
		if Ui.click then
			Ui.click()
		end
	end)
	return new
end

-- A quick squash and stretch
function Ui.bounce(what: GuiObject)
	local scale = what:FindFirstChildOfClass("UIScale")
	if not scale then
		scale = Instance.new("UIScale")
		scale.Parent = what
	end
	local size = scale :: UIScale
	size.Scale = 0.86
	TweenService:Create(size, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
end

-- A little stage that shows one brainrot. dark makes it a mystery shape. shape is the
-- width of the stage divided by its height, so wide ones aren't cut off at the sides.
function Ui.model(kind: string, position: UDim2, size: UDim2, parent: Instance, dark: boolean?, shape: number?): (ViewportFrame, Rig.Rig)
	local view = Instance.new("ViewportFrame")
	view.Name = "Model"
	view.Position = position
	view.Size = size
	view.BackgroundTransparency = 1
	view.Ambient = rgb(190, 190, 205)
	view.LightColor = rgb(255, 250, 240)
	view.LightDirection = Vector3.new(0.5, -1, 0.8)
	if dark then
		view.ImageColor3 = rgb(16, 16, 26)
	end
	local look = Looks.get(kind)
	local rig = Rig.new(look, view, 1)
	Rig.pose(rig, CFrame.new(0, 0, 0), {})
	local camera = Instance.new("Camera")
	camera.FieldOfView = 30
	local back = if shape then math.max(1, (look.tall / look.height - 0.47) / 0.53, (look.wide * 0.9 + look.deep * 0.44) / (look.height * 1.12 * shape)) else 1
	local middle = Vector3.new(0, look.height * 0.47, 0)
	camera.CFrame = CFrame.lookAt(middle + Vector3.new(-look.height * 0.95, look.height * 0.38, -look.height * 1.95) * back, middle)
	camera.Parent = view
	view.CurrentCamera = camera
	view.Parent = parent
	return view, rig
end

return Ui
