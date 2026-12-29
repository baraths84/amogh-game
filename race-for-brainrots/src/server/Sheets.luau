--!strict
-- The numbers in Pictures.luau may be the ones of a decal, which is a box around the picture.
-- Only the server can look inside, so it tells every screen the number of the picture itself.
local InsertService = game:GetService("InsertService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Pictures = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Pictures"))

local Sheets = {}
function Sheets.start()
	for i, id in Pictures.Ids do
		if id == 0 then
			continue
		end
		task.spawn(function()
			local inside = `rbxassetid://{id}`
			pcall(function()
				local box = InsertService:LoadAsset(id)
				local decal = box:FindFirstChildWhichIsA("Decal", true)
				if decal and decal.Texture ~= "" then
					inside = decal.Texture
				end
				box:Destroy()
			end)
			Workspace:SetAttribute(`Picture{i}`, inside)
		end)
	end
end

return Sheets
