--!strict
-- Two short films. The quick tour shows where each place is and what it's for.
-- The glimpse ends the main tutorial with what's still to come. Neither says
-- anything about the Under.

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local PetList = require(Shared:WaitForChild("Pets"))
local Film = require(script.Parent.Film)
local Glow = require(script.Parent.Glow)
local Kairo = require(script.Parent.Kairo)
local People = require(script.Parent.People)
local Pets = require(script.Parent.Pets)

local rgb, v = Color3.fromRGB, Vector3.new
local ease, span, glide, block = Film.ease, Film.span, Film.glide, Film.block
local AURA, PALE = rgb(255, 176, 74), rgb(255, 236, 200)
local STAGE = v(0, 700, 0) -- up in the open sky, where the glimpse is filmed

local Lands = {}

-- Camera spots match scripts/build_map.py.
local PLACES: { Film.Scene } = {
	{
		title = "IRON GYM",
		text = "Pop bubbles here to get strong.",
		seconds = 2.9,
		camera = glide(v(-26, 24, 38), v(-40, 19, 28), v(-92, 6, -4)),
	},
	{
		title = "STAMINA TRACK",
		text = "Run here, and dodge the runners.",
		seconds = 2.9,
		camera = glide(v(52, 30, 32), v(62, 24, 22), v(128, 2, -36)),
	},
	{
		title = "AURA PLAZA",
		text = "Stand still here to grow your aura.",
		seconds = 2.9,
		camera = glide(v(-42, 20, 58), v(-32, 15, 68), v(4, 24, 128)),
	},
	{
		title = "BRAWL YARD",
		text = "Fight here to train everything.",
		seconds = 2.9,
		camera = glide(v(-62, 28, -48), v(-72, 21, -60), v(-112, 4, -112)),
	},
	{
		title = "AURA ARENA",
		text = "Battle other players for Ryo.",
		seconds = 2.9,
		camera = glide(v(58, 28, -46), v(68, 23, -56), v(112, 6, -112)),
	},
	{
		title = "BOSS ISLANDS",
		text = "When a boss wakes up, everyone goes.",
		seconds = 2.9,
		camera = glide(v(-142, 50, 50), v(-151, 44, 40), v(-206, 10, -12)),
	},
	{
		title = "REBIRTH ISLANDS",
		text = "These get built as you're reborn.",
		seconds = 2.9,
		camera = glide(v(-6, 42, 152), v(4, 48, 162), v(24, 60, 300)),
	},
}

local function dark(folder: Folder): People.Person
	local ink = rgb(20, 14, 26)
	local who = People.build("Someday", { skin = ink, hair = ink, eyes = PALE, top = ink, trim = ink, legs = ink, shoes = ink, style = "Topknot", outfit = "Ninja", shorts = false, scale = 1 })
	who.folder.Parent = folder
	return who
end

-- A crag of rock with a little grass on it, to stand things on. Its top is at STAGE.
local function perch(folder: Folder, wide: number)
	for i = 0, 7 do
		local angle, out = i * 0.8, if i == 0 then 0 else wide * 0.26
		local rock = block("Rock", v(wide * 0.5, wide * (0.5 + i % 3 * 0.14), wide * 0.46), rgb(104, 90, 86), Enum.Material.Rock, folder)
		rock.CFrame = CFrame.new(STAGE + v(math.cos(angle) * out, -wide * 0.31 - i % 3 * wide * 0.07, math.sin(angle) * out)) * CFrame.Angles(0.06 * (i % 3), i * 1.1, 0.07 * (i % 2))
	end
	for i = 0, 2 do
		local turf = block("Turf", v(wide * 0.62, 0.7, wide * 0.62), rgb(92, 114, 56), Enum.Material.Grass, folder)
		turf.CFrame = CFrame.new(STAGE - v(0, 0.36 + i * 0.03, 0)) * CFrame.Angles(0, i * math.pi / 6, 0)
	end
end

