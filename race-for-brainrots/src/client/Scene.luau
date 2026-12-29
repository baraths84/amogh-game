--!strict
-- Takes the camera for a moment, so that something worth seeing is fully on the screen, on a
-- phone too. A race always wins: the moment one starts, the camera is given back.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local player = Players.LocalPlayer
local BLEND = 0.45 -- seconds to glide over

local Scene = {}
local current = 0

-- at says where the camera is, given the seconds since it began, or nil when it's done
-- racing: it belongs to the race, so that one doesn't take the camera back
function Scene.play(at: (number) -> CFrame?, inRace: boolean?)
	current += 1
	local mine, time = current, 0
	local camera = Workspace.CurrentCamera
	if not camera or (player:GetAttribute("Racing") and not inRace) then
		return
	end
	local from = camera.CFrame
	camera.CameraType = Enum.CameraType.Scriptable
	local loop: RBXScriptConnection
	loop = RunService.PreRender:Connect(function(dt)
		local racing = not inRace and player:GetAttribute("Racing") ~= nil
		if current ~= mine or racing then
			loop:Disconnect()
			return
		end
		time += dt
		local to = at(time)
		if not to then
			loop:Disconnect()
			camera.CameraType = Enum.CameraType.Custom
			return
		end
		local share = math.min(1, time / BLEND)
		camera.CFrame = if share < 1 then from:Lerp(to, share * share * (3 - 2 * share)) else to
	end)
end

return Scene
