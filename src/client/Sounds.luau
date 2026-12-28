--!strict
-- Sound effects that come with Roblox, so there is nothing to upload.
local ContentProvider = game:GetService("ContentProvider")
local TweenService = game:GetService("TweenService")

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

-- backup plays instead if Roblox no longer has the first one.
function Sounds.new(name: string, volume: number, parent: Instance, backup: string?): Sound
	local sound = Instance.new("Sound")
	sound.Name = name
	sound.SoundId = `rbxasset://sounds/{name}.mp3`
	sound.Volume = volume
	sound.SoundGroup = effects
	sound.Parent = parent
	task.spawn(function()
		-- Some versions of Roblox use the other file type.
		local tries = { `rbxasset://sounds/{name}.wav` }
		if backup then
			table.insert(tries, `rbxasset://sounds/{backup}.mp3`)
			table.insert(tries, `rbxasset://sounds/{backup}.wav`)
		end
		for _, id in tries do
			local failed = false
			ContentProvider:PreloadAsync({ sound }, function(_, status)
				failed = failed or status == Enum.AssetFetchStatus.Failure
			end)
			if not failed or not string.find(sound.SoundId, "rbxasset://", 1, true) then
				return
			end
			sound.SoundId = id
		end
	end)
	return sound
end

-- Every effect is a few plain sounds played together, each shaped to do one job:
-- a deep drum for weight, wood or steel for the snap, air for movement. low, mid
-- and high are how much of each to keep, in decibels. grit makes it growl.
type Layer = { file: string, backup: string, volume: number, speed: number, low: number, mid: number, high: number, grit: number }
local function layer(file: string, backup: string, volume: number, speed: number, low: number, mid: number, high: number, grit: number): Layer
	return { file = file, backup = backup, volume = volume, speed = speed, low = low, mid = mid, high = high, grit = grit }
end
local function drum(volume: number, speed: number): Layer
	return layer("bass", "action_jump_land", volume, speed, 10, -2, -30, 0.7)
end

local KITS: { [string]: { Layer } } = {
	-- A bubble in the gym: a kick drum with a clap on top
	Pop = { drum(0.85, 0.62), layer("snap", "action_jump_land", 0.28, 0.72, -4, 2, -8, 0.25) },
	-- Air rushing past, with a soft push under it
	Jump = { layer("swordlunge", "action_jump", 0.3, 1.2, -24, -2, -8, 0), drum(0.28, 0.95) },
	-- A wooden peg on the wheel
	Peg = { layer("switch", "action_footsteps_plastic", 0.34, 0.62, 2, 0, -14, 0) },
	-- Something heavy moving inside a wooden box
	Knock = { drum(0.5, 0.85), layer("switch", "action_footsteps_plastic", 0.4, 0.4, 6, 0, -18, 0.2) },
	-- The drop: everything lands at once
	Drop = { drum(1, 0.42), layer("collide", "action_jump_land", 0.4, 0.62, 6, -4, -16, 0.35), layer("unsheath", "action_jump_land", 0.16, 0.8, -30, 0, -4, 0) },
	-- Something good, small: a drum and a bright edge
	Win = { drum(0.6, 0.7), layer("unsheath", "action_jump_land", 0.2, 1.15, -30, -2, -4, 0) },
	Blast = { layer("swordslash", "action_jump", 0.2, 0.85, -10, 0, -10, 0.3) },
	Hit = { drum(0.32, 0.95), layer("snap", "action_jump_land", 0.16, 0.6, 0, 2, -10, 0.3) },
	Hurt = { drum(0.6, 0.75) },
	Burst = { drum(0.9, 0.45), layer("collide", "action_jump_land", 0.3, 0.85, 4, -4, -14, 0.4) },
	Shield = { layer("unsheath", "action_jump_land", 0.24, 0.62, -14, 0, -8, 0) },
	Thud = { drum(1, 0.38), layer("collide", "action_jump_land", 0.24, 0.5, 8, -8, -24, 0.3) },
	-- A bronze bell: the edge of a blade, slowed until it rings
	Bell = { layer("unsheath", "action_jump_land", 0.42, 0.7, -8, 4, -6, 0), drum(0.2, 1.1) },
	Deep = { drum(0.9, 0.5), layer("unsheath", "action_jump_land", 0.1, 0.5, -16, 0, -12, 0) },
}

-- Returns what plays the named effect, a little different each time. Your own
-- sound for popping bubbles can go in Config.PhonkHit.
function Sounds.phonk(name: string, parent: Instance, pitch: number?): () -> ()
	if name == "Pop" and Config.PhonkHit ~= 0 then
		local own = Sounds.new("bass", 0.6, parent)
		own.Name = "Pop1"
		own.SoundId = `rbxassetid://{Config.PhonkHit}`
		return function()
			own:Play()
		end
	end
	local parts: { { sound: Sound, speed: number } } = {}
	for i, one in KITS[name] do
		local sound = Sounds.new(one.file, one.volume, parent, one.backup)
		sound.Name = name .. i
		sound.PlaybackSpeed = one.speed
		local tone = Instance.new("EqualizerSoundEffect")
		tone.LowGain, tone.MidGain, tone.HighGain = one.low, one.mid, one.high
		tone.Priority = 1
		tone.Parent = sound
		if one.grit > 0 then
			local distortion = Instance.new("DistortionSoundEffect")
			distortion.Level = one.grit
			distortion.Parent = sound
		end
		table.insert(parts, { sound = sound, speed = one.speed * (pitch or 1) })
	end
	return function()
		-- Pops keep one steady beat. Everything else changes a little.
		local change = if name == "Pop" or name == "Bell" then 1 else 0.96 + math.random() * 0.08
		for _, part in parts do
			part.sound.PlaybackSpeed = part.speed * change
			part.sound:Play()
		end
	end
end

-- The build-up before a drop: wind that climbs higher and louder. Returns what
-- starts it, for a number of seconds.
function Sounds.rise(parent: Instance): (number) -> ()
	local wind = Sounds.new("action_falling", 0, parent, "action_swim")
	wind.Name = "Rise"
	wind.Looped = true
	return function(seconds: number)
		wind.PlaybackSpeed, wind.Volume = 0.45, 0.04
		wind:Play()
		TweenService:Create(wind, TweenInfo.new(seconds, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { PlaybackSpeed = 2.1, Volume = 0.42 }):Play()
		task.delay(seconds, function()
			wind:Stop()
		end)
	end
end

return Sounds
