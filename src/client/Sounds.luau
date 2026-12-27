--!strict
-- Sound effects that come with Roblox, so there is nothing to upload.
local ContentProvider = game:GetService("ContentProvider")

local Sounds = {}

function Sounds.new(name: string, volume: number, parent: Instance): Sound
	local sound = Instance.new("Sound")
	sound.Name = name
	sound.SoundId = `rbxasset://sounds/{name}.mp3`
	sound.Volume = volume
	sound.Parent = parent
	-- Some versions of Roblox use the other file type.
	task.spawn(function()
		ContentProvider:PreloadAsync({ sound }, function(_, status)
			if status == Enum.AssetFetchStatus.Failure then
				sound.SoundId = `rbxasset://sounds/{name}.wav`
			end
		end)
	end)
	return sound
end

return Sounds
