--!strict
-- {guide} becomes the name of the guide, Kairo.
-- What he says and where he takes new players. Each path starts where the one
-- before it ends. After moving anything on the map, check the paths by running
-- python3 tests/run.py, and get new ones from tests/routes.py.

-- touch is the version for phones and tablets
export type Line = { text: string, touch: string?, point: string? } -- point is a menu button to point at
-- A goal with seconds moves on after that long, and is skipped if it's already done
export type Goal = { text: string, touch: string?, stat: string, need: number, zone: string?, mat: boolean?, point: string?, seconds: number? }
export type Stop = {
	name: string,
	walk: Line, -- said as you set off
	path: { { number } }, -- x and z of each corner
	lines: { Line }, -- said when you get there
	goal: Goal?, -- something to try before moving on
	praise: Line?,
}

local Tour = {}

Tour.Home = { 0, -20 }
Tour.Cash = 100 -- for finishing. Skipping gives nothing.

-- Said while you choose between the tutorial, the quick tour and neither
Tour.Welcome = { text = "Oh. You're awake. I'm {guide}. Want me to show you around?" } :: Line

Tour.Hello = {
	{ text = "Good. Hold still, I'm going to lend you a little of my aura." },
} :: { Line }

-- When you ask for the tour a second time
Tour.Again = { text = "Again? Fine by me. I was only pretending to read." } :: Line

-- After the quick tour
Tour.Quick = { text = "That's the place. The rest is yours to find. Shout if you get lost." } :: Line

-- Your first power, a minute into the game
Tour.Spark = {
	goal = { text = "Press T to power up!", touch = "Tap FORM to power up!", stat = "Form", need = 1, seconds = 20 } :: Goal,
	praise = { text = "See? That's an aura form. You train faster in it, and you hit harder." } :: Line,
}

-- A first spirit, right after the gym. Skipping gives it too.
Tour.Friend = {
	pet = "mochi",
	before = { text = "Hey. Don't look now, but someone's been following you." } :: Line,
	after = { text = "That's Mochi. Spirits only follow people they like, and they help you train. Don't leave food out." } :: Line,
}

-- Only the basics: strength, stamina, aura and one fight. Everything else comes
-- later, a little at a time, from Tips.luau and Skills.luau.
Tour.Stops = {
	{
		name = "Iron Gym",
		walk = { text = "Iron Gym first. Try to keep up." },
		path = { { -48, -2 }, { -90, 0 } },
		lines = {
			{ text = "You build STRENGTH in here. Pop the bubbles, and don't break the combo." },
		},
		goal = { text = "Stop on a mat and pop 8 bubbles", stat = "Pops", need = 8, zone = "Strength", mat = true },
		praise = { text = "Good hands. Press STOP, we're moving on." },
	},
	{
		name = "Stamina Track",
		walk = { text = "Now the track. Hold Shift to sprint.", touch = "Now the track. Press SPRINT if you want to beat me there." },
		path = { { 84, 2 }, { 86, 4 }, { 88, 6 } },
		lines = {
			{ text = "This is for STAMINA. Watch the other runners. They don't like sharing the road." },
		},
		goal = { text = "Run on the track and dodge the runners", stat = "Stamina", need = 40, zone = "Stamina" },
		praise = { text = "Smooth. Now the good part. Follow me." },
	},
	{
		name = "Aura Plaza",
		walk = { text = "Follow the lights." },
		path = { { 86, 4 }, { 84, 2 }, { 46, 2 }, { 6, 42 }, { 2, 46 }, { 2, 90 }, { 8, 102 } },
		lines = {
			{ text = "The Spirit Tree just woke your AURA up. From now on, stand still anywhere and it grows. It grows faster here." },
		},
		goal = { text = "Stand still in the plaza and earn 10 aura", stat = "Aura", need = 10, zone = "Aura" },
		praise = { text = "Feel that? It gets louder. Not in a bad way." },
	},
	{
		name = "Brawl Yard",
		walk = { text = "Strength, stamina, aura. Let's see all three at once." },
		path = { { 4, 90 }, { 2, 88 }, { -2, 46 }, { -34, -30 }, { -34, -32 }, { -90, -90 }, { -110, -96 } },
		lines = {},
		goal = {
			text = "Go in and beat a fighter. Aim and click to fire!",
			touch = "Go in and beat a fighter. Aim and hold BLAST!",
			stat = "Knockouts",
			need = 1,
			zone = "Brawl",
		},
		praise = { text = "Ha! They felt that. Come on out." },
	},
} :: { Stop }

-- After the glimpse of what's to come
Tour.Last = { text = "Start small. Go stand under the Spirit Tree until something happens. You'll know when." } :: Line
Tour.FirstGoal = "First goal: grow your aura under the Spirit Tree"

return Tour
