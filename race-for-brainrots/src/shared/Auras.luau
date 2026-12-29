--!strict
-- Aura sparks: lightning around you that also makes you faster. Don Voltino, who walks around
-- the safe zone, gives everyone the first one and sells the others for game money.
-- times is how much faster you run with it on. AuraView.luau draws them.
export type Aura = {
	id: string, name: string, times: number, price: number,
	main: Color3, light: Color3, dark: Color3, -- the lightning, its bright middle, and what floats around you
	bolts: number, shards: number, -- how much of it
	flames: boolean, -- fire coming up from the ground
}

local function rgb(r: number, g: number, b: number): Color3
	return Color3.fromRGB(r, g, b)
end

local Auras = {}
-- Never change an id: saves use them
Auras.List = {
	{ id = "spark", name = "First Spark", times = 1.15, price = 0, main = rgb(255, 214, 40), light = rgb(255, 250, 200), dark = rgb(255, 170, 20), bolts = 2, shards = 0, flames = false },
	{ id = "volt", name = "Blue Volt", times = 1.2, price = 5e4, main = rgb(40, 140, 255), light = rgb(200, 240, 255), dark = rgb(20, 70, 220), bolts = 3, shards = 3, flames = false },
	{ id = "magma", name = "Magma Burst", times = 1.25, price = 1e7, main = rgb(255, 90, 20), light = rgb(255, 226, 120), dark = rgb(120, 30, 20), bolts = 3, shards = 4, flames = true },
	{ id = "toxic", name = "Toxic Storm", times = 1.3, price = 5e9, main = rgb(90, 240, 50), light = rgb(230, 255, 170), dark = rgb(120, 40, 190), bolts = 4, shards = 4, flames = true },
	{ id = "void", name = "Black Hole", times = 1.4, price = 5e12, main = rgb(160, 50, 255), light = rgb(240, 200, 255), dark = rgb(26, 10, 48), bolts = 4, shards = 6, flames = true },
	{ id = "thunder", name = "Thunder King", times = 1.5, price = 1e16, main = rgb(255, 190, 30), light = rgb(255, 255, 255), dark = rgb(60, 200, 255), bolts = 5, shards = 6, flames = true },
} :: { Aura }
Auras.ById = {} :: { [string]: Aura }
for _, aura in Auras.List do
	Auras.ById[aura.id] = aura
end
Auras.First = Auras.List[1].id

-- 1 without one
function Auras.times(id: string): number
	local aura = Auras.ById[id]
	return if aura then aura.times else 1
end

return Auras
