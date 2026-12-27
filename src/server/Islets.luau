--!strict
-- What you can do on the small islands: open the treasure chest, fly through
-- the sky rings, pop targets and rest at the quiet shrine. The rings and the
-- targets pay once a day; after that you play for your best score.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Places = require(Shared:WaitForChild("Islets"))
local Stats = require(Shared:WaitForChild("Stats"))
local Combat = require(script.Parent.Combat)
local Rewards = require(script.Parent.Rewards)
local Sessions = require(script.Parent.Sessions)

local CHEST_DISTANCE = 6
local RANGE_DISTANCE = 5
local RANGE_LEAVE = 16 -- stepping this far away ends a round
local SHRINE_DISTANCE = 6
local QUICKEST = 0.12 -- nobody pops two targets faster than this
local DAY = 86400
local GOLD = Color3.fromRGB(255, 214, 120)
local CALM = Color3.fromRGB(176, 226, 214)

local popRemote = Sessions.remote("PopTarget")

type Play = {
	ring: number, -- the last ring you flew through, or 0
	ringStart: number,
	target: number, -- the target that's lit, or 0
	hits: number,
	rangeUntil: number,
	rangeAgain: number,
	lastHit: number,
	shrineSince: number?,
	shrineAgain: number,
	onMat: boolean, -- so a round doesn't start over while you stand there
	bellAgain: { [number]: number },
}
local plays: { [Player]: Play } = {}
local Islets = {}

local function playOf(player: Player, session: Sessions.Session): Play
	local old = plays[player]
	if old then
		return old
	end
	local new: Play = { ring = 0, ringStart = 0, target = 0, hits = 0, rangeUntil = 0, rangeAgain = 0, lastHit = 0, shrineSince = nil, shrineAgain = 0, onMat = false, bellAgain = {} }
	plays[player] = new
	player:SetAttribute("ChestAt", session.data.chestAt)
	return new
end

local function today(): number
	return os.time() // DAY
end

local function near(root: BasePart, place: Vector3, reach: number): boolean
	local gap = root.Position - place
	return math.abs(gap.Y - 3) < 6 and Vector3.new(gap.X, 0, gap.Z).Magnitude < reach
end

local function openChest(player: Player, session: Sessions.Session)
	local now = os.time()
	if now < session.data.chestAt + Config.ChestSeconds then
		return
	end
	session.data.chestAt = now
	player:SetAttribute("ChestAt", now)
	Rewards.give(player, session, { cash = Config.ChestCash }, true)
	Rewards.give(player, session, { keys = 1 }, true)
end

local function stopRings(player: Player, play: Play)
	play.ring = 0
	player:SetAttribute("Ring", nil)
	player:SetAttribute("RingUntil", nil)
end

local function flyRings(player: Player, session: Sessions.Session, play: Play, root: BasePart)
	local now = os.clock()
	if play.ring > 0 and now > play.ringStart + Config.RingSeconds then
		stopRings(player, play)
		Sessions.notify(player, "Out of time! Fly through the first ring to try again.", CALM)
	end
	local reach = Places.RingRadius + 1
	if (root.Position - Places.ring(play.ring + 1)).Magnitude > reach then
		return
	end
	play.ring += 1
	if play.ring == 1 then
		play.ringStart = now
		player:SetAttribute("RingUntil", Workspace:GetServerTimeNow() + Config.RingSeconds)
	end
	player:SetAttribute("Ring", play.ring)
	if play.ring < Places.RingCount then
		return
	end
	stopRings(player, play)
	local data = session.data
	local tenths = math.max(1, math.floor((now - play.ringStart) * 10 + 0.5))
	local record = data.ringsBest == 0 or tenths < data.ringsBest
	if record then
		data.ringsBest = tenths
	end
	Sessions.notify(player, string.format("All %d rings in %.1f seconds!%s", Places.RingCount, tenths / 10, if record then " New best!" else ""), GOLD)
	if data.ringsDay < today() then
		data.ringsDay = today()
		Rewards.give(player, session, { cash = Config.RingCash }, true)
	end
end

local function light(player: Player, play: Play)
	local step = math.random(Places.TargetCount - 1)
	play.target = (play.target + step - 1) % Places.TargetCount + 1 -- never the same one twice
	player:SetAttribute("Target", play.target)
end

local function endRange(player: Player, session: Sessions.Session, play: Play)
	play.target = 0
	play.rangeUntil = 0
	play.rangeAgain = os.clock() + Config.RangeAgain
	player:SetAttribute("Target", nil)
	player:SetAttribute("RangeUntil", nil)
	local data = session.data
	local record = play.hits > data.rangeBest
	if record then
		data.rangeBest = play.hits
	end
	Sessions.notify(player, `{play.hits} targets!{if record then " New best!" else ` Your best is {data.rangeBest}.`}`, GOLD)
	if play.hits >= Config.RangeGoal and data.rangeDay < today() then
		data.rangeDay = today()
		Rewards.give(player, session, { cash = Config.RangeCash }, true)
	end
end

