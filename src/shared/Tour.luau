--!strict
-- {guide} becomes the name of the guide, Kairo.
-- What he says on the tutorial, and where he takes new players. It's about a
-- minute long: he teleports you from place to place, and every line is short.
-- After moving anything on the map, run python3 tests/map.py to check the spots.

-- touch is the version for phones and tablets
export type Line = { text: string, touch: string?, point: string? } -- point is a menu button to point at
export type Goal = {
	text: string,
	touch: string?,
	stat: string,
	need: number,
	zone: string?,
	mat: boolean?, -- the nearest gym mat is where to go
	seconds: number, -- he moves on after this long, so nobody gets stuck
}
export type Stop = {
	name: string,
	guide: { number }, -- x and z of where he stands
	spot: { number }, -- x and z of where you land
	look: { number }, -- and what you face
	goal: Goal, -- said as you land
	praise: Line,
}

local Tour = {}

Tour.Home = { 0, -20 }
Tour.Cash = 100 -- for finishing. Skipping gives nothing.

-- Said while you choose between the tutorial, the quick tour and neither
Tour.Welcome = { text = "Oh. You're awake. I'm {guide}. Want me to show you around?" } :: Line
-- When you ask for the tour a second time
Tour.Again = { text = "Again? Fine by me. I was only pretending to read." } :: Line
Tour.Hello = { text = "Hold still. This is AURA." } :: Line
-- After the quick tour
Tour.Quick = { text = "That's the place. The rest is yours to find. Shout if you get lost." } :: Line

-- Your first power, seconds into the tutorial
Tour.Spark = {
	goal = { text = "Press T to power up!", touch = "Tap FORM to power up!", stat = "Form", need = 1, seconds = 12 } :: Goal,
	praise = { text = "There it is! Now hold on to something." } :: Line,
}

-- A first spirit, right after the gym. Skipping gives it too.
Tour.Friend = {
	pet = "mochi",
	line = { text = "Don't look now. A spirit likes you. They help you train!" } :: Line,
}

-- Only the basics: strength, stamina, aura and one fight. Everything else comes
-- later, a little at a time, from Tips.luau and Skills.luau.
Tour.Stops = {
	{
		name = "Iron Gym",
		guide = { -119, 1 },
		spot = { -122, 5 },
		look = { -122, 14 },
		goal = { text = "STRENGTH! Step on a mat and pop 6 bubbles", stat = "Pops", need = 6, zone = "Strength", mat = true, seconds = 30 },
		praise = { text = "Good hands!" },
	},
	{
		name = "Stamina Track",
		guide = { 113, -2 },
		spot = { 103, 6 },
		look = { 103, -20 },
		goal = { text = "STAMINA! Run on the track, and dodge the runners", stat = "Stamina", need = 12, zone = "Stamina", seconds = 20 },
		praise = { text = "Fast! Now the good part." },
	},
	{
		name = "Aura Plaza",
		guide = { 6, 108 },
		spot = { 2, 112 },
		look = { 0, 128 },
		goal = { text = "AURA! Stand still under the Spirit Tree", stat = "Aura", need = 5, zone = "Aura", seconds = 20 },
		praise = { text = "Feel that? It keeps growing wherever you stand still." },
	},
	{
		name = "Brawl Yard",
		guide = { -104, -100 },
		spot = { -110, -104 },
		look = { -110, -140 },
		goal = {
			text = "Now use it! Go in and beat a fighter. Click to fire!",
			touch = "Now use it! Go in and beat a fighter. Hold BLAST!",
			stat = "Knockouts",
			need = 1,
			zone = "Brawl",
			seconds = 40,
		},
		praise = { text = "Ha! They felt that." },
	},
} :: { Stop }

-- When you didn't get it done in time
Tour.Later = { text = "Takes practice. You can come back to this any time." } :: Line

-- After the glimpse of what's to come
Tour.Last = { text = "Start small. Go stand under the Spirit Tree until something happens. You'll know when." } :: Line

-- What to do first on your own, one after another. Each shows how far you've come,
-- so nobody has to wonder when it's done. After these, the story has the goals.
export type Aim = {
	text: string,
	stat: string,
	need: number,
	unit: string,
	zone: string, -- once you're in here, the arrow has done its job
	at: { number }, -- x and z of where the arrow points
	way: string, -- the walk there, from Ways.luau
}
Tour.Aims = {
	{ text = "First goal: stand still under the Spirit Tree", stat = "Aura", need = 50, unit = "AURA", zone = "Aura", at = { 0, 118 }, way = "Plaza" },
	{ text = "Next goal: get strong in the Iron Gym", stat = "Level", need = 3, unit = "LEVEL", zone = "Strength", at = { -112, 0 }, way = "Gym" },
} :: { Aim }

return Tour
