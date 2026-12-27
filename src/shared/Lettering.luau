--!strict
-- The game's lettering: brush strokes the color of paper, outlined in ink, with a
-- red shadow printed slightly off. It is all ordinary text, so there is nothing to upload.
local Lettering = {}

local FONT = Font.new("rbxasset://fonts/families/PermanentMarker.json")
local DEPTH = 3 -- copies of the text behind its face
local RIM = 0.07 -- how thick the outline is, as a share of the text size
local rgb = Color3.fromRGB
local PAPER, INK, RED = rgb(255, 244, 218), rgb(36, 24, 28), rgb(206, 62, 44)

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

-- The red print behind lettering and plates
function Lettering.side(parent: Instance)
	Lettering.shade(parent, { { at = 0, color = RED }, { at = 1, color = RED } })
end

function Lettering.rim(parent: Instance): UIStroke
	local stroke = Instance.new("UIStroke")
	stroke.Color = INK
	stroke.Parent = parent
	return stroke
end

-- Fills the parent with one line of lettering. Without a size, it's as big as
-- fits. offset is how far the red shadow reaches, as a share of the parent.
function Lettering.write(text: string, size: number?, parent: Instance, offset: Vector2)
	for i = DEPTH, 0, -1 do
		local label = Instance.new("TextLabel")
		label.Name = if i == 0 then "Face" else "Side"
		label.BackgroundTransparency = 1
		label.Position = UDim2.fromScale(offset.X * i / DEPTH, offset.Y * i / DEPTH)
		label.Size = UDim2.fromScale(1, 1)
		label.FontFace = FONT
		label.Text = text
		label.TextSize = size or 14
		label.TextScaled = size == nil
		label.ZIndex = DEPTH - i + 1
		local stroke: UIStroke
		if i == 0 then
			label.TextColor3 = PAPER
			stroke = Lettering.rim(label)
		else
			label.TextColor3 = RED
			stroke = Instance.new("UIStroke")
			stroke.Color = RED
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
