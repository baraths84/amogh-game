--!strict
-- Runs the disasters: picks one, counts down, and changes brainrots in bases and in races.
-- Several can be here at once, each with its own time. Screens read it from attributes on the
-- Workspace: Storms (all that are here, see Storms.read), Storm (the newest of them), StormSoon (the
-- next one), and StormAt (when that starts, or when the last one that's here ends).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Brainrots = require(Shared:WaitForChild("Brainrots"))
local Storms = require(Shared:WaitForChild("Storms"))
local Bases = require(script.Parent.Bases)
local Race = require(script.Parent.Race)
local Sessions = require(script.Parent.Sessions)

local Weather = {}
type Here = { storm: Storms.Storm, ends: number, left: { [Sessions.Session]: number } } -- left: how many in each base still get it
local here: { Here } = {}
local coming: Storms.Storm? = nil
local startsAt, warned = 0, false

local function tell(tone: string, words: string)
	for _, session in Sessions.all do
		Sessions.note(session.player, words, tone)
	end
end

-- What the screens and the races need to know
local function publish()
	local words, last = {}, 0
	table.clear(Race.storms)
	for i, one in here do
		words[i] = string.format("%s=%.2f", one.storm.id, one.ends)
		last = math.max(last, one.ends)
		Race.storms[i] = one.storm.id
	end
	local newest = here[#here]
	Workspace:SetAttribute("StormSoon", if coming and not newest then coming.id else nil)
	Workspace:SetAttribute("StormAt", if newest then last else startsAt)
	Workspace:SetAttribute("Storms", if newest then table.concat(words, ";") else nil)
	Workspace:SetAttribute("Storm", if newest then newest.storm.id else nil)
end

local function plan(now: number)
	startsAt = (now // Storms.Every + 1) * Storms.Every
	coming, warned = Storms.pick(Random.new(startsAt):NextNumber()), false -- the same one on every server
	publish()
end

-- Starts one right now, next to any others. If it's already here it starts over.
function Weather.begin(storm: Storms.Storm)
	for i, one in here do
		if one.storm == storm then
			table.remove(here, i)
			break
		end
	end
	local new: Here = { storm = storm, ends = Workspace:GetServerTimeNow() + Storms.Lasts, left = {} }
	table.insert(here, new)
	publish()
	tell("big", storm.now)
end

-- Ends one of them, or all without an id
function Weather.stop(id: string?)
	for i = #here, 1, -1 do
		if not id or here[i].storm.id == id then
			table.remove(here, i)
		end
	end
	publish()
end

-- One brainrot in this base changes
local function hit(session: Sessions.Session, storm: Storms.Storm)
	local able: { any } = {}
	for _, item in Sessions.bySlot(session) do
		if Storms.turn(item.kind, storm.id) then
			table.insert(able, item)
		end
	end
	if #able == 0 then
		return
	end
	local item = able[math.random(#able)]
	local name = Brainrots.ById[Storms.split(item.kind)].name
	item.kind = Storms.turn(item.kind, storm.id) :: string
	if not Brainrots.ById[item.kind].limited then
		session.data.found[Storms.bare(item.kind)] = true
	end
	session.dirty = true
	Bases.show(session)
	Sessions.note(session.player, `{name} got {string.upper(storm.name)}! {storm.bonus}x money`, "good")
end

function Weather.step(now: number)
	if startsAt == 0 then
		plan(now)
	end
	for i = #here, 1, -1 do
		local one = here[i]
		if now >= one.ends then
			table.remove(here, i)
			publish()
			continue
		end
		for _, session in Sessions.all do
			if not one.left[session] then
				local count = 1
				for _ in Sessions.bySlot(session) do
					count += if math.random() < Storms.InBase then 1 else 0
				end
				one.left[session] = count
			end
			-- Spread over the whole time, and all done before it ends
			if one.left[session] > 0 and math.random() < one.left[session] / math.max(1, one.ends - now - 6) then
				one.left[session] -= 1
				hit(session, one.storm)
			end
		end
	end
	if coming and not warned and now >= startsAt - Storms.Warning and startsAt - now > 5 then
		warned = true
		tell("info", coming.soon)
	end
	if now >= startsAt then
		local storm = coming or Storms.pick(math.random())
		plan(now)
		Weather.begin(storm)
	end
end

function Weather.start()
	plan(Workspace:GetServerTimeNow())
	task.spawn(function()
		while true do
			task.wait(1)
			Weather.step(Workspace:GetServerTimeNow())
		end
	end)
end

return Weather