local GLIMPSE: { Film.Scene } = {
	{
		text = "Right now your aura is a candle.",
		seconds = 3.8,
		camera = glide(STAGE + v(3.6, 2, -8), STAGE + v(2, 1.4, -13), STAGE + v(0, 3.4, 0), STAGE + v(0, 5, 0)),
		build = function(folder)
			perch(folder, 13)
			local who = dark(folder)
			local floor = STAGE + v(0, 0.4, 0)
			local pieces: { { part: BasePart, spin: number, up: number } } = {
				{ part = Glow.lotus(10, 5.4, AURA, folder), spin = 0.4, up = 0 },
				{ part = Glow.sigil(6.4, AURA, folder), spin = -0.3, up = 0.1 },
				{ part = Glow.lotus(8, 3, PALE, folder), spin = -0.7, up = 0.2 },
			}
			local wings, halo = Glow.wings(AURA, folder), Glow.halo(2.2, PALE, folder)
			local orbs: { BasePart } = {}
			for i = 1, 6 do
				orbs[i] = Glow.orb(AURA, folder, 0.5, 0.9)
			end
			local time, burst = 0, false
			return function(along: number, elapsed: number)
				time += elapsed
				local grown = ease(span(along, 0.2, 0.5))
				local how = People.idle(0)
				how.leftArm, how.rightArm, how.spread = 0.2, 0.2, 0.25 + grown * 0.25
				local parts: { BasePart }, places: { CFrame } = {}, {}
				local base = CFrame.new(STAGE + v(0, grown * (1.6 + math.sin(time * 1.5) * 0.2), 0))
				People.place(who, base, how, parts, places)
				People.move(parts, places)
				local hide = v(0, -400 * (if grown > 0.02 then 0 else 1), 0) -- the big aura waits out of sight
				for _, piece in pieces do
					piece.part.CFrame = CFrame.new(floor + v(0, piece.up, 0) + hide) * CFrame.Angles(0, time * piece.spin, 0)
				end
				wings.CFrame = base * CFrame.new(0, 4, 0.9) + hide
				halo.CFrame = base * CFrame.new(0, 5.6, 0.8) * CFrame.Angles(math.pi / 2, 0, 0) + hide
				for i, orb in orbs do
					local angle = time * (1.4 + i % 3 * 0.3) + i * 1.05
					orb.CFrame = CFrame.new(STAGE + v(math.cos(angle) * 5 * grown, 2.6 + i % 3 * 1.6, math.sin(angle) * 5 * grown))
				end
				if grown > 0.02 and not burst then
					burst = true
					Film.jolt(0.5)
					local fire = Glow.hidden("Fire", folder)
					fire.Size, fire.CFrame = v(7, 0.4, 7), CFrame.new(floor)
					Glow.blaze(fire, AURA, 1.4)
					Glow.ripple(floor, AURA, 22, 1.4, nil, 0.45)
					Glow.sparks(STAGE + v(0, 3, 0), PALE, 40, 26)
				end
			end
		end,
	},
	{
		text = "There are spirits almost nobody has seen.",
		seconds = 3.2,
		camera = glide(STAGE + v(3.4, 2.4, -7.5), STAGE + v(-1.6, 1.9, -5.6), STAGE + v(0, 1.6, 0)),
		build = function(folder)
			perch(folder, 7)
			local pet = PetList.find("zenith") :: PetList.Pet
			local move = Pets.puppet(pet, 3, folder)
			return function(along: number)
				move(STAGE + v(0, 1.5 + ease(span(along, 0, 0.35)) * 0.4, 0), ease(span(along, 0.15, 0.6)) * -0.5 + 0.25)
			end
		end,
	},
	{
		text = "And there are worlds that aren't on any map.",
		seconds = 3.4,
		camera = glide(STAGE + v(-10, 3, -40), STAGE + v(0, 7, -22), STAGE + v(0, 8.5, 0)),
		build = function(folder)
			local beyond = block("Beyond", v(1, 15, 15), rgb(190, 150, 255), Enum.Material.Neon, folder);
			(beyond :: Part).Shape = Enum.PartType.Cylinder
			beyond.CFrame = CFrame.new(STAGE + v(0, 9.5, 0.5)) * CFrame.Angles(0, math.pi / 2, 0)
			beyond.Transparency = 0.15
			for i = 0, 15 do -- a broken ring of stone round it
				if i ~= 3 and i ~= 11 then
					local stone = block("Stone", v(2.4 + i % 3 * 0.5, 3.5, 2.6), rgb(88, 76, 84), Enum.Material.Slate, folder)
					stone.CFrame = CFrame.new(STAGE + v(0, 9.5, 0)) * CFrame.Angles(0, 0, i / 16 * math.pi * 2) * CFrame.new(8.6 + i % 2 * 0.4, 0, 0) * CFrame.Angles(0.1 * (i % 3), 0.1, 0.08 * (i % 4))
				end
			end
			for i = 0, 5 do
				local rock = block("Rock", v(9, 5 + i % 3 * 3, 8), rgb(96, 82, 80), Enum.Material.Rock, folder)
				rock.CFrame = CFrame.new(STAGE + v((i - 2.5) * 4, -3 - i % 2 * 2, i % 3 * 2 - 2)) * CFrame.Angles(0.1 * i, i, 0)
			end
			Glow.motes(beyond, rgb(214, 190, 255), 20)
			local rings: { Glow.Ring } = { Glow.ring(6.4, PALE, folder), Glow.ring(4.4, rgb(214, 190, 255), folder), Glow.ring(2.4, PALE, folder) }
			local time = 0
			return function(_: number, elapsed: number)
				time += elapsed
				for i, ring in rings do
					ring.anchor.CFrame = CFrame.new(STAGE + v(0, 9.5, -0.6 - i * 0.2)) * CFrame.Angles(math.pi / 2, 0, 0) * CFrame.Angles(0, time * (if i % 2 == 0 then -0.8 else 0.6), 0)
				end
			end
		end,
	},
}

-- Around every place in about 20 seconds. True if it was watched to the end.
function Lands.tour(stillWanted: () -> boolean): boolean
	return Film.play({ name = "Lands", scenes = PLACES, speaker = Kairo.name(), stillWanted = stillWanted })
end

-- What's still to come
function Lands.glimpse(stillWanted: () -> boolean): boolean
	return Film.play({ name = "Glimpse", scenes = GLIMPSE, speaker = Kairo.name(), stillWanted = stillWanted })
end

function Lands.rehearse()
	Film.rehearse(PLACES, Kairo.name())
end

function Lands.rehearseGlimpse()
	Film.rehearse(GLIMPSE, Kairo.name())
end

return Lands
