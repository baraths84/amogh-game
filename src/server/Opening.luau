--!strict
-- The first thing a new player does: fight the Hush, on a rock high over the
-- islands, with all the power a champion had long ago. A quarter of the way in it's
-- cut short, and the story begins. It pays nothing and can't be lost.
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Combat = require(script.Parent.Combat)
local Flight = require(script.Parent.Flight)
local Live = require(script.Parent.Live)
local Sessions = require(script.Parent.Sessions)

local STAND = 3.3
local SLOTS = 8 -- rocks side by side, so new players don't share one
local HITS = 34 -- blasts it could take, if you got to finish
local LEFT = 0.75 -- how much health the Hush has left at the cut
local LEAST, MOST = 4, 12 -- seconds of fighting before the cut
local CUT_SECONDS = 6 -- the most the cut takes before you're put back anyway

local remote = Sessions.remote("Opening")

type Play = { at: Vector3, me: Combat.Fighter?, foe: Combat.Fighter?, cut: boolean }
local plays: { [Player]: Play } = {}
local seen: { [Player]: boolean } = {}
local nextSlot = 0
local Opening = {}

local function clear(play: Play)
	for _, fighter in { play.me, play.foe } :: { Combat.Fighter } do
		Combat.remove(fighter)
	end
	play.me, play.foe = nil, nil
end

local function finish(player: Player, play: Play)
	if plays[player] ~= play then
		return
	end
	plays[player] = nil
	clear(play)
	local root = Sessions.rootOf(player)
	if root and (play.cut or root.Position.Y > Flight.Start.Position.Y + 40) then
		root.AssemblyLinearVelocity = Vector3.zero;
		(player.Character :: Model):PivotTo(Flight.Start)
	end
end

local function cut(player: Player, play: Play)
	if plays[player] ~= play or play.cut then
		return
	end
	play.cut = true
	for _, fighter in { play.me, play.foe } :: { Combat.Fighter } do
		fighter.frozen = true
	end
	remote:FireClient(player, "Cut")
	task.delay(CUT_SECONDS, function()
		finish(player, play)
	end)
end

local function fight(player: Player, play: Play)
	local character, root = player.Character, Sessions.rootOf(player)
	if not character or not root or play.me then
		return
	end
	local arena, floor = "Opening" .. player.UserId, play.at
	root.AssemblyLinearVelocity = Vector3.zero
	character:PivotTo(CFrame.lookAt(floor + Vector3.new(0, 4, 13), floor + Vector3.new(0, 4, 0)))
	local function over()
		cut(player, play)
	end
	local me = Combat.join(player, arena, 1, false, over)
	if not me then
		return
	end
	me.position = floor + Vector3.new(0, 4, 13)
	me.charge = 60
	play.me = me
	play.foe = Combat.addBot({
		arena = arena,
		team = 2,
		name = "THE HUSH",
		hush = true,
		big = true,
		home = floor + Vector3.new(0, STAND, -11),
		minimum = floor + Vector3.new(-15, STAND, -17),
		maximum = floor + Vector3.new(15, STAND, 6),
		health = me.damage * HITS,
		damage = me.maxHealth * 0.05,
		skill = 0.3,
	}, over)
	task.spawn(function()
		local began = os.clock()
		while plays[player] == play and not play.cut do
			task.wait(0.1)
			local foe, time = play.foe, os.clock() - began
			if time > MOST or (foe and time > LEAST and foe.health < foe.maxHealth * LEFT) then
				over()
			end
		end
	end)
end

-- "Start" asks for a rock, "Ready" means it's drawn, and "End" means the story has begun.
remote.OnServerEvent:Connect(function(player: Player, what: unknown)
	local session, play = Sessions.all[player], plays[player]
	if not session then
		return
	elseif what == "Start" and not play and not seen[player] and session.data.tutorial == 0 and not session.station and not Combat.fighterOf(player) then
		seen[player] = true
		nextSlot = nextSlot % SLOTS + 1
		local new: Play = { at = Config.OpeningRock + Vector3.new((nextSlot - (SLOTS + 1) / 2) * Config.OpeningGap, 0, 0), me = nil, foe = nil, cut = false }
		plays[player] = new
		Live.count(player, "OpeningFight")
		remote:FireClient(player, "Rock", new.at)
		task.delay(MOST + CUT_SECONDS + 8, function() -- whatever happens
			finish(player, new)
		end)
	elseif what == "Ready" and play then
		fight(player, play)
	elseif what == "End" and play then
		finish(player, play)
	end
end)

-- Lets the test menu show it again
function Opening.again(player: Player)
	seen[player] = nil
end

function Opening.forget(player: Player)
	local play = plays[player]
	plays[player], seen[player] = nil, nil
	if play then
		clear(play)
	end
end

return Opening
