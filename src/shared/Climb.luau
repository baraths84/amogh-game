--!strict
-- The Endless Tower: where its floors are, who waits on them, and what they look
-- like. Ten floors wind up round a great pagoda. Past the tenth, the climb starts
-- again under a darker sky. scripts/build_map.py builds the floors with the same
-- numbers, and tests/map.py checks that they match.
local Climb = {}

Climb.Center = Vector3.new(111, 10, -410) -- the first floor's height, in the middle of the pagoda
Climb.Storeys = 10
Climb.Rooms = 4 -- people who can climb at once, each on their own stairs
Climb.Radius = 84
Climb.Rise = 14
Climb.Half = 22 -- a floor is a square, this far from its middle to its edge
Climb.BossEvery = 5

Climb.Themes = {
	{ name = "SHRINE STEPS", color = Color3.fromRGB(255, 132, 96) },
	{ name = "BAMBOO GARDEN", color = Color3.fromRGB(140, 226, 130) },
	{ name = "EMBER FORGE", color = Color3.fromRGB(255, 120, 50) },
	{ name = "FROST HALL", color = Color3.fromRGB(150, 220, 255) },
	{ name = "STAR TERRACE", color = Color3.fromRGB(200, 160, 255) },
}

-- The sky each time round
Climb.Skies = {
	{ name = "", tint = Color3.new(1, 1, 1), dark = 0 },
	{ name = "MOONLIT CLIMB", tint = Color3.fromRGB(176, 190, 255), dark = 0.12 },
	{ name = "STORM CLIMB", tint = Color3.fromRGB(170, 236, 214), dark = 0.16 },
	{ name = "CRIMSON CLIMB", tint = Color3.fromRGB(255, 160, 160), dark = 0.18 },
}

-- Fighters with a trick of their own, and the floor where they first turn up
export type Trait = { id: string, name: string, from: number, tell: string, color: Color3, pace: number, health: number, damage: number, scale: number }
Climb.Traits = {
	{ id = "Swift", name = "SWIFT", from = 3, tell = "SWIFT fighters never stand still", color = Color3.fromRGB(120, 236, 190), pace = 1.55, health = 0.7, damage = 0.8, scale = 0.92 },
	{ id = "Stone", name = "STONE", from = 6, tell = "STONE fighters are slow, and very tough", color = Color3.fromRGB(196, 176, 150), pace = 0.6, health = 2, damage = 1.35, scale = 1.25 },
	{ id = "Healer", name = "HEALER", from = 8, tell = "HEALERS mend the others. Go for them first!", color = Color3.fromRGB(255, 176, 214), pace = 0.9, health = 0.85, damage = 0.6, scale = 1 },
	{ id = "Shade", name = "SHADE", from = 12, tell = "SHADES vanish, and step out somewhere else", color = Color3.fromRGB(170, 120, 255), pace = 1.15, health = 0.8, damage = 1.1, scale = 1 },
} :: { Trait }

Climb.Bosses = {
	{ name = "THE GATEKEEPER", color = Color3.fromRGB(232, 74, 60) },
	{ name = "THE LANTERN MONK", color = Color3.fromRGB(255, 190, 80) },
	{ name = "THE ASH SMITH", color = Color3.fromRGB(255, 116, 40) },
	{ name = "THE FROST WARDEN", color = Color3.fromRGB(130, 214, 255) },
	{ name = "THE STAR EATER", color = Color3.fromRGB(190, 130, 255) },
}

local SPOTS = { { 10, 0 }, { 7, -9 }, { 7, 9 }, { -1, -14 }, { -1, 14 } } -- ahead of where you come in, and to the side

-- Which floor of the pagoda a number is on, from 1 to 10, and how many times round
function Climb.storey(number: number): (number, number)
	return (number - 1) % Climb.Storeys + 1, (number - 1) // Climb.Storeys
end

