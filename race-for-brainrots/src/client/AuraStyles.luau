--!strict
-- What the special auras have around you: ice, a wave, a tornado of petals, coins, comets, a
-- dragon, planets and wings. Each one makes its pieces once and gives back a function that
-- puts them in place every frame, in the same order. AuraView.luau moves them all together.
local Auras = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Auras"))

-- bang goes from 1 to 0 after every burst
type Put = (CFrame) -> ()
export type Draw = (put: Put, root: CFrame, time: number, bang: number) -> ()
type Make = (size: Vector3, color: Color3, neon: boolean?, shape: Enum.PartType?) -> BasePart

local BALL, ROUND = Enum.PartType.Ball, Enum.PartType.Cylinder
local FEET = -2.9
local TAU = math.pi * 2
local rgb = Color3.fromRGB

local AuraStyles = {}
AuraStyles.List = {} :: { [string]: (aura: Auras.Aura, phone: boolean, make: Make) -> Draw }

-- A big snowflake turns under you, and ice crystals grow out of the ground
function AuraStyles.List.frost(aura: Auras.Aura, phone: boolean, make: Make): Draw
	local arms = 3
	for _ = 1, arms do
		make(Vector3.new(0.22, 0.08, 7.6), aura.light, true)
	end
	for _ = 1, arms * 2 do -- the little branches
		for _ = 1, 2 do
			make(Vector3.new(0.18, 0.08, 1.5), aura.light, true)
		end
	end
	local crystals = if phone then 6 else 9
	local tall: { number } = {}
	for i = 1, crystals do
		tall[i] = 1.3 + i * 7 % 4 * 0.5
		local new = make(Vector3.new(0.6, tall[i], 0.6), if i % 2 == 0 then aura.main else aura.light)
		new.Transparency = 0.15
		make(Vector3.new(0.43, 0.43, 0.43), aura.light).Transparency = 0.1 -- its point
	end
	return function(put: Put, root: CFrame, time: number, bang: number)
		local ground = CFrame.new(root.Position + Vector3.new(0, FEET + 0.12, 0)) * CFrame.Angles(0, time * 0.7, 0)
		for i = 1, arms do
			put(ground * CFrame.Angles(0, i * math.pi / arms, 0))
		end
		for i = 1, arms * 2 do
			local arm = ground * CFrame.Angles(0, i * math.pi / arms, 0) * CFrame.new(0, 0, -2.5)
			put(arm * CFrame.Angles(0, 0.9, 0) * CFrame.new(0, 0, -0.7))
			put(arm * CFrame.Angles(0, -0.9, 0) * CFrame.new(0, 0, -0.7))
		end
		for i = 1, crystals do
			local turn = i * TAU / crystals + time * 0.35
			local up = 0.55 + 0.25 * math.sin(time * 1.6 + i * 2) + bang * 0.6
			local out = CFrame.new(root.Position) * CFrame.Angles(0, turn, 0) * CFrame.new(0, FEET - tall[i] / 2 + tall[i] * math.min(up, 1.1), -3)
			local stands = out * CFrame.Angles(-0.35, math.pi / 4, 0)
			put(stands)
			put(stands * CFrame.new(0, tall[i] / 2, 0) * CFrame.Angles(math.pi / 4, 0, math.atan(math.sqrt(0.5))))
		end
	end
end

-- Water runs around you like a hoop, with foam on top
function AuraStyles.List.wave(aura: Auras.Aura, phone: boolean, make: Make): Draw
	local count = if phone then 14 else 22
	for i = 1, count do
		make(Vector3.new(1.25, 1.5, 0.45), if i % 2 == 0 then aura.main else aura.main:Lerp(aura.dark, 0.35)).Transparency = 0.25
		local foam = 0.7 + i * 5 % 3 * 0.22
		make(Vector3.new(foam, foam, foam), aura.light, false, BALL)
	end
	return function(put: Put, root: CFrame, time: number, bang: number)
		local far = 3 + bang * 0.9
		for i = 1, count do
			local turn = i * TAU / count + time * 1.7
			local high = math.sin(turn * 3 - time * 5) * 0.45 + math.sin(turn + time) * 0.5
			local spot = CFrame.new(root.Position) * CFrame.Angles(0, turn, 0) * CFrame.new(0, high - 0.9 + bang * 0.8, -far)
			put(spot * CFrame.Angles(0.25, 0, 0))
			put(spot * CFrame.new(i * 5 % 3 * 0.2, 0.72 + i % 2 * 0.16, -0.12))
		end
	end
end

