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

local BLACK = rgb(0, 0, 0)
local Ui = {
	White = rgb(255, 255, 255),
	Ink = rgb(10, 10, 18),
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
Ui.Font = Font.new("rbxasset://fonts/families/Montserrat.json", Enum.FontWeight.Heavy)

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
	Ui.edge(new, math.clamp(textSize / 10, 1.5, 4), BLACK)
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

-- Words that get smaller until they fit, but never bigger than most
function Ui.fit(label: TextLabel, most: number): TextLabel
	label.TextScaled = true -- needs TextWrapped to stay on: turning that off turns this off too
	local limit = Instance.new("UITextSizeConstraint")
	limit.MaxTextSize = most
	limit.Parent = label
	return label
end

-- A square with studs, a picture, and its name over the lower edge
function Ui.tile(name: string, words: string, picture: string, position: UDim2, size: number, color: Color3, parent: Instance): TextButton
	local new = Instance.new("TextButton")
	new.Name = name
	new.Text = ""
	new.AutoButtonColor = true
	new.BackgroundColor3 = color
	new.BorderSizePixel = 0
	new.Position, new.Size = position, UDim2.fromOffset(size, size)
	Ui.round(new, size * 0.13)
	Ui.edge(new, size * 0.045, BLACK).ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	for i = 0, 15 do
		local stud = Instance.new("Frame")
		stud.Name = "Stud"
		stud.Position = UDim2.fromScale(0.07 + i % 4 * 0.24, 0.07 + i // 4 * 0.24)
		stud.Size = UDim2.fromScale(0.14, 0.14)
		stud.BackgroundColor3 = color:Lerp(Ui.White, 0.16)
		stud.BorderSizePixel = 0
		Ui.round(stud, 2)
		local rim = Ui.edge(stud, 1, color:Lerp(BLACK, 0.3))
		rim.Transparency = 0.35
		stud.Parent = new
	end
	-- A slightly bigger dark copy behind the picture makes its outline
	Ui.model(picture, UDim2.fromScale(0.08, -0.01), UDim2.fromScale(0.84, 0.84), new, true)
	Ui.model(picture, UDim2.fromScale(0.13, 0.04), UDim2.fromScale(0.74, 0.74), new)
	-- Inside the tile, and small enough that the longest one fits, so all are the same size
	Ui.fit(Ui.text("Words", words, UDim2.fromScale(0.03, 0.7), UDim2.fromScale(0.94, 0.25), 30, new), math.floor(size * 0.16 + 0.5))
	new.Parent = parent
	new.Activated:Connect(function()
		Ui.bounce(new)
		if Ui.click then
			Ui.click()
		end
	end)
	return new
end

-- The little square button with a plus
function Ui.plus(name: string, position: UDim2, size: number, color: Color3, parent: Instance): TextButton
	local new = Ui.button(name, "+", position, UDim2.fromOffset(size, size), Vector2.new(0, 0.5), color, parent, math.floor(size * 0.86))
	Ui.round(new, size * 0.24)
	return new
end

Ui.Rainbow = { Color3.fromRGB(255, 84, 84), Color3.fromRGB(255, 160, 50), Color3.fromRGB(255, 224, 70), Color3.fromRGB(96, 214, 96), Color3.fromRGB(80, 170, 255), Color3.fromRGB(176, 100, 240) }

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
