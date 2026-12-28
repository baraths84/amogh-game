--!strict
-- What hunts out on the black water of the Under. Nobody is paid for beating
-- them: you fight them off, run for a light, or they hurt you. They keep away
-- from the gate where you arrive, from the echoes, and from lanterns that burn.
local Deep = require(script.Parent.Deep)
local Worlds = require(script.Parent.Worlds)

export type Kind = {
	id: string,
	name: string,
	body: string, -- "Gnaw", "Strider", "Toll", "Knight" or "Scribe": see src/client/Terrors.luau
	size: number,
	hits: number, -- how many of your blasts it takes
	hurt: number, -- the share of your health one bite takes
	speed: number,
	reach: number, -- how close is close enough to bite
	big: boolean,
}
export type Den = { kind: string, at: Vector3 }

local Wilds = {}
Wilds.Arena = "Wilds"

Wilds.Kinds = {
	gnaw = { id = "gnaw", name = "GNAW", body = "Gnaw", size = 1, hits = 4, hurt = 0.09, speed = 15, reach = 5, big = false },
	strider = { id = "strider", name = "INK STRIDER", body = "Strider", size = 1, hits = 6, hurt = 0.12, speed = 18, reach = 5.5, big = false },
	toll = { id = "toll", name = "THE TOLLKEEPER", body = "Toll", size = 2.1, hits = 18, hurt = 0.17, speed = 11, reach = 9, big = true },
	mother = { id = "mother", name = "MOTHER OF INK", body = "Strider", size = 2.6, hits = 20, hurt = 0.16, speed = 13, reach = 10, big = true },
	knight = { id = "knight", name = "THE DROWNED KNIGHT", body = "Knight", size = 1.8, hits = 22, hurt = 0.19, speed = 12, reach = 9, big = true },
	unwriter = { id = "unwriter", name = "THE UNWRITER", body = "Scribe", size = 2.7, hits = 24, hurt = 0.15, speed = 14, reach = 10, big = true },
} :: { [string]: Kind }

local X = 3000
local function den(kind: string, x: number, z: number): Den
	return { kind = kind, at = Vector3.new(X + x, 4.7, z) }
end

-- Where each of them prowls. The big ones wait on the way to the lanterns.
Wilds.Dens = {
	den("gnaw", -30, 74), den("gnaw", 34, 66), den("gnaw", -62, 8), den("gnaw", 66, -4),
	den("gnaw", 22, -62), den("gnaw", -112, -52), den("gnaw", 116, -48),
	den("strider", -56, 82), den("strider", 72, 78), den("strider", -40, -66), den("strider", 48, -112), den("strider", -122, 4), den("strider", 128, 8),
	den("toll", -62, -34), den("knight", 62, 38), den("mother", -4, -118),
} :: { Den }

Wilds.Roam = 26 -- how far from its den one wanders
Wilds.Leash = 62 -- and how far it follows you
Wilds.HuntLeash = 150 -- the Unwriter follows you further than that
Wilds.Notice = 36
Wilds.LoseSight = 58

local START, HOME_LIGHT = 26, 38

-- Is this somewhere they never come? lit says which lanterns are burning.
function Wilds.safe(position: Vector3, lit: (number) -> boolean): boolean
	local function within(at: Vector3, reach: number): boolean
		return Vector3.new(position.X - at.X, 0, position.Z - at.Z).Magnitude < reach
	end
	if within(Worlds.Under.start, START) or within(Worlds.Heart, Worlds.HeartReach + 3) or position.Y > 32 then
		return true
	end
	for _, echo in Deep.Echoes do
		if within(echo.center, HOME_LIGHT) then
			return true
		end
	end
	for number, at in Worlds.Lanterns do
		if lit(number) and within(at, 18) then
			return true
		end
	end
	return false
end

return Wilds