-- Petals fly up around you, wider at the top
function AuraStyles.List.petals(aura: Auras.Aura, phone: boolean, make: Make): Draw
	local count = if phone then 14 else 28
	for i = 1, count do
		local color = if i % 4 == 0 then aura.light elseif i % 3 == 0 then aura.dark else aura.main
		make(Vector3.new(0.75, 0.1, 0.5), color)
	end
	return function(put: Put, root: CFrame, time: number, bang: number)
		for i = 1, count do
			local share = (i / count + time * 0.22) % 1
			local turn = share * TAU * 2.2 + time * 2.4 + i % 2 * math.pi
			local far = (1.7 + share * 2.6) * (1 + bang * 0.35)
			-- They come and go through the ground and high up, so nobody sees them jump
			local spot = root.Position + Vector3.new(math.cos(turn) * far, FEET - 0.4 + share * 7.6, math.sin(turn) * far)
			put(CFrame.new(spot) * CFrame.Angles(time * 3 + i, turn, time * 2 + i * 2))
		end
	end
end

-- Coins roll around you in two rings
function AuraStyles.List.coins(aura: Auras.Aura, phone: boolean, make: Make): Draw
	local count = if phone then 8 else 12
	for _ = 1, count do
		make(Vector3.new(0.2, 1.25, 1.25), aura.main, false, ROUND)
		make(Vector3.new(0.26, 0.8, 0.8), aura.dark, false, ROUND)
	end
	return function(put: Put, root: CFrame, time: number, bang: number)
		for i = 1, count do
			local way = if i % 2 == 0 then 1 else -1
			local turn = way * time * 1.5 + i * TAU / count
			local hop = math.abs(math.sin(time * 3 + i * 1.3)) * (0.5 + bang * 1.6)
			local spot = CFrame.new(root.Position) * CFrame.Angles(0, turn, 0) * CFrame.new(0, (if way == 1 then -1.9 else 0.9) + hop, -3.1)
			spot *= CFrame.Angles(0, time * 4 + i, 0)
			put(spot)
			put(spot)
		end
	end
end

-- Comets in every color, on three tilted paths
function AuraStyles.List.comet(_: Auras.Aura, phone: boolean, make: Make): Draw
	local colors = { rgb(255, 70, 80), rgb(255, 170, 40), rgb(255, 232, 60), rgb(70, 220, 100), rgb(60, 160, 255), rgb(180, 90, 255) }
	local tail = if phone then 4 else 8
	for _, color in colors do
		for i = 0, tail do
			local size = 0.85 * (1 - i / (tail + 1.5))
			make(Vector3.new(size, size, size), color:Lerp(Color3.new(1, 1, 1), if i == 0 then 0.6 else 0), true, BALL).Transparency = i / (tail + 1) * 0.8
		end
	end
	return function(put: Put, root: CFrame, time: number, bang: number)
		local far = 3.2 + bang * 0.8
		for n = 1, #colors do
			local path = CFrame.new(root.Position) * CFrame.Angles(0, n * TAU / 3, 0) * CFrame.Angles(0.75, 0, 0)
			for i = 0, tail do
				local turn = time * 3 + (if n > 3 then math.pi else 0) - i * (1.5 / tail)
				put(path * CFrame.new(math.cos(turn) * far, 0, -math.sin(turn) * far))
			end
		end
	end
end

-- A dragon flies around you
function AuraStyles.List.dragon(aura: Auras.Aura, phone: boolean, make: Make): Draw
	local count = if phone then 14 else 24
	for i = 1, count do
		local thick = (if i < count * 0.3 then 0.95 else 0.95 * (1 - (i - count * 0.3) / count)) + 0.12
		make(Vector3.new(thick, thick, if phone then 2.4 else 1.5), if i % 2 == 0 then aura.main else aura.main:Lerp(aura.dark, 0.4))
		make(Vector3.new(0.14, thick * 0.7, 0.5), aura.light) -- along its back
	end
	make(Vector3.new(1.5, 1.2, 1.5), aura.main) -- head
	make(Vector3.new(1.05, 0.6, 1.1), aura.main:Lerp(aura.light, 0.25)) -- snout
	for _ = 1, 2 do
		make(Vector3.new(0.4, 0.4, 0.4), rgb(255, 60, 40), true, BALL) -- eyes
		make(Vector3.new(0.22, 1.2, 0.22), aura.light) -- horns
		make(Vector3.new(0.08, 0.08, 1.7), aura.light) -- whiskers
	end
	local long = 9.4 / count -- how far apart the pieces are, as an angle
	return function(put: Put, root: CFrame, time: number, bang: number)
		local function on(turn: number): CFrame
			local function spot(t: number): Vector3
				local far = 3.1 + math.sin(t * 0.9) * 0.35 + bang * 0.5
				return root.Position + Vector3.new(math.cos(t) * far, 0.3 + math.sin(t * 0.37) * 2.1, math.sin(t) * far)
			end
			return CFrame.lookAt(spot(turn), spot(turn + 0.08))
		end
		local start = time * 2
		for i = 1, count do
			local body = on(start - i * long)
			put(body)
			put(body * CFrame.new(0, 0.6 - i / count * 0.35, 0))
		end
		local head = on(start) * CFrame.Angles(0, 0, math.sin(time * 2) * 0.1)
		put(head)
		put(head * CFrame.new(0, -0.2, -1.15))
		for side = -1, 1, 2 do
			put(head * CFrame.new(side * 0.62, 0.35, -0.65))
			put(head * CFrame.new(side * 0.5, 1, 0.55) * CFrame.Angles(0.7, 0, side * -0.25))
			put(head * CFrame.new(side * 0.6, -0.2, -1.2) * CFrame.Angles(math.sin(time * 5) * 0.15, side * 2.4, 0) * CFrame.new(0, 0, -0.8))
		end
	end
