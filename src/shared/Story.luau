--!strict
-- The story: the Hush, a silence that drinks aura, broke the world and is waking
-- up again. Each chapter ends by doing something, and then Kairo tells you more.
local Bosses = require(script.Parent.Bosses)
local Stats = require(script.Parent.Stats)

export type Chapter = { title: string, goal: string, cash: number, after: { string } }

local Story = {}

Story.StartLevel = 3 -- he saves the story until you've settled in

-- What Kairo says before the first chapter
Story.Opening = {
	"One more thing. The Hush that broke this world is only sleeping.",
	"Its guards wake first. Train, then help calm one of the island bosses.",
}

Story.Chapters = {
	{
		title = "THE SLEEPING STONE",
		goal = "Help beat an island boss",
		cash = 200,
		after = {
			"You calmed it! Listen... the Spirit Tree is humming.",
			"The Hush stole its four Heartseeds: fire, water, wind and lightning.",
			"Emberjaw, Tidemaw, Galewing and Voltusk carry them. Win them back!",
		},
	},
	{
		title = "THE FIRST HEARTSEED",
		goal = "Win a Heartseed from an element boss",
		cash = 250,
		after = { "A Heartseed! It's still warm. I think it knows you.", "Three more. The tree is counting on us." },
	},
	{
		title = "TWO LIGHTS",
		goal = "Win a second Heartseed",
		cash = 300,
		after = { "Two! I once knew someone who got this far.", "They did it all alone. That was the mistake." },
	},
	{
		title = "THE HUSH LISTENS",
		goal = "Win a third Heartseed",
		cash = 350,
		after = { "Three! Did you hear that? ... Exactly. Nothing at all.", "The Hush knows your name now. One more seed." },
	},
	{
		title = "THE LAST HEARTSEED",
		goal = "Win the fourth Heartseed",
		cash = 400,
		after = {
			"All four! Before you go on, I have to tell you something.",
			"The last champion was me. I faced the Hush alone, and I lost.",
			"It waits at the top of the tower. This time we go together. Press BATTLE!",
		},
	},
	{
		title = "FACE THE HUSH",
		goal = "Press BATTLE and beat the Hush in the tower",
		cash = 1000,
		after = {
			"You did it! The Hush is quiet, and the Spirit Tree is in bloom!",
			"Thank you, champion. I waited a long time to see that.",
			"Wait... an echo, high in the tower. There's always another floor.",
		},
	},
} :: { Chapter }

-- The chapter the Hush is in
Story.Last = #Story.Chapters

-- How many different element bosses you've beaten
function Story.seeds(wins: { [string]: number }): number
	local count = 0
	for _, boss in Bosses.List do
		if boss.element and (wins[boss.element] or 0) > 0 then
			count += 1
		end
	end
	return count
end

-- Has this chapter been done? The last one ends in the tower instead.
function Story.done(number: number, data: Stats.Data): boolean
	if number == 1 then
		return data.guardians > 0
	end
	return number < Story.Last and Story.seeds(data.bossWins) >= number - 1
end

return Story