function Climb.theme(number: number): { name: string, color: Color3 }
	return Climb.Themes[((Climb.storey(number)) + 1) // 2]
end

function Climb.sky(number: number): { name: string, tint: Color3, dark: number }
	local _, round = Climb.storey(number)
	return Climb.Skies[round % #Climb.Skies + 1]
end

function Climb.isBoss(number: number): boolean
	return number % Climb.BossEvery == 0
end

function Climb.boss(number: number): { name: string, color: Color3 }
	return Climb.Bosses[(number // Climb.BossEvery - 1) % #Climb.Bosses + 1]
end

-- The middle of a floor, at the level of its boards
function Climb.at(room: number, storey: number): Vector3
	local angle = math.rad((storey - 1) * 45 + (room - 1) * 90)
	return Climb.Center + Vector3.new(math.sin(angle) * Climb.Radius, (storey - 1) * Climb.Rise, math.cos(angle) * Climb.Radius)
end

-- Where the way up to the next floor leaves this one, and the way it points
function Climb.exit(room: number, storey: number): (Vector3, Vector3)
	local here, next = Climb.at(room, storey), Climb.at(room, storey + 1)
	local gap = next - here
	local ahead = if math.abs(gap.X) > math.abs(gap.Z) then Vector3.new(math.sign(gap.X), 0, 0) else Vector3.new(0, 0, math.sign(gap.Z))
	local side = Vector3.new(gap.X, 0, gap.Z) - ahead * ahead:Dot(gap)
	return here + ahead * Climb.Half + side * 0.5, ahead
end

-- Where you step onto a floor, and the way you face
function Climb.entry(room: number, storey: number): (Vector3, Vector3)
	local from, ahead = Climb.exit(room, storey - 1)
	local gap = Climb.at(room, storey) - Climb.at(room, storey - 1)
	local far = math.abs(ahead:Dot(gap)) - Climb.Half * 2
	return from + ahead * (far + 5) + Vector3.new(0, Climb.Rise, 0), ahead
end

-- Where a floor's fighters stand
function Climb.spot(room: number, storey: number, index: number): Vector3
	local _, ahead = Climb.entry(room, storey)
	local right = Vector3.new(-ahead.Z, 0, ahead.X)
	local spot = SPOTS[index]
	return Climb.at(room, storey) + ahead * spot[1] + right * spot[2]
end

-- The two blocks to hide behind on each floor
function Climb.covers(room: number, storey: number): { Vector3 }
	local _, ahead = Climb.entry(room, storey)
	local right = Vector3.new(-ahead.Z, 0, ahead.X)
	local here = Climb.at(room, storey)
	return { here - ahead * 4 + right * 8, here - ahead * 4 - right * 8 }
end

-- Fighters on a floor, and how strong each one is
function Climb.floor(number: number): (number, number, number, number)
	local count = math.min(#SPOTS, 1 + (number - 1) // 3)
	local growth = 1.03 ^ number
	return count, (40 + 12 * number) * growth, (4 + 0.7 * number) * growth, math.min(0.92, 0.12 + number * 0.022)
end

-- The trick a fighter has, if any. The first ones on a floor have it.
function Climb.trait(number: number, index: number): Trait?
	local known = 0
	for i, trait in Climb.Traits do
		if number >= trait.from then
			known = i
		end
	end
	if known == 0 then
		return nil
	end
	if number == Climb.Traits[known].from then
		return if index == 1 then Climb.Traits[known] else nil -- meet it on its own first
	end
	local pick = (number * 3 + index * 2) % (known + 2)
	return Climb.Traits[pick + 1] and if pick < known then Climb.Traits[pick + 1] else nil
end

-- The floor to start on: just past the last boss you beat
function Climb.checkpoint(best: number): number
	return best // Climb.BossEvery * Climb.BossEvery + 1
end

-- Ryo for a floor. Bosses pay five floors' worth.
function Climb.cash(number: number): number
	return math.min(80, 8 + 2 * (number - 1)) * (if Climb.isBoss(number) then 5 else 1)
end

return Climb
