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
local lastSaid = 0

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

-- Does it, and returns what they got in words
local GIFTS: { [string]: (Sessions.Session, any) -> string? } = {
	speed = function(session, amount)
		local many = whole(amount, 500)
		if not many then
			return nil
		end
		session.data.speed = math.max(session.data.speed, math.min(Config.MostGiven, session.data.speed + many))
		return `+{many} speed`
	end,
	strength = function(session, amount)
		local many = whole(amount, 500)
		if not many then
			return nil
		end
		session.data.strength = math.max(session.data.strength, math.min(Config.MostGiven, session.data.strength + many))
		return `+{many} strength`
	end,
	money = function(session, amount)
		local many = whole(amount, 1e33)
		if not many then
			return nil
		end
		session.data.money += many -- not earned, so it counts for no leaderboard
		return `${Economy.short(many)}`
	end,
	huss = function(session, amount)
		local many = whole(amount, 20)
		if not many then
			return nil
		end
		session.data.moreHuss = math.min(20, session.data.moreHuss + many)
		return if many == 1 then "1 more huss in the next race" else `{many} more husses in the next race`
	end,
	block = function(session, amount)
		local many = whole(amount, 10)
		if not many or #session.data.blocks + many > 20 then
			return nil
		end
		for _ = 1, many do
			table.insert(session.data.blocks, Themes.at(os.time()).id)
		end
		return if many == 1 then "a lucky block" else `{many} lucky blocks`
	end,
	pack = function(session)
		Sessions.boost(session, Items.Products.pack)
		return "a Huss Pack"
	end,
	brainrot = function(session, words)
		local kind = findKind(words)
		if not kind then
			return nil
		end
		Sessions.give(session, kind)
		Bases.show(session)
		return Brainrots.ById[kind].name
	end,
}

local EVENTS: { [string]: (string) -> () } = {
	storm = function(id)
		if Storms.ById[id] then
			Weather.begin(Storms.ById[id])
		end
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
	say = function(words)
		Remotes.Note:FireAllClients(words, "creator")
	end,
}

local function run(what: any, id: any)
	if type(what) == "string" and EVENTS[what] and type(id) == "string" then
		EVENTS[what](id)
	end
end

-- In every server, this one too. If Roblox can't reach the others, at least here.
local function everywhere(player: Player, what: string, id: string)
	local ok = pcall(function()
		MessagingService:PublishAsync(TOPIC, { what = what, id = id })
	end)
	if ok then
		Sessions.note(player, "Sent to all servers", "good")
	else
		run(what, id)
		Sessions.note(player, "Only this server got it", "info")
	end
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
	if not ok or type(clean) ~= "string" then
		Sessions.note(player, "Roblox couldn't check the message. Try again", "bad")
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
		local count, got: string? = 0, nil
		for _, one in table.clone(Sessions.all) do
			if info.to == 0 or one.player.UserId == info.to then
				local words = gift(one, info.amount)
				if words then
					one.dirty = true
					count, got = count + 1, words
					Sessions.note(one.player, `The CREATOR gave you {words}!`, "big")
				end
			end
		end
		Sessions.note(player, if got then `{got}: {count} player{if count == 1 then "" else "s"}` else "That didn't work. Check the number or the name", if got then "good" else "bad")
	end
end

function Creator.start()
	Players.PlayerRemoving:Connect(Creator.left)
	task.spawn(function()
		for wait = 1, 6 do -- Roblox may not answer the first time
			local ok = pcall(function()
				MessagingService:SubscribeAsync(TOPIC, function(message)
					local data = message.Data
					if type(data) == "table" then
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
