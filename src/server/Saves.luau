--!strict
-- Loads and saves player progress.
local DataStoreService = game:GetService("DataStoreService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local SaveCodec = require(script.Parent.SaveCodec)
local Stats = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Stats"))

local JOB = if game.JobId ~= "" then game.JobId else "studio"
local LOAD_ATTEMPTS = if RunService:IsStudio() then 1 else 5
local RETRY_SECONDS = 3

-- An unpublished place has no data stores at all.
local store: DataStore? = nil
if game.PlaceId ~= 0 then
	local ok, result = pcall(function()
		return DataStoreService:GetDataStore("PlayerSaves_v1")
	end)
	if ok then
		store = result
	else
		warn("Saving is off:", result)
	end
end

local Saves = {}

local function keyFor(userId: number): string
	return "player_" .. userId
end

-- Returns the player's data and whether it is safe to save over it later.
-- If loading fails we return fresh data that is never saved, so a Roblox
-- outage can't wipe anyone's real progress.
function Saves.load(userId: number): (Stats.Data, boolean)
	local current = store
	if not current then
		return Stats.new(), false
	end
	for attempt = 1, LOAD_ATTEMPTS do
		local force = attempt == LOAD_ATTEMPTS
		local claimed: SaveCodec.Save? = nil
		local ok, err = pcall(function()
			current:UpdateAsync(keyFor(userId), function(raw)
				claimed = SaveCodec.claim(raw, JOB, os.time(), force)
				return claimed :: any
			end)
		end)
		if ok and claimed then
			return (claimed :: SaveCodec.Save).data, true
		end
		if not ok then
			warn("Could not load save:", err)
		end
		if attempt < LOAD_ATTEMPTS then
			task.wait(RETRY_SECONDS)
		end
	end
	return Stats.new(), false
end

-- True only if the progress was really written. If another server owns the save
-- now, nothing is written and trying again wouldn't help.
function Saves.save(userId: number, data: Stats.Data, release: boolean): boolean
	local current = store
	if not current then
		return false
	end
	for attempt = 1, 3 do
		local written = false
		local ok, err = pcall(function()
			current:UpdateAsync(keyFor(userId), function(raw)
				local save = SaveCodec.write(raw, data, JOB, os.time(), release)
				written = save ~= nil
				return save :: any
			end)
		end)
		if ok then
			return written
		end
		warn("Could not write save:", err)
		if attempt < 3 then
			task.wait(RETRY_SECONDS)
		end
	end
	return false
end

return Saves
