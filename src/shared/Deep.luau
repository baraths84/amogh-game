--!strict
-- The story of the Under. When the Hush broke the world, half of it fell, and
-- five friends went down after it. Four of them lit the lanterns and stayed.
-- The fifth, Suri, shut the Last Gate from the inside. She was Kairo's partner.
-- Places match scripts/under_lands.py.
export type Echo = {
	id: string,
	name: string,
	who: string,
	trial: string, -- in src/shared/Trials.luau
	land: string,
	at: Vector3, -- where they stand
	center: Vector3,
	size: Vector3, -- of the zone around their land
	meet: { string },
	free: { string }, -- once you've helped them
	later: { string }, -- when you come back
	color: Color3,
}
export type Memory = { at: Vector3, text: string }
export type Chapter = { title: string, goal: string, cash: number, after: { string } }

local X = 3000
local function v(x: number, y: number, z: number): Vector3
	return Vector3.new(X + x, y, z)
end
local rgb = Color3.fromRGB

local Deep = {}

Deep.Echoes = {
	{
		id = "mira", name = "Mira", who = "the bell keeper", trial = "toll", land = "THE DROWNED VILLAGE",
		at = v(-152, 1.4, 58), center = v(-174, 12, 66), size = Vector3.new(66, 34, 66),
		meet = { "Oh! A visitor. Nobody comes by anymore.", "I kept the hours for this village. When it fell, I kept counting.", "Now their evening lanterns are drifting off. Tap them, quick, and everyone's name comes home!" },
		free = { "That's all of them. The whole evening, safe at home.", "I remember everybody's name now. Thank you.", "Kairo used to dance under those. Badly. Tell him I said so." },
		later = { "It's seven o'clock. It's always seven o'clock down here.", "More lanterns got loose. Would you catch them with me?" },
		color = rgb(255, 206, 140),
	},
	{
		id = "taro", name = "Taro", who = "the map maker", trial = "climb", land = "THE ISLE UPSIDE DOWN",
		at = v(158, 1.4, 54), center = v(174, 46, 66), size = Vector3.new(70, 116, 70),
		meet = { "Careful where you look. Up is down over there.", "I've drawn every inch of the Under except one. The top of that.", "Climb the falling street and tell me what you can see!" },
		free = { "You can see all four rivers from up there? Truly?", "Then it's finished. A hundred years, and my map is finished!", "There's a gate at the middle of it. Suri asked me never to draw that." },
		later = { "I'm starting a new map. This time with you on it.", "The view gets better every time, doesn't it?" },
		color = rgb(126, 236, 180),
	},
	{
		id = "oren", name = "Oren", who = "the swordsman", trial = "shades", land = "THE SILENT DOJO",
		at = v(-134, 1.4, -112), center = v(-152, 16, -136), size = Vector3.new(66, 44, 66),
		meet = { "Hm. You walk like Kairo. Too loud.", "Three of my students still train here. They've forgotten they lost.", "Beat them properly. They'd want that. Then they can rest." },
		free = { "Good form. They bowed to you. Did you see?", "I told the others we'd win. I've been sorry a long time.", "Suri was the best of us. Remember that, when you reach the gate." },
		later = { "Again? Good. Feet wider this time.", "A quiet dojo is a sad thing. Make some noise." },
		color = rgb(255, 150, 130),
	},
	{
		id = "ines", name = "Ines", who = "the diver", trial = "lights", land = "THE LONG BONES",
		at = v(128, 1.4, -112), center = v(146, 14, -134), size = Vector3.new(74, 40, 74),
		meet = { "Shh! You'll scare them. The lights, I mean.", "Every light down here is a bit of somebody's aura. The Hush spilled them.", "They're quick. Catch ten, and I can send them home." },
		free = { "Look at them go! Straight up, like bubbles.", "This old dragon carried people to safety till it couldn't. It would've liked you.", "One light never goes up. It just waits by the gate. I think it's hers." },
		later = { "More lights came in with the tide. Want to help?", "Pat the dragon on your way out. Everyone does." },
		color = rgb(150, 200, 255),
	},
} :: { Echo }

-- Suri's letters. She wrote them to Kairo, and never sent them.
Deep.Memories = {
	{ at = v(9, 1.6, 119), text = "Day 1. We fell for a whole minute. Kairo laughed the entire way. I'm writing it down so he can't deny it." },
	{ at = v(-187, 1.6, 74), text = "Day 9. Mira rings the bells so nobody gets lost. I like the third one best. It's a little flat, like Kairo's singing." },
	{ at = v(174, 60.6, 60), text = "Day 20. Taro says this is the highest place in the Under. I came up to look for the sky. It isn't there. I'll keep looking." },
	{ at = v(-166, 2.4, -145), text = "Day 41. Oren says the Hush can't be beaten, only held shut. Somebody has to do the holding. He looked at his hands when he said it." },
	{ at = v(160, 1.6, -152), text = "Day 60. The dragon died today. We all sat with it. I've never heard anything as loud as how quiet it got." },
	{ at = v(0, 1.8, -83), text = "Day 77. Kairo is hurt. I'm sending him home with the last of my light. He'll be so angry with me. Good. Angry people live." },
	{ at = v(80, 3.6, -84), text = "Day 78. Four lanterns, four friends. While they burn, the gate stays shut. I'll be on the other side, so it's really shut." },
	{ at = v(9, 1.8, -26), text = "Day 79. If somebody finds this: my name is Suri. I might forget it in there. Please say it to me." },
} :: { Memory }
Deep.MemoryReach = 6
Deep.MemoryCash = 200
Deep.Enough = 5 -- letters before the gate makes sense

