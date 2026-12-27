--!strict
-- Sound effects that come with Roblox, so there is nothing to upload.
local ContentProvider = game:GetService("ContentProvider")

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))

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
			if status == Enum.AssetFetchStatus.Failure and string.find(sound.SoundId, "rbxasset://", 1, true) then
				sound.SoundId = `rbxasset://sounds/{name}.wav`
			end
		end)
	end)
	return sound
end

-- Phonk needs a hard, driven sound, so this pushes a plain one until it growls.
local function drive(sound: Sound, level: number, low: number, middle: number, high: number)
	local tone = Instance.new("EqualizerSoundEffect")
	tone.LowGain, tone.MidGain, tone.HighGain = low, middle, high
	tone.Priority = 1
	tone.Parent = sound
	local distortion = Instance.new("DistortionSoundEffect")
	distortion.Level = level
	distortion.Parent = sound
end

-- One phonk hit: a cowbell on top of an 808, together. Returns what plays it.
-- An id in Config.PhonkHit replaces both.
function Sounds.phonkHit(parent: Instance): () -> ()
	if Config.PhonkHit ~= 0 then
		local own = Sounds.new("bass", 0.6, parent)
		own.Name = "PhonkHit"
		own.SoundId = `rbxassetid://{Config.PhonkHit}`
		return function()
			own:Play()
		end
	end
	local cowbell = Sounds.new("electronicpingshort", 0.4, parent)
	cowbell.Name = "Cowbell"
	cowbell.PlaybackSpeed = 0.75
	drive(cowbell, 0.7, -20, 8, -6)
	local bass = Sounds.new("bass", 0.7, parent)
	bass.Name = "Bass"
	bass.PlaybackSpeed = 0.6
	drive(bass, 0.8, 10, 0, -30)
	return function()
		cowbell:Play()
		bass:Play()
	end
end

return Sounds
