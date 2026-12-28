--!strict
-- The one thing to do next. From the first minute there is always a goal on screen:
-- first these, each with a prize, then the next rebirth, which never runs out.
-- The order goes back and forth between fighting, prizes and training, so nobody
-- does the same thing for long.
local Config = require(script.Parent.Config)

export type Goal = {
	text: string,
	say: string?, -- what Kairo says when it begins. He teaches each thing here, not up front
	touch: string?, -- and on phones and tablets
	stat: string, -- a number in your save that counts towards it
	need: number,
	unit: string?, -- shown with how far you are, like 15/50 AURA
	cash: number?,
	keys: number?,
	point: string?, -- a main button to press
	zone: string?, -- once you're in here, the arrow has done its job
	at: { number }?, -- x and z of where the arrow points
	way: string?, -- the walk there, from Ways.luau
	wild: boolean?, -- the arrow points at the wild spirit instead
	boss: boolean?, -- wakes an island boss. Until one is up, you see your next rebirth
	glimpse: boolean?, -- starts with a short look at what's still to come
	rebirth: boolean?, -- shows your next rebirth instead
}

local Goals = {}

Goals.List = {
	{
		text = "Beat fighters in the Brawl Yard",
		say = "See that yard? They've been asking for it. Go in and click to fire!",
		touch = "See that yard? They've been asking for it. Go in and hold BLAST!",
		stat = "kos", need = 3, unit = "BEATEN", keys = 1, zone = "Brawl", at = { -110, -112 }, way = "Brawl",
	},
	{
		text = "Open your crate! Tap SHOP",
		say = "That's a key! Crates are in the SHOP. I love this part.",
		stat = "crates", need = 1, cash = 100, point = "Shop",
	},
	{
		text = "Pop bubbles in the Iron Gym, and grab the GOLD",
		say = "Now get stronger. Step on a mat and pop the bubbles. Don't let a gold one get away.",
		stat = "pops", need = 25, unit = "POPPED", cash = 100, zone = "Strength", at = { -112, 0 }, way = "Gym",
	},
	{
		text = "Stand still under the Spirit Tree",
		say = "Go stand under the big tree. Really still. Something's about to wake up.",
		stat = "aura", need = 180, unit = "AURA", cash = 100, zone = "Aura", at = { 0, 118 }, way = "Plaza",
	},
	{
		text = "Fight an aura battle! Tap BATTLE",
		say = "You're ready for a real one. Press BATTLE and pick 1v1.",
		stat = "matches", need = 1, keys = 1, point = "Battle", glimpse = true,
	},
	{
		text = "Help beat the island boss",
		say = "Feel that shaking? Something big just woke up. Press BATTLE to jump there, or follow the arrow!",
		stat = "guardians", need = 1, cash = 150, boss = true,
	},
	{
		text = "Dodge runners on the Stamina Track",
		say = "Next, a few laps. Slip past the runners. They'll try to bump you.",
		stat = "dodges", need = 10, unit = "DODGED", cash = 100, zone = "Stamina", at = { 104, 0 }, way = "Track",
	},
	{
		text = "Learn the DOUBLE JUMP under the Spirit Tree",
		say = "Back to the tree. A little more and you'll start to feel lighter.",
		stat = "aura", need = Config.DoubleJumpAura, unit = "AURA", cash = 100, zone = "Aura", at = { 0, 118 }, way = "Plaza",
	},
	{
		text = "Catch the wild spirit",
		say = "There's a spirit loose on the islands! Follow the arrow before it gets shy.",
		stat = "catches", need = 1, keys = 1, wild = true,
	},
	{ text = "", stat = "top", need = 1, cash = 250, keys = 1, rebirth = true },
	{
		text = "Learn to FLY under the Spirit Tree",
		say = "Stay by the tree a while. Before long, the ground gets optional.",
		stat = "aura", need = Config.FlyAura, unit = "AURA", cash = 150, zone = "Aura", at = { 0, 118 }, way = "Plaza",
	},
} :: { Goal }

-- data.goal is how many are done
function Goals.now(done: number): Goal?
	return Goals.List[done + 1]
end

function Goals.have(done: number, data: any): number
	local goal = Goals.now(done)
	return if goal then math.min(goal.need, data[goal.stat] or 0) else 0
end

-- Skips what you did before goals like these existed, without paying for it
function Goals.catchUp(data: any)
	while Goals.now(data.goal) and Goals.have(data.goal, data) >= Goals.List[data.goal + 1].need do
		data.goal += 1
	end
end

-- Where the rest of your next rebirth comes from: whichever is further behind
Goals.Training = {
	strength = { text = "pop bubbles in the Iron Gym", zone = "Strength", at = { -112, 0 }, way = "Gym" },
	stamina = { text = "run on the Stamina Track", zone = "Stamina", at = { 104, 0 }, way = "Track" },
}

return Goals
