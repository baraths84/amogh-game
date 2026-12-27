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
	-- Lit from above, with a darker lip at the bottom, like something you can press
	local light = Instance.new("UIGradient")
	light.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Ui.White),
		ColorSequenceKeypoint.new(0.5, Color3.new(0.95, 0.95, 0.95)),
		ColorSequenceKeypoint.new(1, Color3.new(0.76, 0.76, 0.8)),
	})
	light.Rotation = 90
	light.Parent = new
	if size.Y.Offset >= 34 then
		local lip = Ui.frame("Lip", UDim2.new(0, 7, 1, -5), UDim2.new(1, -14, 0, 3), Vector2.zero, new)
		lip.BackgroundColor3 = Color3.new(0, 0, 0)
		lip.BackgroundTransparency = 0.72
	end
	return new
end

-- A ryo: the oval gold coin of old Japan, with hammered lines and two stamps
function Ui.coin(position: UDim2, height: number, parent: Instance): Frame
	local width = height * 0.62
	local coin = Ui.frame("Ryo", position, UDim2.fromOffset(width, height), Vector2.new(0.5, 0.5), parent)
	coin.BackgroundColor3 = Color3.fromRGB(246, 190, 64)
	coin.BackgroundTransparency = 0
	coin.Rotation = 14
	Ui.round(coin, math.ceil(width / 2))
	Ui.outline(coin, Color3.fromRGB(150, 92, 20))
	for row = 1, 4 do
		local line = Ui.frame("Line", UDim2.fromScale(0.5, 0.24 + row * 0.104), UDim2.fromScale(0.62, 0.035), Vector2.new(0.5, 0.5), coin)
		line.BackgroundColor3 = Color3.fromRGB(196, 132, 34)
		line.BackgroundTransparency = 0
	end
	for _, y in { 0.17, 0.83 } do
		local stamp = Ui.frame("Stamp", UDim2.fromScale(0.5, y), UDim2.fromScale(0.34, 0.13), Vector2.new(0.5, 0.5), coin)
		stamp.BackgroundColor3 = Color3.fromRGB(176, 112, 26)
		stamp.BackgroundTransparency = 0
	end
	return coin
end

return Ui
