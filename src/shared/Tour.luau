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

Tour.Hello = {
	{ text = "Oh. You're awake. I'm {guide}. Hold still, I'm going to lend you a little of my aura." },
} :: { Line }

-- When you ask for the tour a second time
Tour.Again = { text = "Again? Fine by me. I was only pretending to read." } :: Line

-- Your first power, a minute into the game
Tour.Spark = {
	goal = { text = "Press T to power up!", touch = "Tap FORM to power up!", stat = "Form", need = 1, seconds = 20 } :: Goal,
	praise = { text = "See? That's an aura form. You train faster in it, and you hit harder. Now, let's get you some actual muscle." } :: Line,
}

Tour.Stops = {
	{
		name = "Iron Gym",
		walk = { text = "Iron Gym first. Try to keep up." },
		path = { { -48, -2 }, { -90, 0 } },
		lines = {
			{ text = "You build STRENGTH in here. The stronger you are, the harder your blasts land." },
		},
		goal = { text = "Stop on a mat and pop 8 bubbles", stat = "Pops", need = 8, zone = "Strength", mat = true },
		praise = { text = "Good hands. Keep a combo going and it pays up to 3x. Press STOP, we're moving on." },
	},
	{
		name = "Stamina Track",
		walk = { text = "Now the track. Hold Shift to sprint.", touch = "Now the track. Press SPRINT if you want to beat me there." },
		path = { { 84, 2 }, { 86, 4 }, { 88, 6 } },
		lines = {
			{ text = "This is for STAMINA. It lets you sprint longer and take more hits. Watch the other runners, they don't like sharing the road." },
		},
		goal = { text = "Run on the track and dodge the runners", stat = "Stamina", need = 40, zone = "Stamina" },
		praise = { text = "Smooth. Later on they'll start going for you. When one pulls their arms back, step aside, and it counts double." },
	},
	{
		name = "Aura Plaza",
		walk = { text = "Now the good part. Follow me." },
		path = { { 86, 4 }, { 84, 2 }, { 46, 2 }, { 6, 42 }, { 2, 46 }, { 2, 90 }, { 8, 102 } },
		lines = {
			{ text = "This is where AURA comes from. It's the whole reason anybody climbs up here." },
			{ text = "The Spirit Tree just woke yours up. From now on, stand still anywhere and it grows. Here it grows twice as fast." },
			{ text = "There are stairs up the tree. Get to the top and everything pays double for 5 seconds. Nice view, too." },
			{ text = "Aura gives you powers. The first is at 250: jump, then jump again in the air." },
			{
				text = "At 500 you can FLY. Press R. You get 5 seconds at first, and longer as your aura grows, so aim for something soft.",
				touch = "At 500 you can FLY. Tap the FLY button. You get 5 seconds at first, and longer as your aura grows, so aim for something soft.",
			},
			{ text = "At 1,000 you can teleport. At 1,500 you can slam into the ground from the sky. At 2,500 you leave a copy of yourself behind. That one's good for pranks." },
			{ text = "I'll show you each one when you get there. If you forget, it's all written down in here.", point = "Settings" },
		},
		goal = { text = "Stand still in the plaza and earn 10 aura", stat = "Aura", need = 10, zone = "Aura" },
		praise = { text = "Feel that? It gets louder. Not in a bad way." },
	},
	{
		name = "Rebirth Islands",
		walk = { text = "Come here a second. Look up." },
		path = { { 22, 104 }, { 24, 106 }, { 34, 124 } },
		lines = {
			{ text = "Bare rock, right? Every time you're reborn, one of those gets built, with something new to do on it." },
			{ text = "That little tree on your screen is yours. When it's full grown, tap it to be REBORN. You start your training over, but you come back faster.", point = "Rebirth" },
			{ text = "There are spirits hiding on these islands. If one likes you, it follows you around and helps you train. Yours live in here.", point = "Spirits" },
			{ text = "Fill a page of the INDEX and there's a prize. And some Light and Shadow spirits can FUSE. Nobody knows why. It's very cute.", point = "Spirits" },
		},
	},
	{
		name = "Brawl Yard",
		walk = { text = "So. Strength, stamina, aura. Let's see all three at once." },
		path = { { 24, 106 }, { 22, 104 }, { 4, 90 }, { 2, 88 }, { -2, 46 }, { -34, -30 }, { -34, -32 }, { -90, -90 }, { -110, -96 } },
		lines = {
			{ text = "The Brawl Yard. Win a fight in here and all three go up." },
		},
		goal = {
			text = "Go in and beat a fighter. Aim and click to fire!",
			touch = "Go in and beat a fighter. Aim and hold BLAST!",
			stat = "Knockouts",
			need = 1,
			zone = "Brawl",
		},
		praise = {
			text = "Ha! They felt that. E is your burst, once it's full. F is your shield. Come on out.",
			touch = "Ha! They felt that. BURST is your big one, once it's full. SHIELD blocks. Come on out.",
		},
	},
	{
		name = "Start Island",
		walk = { text = "That's everything I know. Almost. Let's go back, I left something on the fire." },
		path = { { -90, -90 }, { -24, -30 }, { 0, -20 } },
		lines = {
			{ text = "BATTLE is where you fight other players for Ryo. That's money. Pick your element in there too.", point = "Battle" },
			{ text = "Or walk up to someone and press DUEL. Be nice about it." },
			{ text = "Every so often a boss wakes up. Everyone goes. You want to be there, they drop spirits you can't find anywhere else." },
			{ text = "There's a chest over that little bridge. I don't know who keeps filling it. When you can fly, follow the gold rings." },
			{ text = "And see that tower? It's under BATTLE too. I've never seen the top. Well. Once." },
			{ text = "If you need to go, leave yourself on the AFK Island and you'll keep earning. Close the game and your spirit jar still fills." },
			{ text = "Training alone is slow. You're 20% faster for each friend here, up to three. You can invite them in here.", point = "Settings" },
			{ text = "The SHOP has crates, aura colors, and a drawer of free things nobody opens.", point = "Shop" },
			{ text = "So open it. The code is TRAINEE. I wasn't very creative.", point = "Shop" },
		},
		goal = {
			text = "Open the SHOP, tap FREE PRIZES and enter TRAINEE",
			stat = "TourCode",
			need = 1,
			point = "Shop",
			seconds = 60,
		},
		praise = { text = "There's a free spin and a new lantern in REWARDS every day, and I always have missions. My camp's by the big sword. It's temporary." },
	},
} :: { Stop }

return Tour
