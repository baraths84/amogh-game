--!strict
-- Aura sparks: lightning around you that also makes you faster. Don Voltino, who walks around
-- the safe zone, gives everyone the first one and sells the others for game money.
-- times is how much faster you run with it on. AuraView.luau draws them.
export type Aura = {
	id: string, name: string, times: number, price: number,
	main: Color3, light: Color3, dark: Color3, -- the lightning, its bright middle, and what floats around you
	bolts: number, shards: number, -- how much of it
	flames: boolean, -- fire coming up from the ground
	style: string?, -- something of its own around you, from AuraStyles.luau
}

local function rgb(r: number, g: number, b: number): Color3
	return Color3.fromRGB(r, g, b)
end

local Auras = {}
-- Never change an id: saves use them
Auras.List = {
	{ id = "spark", name = "First Spark", times = 1.15, price = 0, main = rgb(255, 214, 40), light = rgb(255, 250, 200), dark = rgb(255, 170, 20), bolts = 2, shards = 0, flames = false },
	{ id = "volt", name = "Blue Volt", times = 1.2, price = 1e7, main = rgb(40, 140, 255), light = rgb(200, 240, 255), dark = rgb(20, 70, 220), bolts = 3, shards = 3, flames = false },
	{ id = "frost", name = "Deep Freeze", times = 1.23, price = 2e8, main = rgb(120, 210, 255), light = rgb(240, 252, 255), dark = rgb(60, 130, 220), bolts = 0, shards = 0, flames = false, style = "frost" },
	{ id = "magma", name = "Magma Burst", times = 1.26, price = 2e9, main = rgb(255, 90, 20), light = rgb(255, 226, 120), dark = rgb(120, 30, 20), bolts = 3, shards = 4, flames = true },
	{ id = "wave", name = "Big Wave", times = 1.29, price = 2e10, main = rgb(30, 150, 235), light = rgb(225, 248, 255), dark = rgb(16, 80, 190), bolts = 0, shards = 0, flames = false, style = "wave" },
	{ id = "toxic", name = "Toxic Storm", times = 1.32, price = 2e11, main = rgb(90, 240, 50), light = rgb(230, 255, 170), dark = rgb(120, 40, 190), bolts = 4, shards = 4, flames = true },
	{ id = "petals", name = "Petal Tornado", times = 1.35, price = 1e12, main = rgb(255, 150, 200), light = rgb(255, 226, 240), dark = rgb(226, 80, 150), bolts = 0, shards = 0, flames = false, style = "petals" },
	{ id = "void", name = "Black Hole", times = 1.4, price = 5e12, main = rgb(160, 50, 255), light = rgb(240, 200, 255), dark = rgb(26, 10, 48), bolts = 4, shards = 6, flames = true },
	{ id = "coins", name = "Money Magnet", times = 1.45, price = 2e13, main = rgb(255, 200, 40), light = rgb(255, 244, 170), dark = rgb(226, 140, 10), bolts = 0, shards = 0, flames = false, style = "coins" },
	{ id = "thunder", name = "Thunder King", times = 1.5, price = 8e13, main = rgb(255, 190, 30), light = rgb(255, 255, 255), dark = rgb(60, 200, 255), bolts = 5, shards = 6, flames = true },
	{ id = "comet", name = "Rainbow Comets", times = 1.55, price = 6e14, main = rgb(255, 90, 170), light = rgb(255, 255, 255), dark = rgb(80, 170, 255), bolts = 0, shards = 0, flames = false, style = "comet" },
	{ id = "dragon", name = "Dragon Spirit", times = 1.6, price = 4e15, main = rgb(30, 210, 150), light = rgb(255, 226, 90), dark = rgb(12, 120, 110), bolts = 1, shards = 0, flames = true, style = "dragon" },
	{ id = "galaxy", name = "Pocket Galaxy", times = 1.68, price = 4e16, main = rgb(110, 80, 255), light = rgb(230, 220, 255), dark = rgb(40, 30, 120), bolts = 0, shards = 0, flames = false, style = "galaxy" },
	{ id = "wings", name = "Angel and Devil", times = 1.75, price = 6e17, main = rgb(255, 214, 90), light = rgb(255, 252, 236), dark = rgb(170, 20, 40), bolts = 1, shards = 0, flames = false, style = "wings" },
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
