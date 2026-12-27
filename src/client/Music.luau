--!strict
-- Background music. Plays the tracks in Config.Music one after another, and
-- skips any that Roblox won't load.
local SoundService = game:GetService("SoundService")

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))

local Music = {}
local sound: Sound
local on = true
local held = false -- silent until the opening's drop
local boost = 1

local function setVolume()
	sound.Volume = if on and not held then Config.MusicVolume * boost else 0
end

function Music.toggle(): boolean
	on = not on
	setVolume()
	return on
end

function Music.hold()
	held = true
	setVolume()
end

-- Back to normal, whether or not the drop was reached
function Music.release()
	held = false
	boost = 1
	setVolume()
end

-- Comes in loud, past any quiet start to the track
function Music.drop()
	held = false
	boost = 2
	setVolume()
	if sound.IsLoaded and sound.TimeLength > 60 then
		sound.TimePosition = sound.TimeLength * 0.25
	end
end

-- How loud this moment of the track is, from 0 to about 1
function Music.loudness(): number
	return math.clamp(sound.PlaybackLoudness / 500, 0, 1)
end

function Music.start()
	sound = Instance.new("Sound")
	sound.Name = "Music"
	sound.Parent = SoundService
	setVolume()
	task.spawn(function()
		local track = math.random(#Config.Music)
		local failures = 0
		while failures < #Config.Music do
			sound.SoundId = `rbxassetid://{Config.Music[track]}`
			local deadline = os.clock() + 15
			while not sound.IsLoaded and os.clock() < deadline do
				task.wait(0.25)
			end
			if sound.IsLoaded then
				failures = 0
				sound:Play()
				task.wait(1)
				while sound.IsPlaying do
					task.wait(1)
				end
			else
				failures += 1
			end
			track = track % #Config.Music + 1
		end
	end)
end

return Music