end

-- Planets circle around you
function AuraStyles.List.galaxy(aura: Auras.Aura, phone: boolean, make: Make): Draw
	local planets = {
		{ size = 1.35, color = rgb(255, 176, 70), far = 3.9, quick = 0.8 },
		{ size = 0.95, color = rgb(70, 160, 255), far = 3.2, quick = 1.3 },
		{ size = 0.75, color = rgb(255, 90, 80), far = 2.7, quick = 1.8 },
		{ size = 1.1, color = rgb(120, 230, 190), far = 4.4, quick = 0.6 },
		{ size = 0.55, color = rgb(236, 236, 246), far = 2.3, quick = 2.4 },
	}
	for _, one in planets do
		make(Vector3.new(one.size, one.size, one.size), one.color, false, BALL)
	end
	make(Vector3.new(0.08, 2.5, 2.5), rgb(255, 224, 160), false, ROUND).Transparency = 0.2 -- the ring of the big one
	local stars = if phone then 14 else 30 -- two arms of stars on the ground
	for i = 1, stars do
		local size = 0.5 - i / stars * 0.28
		make(Vector3.new(size, 0.12, size), if i % 3 == 0 then aura.light elseif i % 3 == 1 then aura.main else rgb(255, 120, 220), true)
	end
	return function(put: Put, root: CFrame, time: number, bang: number)
		local disc = CFrame.new(root.Position) * CFrame.Angles(0.22, 0, 0.16)
		for i, one in planets do
			local turn = time * one.quick + i * TAU / 5
			put(disc * CFrame.new(math.cos(turn) * one.far, math.sin(turn * 1.3) * 0.5 + 0.4 * (i % 3 - 1), math.sin(turn) * one.far))
		end
		local turn = time * planets[1].quick + TAU / 5
		put(disc * CFrame.new(math.cos(turn) * 3.9, math.sin(turn * 1.3) * 0.5, math.sin(turn) * 3.9) * CFrame.Angles(0, 0, 1.2))
		for i = 1, stars do
			local share = (i + i % 2) / stars
			local around = share * 4.2 + (i % 2) * math.pi - time * 0.9
			local far = 0.8 + share * (4.2 + bang)
			put(CFrame.new(root.Position + Vector3.new(math.cos(around) * far, FEET + 0.15, math.sin(around) * far)) * CFrame.Angles(0, time + i, 0))
		end
	end
end

-- One wing of an angel and one of a devil, and a halo behind the head
function AuraStyles.List.wings(aura: Auras.Aura, phone: boolean, make: Make): Draw
	local feathers = if phone then 6 else 8
	for i = 1, feathers do
		make(Vector3.new(0.72, 3.7 - i * 0.27, 0.14), if i % 2 == 0 then aura.light else rgb(236, 232, 250))
	end
	local RED, DARK = aura.dark, rgb(66, 8, 22)
	for i = 1, 4 do
		make(Vector3.new(0.2, 3.9 - i * 0.45, 0.26), DARK) -- the bones
		make(Vector3.new(1.15, 3.2 - i * 0.45, 0.08), if i % 2 == 0 then RED else RED:Lerp(DARK, 0.35))
	end
	local halo = if phone then 8 else 14
	for _ = 1, halo do
		make(Vector3.new(2.2 * math.pi / halo + 0.04, 0.16, 0.16), aura.main, true)
	end
	return function(put: Put, root: CFrame, time: number, bang: number)
		local flap = math.sin(time * 3.2) * 0.22 + bang * 0.45
		local back = root * CFrame.new(0, 0.7, 0.75)
		for i = 1, feathers do
			local wing = back * CFrame.new(-0.35, 0, 0) * CFrame.Angles(0, 0.45 - flap, 0)
			put(wing * CFrame.Angles(0, 0, 0.45 + (i - 1) * (1.75 / feathers)) * CFrame.new(0, 2.1 - i * 0.1, i * 0.03))
		end
		for i = 1, 4 do
			local wing = back * CFrame.new(0.35, 0, 0) * CFrame.Angles(0, -0.45 + flap, 0) * CFrame.Angles(0, 0, -0.35 - (i - 1) * 0.48)
			put(wing * CFrame.new(0, 2 - i * 0.2, 0))
			put(wing * CFrame.Angles(0, 0, -0.2) * CFrame.new(0.1, 1.75 - i * 0.2, 0.06))
		end
		local ring = root * CFrame.new(0, 1.6, 0.75) * CFrame.Angles(0, 0, time * 0.8)
		for i = 1, halo do
			put(ring * CFrame.Angles(0, 0, i * TAU / halo) * CFrame.new(0, 1.1, 0))
		end
	end
end

return AuraStyles
