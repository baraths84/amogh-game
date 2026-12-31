--!strict
-- The wheel next to the shops, and the lucky blocks. One free spin a day, and more for Robux. The server picks the
-- prize with the odds everyone can read, before the wheel starts to turn.
local PolicyService = game:GetService("PolicyService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Brainrots = require(Shared:WaitForChild("Brainrots"))
local Days = require(Shared:WaitForChild("Days"))
local Spins = require(Shared:WaitForChild("Spins"))
local Eggs = require(Shared:WaitForChild("Eggs"))
local Themes = require(Shared:WaitForChild("Themes"))
local Bases = require(script.Parent.Bases)
local Prizes = require(script.Parent.Prizes)
local Sessions = require(script.Parent.Sessions)

local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local TURNING = 5 -- seconds until the wheel stands still

local Wheel = {}
Wheel.save = nil :: ((Sessions.Session) -> ())?
local random = Random.new()
local busy: { [Player]: number } = {}

-- Some countries don't allow paid random items. When Roblox can't tell, they can't buy either.
function Wheel.check(session: Sessions.Session)
	local ok, rules = pcall(function()
		return PolicyService:GetPolicyInfoForPlayerAsync(session.player)
	end)
	session.maySpin = ok and type(rules) == "table" and rules.ArePaidRandomItemsRestricted == false
	session.dirty = true
end

-- Uses the free spin, or one they paid for. False if they have neither, or can't right now.
function Wheel.spin(session: Sessions.Session): boolean
	local data, now = session.data, os.clock()
	if session.race or (busy[session.player] or 0) > now then
		return false
	end
	local today = Days.today(os.time())
	if today > data.wheelDay then
		data.wheelDay = today
	elseif data.spins > 0 then
		data.spins -= 1
	else
		return false
	end
	busy[session.player] = now + TURNING
	local share = random:NextNumber()
	local prize = Spins.List[Spins.at(share)]
	-- It's theirs right away, so leaving in the middle loses nothing. The news waits for the wheel.
	local won = table.clone(prize)
	if won.kind then
		won.kind = Themes.wheelKind(Themes.at(os.time()))
		won.name = Brainrots.ById[won.kind :: string].name
	end
	local name = Prizes.give(session, won :: any)
	session.dirty = true
	if Wheel.save then
		task.spawn(Wheel.save, session)
	end
	Remotes.Race:FireClient(session.player, "wheel", share)
	task.delay(TURNING - 0.6, function()
		if Sessions.all[session.player] == session then
			Sessions.note(session.player, `You won {name}!`, "big")
		end
	end)
	return true
end

-- The server owns the queue. A bulk request never consumes new receipts
-- that came in after the player saw the button.
function Wheel.open(session: Sessions.Session, all: any, expected: any)
	local queue = session.data.blocks
	if session.race or #queue == 0 then return end
	local count = 1
	if all == true then
		if type(expected) ~= "number" or expected % 1 ~= 0 or expected < 2 or expected > #queue then return end
		count = expected
	end
	local results: {string} = {}
	for i = 1,count do
		local id = queue[i]
		if id == "jingle" then
			table.insert(results, Eggs.open(random:NextNumber()))
		else
			local theme = Themes.ById[id]
			if not theme then return end
			table.insert(results, Themes.kind(theme, Themes.open(theme, random:NextNumber())))
		end
	end
	local rest = {}
	for i = count+1,#queue do table.insert(rest,queue[i]) end
	session.data.blocks = rest
	for _, kind in results do Sessions.give(session,kind) end
	session.dirty = true
	Bases.show(session)
	if #results == 1 then
		Remotes.Race:FireClient(session.player,"hatched",results[1],Sessions.earns(session,results[1],1))
	else
		Remotes.Race:FireClient(session.player,"batchOpened",results)
	end
	if Wheel.save then task.spawn(Wheel.save,session) end
end

function Wheel.left(player: Player)
	busy[player] = nil
end

return Wheel
