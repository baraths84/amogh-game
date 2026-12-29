--!strict
-- Runs the disasters: picks one, counts down, and changes brainrots in bases and in races.
-- Screens read it from attributes on the Workspace: Storm (the one that's here), StormSoon
-- (the next one), and StormAt (when it starts, or when the one that's here ends).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Brainrots = require(Shared:WaitForChild("Brainrots"))
local Storms = require(Shared:WaitForChild("Storms"))
local Bases = require(script.Parent.Bases)
local Race = require(script.Parent.Race)
local Sessions = require(script.Parent.Sessions)

local Weather = {}
local here: Storms.Storm? = nil
local coming: Storms.Storm? = nil
local startsAt, endsAt, warned = 0, 0, false
local left: { [Sessions.Session]: number } = {} -- how many in each base still get it

local function tell(tone: string, words: string)
	for _, session in Sessions.all do
		Sessions.note(session.player, words, tone)
	end
end

local function plan(now: number)
	startsAt = (now // Storms.Every + 1) * Storms.Every
	coming, warned = Storms.pick(Random.new(startsAt):NextNumber()), false -- the same one on every server
	Workspace:SetAttribute("StormSoon", (coming :: Storms.Storm).id)
	Workspace:SetAttribute("StormAt", startsAt)
end

-- Starts one right now
function Weather.begin(storm: Storms.Storm)
	local now = Workspace:GetServerTimeNow()
	here, coming, endsAt = storm, nil, now + Storms.Lasts
	table.clear(left)
	Workspace:SetAttribute("StormSoon", nil)
	Workspace:SetAttribute("StormAt", endsAt)
	Workspace:SetAttribute("Storm", storm.id)
	Race.storm = storm.id
	tell("big", storm.now)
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
		session.data.found[item.kind] = true
	end
	session.dirty = true
	Bases.show(session)
	Sessions.note(session.player, `{name} got {string.upper(storm.name)}! {storm.bonus}x money`, "good")
end

function Weather.step(now: number)
	local storm = here
	if storm then
		if now >= endsAt then
			here = nil
			Race.storm = nil
			Workspace:SetAttribute("Storm", nil)
			plan(now)
			return
		end
		for _, session in Sessions.all do
			if not left[session] then
				local count = 1
				for _ in Sessions.bySlot(session) do
					count += if math.random() < Storms.InBase then 1 else 0
				end
				left[session] = count
			end
			-- Spread over the whole time, and all done before it ends
			if left[session] > 0 and math.random() < left[session] / math.max(1, endsAt - now - 6) then
				left[session] -= 1
				hit(session, storm)
			end
		end
		return
	end
	if startsAt == 0 then
		plan(now)
	end
	if coming and not warned and now >= startsAt - Storms.Warning and startsAt - now > 5 then
		warned = true
		tell("info", coming.soon)
	end
	if now >= startsAt then
		Weather.begin(coming or Storms.pick(math.random()))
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
