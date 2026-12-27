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
	{ text = "Yo, trainee! I'm {guide}, master of aura. Hold still, I'm giving you a spark of mine!" },
} :: { Line }

-- When you ask for the tour a second time
Tour.Again = { text = "Another look around? You got it. Follow me!" } :: Line

-- Your first power, a minute into the game
Tour.Spark = {
	goal = { text = "Press T to power up!", touch = "Tap FORM to power up!", stat = "Form", need = 1, seconds = 20 } :: Goal,
	praise = { text = "THAT'S an aura form! You train faster and hit harder in it. Now let's make you strong." } :: Line,
}

Tour.Stops = {
	{
		name = "Iron Gym",
		walk = { text = "To the Iron Gym. Keep up if you can!" },
		path = { { -48, -2 }, { -90, 0 } },
		lines = {
			{ text = "This is where you train STRENGTH. More strength means your blasts hit harder." },
		},
		goal = { text = "Stop on a mat and pop 8 bubbles", stat = "Pops", need = 8, zone = "Strength", mat = true },
		praise = { text = "Nice! Pop faster to build a combo, up to 3x. Press STOP and follow me." },
	},
	{
		name = "Stamina Track",
		walk = { text = "Next up, the Stamina Track. Hold Shift to sprint!", touch = "Next up, the Stamina Track. Press SPRINT to go faster!" },
		path = { { 84, 2 }, { 86, 4 }, { 88, 6 } },
		lines = {
			{ text = "This is where you train STAMINA. More stamina means you sprint longer and take more hits." },
		},
		goal = { text = "Run on the track and dodge the runners", stat = "Stamina", need = 40, zone = "Stamina" },
		praise = { text = "Good moves! Dodge a few in a row for a combo, up to 3x." },
	},
	{
		name = "Aura Plaza",
		walk = { text = "Now for my favorite part. AURA!" },
		path = { { 86, 4 }, { 84, 2 }, { 46, 2 }, { 6, 42 }, { 2, 46 }, { 2, 90 }, { 8, 102 } },
		lines = {
			{ text = "This is where you train AURA, the power behind everything you do." },
			{ text = "Being near the Spirit Tree wakes up your aura! Now stand still anywhere to meditate and earn more. It's twice as fast here!" },
			{ text = "Climb the stairs to the top of the tree and you earn double for 5 seconds!" },
			{ text = "Aura unlocks powers. At 250 you get a double jump. Just jump again in the air!" },
			{
				text = "Hit 500 aura and you can FLY! Press R to take off. Flights last 5 seconds, and longer as your aura grows.",
				touch = "Hit 500 aura and you can FLY! Tap the FLY button. Flights last 5 seconds, and longer as your aura grows.",
			},
			{ text = "At 1,000 you can teleport to any island. At 1,500, slam down from the sky. At 2,500, leave a clone to fool your rivals!" },
			{ text = "Don't worry, I'll teach you each one when you unlock it. Forgot something? The guide is in here.", point = "Settings" },
		},
		goal = { text = "Stand still in the plaza and earn 10 aura", stat = "Aura", need = 10, zone = "Aura" },
		praise = { text = "Feel that? The more aura you have, the cooler you look." },
	},
	{
		name = "Rebirth Islands",
		walk = { text = "Now look up!" },
		path = { { 22, 104 }, { 24, 106 }, { 34, 124 } },
		lines = {
			{ text = "Those islands give even more aura. Each rebirth unlocks the next one, and a new power like the Aura Dash." },
			{ text = "Tap the REBIRTH tree to see what you need. It grows as you get closer!", point = "Rebirth" },
			{ text = "Spirits are hiding around here too. Find one and it'll follow you and boost your training. See them all here!", point = "Spirits" },
			{ text = "Fill a page of the INDEX in there for a prize. And some Light and Shadow spirits can FUSE into a stronger one!", point = "Spirits" },
		},
	},
	{
		name = "Brawl Yard",
		walk = { text = "You know strength, stamina and aura. Time to use all three!" },
		path = { { 24, 106 }, { 22, 104 }, { 4, 90 }, { 2, 88 }, { -2, 46 }, { -34, -30 }, { -34, -32 }, { -90, -90 }, { -110, -96 } },
		lines = {
			{ text = "This is the Brawl Yard. Beating these fighters trains all three at once!" },
		},
		goal = {
			text = "Go in and beat a fighter. Aim and click to fire!",
			touch = "Go in and beat a fighter. Aim and hold BLAST!",
			stat = "Knockouts",
			need = 1,
			zone = "Brawl",
		},
		praise = {
			text = "Great shot! Press E for a burst when it's full, and F for a shield. Come back out!",
			touch = "Great shot! Press BURST when it's full, and SHIELD to block. Come back out!",
		},
	},
	{
		name = "Start Island",
		walk = { text = "That's the training. Let's head back, I have a gift for you." },
		path = { { -90, -90 }, { -24, -30 }, { 0, -20 } },
		lines = {
			{ text = "Press BATTLE to fight other players for Ryo, the gold coins of the islands. Pick your element in there too!", point = "Battle" },
			{ text = "See another player? Walk up to them and press DUEL. No hard feelings, right?" },
			{ text = "Five bosses take turns waking up, each on its own island, and we all fight them together. The element bosses drop their own spirits!" },
			{ text = "Over that little bridge there's a treasure chest that fills up again and again. And once you can fly, try the sky rings!" },
			{ text = "Want a real test? Climb the Endless Tower. It's under BATTLE too, and nobody has ever reached the top!" },
			{ text = "Going away? Stay on the AFK Island to keep earning. Even with the game closed, your spirit jar fills up." },
			{ text = "The best players get their names on those leaderboards." },
			{ text = "Bring your friends! You train 20% faster for each one playing with you, up to three. Invite them in here.", point = "Settings" },
			{ text = "The SHOP has crates, aura colors and free prizes.", point = "Shop" },
			{ text = "Here's a free code, just for you: TRAINEE", point = "Shop" },
		},
		goal = {
			text = "Open the SHOP, tap FREE PRIZES and enter TRAINEE",
			stat = "TourCode",
			need = 1,
			point = "Shop",
			seconds = 60,
		},
		praise = { text = "Spin the free wheel and light a lantern in REWARDS every day, and come see me for new missions. Now go light up the sky, trainee!" },
	},
} :: { Stop }

return Tour
