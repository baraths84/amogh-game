--!strict
-- Sound effects that come with Roblox, so there is nothing to upload.
local ContentProvider = game:GetService("ContentProvider")

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))

local Sounds = {}

-- Every effect goes through here, so one setting covers them all.
local effects = Instance.new("SoundGroup")
effects.Name = "Effects"
effects.Volume = 1
effects.Parent = game:GetService("SoundService")

-- Turns sound effects on or off, and says which
function Sounds.toggle(): boolean
	effects.Volume = if effects.Volume > 0 then 0 else 1
	return effects.Volume > 0
end

function Sounds.new(name: string, volume: number, parent: Instance): Sound
	local sound = Instance.new("Sound")
	sound.Name = name
	sound.SoundId = `rbxasset://sounds/{name}.mp3`
	sound.Volume = volume
	sound.SoundGroup = effects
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

-- Every other sound is made from the same two pieces, so it all sounds like the
-- music: how loud and how fast each plays. Lower is deeper.
type Mix = { cowbell: number, pitch: number, bass: number, depth: number }
local MIXES: { [string]: Mix } = {
	Blast = { cowbell = 0.13, pitch = 1.05, bass = 0, depth = 1 },
	Hit = { cowbell = 0.2, pitch = 0.7, bass = 0.25, depth = 0.9 },
	Hurt = { cowbell = 0, pitch = 1, bass = 0.6, depth = 0.75 },
	Burst = { cowbell = 0.25, pitch = 0.5, bass = 0.9, depth = 0.45 },
	Shield = { cowbell = 0.25, pitch = 0.42, bass = 0, depth = 1 },
	Thud = { cowbell = 0, pitch = 1, bass = 1, depth = 0.38 },
	Jump = { cowbell = 0.14, pitch = 0.85, bass = 0.3, depth = 1.1 },
	Deep = { cowbell = 0.3, pitch = 0.56, bass = 0.9, depth = 0.5 },
}

-- Returns what plays the named sound, a little different each time.
function Sounds.phonk(name: string, parent: Instance): () -> ()
	local mix = MIXES[name]
	local parts: { { sound: Sound, speed: number } } = {}
	if mix.cowbell > 0 then
		local cowbell = Sounds.new("electronicpingshort", mix.cowbell, parent)
		cowbell.Name = name .. "Cowbell"
		drive(cowbell, 0.6, -20, 6, -10)
		table.insert(parts, { sound = cowbell, speed = mix.pitch })
	end
	if mix.bass > 0 then
		local bass = Sounds.new("bass", mix.bass, parent)
		bass.Name = name .. "Bass"
		drive(bass, 0.75, 10, 0, -30)
		table.insert(parts, { sound = bass, speed = mix.depth })
	end
	return function()
		local change = 0.96 + math.random() * 0.08
		for _, part in parts do
			part.sound.PlaybackSpeed = part.speed * change
			part.sound:Play()
		end
	end
end

return Sounds
