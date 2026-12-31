--!strict
-- Sound effects made from the few that come with Roblox, and the music. Every
-- effect is one or more plain sounds played together, each at its own pitch.
local ContentProvider = game:GetService("ContentProvider")
local SoundService = game:GetService("SoundService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))

type Layer = { file: string, backup: string, volume: number, speed: number, low: number, high: number }
local function layer(file: string, backup: string, volume: number, speed: number, low: number, high: number): Layer
	return { file = file, backup = backup, volume = volume, speed = speed, low = low, high = high }
end

local KITS: { [string]: { Layer } } = {
	Click = { layer("switch", "action_footsteps_plastic", 0.35, 1.3, -6, 0) },
	Grab = { layer("snap", "action_jump_land", 0.35, 1.25, 0, 0), layer("bass", "action_jump_land", 0.4, 1.3, 4, -12) },
	Pop = { layer("snap", "action_jump_land", 0.4, 1.7, -4, 2), layer("switch", "action_footsteps_plastic", 0.3, 1.1, 2, 0) },
	Cash = { layer("unsheath", "action_jump_land", 0.22, 1.9, -24, 2), layer("switch", "action_footsteps_plastic", 0.3, 1.8, -8, 2) },
	Win = { layer("bass", "action_jump_land", 0.6, 0.9, 6, -10), layer("unsheath", "action_jump_land", 0.24, 1.4, -24, 0) },
	Bad = { layer("bass", "action_jump_land", 0.5, 0.55, 6, -20) },
	Tick = { layer("switch", "action_footsteps_plastic", 0.5, 0.9, 2, -4) },
	Go = { layer("bass", "action_jump_land", 0.8, 0.8, 8, -8), layer("unsheath", "action_jump_land", 0.3, 1, -20, 2) },
	Boost = { layer("swordlunge", "action_jump", 0.4, 1.3, -10, 0) },
	-- The Husatron: a hollow wooden log being drummed on
	Tung = { layer("bass", "action_jump_land", 0.9, 1.12, 8, -16), layer("snap", "action_footsteps_plastic", 0.22, 0.42, 6, -14) },
	Bonk = { layer("collide", "action_jump_land", 0.6, 0.8, 8, -6), layer("snap", "action_jump_land", 0.6, 0.55, 4, 0), layer("bass", "action_jump_land", 1, 0.7, 8, -10) },
	-- One clear note. Sounds.rise plays a few of them, each higher than the last.
	Note = { layer("electronicpingshort", "bass", 0.34, 1, 0, -2), layer("bass", "action_jump_land", 0.3, 1.6, 2, -10) },
	Honk = { layer("electronicpingshort", "bass", 0.5, 0.42, 6, -8), layer("electronicpingshort", "bass", 0.45, 0.53, 6, -8) },
	Whoosh = { layer("swordlunge", "action_falling", 0.5, 0.7, -8, -2) },
	Land = { layer("collide", "action_jump_land", 0.6, 0.45, 10, -14), layer("bass", "action_jump_land", 0.9, 0.45, 8, -20) },
}

local Sounds = {}
local effects: SoundGroup
local music: Sound
local ready: { [string]: { Sound } } = {}
local quiet = false
local voice: Sound? = nil -- the huss

local function make(one: Layer, name: string): Sound
	local sound = Instance.new("Sound")
	sound.Name = name
	sound.SoundId = `rbxasset://sounds/{one.file}.mp3`
	sound.Volume = one.volume
	sound.PlaybackSpeed = one.speed
	sound.SoundGroup = effects
	local tone = Instance.new("EqualizerSoundEffect")
	tone.LowGain, tone.MidGain, tone.HighGain = one.low, 0, one.high
	tone.Parent = sound
	sound.Parent = SoundService
	task.spawn(function() -- some versions of Roblox use the other file type
		for _, id in { `rbxasset://sounds/{one.file}.wav`, `rbxasset://sounds/{one.backup}.mp3` } do
			local failed = false
			ContentProvider:PreloadAsync({ sound }, function(_, status)
				failed = failed or status == Enum.AssetFetchStatus.Failure
			end)
			if not failed then
				return
			end
			sound.SoundId = id
		end
	end)
	return sound
end

-- volume is from 0 to 1, for things that are farther away
function Sounds.play(name: string, volume: number?, pitch: number?)
	local layers = ready[name]
	if not layers or (volume and volume <= 0.02) then
		return
	end
	for i, sound in layers do
		local one = KITS[name][i]
		sound.Volume = one.volume * (volume or 1)
		sound.PlaybackSpeed = one.speed * (pitch or 1) * (0.97 + math.random() * 0.06)
		sound:Play()
	end
end

-- Something good: the rarer it is (1 to 6), the more notes, up a happy scale
local STEPS = { 0, 4, 7, 12, 16, 19, 24 }
function Sounds.rise(order: number)
	local notes = math.clamp(order + 1, 2, #STEPS)
	for i = 1, notes do
		task.delay((i - 1) * 0.1, Sounds.play, "Note", if i == notes then 1 else 0.7, 2 ^ (STEPS[i] / 12))
	end
end

-- Which sound a huss makes. 0 is the one in Config.HussSound, and 1 and up are HussChoices.
local function useHuss(choice: number)
	local one = Config.HussChoices[choice]
	local id = if one then one.id else Config.HussSound
	if voice then
		voice:Destroy()
		voice = nil
	end
	if id == 0 then
		return
	end
	local sound = Instance.new("Sound")
	sound.Name = "HussVoice"
	sound.SoundId = `rbxassetid://{id}`
	sound.SoundGroup = effects
	sound.Parent = SoundService
	voice = sound
end

local tried, husses = 0, 0
-- For the TEST button: the next huss sound. Returns its name.
function Sounds.nextHuss(): string
	local first = if Config.HussSound ~= 0 then 0 else 1
	tried += 1
	if tried > #Config.HussChoices then
		tried = first
	end
	useHuss(tried)
	local new = voice
	if new and not new.IsLoaded then
		task.spawn(function() -- it has to come in first
			local stop = os.clock() + 6
			while not new.IsLoaded and os.clock() < stop do
				task.wait(0.1)
			end
			if voice == new then
				Sounds.huss()
			end
		end)
	else
		Sounds.huss()
	end
	local one = Config.HussChoices[tried]
	return if one then `Huss sound {tried} of {#Config.HussChoices}: {one.name}` else "Your own huss sound"
end

-- "Huss huss huss!" Three quick breaths stand in while there's no sound for it.
function Sounds.huss()
	if quiet then
		return
	end
	local one = voice
	if one and one.IsLoaded then
		one.PlaybackSpeed = 0.95 + math.random() * 0.1
		one.TimePosition = 0
		one:Play()
		husses += 1
		local mine = husses
		task.delay(Config.HussSeconds / one.PlaybackSpeed, function()
			if husses == mine and voice == one then
				one:Stop()
			end
		end)
		return
	end
	for i = 0, 2 do
		task.delay(i * 0.16, Sounds.play, "Whoosh", 0.8, 1.9 + i * 0.15)
	end
end

-- Sound on or off. Returns true if it's on now.
function Sounds.toggle(): boolean
	quiet = not quiet
	effects.Volume = if quiet then 0 else 1
	music.Volume = if quiet then 0 else Config.MusicVolume
	return not quiet
end

function Sounds.start()
	effects = Instance.new("SoundGroup")
	effects.Name = "Effects"
	effects.Parent = SoundService
	for name, layers in KITS do
		ready[name] = {}
		for _, one in layers do
			table.insert(ready[name], make(one, name))
		end
	end
	tried = if Config.HussSound ~= 0 then 0 else 1
	useHuss(tried)
	task.delay(20, function() -- Roblox may still be checking it, or not allow it in this game
		local one = voice
		if tried == 0 and one and not one.IsLoaded then
			tried = 1
			useHuss(tried)
		end
	end)
	music = Instance.new("Sound")
	music.Name = "Music"
	music.Volume = Config.MusicVolume
	music.Parent = SoundService
	task.spawn(function()
		local track, failures = math.random(#Config.Music), 0
		while failures < #Config.Music do
			music.SoundId = `rbxassetid://{Config.Music[track]}`
			local deadline = os.clock() + 15
			while not music.IsLoaded and os.clock() < deadline do
				task.wait(0.25)
			end
			if music.IsLoaded then
				failures = 0
				music:Play()
				task.wait(1)
				while music.IsPlaying do
					task.wait(1)
				end
			else
				failures += 1
			end
			track = track % #Config.Music + 1
		end
	end)
end

return Sounds
