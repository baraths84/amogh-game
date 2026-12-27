--!strict
-- Shared pieces for everything on screen, so it all looks the same.
local Ui = {
	White = Color3.new(1, 1, 1),
	Panel = Color3.fromRGB(14, 20, 46),
	Red = Color3.fromRGB(240, 80, 75),
	Green = Color3.fromRGB(60, 200, 110),
	Purple = Color3.fromRGB(130, 85, 235),
	Gold = Color3.fromRGB(255, 200, 70),
	Blue = Color3.fromRGB(60, 150, 245),
	Orange = Color3.fromRGB(255, 132, 36),
	Rim = Color3.fromRGB(150, 196, 238), -- the silver-blue edge around everything
}

function Ui.round(parent: Instance, radius: number)
	local corner = parent:FindFirstChildOfClass("UICorner") or Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, radius)
	corner.Parent = parent
end

function Ui.frame(name: string, position: UDim2, size: UDim2, anchor: Vector2, parent: Instance): Frame
	local new = Instance.new("Frame")
	new.Name = name
	new.AnchorPoint = anchor
	new.Position = position
	new.Size = size
	new.BackgroundColor3 = Ui.Panel
	new.BackgroundTransparency = 0.2
	new.BorderSizePixel = 0
	new.Parent = parent
	Ui.round(new, 10)
	return new
end

function Ui.style(text: TextLabel | TextButton, size: number)
	text.Font = Enum.Font.GothamBold
	text.TextSize = size
	text.TextColor3 = Ui.White
	text.BorderSizePixel = 0
end

function Ui.label(name: string, position: UDim2, size: UDim2, textSize: number, parent: Instance): TextLabel
	local new = Instance.new("TextLabel")
	new.Name = name
	new.Position = position
	new.Size = size
	new.BackgroundTransparency = 1
	new.Parent = parent
	Ui.style(new, textSize)
	return new
end

function Ui.outline(parent: Instance, color: Color3): UIStroke
	local new = parent:FindFirstChildOfClass("UIStroke") or Instance.new("UIStroke")
	new.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	new.Color = color
	new.Thickness = 2
	new.Parent = parent
	return new
end

function Ui.button(name: string, position: UDim2, size: UDim2, anchor: Vector2, color: Color3, parent: Instance): TextButton
	local new = Instance.new("TextButton")
	new.Name = name
	new.AnchorPoint = anchor
	new.Position = position
	new.Size = size
	new.BackgroundColor3 = color
	new.Parent = parent
	Ui.style(new, 22)
	Ui.round(new, 12)
	Ui.outline(new, color:Lerp(Ui.White, 0.45))
	return new
end

return Ui
