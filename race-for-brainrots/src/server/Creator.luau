--!strict
-- The creator's panel, also in the live game: gives things to players, starts events and writes to
-- everyone. Only the creator's own account can use it. That is checked here for every single thing,
-- whatever a screen says.
local MessagingService = game:GetService("MessagingService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TextService = game:GetService("TextService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Brainrots = require(Shared:WaitForChild("Brainrots"))
local Config = require(Shared:WaitForChild("Config"))
local Economy = require(Shared:WaitForChild("Economy"))
local Items = require(Shared:WaitForChild("Items"))
local Storms = require(Shared:WaitForChild("Storms"))
local Themes = require(Shared:WaitForChild("Themes"))
local Bases = require(script.Parent.Bases)
local Sessions = require(script.Parent.Sessions)
local Weather = require(script.Parent.Weather)

local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local TOPIC = "HussCreator"
local LONGEST = 150 -- letters in a message

local Creator = {}
local creators: { [Player]: boolean } = {}
local lastSaid = -5
local ME = `{game.JobId}/{math.random(1, 2 ^ 31 - 1)}` -- this server, so it knows its own messages

local function isCreator(player: Player): boolean
	if RunService:IsStudio() or table.find(Config.Creators, player.UserId) then
		return true
	end
	if game.CreatorType == Enum.CreatorType.Group then
		local ok, rank = pcall(function()
			return (player :: any):GetRankInGroup(game.CreatorId)
		end)
		return ok and rank == 255 -- the owner of the group
	end
	return (game.CreatorId or 0) > 0 and player.UserId == game.CreatorId
end

function Creator.check(player: Player)
	if isCreator(player) and player.Parent then
		creators[player] = true
		player:SetAttribute("Creator", true) -- only for the badge and the button
	end
end

function Creator.left(player: Player)
	creators[player] = nil
end

local function whole(value: any, most: number): number?
	if type(value) ~= "number" or value ~= value or value < 1 then
		return nil
	end
	return math.floor(math.min(value, most))
end

-- A brainrot by its name, or a random one of a rarity. The limited ones and prizes can't be given away.
local function findKind(words: any): string?
	if type(words) ~= "string" or #words < 3 or #words > 60 then
		return nil
	end
	local want = string.lower(words)
	for rarity, kinds in Brainrots.ByRarity do
		if string.lower(rarity) == want then
			return kinds[math.random(#kinds)].id
		end
	end
	local close: string? = nil
	for _, one in Brainrots.List do
		local name = string.lower(one.name)
		if name == want or one.id == want then
			return one.id
		elseif not close and string.find(name, want, 1, true) then
			close = one.id
		end
	end
	return close
end

-- Does it, and returns what they got in words. Or nothing, and why not.
local NUMBER = "Type a number first, like 10 or 5k"
local GIFTS: { [string]: (Sessions.Session, any) -> (string?, string?) } = {
	-- What you type is what the number on their screen goes up by
	speed = function(session, amount)
		local many = whole(amount, 1e15)
		if not many then
			return nil, NUMBER
		end
		local before = Economy.shown(Sessions.speed(session))
		local function show(level: number): number
			return Economy.shown(Economy.speed(level, session.data.rebirths))
		end
		local low = Economy.levelFor(show(session.data.speed) + many, session.data.speed, Config.MostGiven, show)
		if low == session.data.speed then
			return nil, "They can't get any faster"
		end
		session.data.speed = low
		return `+{Economy.short(math.floor(Economy.shown(Sessions.speed(session))) - math.floor(before))} speed`, nil
	end,
	strength = function(session, amount)
		local many = whole(amount, 1e15)
		if not many then
			return nil, NUMBER
		end
		local before = Economy.might(session.data.strength)
		local level = Economy.levelFor(before + many, session.data.strength, Config.MostGiven, Economy.might)
		if level == session.data.strength then
			return nil, "They can't get any stronger"
		end
		session.data.strength = level
		return `+{Economy.short(Economy.might(level) - before)} strength`, nil
	end,
	money = function(session, amount)
		local many = whole(amount, 1e33)
		if not many then
			return nil, NUMBER
		end
		session.data.money += many -- not earned, so it counts for no leaderboard
		return `${Economy.short(many)}`, nil
	end,
	huss = function(session, amount)
		local many = whole(amount, 20)
		if not many then
			return nil, NUMBER
		end
		many = math.min(many, 20 - session.data.moreHuss)
		if many < 1 then
			return nil, "They already have 20 more husses"
		end
		session.data.moreHuss += many
		return if many == 1 then "1 more huss in the next race" else `{many} more husses in the next race`, nil
	end,
	block = function(session, amount)
		local many = whole(amount, 10)
		if not many then
			return nil, NUMBER
		end
		many = math.min(many, 20 - #session.data.blocks)
		if many < 1 then
			return nil, "They have 20 lucky blocks to open first"
		end
		for _ = 1, many do
			table.insert(session.data.blocks, Themes.at(os.time()).id)
		end
		return if many == 1 then "a lucky block" else `{many} lucky blocks`, nil
	end,
	pack = function(session)
		Sessions.boost(session, Items.Products.pack)
		return "a Huss Pack", nil
	end,
	brainrot = function(session, words)
		local kind = findKind(words)
		if not kind then
			return nil, "There's no brainrot with that name"
		end
		Sessions.give(session, kind)
		Bases.show(session)
		return Brainrots.ById[kind].name, nil
	end,
}

local EVENTS: { [string]: (string) -> () } = {
	storm = function(id)
		if Storms.ById[id] then
			Weather.begin(Storms.ById[id])
		end
	end,
	calm = function(id) -- one of them, or all
		Weather.stop(if id == "" then nil else id)
	end,
	money = function()
		for _, session in Sessions.all do
			session.data.boosts.bat += Items.BoostSeconds
			session.dirty = true
			Sessions.note(session.player, `{Items.BatTimes}x MONEY for {Items.BoostSeconds // 60} minutes!`, "big")
		end
	end,
	rare = function(id)
		if id ~= "Secret" and id ~= "Fantastic" then
			return
		end
		for _, session in Sessions.all do
			session.sure = id
			Sessions.note(session.player, `A {string.upper(id)} will spawn in your next race!`, "big")
		end
	end,
	special = function(id)
		local one = Config.Special.ById[id]
		if not one then
			return
		end
		for _, session in Sessions.all do
			session.special = id
			Sessions.note(session.player, `Your next race is a {one.name}!`, "big")
		end
	end,
	say = function(words)
		Remotes.Note:FireAllClients(words, "creator")
	end,
}

local function run(what: any, id: any)
	if type(what) == "string" and EVENTS[what] and type(id) == "string" then
		EVENTS[what](id)
	end
end

-- Here at once, and then in every other server. Studio and a game that isn't published have no others.
local function everywhere(player: Player, what: string, id: string)
	run(what, id)
	task.spawn(function()
		local ok = pcall(function()
			MessagingService:PublishAsync(TOPIC, { what = what, id = id, from = ME })
		end)
		if RunService:IsStudio() then
			Sessions.note(player, "Studio is only one server. In the real game all servers get it", "info")
		elseif ok then
			Sessions.note(player, "Sent to all servers", "good")
		else
			Sessions.note(player, "Roblox couldn't reach the other servers. Only this one got it", "bad")
		end
	end)
end

local function say(player: Player, words: any)
	if type(words) ~= "string" then
		return
	end
	words = string.gsub(string.gsub(words, "%s+", " "), "^ ", "")
	if #words < 1 then
		return
	end
	if #words > LONGEST or not utf8.len(words) then
		Sessions.note(player, `That's too long. {LONGEST} letters at most`, "bad")
		return
	end
	if os.clock() - lastSaid < 5 then
		Sessions.note(player, "Wait a few seconds first", "bad")
		return
	end
	lastSaid = os.clock()
	-- Everything players read goes through Roblox's filter. Not filtered means not sent.
	local ok, clean = pcall(function()
		return TextService:FilterStringAsync(words, player.UserId):GetNonChatStringForBroadcastAsync()
	end)
	if (not ok or type(clean) ~= "string") and RunService:IsStudio() then
		clean = words -- the filter doesn't always work in Studio, and nobody else is there
	elseif not ok or type(clean) ~= "string" then
		lastSaid = -5
		Sessions.note(player, "Roblox's filter couldn't check the message, so it wasn't sent. Try again", "bad")
		return
	end
	everywhere(player, "say", clean)
end

-- what is give, event or say. info is a table with the rest.
function Creator.act(session: Sessions.Session, what: any, info: any)
	local player = session.player
	if not creators[player] or type(info) ~= "table" then
		return
	end
	if what == "say" then
		say(player, info.words)
	elseif what == "event" then
		if type(info.event) ~= "string" or info.event == "say" or not EVENTS[info.event] or type(info.id) ~= "string" then
			return
		end
		if info.all == true then
			everywhere(player, info.event, info.id)
		else
			run(info.event, info.id)
		end
	elseif what == "give" then
		local gift = type(info.gift) == "string" and GIFTS[info.gift]
		if not gift then
			return
		end
		local count, got: string?, why: string? = 0, nil, "That player isn't here"
		for _, one in table.clone(Sessions.all) do
			if info.to == 0 or one.player.UserId == info.to then
				local words, no = gift(one, info.amount)
				if words then
					one.dirty = true
					count, got = count + 1, words
					Sessions.note(one.player, `The CREATOR gave you {words}!`, "big")
				else
					why = no
				end
			end
		end
		Sessions.note(player, if got then `{got}: {count} player{if count == 1 then "" else "s"}` else why or "That didn't work", if got then "good" else "bad")
	end
end

function Creator.start()
	Players.PlayerRemoving:Connect(Creator.left)
	task.spawn(function()
		for wait = 1, 6 do -- Roblox may not answer the first time
			local ok = pcall(function()
				MessagingService:SubscribeAsync(TOPIC, function(message)
					local data = message.Data
					if type(data) == "table" and data.from ~= ME then
						run(data.what, data.id)
					end
				end)
			end)
			if ok then
				return
			end
			task.wait(wait * 10)
		end
	end)
end

return Creator