local function startRange(player: Player, play: Play)
	local now = os.clock()
	if play.rangeUntil > 0 or now < play.rangeAgain then
		return
	end
	play.rangeUntil = now + Config.RangeSeconds
	play.hits = 0
	play.lastHit = now
	player:SetAttribute("Hits", 0)
	player:SetAttribute("RangeUntil", Workspace:GetServerTimeNow() + Config.RangeSeconds)
	light(player, play)
end

local function shoot(player: Player, session: Sessions.Session, play: Play, root: BasePart)
	local now = os.clock()
	if play.rangeUntil > 0 then
		if now > play.rangeUntil or not near(root, Places.Range, RANGE_LEAVE) then
			endRange(player, session, play)
		end
	end
	local onMat = near(root, Places.Range, RANGE_DISTANCE)
	if onMat and not play.onMat then
		startRange(player, play)
	end
	play.onMat = onMat
end

popRemote.OnServerEvent:Connect(function(player: Player, number: unknown)
	local play = plays[player]
	local root = Sessions.rootOf(player)
	local now = os.clock()
	if play and play.rangeUntil == 0 and root and near(root, Places.Range, RANGE_LEAVE) and not Combat.fighterOf(player) then
		startRange(player, play) -- tapping any target starts a round
	elseif play and play.target > 0 and number == play.target and now <= play.rangeUntil and now - play.lastHit >= QUICKEST then
		play.lastHit = now
		play.hits += 1
		player:SetAttribute("Hits", play.hits)
		light(player, play)
	end
end)

local function rest(player: Player, session: Sessions.Session, play: Play, root: BasePart)
	local now = os.clock()
	if now < play.shrineAgain or not near(root, Places.Shrine, SHRINE_DISTANCE) then
		play.shrineSince = nil
		return
	end
	local since = play.shrineSince or now
	play.shrineSince = since
	if now - since >= Config.ShrineRest then
		play.shrineSince = nil
		play.shrineAgain = now + Config.ShrineAgain
		session.shrineUntil = now + Config.ShrineSeconds
		player:SetAttribute("ShrineUntil", Workspace:GetServerTimeNow() + Config.ShrineSeconds)
		Sessions.notify(player, `The shrine calms you. {Config.ShrineBoost}x training for {Config.ShrineSeconds} seconds!`, CALM)
	end
end

-- The islands far out: a scroll to find once, a blossom once a day, and a bell
-- that gives you a fresh flight, so you can go from one to the next.
local function explore(player: Player, session: Sessions.Session, play: Play, root: BasePart)
	local data = session.data
	for number, place in Places.Sky do
		local gap = root.Position - place
		if math.abs(gap.Y - 4) > 9 or Vector3.new(gap.X, 0, gap.Z).Magnitude > Places.SkyReach then
			continue
		end
		local key = tostring(number)
		local found = false
		if not data.scrolls[key] then
			data.scrolls[key] = true
			found = true
			local count = 0
			for _ in data.scrolls do
				count += 1
			end
			local cash = Sessions.earnCash(player, Config.ScrollCash)
			Sessions.notify(player, `LOST SCROLL {count}/{#Places.Sky}! +{cash} Ryo`, GOLD)
			if count == #Places.Sky then
				cash = Sessions.earnCash(player, Config.ScrollsCash)
				local keys = Sessions.earnKeys(player, Config.ScrollsKeys)
				Sessions.notify(player, `EVERY SCROLL FOUND! +{cash} Ryo and {keys} keys`, GOLD)
				Rewards.give(player, session, { pet = "aurelia" })
			end
		end
		if (data.blossoms[key] or 0) < today() then
			data.blossoms[key] = today()
			found = true
			local cash = Sessions.earnCash(player, Config.BlossomCash)
			Sessions.notify(player, `Spirit blossom: +{cash} Ryo. It grows back tomorrow`, CALM)
		end
		local now = os.clock()
		if now >= (play.bellAgain[number] or 0) and Stats.flySeconds(data.aura) > 0 then
			play.bellAgain[number] = now + Config.BellAgain
			session.flyReady = 0
			player:SetAttribute("FlyReadyAt", 0)
			if session.flyUntil > 0 then
				local seconds = Stats.flySeconds(data.aura, data.rebirths)
				session.flyUntil = now + seconds
				player:SetAttribute("Flying", Workspace:GetServerTimeNow() + seconds)
			end
			player:SetAttribute("Bell", number)
			player:SetAttribute("BellAt", Workspace:GetServerTimeNow())
		end
		if found then
			Sessions.publish(player)
		end
	end
end

function Islets.forget(player: Player)
	plays[player] = nil
end

function Islets.start()
	task.spawn(function()
		while true do
			task.wait(0.1)
			for player, session in Sessions.all do
				local root = Sessions.rootOf(player)
				if not root or Combat.fighterOf(player) then
					continue
				end
				local play = playOf(player, session)
				if near(root, Places.Chest, CHEST_DISTANCE) then
					openChest(player, session)
				end
				if session.flyUntil > 0 or play.ring > 0 then
					flyRings(player, session, play, root)
				end
				shoot(player, session, play, root)
				rest(player, session, play, root)
				explore(player, session, play, root)
			end
		end
	end)
end

return Islets
