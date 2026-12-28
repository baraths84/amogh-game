--!strict
-- Loads and saves progress with DataStoreService. A save belongs to one server
-- at a time, so joining a new server can't bring back an older save.
local DataStoreService = game:GetService("DataStoreService")
local RunService = game:GetService("RunService")

local Data = require(script.Parent.Data)

local NAME = "RaceForBrainrots1" -- changing this starts everybody from zero
local LOCK_SECONDS = 300 -- a crashed server's claim runs out after this
local TRIES = 5

local Saves = {}

local store: DataStore? = nil
local ok = pcall(function()
	store = DataStoreService:GetDataStore(NAME)
end)
Saves.working = ok and store ~= nil

local function key(userId: number): string
	return `player_{userId}`
end

-- The save, or nil if Roblox is having trouble or another server still has it
function Saves.load(userId: number): Data.Save?
	local from = store
	if not from then
		return if RunService:IsStudio() then Data.new() else nil
	end
	for try = 1, TRIES do
		local result: any = nil
		local busy = false
		local fine, problem = pcall(function()
			from:UpdateAsync(key(userId), function(raw: any)
				local old = if type(raw) == "table" then raw else {}
				local lock = old.lock
				busy = false
				if type(lock) == "table" and lock.job ~= game.JobId and os.time() - (tonumber(lock.at) or 0) < LOCK_SECONDS then
					busy = true
					return nil
				end
				result = { data = old.data, lock = { job = game.JobId, at = os.time() } }
				return result
			end)
		end)
		if fine and not busy and result then
			return Data.clean(result.data)
		end
		if not fine and RunService:IsStudio() then
			warn(`Saving is off in Studio, so this session starts from zero. ({problem})`)
			Saves.working = false
			return Data.new()
		end
		task.wait(try * 2)
	end
	return nil
end

-- leaving gives the save up, so the next server can have it
function Saves.save(userId: number, data: Data.Save, leaving: boolean): boolean
	local to = store
	if not to or not Saves.working then
		return false
	end
	data.seen = os.time()
	for try = 1, if leaving then TRIES else 2 do
		local kept = true
		local fine = pcall(function()
			to:UpdateAsync(key(userId), function(raw: any)
				local lock = if type(raw) == "table" then raw.lock else nil
				kept = type(lock) == "table" and lock.job == game.JobId
				if not kept then
					return nil -- another server has it now
				end
				return { data = data, lock = if leaving then nil else { job = game.JobId, at = os.time() } }
			end)
		end)
		if fine then
			return kept
		end
		task.wait(try)
	end
	return false
end

return Saves
