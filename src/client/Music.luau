--!strict
-- Background music. Plays the tracks in Config.Music one after another, and
-- skips any that Roblox won't load.
local SoundService = game:GetService("SoundService")

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))

local Music = {}
local sound: Sound
local on = true

function Music.toggle(): boolean
	on = not on
	sound.Volume = if on then Config.MusicVolume else 0
	return on
end

function Music.start()
	sound = Instance.new("Sound")
	sound.Name = "Music"
	sound.Volume = Config.MusicVolume
	sound.Parent = SoundService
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
