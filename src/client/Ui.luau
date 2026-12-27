--!strict
-- Shared pieces for everything on screen, so it all looks the same: flat ink and
-- poster paint, thick outlines, and writing done with a brush pen.
local Ui = {
	White = Color3.fromRGB(255, 247, 230), -- warm, like paper
	Ink = Color3.fromRGB(36, 24, 28),
	Paper = Color3.fromRGB(240, 224, 192),
	Panel = Color3.fromRGB(46, 32, 36),
	Red = Color3.fromRGB(206, 62, 44),
	Green = Color3.fromRGB(92, 152, 84),
	Purple = Color3.fromRGB(124, 82, 146),
	Gold = Color3.fromRGB(246, 190, 78),
	Blue = Color3.fromRGB(48, 112, 146),
	Orange = Color3.fromRGB(226, 122, 46),
	Rim = Color3.fromRGB(36, 24, 28), -- the ink line around everything
}

Ui.Font = Font.new("rbxasset://fonts/families/Kalam.json", Enum.FontWeight.Bold)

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
	new.BackgroundTransparency = 0.12
	new.BorderSizePixel = 0
	new.Parent = parent
	Ui.round(new, 5)
	return new
end

function Ui.style(text: TextLabel | TextButton, size: number)
	text.FontFace = Ui.Font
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
	Ui.round(new, 6)
	Ui.outline(new, Ui.Ink)
	if size.Y.Offset >= 34 then -- a darker foot, like a painted wooden block
		local lip = Ui.frame("Lip", UDim2.new(0, 0, 1, -5), UDim2.new(1, 0, 0, 5), Vector2.zero, new)
		lip.BackgroundColor3 = Ui.Ink
		lip.BackgroundTransparency = 0.68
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
