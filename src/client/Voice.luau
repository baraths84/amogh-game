--!strict
-- Spoken lines, using Roblox's own text-to-speech, shaped to sound acted. Each
-- speaker has a voice, a pitch, and a set of effects: a low double under the
-- voice for weight, and an echoing space around it. The words are always on
-- screen too, so if a voice can't load the game just carries on without it.
local SoundService = game:GetService("SoundService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Recordings = require(ReplicatedStorage.Shared.Recordings)
local Delivery = require(script.Parent.Delivery)
local Music = require(script.Parent.Music)

local LOAD_SECONDS = 2 -- how long to hold a line for its voice
local LONGEST = 300 -- the most letters Roblox will read at once
-- Roblox only makes a few lines a minute (1, plus 6 for each player), so lines
-- are made ahead of time, one by one, and tried again if it's too busy.
local GAP_SECONDS = 0.6
local RETRY_SECONDS = 8

type Clip = AudioTextToSpeech | AudioPlayer
type Style = {
	id: string, -- from Roblox's list of voices
	pitch: number, -- in semitones
	speed: number,
	drama: number, -- how far the pitch moves
	under: number, -- loudness of the low double
	bass: number, -- these three are in decibels
	bright: number,
	room: number, -- loudness of the space around the voice
	ring: number, -- and how many seconds it rings for
}

local STYLES: { [string]: Style } = {
	-- An old legend, told slowly in a great hall
	Story = { id = "1", pitch = -4, speed = 0.82, drama = 1.1, under = 0.4, bass = 5, bright = -1, room = -9, ring = 3.2 },
	-- Young, quick and fired up
	Kairo = { id = "5", pitch = 1.5, speed = 1.1, drama = 1.5, under = 0.12, bass = 2, bright = 3, room = -20, ring = 1 },
	-- The people of the Under. They have all the time in the world.
	Mira = { id = "2", pitch = 0.5, speed = 0.9, drama = 1.2, under = 0.1, bass = 1, bright = 1, room = -12, ring = 2.2 },
	Taro = { id = "4", pitch = 0, speed = 1.02, drama = 1.4, under = 0.12, bass = 2, bright = 1, room = -12, ring = 2.2 },
	Oren = { id = "7", pitch = -2.5, speed = 0.86, drama = 0.9, under = 0.3, bass = 5, bright = -1, room = -12, ring = 2.4 },
	Ines = { id = "6", pitch = 1, speed = 1.04, drama = 1.5, under = 0.08, bass = 1, bright = 2, room = -12, ring = 2.2 },
	Suri = { id = "2", pitch = 1.5, speed = 0.96, drama = 1.3, under = 0.1, bass = 1, bright = 2, room = -10, ring = 2.4 },
	["Suri's letter"] = { id = "2", pitch = 1, speed = 0.92, drama = 1.1, under = 0.1, bass = 1, bright = 1, room = -8, ring = 2.8 },
	["The Hollow"] = { id = "2", pitch = -6, speed = 0.74, drama = 0.8, under = 0.6, bass = 6, bright = -4, room = -5, ring = 4 },
	-- Big and gruff
	Coach = { id = "7", pitch = -3.5, speed = 0.96, drama = 1.2, under = 0.35, bass = 5, bright = 0, room = -17, ring = 0.8 },
}

local Voice = {}
local on = true
local turn = 0 -- goes up with each line, so a late one knows to stay quiet
local busyUntil = 0
local current: Clip? = nil
local ready: { [string]: Clip } = {}
local coming: { { who: string, message: string } } = {}
local making: string? = nil
local working = false
local rooms: { [string]: Instance } = {}

local function wire(from: Instance, to: Instance)
	local new = Instance.new("Wire")
	new.SourceInstance = from
	new.TargetInstance = to
	new.Parent = from
end

-- The effects a speaker's voice goes through. Made once for each.
local function room(who: string): Instance
	local made = rooms[who]
	if made then
		return made
	end
	local style = STYLES[who]
	local folder = Instance.new("Folder")
	folder.Name = who .. "Voice"

	local tone = Instance.new("AudioEqualizer")
	tone.LowGain = style.bass
	tone.HighGain = style.bright
	tone.Parent = folder
	-- Evens out the voice, so whispers and shouts are both clear
	local steady = Instance.new("AudioCompressor")
	steady.Threshold = -20
	steady.Ratio = 3
	steady.MakeupGain = 3
	steady.Parent = folder
	wire(tone, steady)

	local low = Instance.new("AudioPitchShifter")
	low.Pitch = 0.5 -- an octave down
	low.Parent = folder
	local under = Instance.new("AudioFader")
	under.Volume = style.under
	under.Parent = folder
	wire(tone, low)
	wire(low, under)
	wire(under, steady)

	local space = Instance.new("AudioReverb")
	space.DryLevel = 0
	space.WetLevel = style.room
	space.DecayTime = style.ring
	space.EarlyDelayTime = 0.03
	space.Parent = folder
	wire(steady, space)
	local speaker = Instance.new("AudioDeviceOutput")
	speaker.Parent = folder
	wire(space, speaker)

	folder.Parent = SoundService
	rooms[who] = tone
	return tone
end

-- Capital letters are for the eyes. Read out, some voices spell them.
local function spoken(message: string): string
	local words = string.gsub(message, "%u%u%u+", function(word)
		return if word == "AFK" then "A F K" else string.lower(word)
	end)
	return string.sub(words, 1, LONGEST)
end

local function recorded(asset: number): AudioPlayer
	local new = Instance.new("AudioPlayer")
	new.Asset = `rbxassetid://{asset}`
	return new
end

-- Makes a line, and waits for it to load. Nil if it can't.
local function fetch(who: string, message: string): Clip?
	local style = STYLES[who]
	local clip: Clip? = nil
	local ok, loaded = pcall(function(): boolean
		local asset = Recordings[message]
		if asset then
			local player = recorded(asset)
			clip = player
			player.Parent = SoundService
			wire(player, room(who))
			local stop = os.clock() + LOAD_SECONDS
			while not player.IsReady and os.clock() < stop do
				task.wait(0.1)
			end
			return player.IsReady
		end
		local speech = Instance.new("AudioTextToSpeech")
		clip = speech
		speech.Text = spoken(message)
		speech.VoiceId = style.id
		speech.Pitch = style.pitch
		speech.Speed = style.speed
		speech.Parent = SoundService
		wire(speech, room(who))
		return speech:LoadAsync() == Enum.AssetFetchStatus.Success
	end)
	if ok and loaded then
		return clip
	end
	if clip then
		clip:Destroy()
	end
	return nil
end

-- Makes the lines that are coming up, in order
local function work()
	if working then
		return
	end
	working = true
	task.spawn(function()
		while on and #coming > 0 do
			local line = coming[1]
			local key = line.who .. line.message
			making = key
			local clip = fetch(line.who, line.message)
			making = nil
			if coming[1] ~= line then -- already said, or not needed any more
				if clip then
					clip:Destroy()
				end
			elseif clip then
				ready[key] = clip
				table.remove(coming, 1)
			end
			task.wait(if clip then GAP_SECONDS else RETRY_SECONDS)
		end
		working = false
	end)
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

-- Drops every line made ahead of time
function Voice.forget()
	table.clear(coming)
	for _, clip in ready do
		clip:Destroy()
	end
	table.clear(ready)
end

function Voice.toggle(): boolean
	on = not on
	Voice.stop()
	if on then
		work()
	end
	return on
end

-- Is someone in the middle of a line, or about to start?
function Voice.speaking(): boolean
	return os.clock() < busyUntil
end

-- Gets a line ready ahead of time. Ask for them in the order they'll be said.
function Voice.prepare(who: string, message: string)
	table.insert(coming, { who = who, message = message })
	work()
end

-- The line itself, or nil if it can't be made
local function take(key: string, who: string, message: string): Clip?
	local stop = os.clock() + LOAD_SECONDS
	while making == key and os.clock() < stop do
		task.wait(0.05)
	end
	-- Anything before this line has had its chance.
	for index, line in coming do
		if line.who .. line.message == key then
			for _ = 1, index do
				table.remove(coming, 1)
			end
			break
		end
	end
	local clip = ready[key]
	ready[key] = nil
	return clip or fetch(who, message)
end

function Voice.say(who: string, message: string)
	Voice.stop()
	local style = STYLES[who]
	if not on or not style then
		return
	end
	local mine = turn
	busyUntil = os.clock() + LOAD_SECONDS
	task.spawn(function()
		local clip = take(who .. message, who, message)
		if mine ~= turn or not clip then
			if clip then
				clip:Destroy()
			end
			if mine == turn then
				busyUntil = 0
			end
			return
		end
		current = clip
		Music.duck(true)
		if clip:IsA("AudioPlayer") then
			clip:Play()
		else
			(clip :: AudioTextToSpeech):Play()
		end
		local acted = Recordings[message] == nil -- a person has already acted theirs
		local phrases = Delivery.phrases(message)
		local length = math.max(0.1, clip.TimeLength)
		local heard, last = 0, os.clock()
		while mine == turn and heard < length do
			local pitch, loud = 1, 1
			if acted then
				pitch, loud = Delivery.at(phrases, heard / length, style.drama)
			end
			clip.PlaybackSpeed = pitch
			clip.Volume = loud
			busyUntil = os.clock() + (length - heard) / pitch + 0.3
			task.wait()
			heard += (os.clock() - last) * pitch
			last = os.clock()
		end
		task.wait(0.25)
		if mine == turn then
			Voice.stop()
		end
	end)
end

return Voice
