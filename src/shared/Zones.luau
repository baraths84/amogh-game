--!strict
-- Works out which training area a position is inside.
-- Zones are the invisible, unrotated parts in Workspace.Map.Zones.
export type Kind = "Strength" | "Stamina" | "Aura"

local Zones = {}

function Zones.contains(center: Vector3, size: Vector3, position: Vector3): boolean
	return math.abs(position.X - center.X) <= size.X / 2
		and math.abs(position.Y - center.Y) <= size.Y / 2
		and math.abs(position.Z - center.Z) <= size.Z / 2
end

function Zones.at(folder: Instance, position: Vector3): Kind?
	for _, zone in folder:GetChildren() do
		if zone:IsA("BasePart") and Zones.contains(zone.Position, zone.Size, position) then
			return zone.Name :: Kind
		end
	end
	return nil
end

return Zones
