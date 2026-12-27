--!strict
-- The island bosses. They take turns waking up, each on its own island, and an element's
-- boss drops that element's pets.
export type Boss = {
	id: string,
	name: string,
	element: string?, -- nil for Stoneheart
	color: Color3, -- its fire, eyes and cracks
	rock: Color3,
	dark: Color3,
	bone: Color3,
	attacks: { string }, -- in order, over and over
	quick: number, -- how long its warnings last. Smaller is harder
	health: number, -- times the usual
	wave: number, -- times the usual shockwave speed
}

local rgb = Color3.fromRGB
local Bosses = {}

Bosses.List = {
	{ id = "Stone", name = "STONEHEART", color = rgb(255, 78, 28), rock = rgb(74, 64, 74), dark = rgb(42, 36, 46), bone = rgb(206, 190, 164), attacks = { "Slam", "Wave", "Rocks" }, quick = 1, health = 1, wave = 1 },
	{ id = "Fire", name = "EMBERJAW", element = "fire", color = rgb(255, 150, 40), rock = rgb(124, 46, 30), dark = rgb(62, 24, 22), bone = rgb(72, 52, 48), attacks = { "Rocks", "Slam", "Rocks", "Wave" }, quick = 1, health = 0.9, wave = 0.9 },
	{ id = "Water", name = "TIDEMAW", element = "water", color = rgb(70, 214, 255), rock = rgb(44, 92, 124), dark = rgb(22, 48, 78), bone = rgb(214, 236, 236), attacks = { "Wave", "Wave", "Slam" }, quick = 1.1, health = 1.05, wave = 0.85 },
	{ id = "Wind", name = "GALEWING", element = "wind", color = rgb(140, 255, 196), rock = rgb(150, 170, 160), dark = rgb(74, 98, 94), bone = rgb(246, 246, 232), attacks = { "Slam", "Wave", "Slam", "Rocks" }, quick = 0.9, health = 0.85, wave = 1.15 },
	{ id = "Storm", name = "VOLTUSK", element = "lightning", color = rgb(255, 232, 84), rock = rgb(66, 58, 108), dark = rgb(34, 30, 66), bone = rgb(230, 224, 250), attacks = { "Rocks", "Rocks", "Wave", "Slam" }, quick = 0.95, health = 0.95, wave = 1.05 },
} :: { Boss }

function Bosses.find(id: string?): Boss
	for _, boss in Bosses.List do
		if boss.id == id then
			return boss
		end
	end
	return Bosses.List[1]
end

-- The zone on the map where a boss lives: every one has its own island.
function Bosses.zone(boss: Boss): string
	return if boss.id == "Stone" then "Guardian" else "Guardian" .. boss.id
end

return Bosses
