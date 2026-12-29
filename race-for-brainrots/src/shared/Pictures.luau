--!strict
-- The drawn pictures in the menus. They're on two sheets of five by five, art/pictures/pictures-1.png
-- and pictures-2.png. Upload both to Roblox and put their numbers here. While a number is 0, the
-- menus show small 3D models instead.
local Pictures = {}
Pictures.Ids = { 122752410511831, 137091882659210 }
Pictures.Cell, Pictures.Size = 204, 204
local SHEETS = {
	{ "cash1", "cash2", "cash3", "juice", "helmet", "bat", "pack", "truck", "shoe", "backpack", "dumbbell", "crown", "wheel", "lucky", "supremo", "gift", "soaked", "windy", "frozen", "lava", "cosmic", "huss", "lock", "check", "mystery" },
	{ "trail_gum", "trail_fire", "trail_frost", "trail_slime", "trail_rainbowtrail", "trail_starry", "skin_classic", "skin_candy", "skin_ice", "skin_lava", "skin_gold", "skin_galaxy", "skin_husatron", "skin_rainbow", "skin_party", "basket", "book", "rebirth", "trade", "flag", "g_bats", "g_row", "g_snake", "g_memory", "g_whack" },
}
-- The 3D model to show while there's no picture. Most have the same name.
local MODELS = {
	cash1 = "cash", cash2 = "cash", cash3 = "cash", bat = "bonkbat", pack = "husspack", crown = "vip", wheel = "wheely", lucky = "block_candy",
	soaked = "sign_soaked", windy = "sign_windy", frozen = "sign_frozen", lava = "sign_lava", cosmic = "sign_cosmic", huss = "bonkbat", lock = "sign_lock", check = "sign_check", skin_party = "gift", mystery = "gift",
	g_bats = "rainbow", g_row = "husatron", g_snake = "rainbow", g_memory = "gift", g_whack = "husatron",
} :: { [string]: string }
for _, id in { "sandy", "foggy", "slimy", "bubbly", "sugary", "blossom", "charged", "prisma", "golden", "shadow", "aurora", "ghostly", "void" } do
	MODELS[id] = "sign_" .. id -- not on a sheet yet
end

local places: { [string]: { sheet: number, at: Vector2 } } = {}
for sheet, names in SHEETS do
	for i, name in names do
		places[name] = { sheet = sheet, at = Vector2.new((i - 1) % 5, (i - 1) // 5) * Pictures.Cell }
	end
end

function Pictures.find(name: string): (number?, Vector2?)
	local place = places[name]
	if place and Pictures.Ids[place.sheet] ~= 0 then
		return place.sheet, place.at
	end
	return nil, nil
end
function Pictures.known(name: string): boolean
	return places[name] ~= nil
end
function Pictures.model(name: string): string
	return MODELS[name] or name
end

return Pictures
