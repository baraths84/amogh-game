--!strict
-- The film at the very end, once the Echo of the Hush is beaten: everyone comes
-- back, you're told you finished it all, and something else opens its eyes.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Deep = require(Shared:WaitForChild("Deep"))
local Worlds = require(Shared:WaitForChild("Worlds"))
local Faces = require(script.Parent.Faces)
local Film = require(script.Parent.Film)
local Glow = require(script.Parent.Glow)
local People = require(script.Parent.People)
local Sounds = require(script.Parent.Sounds)

local rgb = Color3.fromRGB
local DAWN, VOICE, NIGHT = rgb(255, 206, 140), rgb(190, 170, 255), rgb(10, 8, 14)
local HEART = Worlds.Heart
local STAGE = Vector3.new(HEART.X, 620, 0) -- far above everything, for the last two scenes
local ease, span, glide, block = Film.ease, Film.span, Film.glide, Film.block
local FRIENDS = { "mira", "taro", "suri", "kairo", "oren", "ines" }

local Finale = {}
local bell: () -> (), gong: () -> ()

local function pose(who: People.Person, base: CFrame, how: People.Pose)
	local parts: { BasePart }, places: { CFrame } = {}, {}
	People.place(who, base, how, parts, places)
	People.move(parts, places)
end

local function actor(id: string, folder: Folder): People.Person
	local who = People.build("Actor", Faces[id])
	who.folder.Parent = folder
	return who
end

