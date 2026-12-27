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

export type Kit = { cowbell: Sound, bass: Sound, miss: Sound }

-- The workout's phonk kit: a ringing cowbell and an 808. Ids in Config.PhonkKit
-- replace the built-in sounds.
function Sounds.phonk(parent: Instance): Kit
	local function make(name: string, base: string, id: number, volume: number): Sound
		local sound = Sounds.new(base, volume, parent)
		sound.Name = name
		if id ~= 0 then
			sound.SoundId = `rbxassetid://{id}`
		end
		return sound
	end
	local own = Config.PhonkKit
	local cowbell = make("Cowbell", "electronicpingshort", own.cowbell, 0.4)
	local bass = make("Bass", "bass", own.bass, 0.7)
	local miss = make("Miss", "bass", own.bass, 0.35)
	if own.cowbell == 0 then
		drive(cowbell, 0.7, -20, 8, -6)
	end
	if own.bass == 0 then
		drive(bass, 0.8, 10, 0, -30)
	end
	miss.PlaybackSpeed = 0.45
	return { cowbell = cowbell, bass = bass, miss = miss }
end

return Sounds
