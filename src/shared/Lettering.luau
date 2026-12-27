--!strict
-- The game's lettering: dark chrome faces, a silver-blue rim and a glowing
-- orange side. It is all ordinary text, so there is nothing to upload.
local Lettering = {}

local FONT = Font.new("rbxasset://fonts/families/Montserrat.json", Enum.FontWeight.Heavy, Enum.FontStyle.Italic)
local DEPTH = 5 -- copies of the text behind its face
local RIM = 0.05 -- how thick the outline is, as a share of the text size
local rgb = Color3.fromRGB

export type Stop = { at: number, color: Color3 }

function Lettering.shade(parent: Instance, stops: { Stop })
	local points = {}
	for _, stop in stops do
		table.insert(points, ColorSequenceKeypoint.new(stop.at, stop.color))
	end
	local new = Instance.new("UIGradient")
	new.Color = ColorSequence.new(points)
	new.Rotation = 90 -- top to bottom
	new.Parent = parent
end

function Lettering.side(parent: Instance)
	Lettering.shade(parent, {
		{ at = 0, color = rgb(255, 168, 62) },
		{ at = 0.55, color = rgb(255, 112, 24) },
		{ at = 1, color = rgb(168, 48, 10) },
	})
end

function Lettering.rim(parent: Instance): UIStroke
	local stroke = Instance.new("UIStroke")
	stroke.Color = Color3.new(1, 1, 1)
	Lettering.shade(stroke, {
		{ at = 0, color = rgb(226, 242, 255) },
		{ at = 0.5, color = rgb(126, 176, 226) },
		{ at = 1, color = rgb(196, 224, 250) },
	})
	stroke.Parent = parent
	return stroke
end

-- Fills the parent with one line of lettering. Without a size, it's as big as
-- fits. offset is how far the orange side reaches, as a share of the parent.
function Lettering.write(text: string, size: number?, parent: Instance, offset: Vector2)
	for i = DEPTH, 0, -1 do
		local label = Instance.new("TextLabel")
		label.Name = if i == 0 then "Face" else "Side"
		label.BackgroundTransparency = 1
		label.Position = UDim2.fromScale(offset.X * i / DEPTH, offset.Y * i / DEPTH)
		label.Size = UDim2.fromScale(1, 1)
		label.FontFace = FONT
		label.Text = text
		label.TextColor3 = Color3.new(1, 1, 1) -- the gradients color it
		label.TextSize = size or 14
		label.TextScaled = size == nil
		label.ZIndex = DEPTH - i + 1
		local stroke: UIStroke
		if i == 0 then
			Lettering.shade(label, {
				{ at = 0, color = rgb(190, 218, 246) },
				{ at = 0.34, color = rgb(84, 124, 186) },
				{ at = 0.46, color = rgb(22, 34, 76) },
				{ at = 0.62, color = rgb(8, 12, 34) },
				{ at = 0.76, color = rgb(24, 58, 150) },
				{ at = 1, color = rgb(70, 130, 220) },
			})
			stroke = Lettering.rim(label)
		else
			Lettering.side(label)
			stroke = Instance.new("UIStroke")
			stroke.Color = rgb(255, 122, 28):Lerp(rgb(150, 40, 8), i / DEPTH)
			stroke.Parent = label
		end
		stroke.StrokeSizingMode = Enum.StrokeSizingMode.ScaledSize
		stroke.Thickness = RIM
		label.Parent = parent
	end
end

-- Changes lettering made by Lettering.write
function Lettering.set(parent: Instance, text: string)
	for _, label in parent:GetChildren() do
		if label:IsA("TextLabel") then
			label.Text = text
		end
	end
end

return Lettering
