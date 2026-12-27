--!strict
-- The floating signs bob on their lanterns, as if there's always a little wind.
-- scripts/build_map.py makes them.
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local NEAR = 190 -- from farther off you can't see them move
local BOB, ROLL, SWING = 0.5, math.rad(1.6), math.rad(2.4)

type Sign = { parts: { BasePart }, homes: { CFrame }, middle: Vector3, offset: number }

local Signs = {}

function Signs.start()
	local signs: { Sign } = {}
	for _, place in Workspace:WaitForChild("Map"):GetChildren() do
		for _, item in place:GetChildren() do
			if item.Name ~= "FloatingSign" then
				continue
			end
			local sign: Sign = { parts = {}, homes = {}, middle = Vector3.zero, offset = #signs * 1.7 }
			for _, part in item:GetChildren() do
				if part:IsA("BasePart") then
					table.insert(sign.parts, part)
					table.insert(sign.homes, part.CFrame)
					if part.Name == "FloatingBoard" then
						sign.middle = part.Position
					end
				end
			end
			table.insert(signs, sign)
		end
	end
	RunService.PreSimulation:Connect(function()
		local camera = Workspace.CurrentCamera
		if not camera then
			return
		end
		local parts: { BasePart }, places: { CFrame } = {}, {}
		for _, sign in signs do
			if (camera.CFrame.Position - sign.middle).Magnitude > NEAR then
				continue
			end
			local now = os.clock() + sign.offset
			-- Everything turns together around the lanterns, above the board.
			local pivot = CFrame.new(sign.middle + Vector3.new(0, 14, 0))
			local sway = pivot
				* CFrame.new(0, math.sin(now * 0.8) * BOB, 0)
				* CFrame.Angles(math.sin(now * 0.7) * ROLL, math.sin(now * 0.33) * SWING, math.sin(now * 0.55) * ROLL)
				* pivot:Inverse()
			for i, part in sign.parts do
				table.insert(parts, part)
				table.insert(places, sway * sign.homes[i])
			end
		end
		if #parts > 0 then
			Workspace:BulkMoveTo(parts, places, Enum.BulkMoveMode.FireCFrameChanged)
		end
	end)
end

return Signs
