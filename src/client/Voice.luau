--!strict
-- Spoken lines, using Roblox's own text-to-speech. The words are always on
-- screen too, so if a voice can't load the game just carries on without it.
local SoundService = game:GetService("SoundService")
local Music = require(script.Parent.Music)

local LOAD_SECONDS = 2 -- how long to hold a line for its voice
local LONGEST = 300 -- the most letters Roblox will read at once
-- Voice numbers from Roblox's list
local VOICES: { [string]: { id: string, speed: number } } = {
	Story = { id = "1", speed = 0.92 },
	Kairo = { id = "3", speed = 1.08 },
	Coach = { id = "5", speed = 1 },
}

local Voice = {}
local on = true
local turn = 0 -- goes up with each line, so a late one knows to stay quiet
local busyUntil = 0
local current: AudioTextToSpeech? = nil
local ready: { [string]: AudioTextToSpeech } = {}
local output: AudioDeviceOutput? = nil

-- Capital letters are for the eyes. Read out, some voices spell them.
local function spoken(message: string): string
	local words = string.gsub(message, "%u%u%u+", function(word)
		return if word == "AFK" then "A F K" else string.lower(word)
	end)
	return string.sub(words, 1, LONGEST)
end

-- Makes a line, and waits for it to load. Nil if it can't.
local function fetch(who: string, message: string): AudioTextToSpeech?
	local voice = VOICES[who]
	if not voice then
		return nil
	end
	local speech: AudioTextToSpeech? = nil
	local ok, status = pcall(function()
		local new = Instance.new("AudioTextToSpeech")
		speech = new
		new.Text = spoken(message)
		new.VoiceId = voice.id
		new.Speed = voice.speed
		local speaker = output
		if not speaker then
			speaker = Instance.new("AudioDeviceOutput");
			(speaker :: AudioDeviceOutput).Parent = SoundService
			output = speaker
		end
		new.Parent = SoundService
		local wire = Instance.new("Wire")
		wire.SourceInstance = new
		wire.TargetInstance = speaker
		wire.Parent = new
		return new:LoadAsync()
	end)
	if ok and status == Enum.AssetFetchStatus.Success then
		return speech
	end
	if speech then
		speech:Destroy()
	end
	return nil
end

function Voice.stop()
	turn += 1
	busyUntil = 0
	Music.duck(false)
	if current then
		current:Destroy()
		current = nil
	end
end

function Voice.toggle(): boolean
	on = not on
	Voice.stop()
	return on
end

-- Is someone in the middle of a line, or about to start?
function Voice.speaking(): boolean
	return os.clock() < busyUntil
end

-- Gets a line ready ahead of time
function Voice.prepare(who: string, message: string)
	task.spawn(function()
		local speech = fetch(who, message)
		if speech then
			ready[who .. message] = speech
		end
	end)
end

function Voice.say(who: string, message: string)
	Voice.stop()
	if not on or not VOICES[who] then
		return
	end
	local mine = turn
	busyUntil = os.clock() + LOAD_SECONDS
	task.spawn(function()
		local key = who .. message
		local speech = ready[key]
		ready[key] = nil
		speech = speech or fetch(who, message)
		if mine ~= turn or not speech then
			if speech then
				speech:Destroy()
			end
			if mine == turn then
				busyUntil = 0
			end
			return
		end
		current = speech
		speech.Volume = 1
		Music.duck(true)
		speech:Play()
		local seconds = speech.TimeLength / math.max(0.1, speech.Speed) + 0.25
		busyUntil = os.clock() + seconds
		task.wait(seconds)
		if mine == turn then
			Voice.stop()
		end
	end)
end

return Voice