-- Lights that rise and spread out as they go
local function voices(folder: Folder, middle: Vector3, count: number, tall: number): (along: number) -> ()
	local balls: { BasePart } = {}
	for i = 1, count do
		local color = if i % 5 == 0 then Deep.Echoes[i // 5 % #Deep.Echoes + 1].color elseif i % 2 == 0 then DAWN else VOICE
		balls[i] = block("Voice", Vector3.one * (0.35 + i % 3 * 0.15), color, Enum.Material.Neon, folder, true)
	end
	return function(along: number)
		for i, ball in balls do
			local rise = math.clamp(along * 1.5 - i / count * 0.5, 0, 1)
			local angle, out = i * 2.4 + rise * 2.2, 2 + rise * (6 + i % 7 * 2.4)
			ball.CFrame = CFrame.new(middle + Vector3.new(math.cos(angle) * out, ease(rise) * (tall + i % 5 * 3), math.sin(angle) * out))
			ball.Transparency = if rise <= 0 then 1 else 0.1 + rise * 0.5
		end
	end
end

local SCENES: { Film.Scene } = {
	{
		text = "The last echo of the Hush broke open. It had been full of voices.",
		seconds = 6,
		camera = glide(HEART + Vector3.new(3, 5, 24), HEART + Vector3.new(-4, 8, 34), HEART + Vector3.new(0, 7, 0), HEART + Vector3.new(0, 20, 0)),
		build = function(folder)
			local ink = table.clone(Faces.kairo)
			ink.skin, ink.hair, ink.top, ink.trim, ink.legs, ink.shoes = NIGHT, NIGHT, NIGHT, NIGHT, NIGHT, NIGHT
			ink.scale = 2.4
			local shape = People.build("Actor", ink)
			shape.folder.Parent = folder
			local cracks: { BasePart } = {}
			for i = 1, 7 do
				cracks[i] = block("Crack", Vector3.new(0.14, 1.4 + i % 3 * 0.6, 0.14), DAWN, Enum.Material.Neon, folder)
			end
			local rise = voices(folder, HEART + Vector3.new(0, 5, 0), 60, 26)
			local open = false
			return function(along: number)
				local bend = ease(span(along, 0.05, 0.4))
				local how = People.idle(0)
				how.nod, how.lean, how.drop = 0.5 * bend, 0.3 * bend, 0.3 * bend
				how.leftArm, how.rightArm = 0.6 * bend, 0.6 * bend
				local gone = span(along, 0.42, 0.55)
				pose(shape, CFrame.new(HEART + Vector3.new(0, 4 - gone * 9, 0)) * CFrame.Angles(0, math.pi, 0), how)
				for i, crack in cracks do
					crack.Transparency = if along > i * 0.05 and gone < 1 then 0 else 1
					crack.CFrame = CFrame.new(HEART + Vector3.new(math.sin(i * 2.1) * 0.9, 3 + i * 0.75, 1.3)) * CFrame.Angles(0, 0, i * 1.3)
				end
				rise(span(along, 0.42, 1))
				if along > 0.44 and not open then
					open = true
					Film.jolt(0.5)
					gong()
					Glow.ripple(HEART + Vector3.new(0, 1, 0), DAWN, 44, 2, nil, 0.4)
				end
			end
		end,
	},
	{
		text = "Every name it took came home, one by one.",
		seconds = 6,
		camera = glide(HEART + Vector3.new(-13, 4, 21), HEART + Vector3.new(11, 5, 23), HEART + Vector3.new(-2, 4, 6), HEART + Vector3.new(1, 5, 6)),
		build = function(folder)
			local cast: { People.Person } = {}
			for i, id in FRIENDS do
				cast[i] = actor(id, folder)
			end
			local rise = voices(folder, HEART + Vector3.new(0, 2, -8), 45, 20)
			local time, rang = 0, false
			return function(along: number, elapsed: number)
				time += elapsed
				for i, who in cast do
					local how = People.idle(i)
					local cheer = ease(span(along, 0.1 + i * 0.09, 0.24 + i * 0.09))
					how.rightArm = cheer * (2.7 + math.sin(time * 5 + i) * 0.16)
					how.nod = -0.15 * cheer
					local x = (i - 3.5) * 3.3
					local at = HEART + Vector3.new(x, math.abs(math.sin(time * 4 + i)) * 0.5 * cheer, 5 + math.abs(i - 3.5) * 0.8)
					pose(who, CFrame.new(at + Vector3.new(0, 3, 0)) * CFrame.Angles(0, math.pi + x * 0.03, 0), how)
				end
				rise(along)
				if not rang then
					rang = true
					bell()
				end
			end
		end,
	},
	{
		text = "You finished the whole story. Both halves of the world are safe.",
		title = "YOU COMPLETED EVERYTHING",
		seconds = 7,
		camera = glide(Vector3.new(-8, 30, 118), Vector3.new(6, 44, 136), Vector3.new(0, 26, -40), Vector3.new(0, 34, -40)),
		build = function(folder)
			local rise = voices(folder, Vector3.new(0, 8, -10), 70, 50)
			return function(along: number)
				rise(along)
			end
		end,
	},
	{
		text = "So keep gaining aura. There may, or may not, be another dark spirit...",
		title = "FOR NOW",
		seconds = 7.5,
		camera = glide(STAGE + Vector3.new(0, 0, 22), STAGE + Vector3.new(0, 0, 15), STAGE, STAGE),
		build = function(folder)
			for _, wall in { { 0, 0, -9, 90, 60, 1 }, { -30, 0, 10, 1, 60, 60 }, { 30, 0, 10, 1, 60, 60 }, { 0, -20, 10, 90, 1, 60 }, { 0, 20, 10, 90, 1, 60 } } do
				local dark = block("Dark", Vector3.new(wall[4], wall[5], wall[6]), rgb(4, 3, 6), Enum.Material.SmoothPlastic, folder)
				dark.CFrame = CFrame.new(STAGE + Vector3.new(wall[1], wall[2], wall[3]))
			end
			local eyes: { BasePart } = {}
			for i = 1, 2 do
				eyes[i] = block("Eye", Vector3.one, rgb(214, 226, 255), Enum.Material.Neon, folder, true)
			end
			local heard = false
			return function(along: number)
				local wide = ease(span(along, 0.5, 0.7)) * (1 - span(along, 0.9, 0.94))
				local look = math.sin(span(along, 0.7, 0.9) * math.pi) * 0.4
				for i, eye in eyes do
					eye.Size = Vector3.new(1.5, math.max(0.02, wide * 0.55), 0.3)
					eye.Transparency = if wide <= 0.02 then 1 else 0
					eye.CFrame = CFrame.new(STAGE + Vector3.new((i - 1.5) * 3.4 + look, -0.2, -4)) * CFrame.Angles(0, 0, (i - 1.5) * 0.36)
				end
				if along > 0.5 and not heard then
					heard = true
					gong()
				end
			end
		end,
	},
}

-- Plays it, and returns once it's over or skipped
function Finale.play()
	local gui = Players.LocalPlayer:WaitForChild("PlayerGui")
	bell, gong = Sounds.phonk("Bell", gui, 0.9), Sounds.phonk("Deep", gui, 0.7)
	Film.play({ name = "Finale", scenes = SCENES, speaker = "Story", stillWanted = function()
		return true
	end })
end

return Finale
