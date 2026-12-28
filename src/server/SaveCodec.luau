--!strict
-- Decides what gets written to a player's save, including which server owns it.
-- The lock stops an old server overwriting newer progress after a quick rejoin.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Stats = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Stats"))

local LOCK_EXPIRY = 300

export type Lock = { job: string, at: number }
export type Save = { data: Stats.Data, lock: Lock? }

local SaveCodec = {}

local function clean(value: any): number
	if type(value) ~= "number" or value ~= value or value < 0 or value == math.huge then
		return 0
	end
	return value
end

local function flags(raw: any): { [string]: boolean }
	local result = {}
	if type(raw) == "table" then
		for key, value in raw do
			if type(key) == "string" and value == true then
				result[key] = true
			end
		end
	end
	return result
end

local function numbers(raw: any): { [string]: number }
	local result = {}
	if type(raw) == "table" then
		for key, value in raw do
			if type(key) == "string" then
				result[key] = clean(value)
			end
		end
	end
	return result
end

function SaveCodec.sanitize(raw: any): Stats.Data
	local source = if type(raw) == "table" then raw else {}
	local data = Stats.new()
	for key, default in data :: any do
		if type(default) == "number" then
			(data :: any)[key] = clean(source[key])
		elseif type(default) == "string" and type(source[key]) == "string" then
			(data :: any)[key] = source[key]
		end
	end
	data.rebirths = math.floor(data.rebirths)
	data.top = math.max(math.floor(data.top), data.rebirths) -- saves from before Ultimate Rebirths don't have one
	data.ultimates = math.floor(data.ultimates)
	data.owned = flags(source.owned)
	data.codes = flags(source.codes)
	data.petXp = numbers(source.petXp)
	data.found = flags(source.found)
	data.radiant = flags(source.radiant)
	data.prizes = flags(source.prizes)
	data.spares = numbers(source.spares)
	data.meters = numbers(source.meters)
	data.tips = flags(source.tips)
	data.scrolls = flags(source.scrolls)
	data.blossoms = numbers(source.blossoms)
	data.trialBest = numbers(source.trialBest)
	data.underChests = numbers(source.underChests)
	data.trialDay = numbers(source.trialDay)
	data.echoes = numbers(source.echoes)
	data.letters = numbers(source.letters)
	data.bossWins = numbers(source.bossWins)
	data.receipts = numbers(source.receipts)
	if type(source.receipts) == "table" then
		for _, id in source.receipts do -- older saves kept a plain list
			if type(id) == "string" then
				data.receipts[id] = os.time()
			end
		end
	end
	return data
end

-- Returns the save to write, or nil if another live server still owns it.
function SaveCodec.claim(raw: any, job: string, now: number, force: boolean): Save?
	local save = if type(raw) == "table" then raw else {}
	local lock = save.lock
	if not force and lock and lock.job ~= job and now - lock.at < LOCK_EXPIRY then
		return nil
	end
	return { data = SaveCodec.sanitize(save.data), lock = { job = job, at = now } }
end

-- Returns the save to write, or nil if this server no longer owns it.
function SaveCodec.write(raw: any, data: Stats.Data, job: string, now: number, release: boolean): Save?
	local lock = if type(raw) == "table" then raw.lock else nil
	if not lock or lock.job ~= job then
		return nil
	end
	return {
		data = SaveCodec.sanitize(data),
		lock = if release then nil else { job = job, at = now },
	}
end

return SaveCodec
