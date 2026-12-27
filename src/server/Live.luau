--!strict
-- Two things that only work in the published game: counting what players do, for
-- the Analytics pages of the Creator Dashboard, and numbers that can be changed
-- there without a new file (Configs). LAUNCH.md lists both.
local AnalyticsService = game:GetService("AnalyticsService")
local ConfigService = game:GetService("ConfigService")
local RunService = game:GetService("RunService")

local LEAST, MOST = 0.25, 10 -- so a typing mistake can't ruin the game

local Live = {}
local snapshot: ConfigSnapshot? = nil

-- These never stop the game if Roblox is having trouble.
function Live.count(player: Player, event: string, value: number?)
	if not RunService:IsStudio() then
		pcall(function()
			AnalyticsService:LogCustomEvent(player, event, value or 1)
		end)
	end
end

-- The first steps every new player takes, so you can see where people leave
function Live.step(player: Player, number: number, name: string)
	if not RunService:IsStudio() then
		pcall(function()
			AnalyticsService:LogOnboardingFunnelStepEvent(player, number, name)
		end)
	end
end

function Live.earned(player: Player, currency: string, amount: number, total: number)
	if amount > 0 and not RunService:IsStudio() then
		pcall(function()
			AnalyticsService:LogEconomyEvent(player, Enum.AnalyticsEconomyFlowType.Source, currency, amount, total, Enum.AnalyticsEconomyTransactionType.Gameplay.Name)
		end)
	end
end

-- AuraTimes, StrengthTimes, StaminaTimes or RyoTimes from Configs. 1 if it isn't set.
function Live.times(key: string): number
	local now = snapshot
	if not now then
		return 1
	end
	local ok, value = pcall(function()
		return now:GetValue(key)
	end)
	return if ok and type(value) == "number" and value == value then math.clamp(value, LEAST, MOST) else 1
end

function Live.start()
	task.spawn(function()
		local ok, found = pcall(function()
			return ConfigService:GetConfigAsync()
		end)
		snapshot = if ok then found else nil
		while snapshot do
			task.wait(120)
			pcall(function()
				(snapshot :: ConfigSnapshot):Refresh()
			end)
		end
	end)
end

return Live