Deep.Arrival = { "Can you hear me? I sewed a charm in your sleeve.", "This is the half of the world that fell. Nobody up there talks about it.", "Four friends of mine stayed behind down there. Look for the tall lights. Please find them." }

Deep.Chapters = {
	{
		title = "THE HALF THAT FELL", goal = "Go to a tall light and free the echo there", cash = 400,
		after = { "You found one? After all this time...", "There were five of us. Four stayed to keep the lanterns lit. I'm the one who got out.", "Find the others. I'll be right here. I'm not crying, it's the wind." },
	},
	{
		title = "FOUR LAST LIGHTS", goal = "Free all four echoes", cash = 1000,
		after = { "All four! Look around you. The rivers are shining again.", "But they won't tell you about the fifth, will they? They're being kind to me.", "She left letters. Read them. You ought to know before you go near that gate." },
	},
	{
		title = "THE FIFTH NAME", goal = "Find Suri's letters", cash = 1000,
		after = { "Suri. Her name is Suri. She was my partner.", "She sent me home and shut the gate behind her. I never got to argue.", "The Hollow isn't a monster. It's her, holding the door. She's just forgotten who she is." },
	},
	{
		title = "THE LAST GATE", goal = "Light the four lanterns and face the Hollow", cash = 2500,
		after = { "You said her name. She stopped. I felt it from up here!", "The Hush is gone, so she can let go of the door. But where should she go?", "I'm not going to choose for her, and I can't choose for me. Will you ask her?" },
	},
	{
		title = "SURI", goal = "Talk to Suri at the Last Gate", cash = 3000,
		after = {},
	},
	{
		title = "THE LAST ECHO", goal = "Something woke up at the Last Gate. Finish it", cash = 10000,
		after = {},
	},
} :: { Chapter }

-- Both endings are happy ones.
Deep.Endings = {
	home = {
		name = "COME HOME", about = "Suri goes back up to live by Kairo's camp.", style = "homeward",
		lines = { "Home? Is the big tree still there? Is he still terrible at singing?", "Then yes. Yes. Take me home." },
		kairo = { "Suri?", "...You're late.", "Thank you. I don't have a good joke for this one. Just thank you." },
	},
	light = {
		name = "LIGHT THE UNDER", about = "Suri stays, and lights the way for everyone who falls.", style = "lastlight",
		lines = { "People still fall, you know. Someone should be here with a lamp.", "Not to hold a door this time. To open it. Tell him to visit." },
		kairo = { "She's staying? Of course she is. Stubborn.", "Then I'll visit. Every week. I'll bring terrible songs.", "Thank you. I got to say goodbye properly this time." },
	},
} :: { [string]: { name: string, about: string, style: string, lines: { string }, kairo: { string } } }

-- What Kairo says once Suri is free, before the last fight
Deep.Stirring = { "Wait. Did the water just stop moving?", "The Hush is gone. But it was down there a hundred years. A place that empty keeps an echo.", "It's waking up under the gate, and it knows your name. Finish this. I'm with you." }

-- The Echo of the Hush, as it gets weaker
Deep.LastWords = {
	[1] = "I REMEMBER YOU.",
	[2] = "Everyone you free will be forgotten again.",
	[3] = "I am what is left when the last voice stops.",
	[4] = "Then... be... quiet...",
}
-- And who answers it, right before the end
Deep.Together = { mira = "Not this time.", taro = "We're all still here!", oren = "Stand up, champion.", ines = "Everybody, SING!" } :: { [string]: string }

Deep.SuriAt = v(0, 1.4, -24)
Deep.SuriHome = Vector3.new(-17, 0.6, -28) -- beside Kairo's camp

-- What the Hollow says as it starts to remember
Deep.Phases = {
	[2] = "Who... keeps... the door...?",
	[3] = "That song. Somebody sang that song. Badly.",
}

Deep.Lesson = 0.05 -- each friend you free makes all training 5% better, forever

function Deep.find(id: string): Echo?
	for _, echo in Deep.Echoes do
		if echo.id == id then
			return echo
		end
	end
	return nil
end

-- How many you have right now in a list like { mira = 1 }. The Unwriter can make
-- someone forget again, which leaves them in the list as 0.
function Deep.count(list: { [string]: number }): number
	local count = 0
	for _, have in list do
		count += if have > 0 then 1 else 0
	end
	return count
end

-- How many you've ever had. What they taught you is never lost.
function Deep.ever(list: { [string]: number }): number
	local count = 0
	for _ in list do
		count += 1
	end
	return count
end

-- Has this chapter been done? The last three end with the Hollow, a choice, and the Echo.
function Deep.done(number: number, echoes: number, letters: number): boolean
	return if number == 1 then echoes >= 1 elseif number == 2 then echoes >= #Deep.Echoes elseif number == 3 then letters >= Deep.Enough else false
end

return Deep
