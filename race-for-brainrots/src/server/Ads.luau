--!strict
-- A short ad they choose to watch, for a Bonk Helmet that lasts five minutes. Roblox shows the ad, and
-- when they've watched all of it, it sends a receipt for the same item that the shop sells (Store.luau).
-- Nothing is handed over here, so nobody can skip the ad.
local AdService = game:GetService("AdService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Items = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Items"))
local Sessions = require(script.Parent.Sessions)

local Ads = {}
local watching: { [Player]: boolean } = {}

function Ads.watch(session: Sessions.Session)
	local player, item = session.player, Items.Products.helm
	if watching[player] or session.race or session.data.boosts.helm > 0 then
		return
	end
	if RunService:IsStudio() then -- there are no ads in Studio
		Sessions.boost(session, item)
		Sessions.note(player, "Studio only: in the real game an ad plays first", "info")
		return
	end
	if item.id == 0 then
		return
	end
	watching[player] = true
	local ok, result = pcall(function()
		return AdService:ShowRewardedVideoAdAsync(player, AdService:CreateAdRewardFromDevProductId(item.id))
	end)
	watching[player] = nil
	if ok and result == Enum.ShowAdResult.ShowInterrupted then
		Sessions.note(player, "Watch the whole ad to get the helmet", "info")
	elseif not ok or result ~= Enum.ShowAdResult.ShowCompleted then
		Sessions.note(player, "No ad right now. Try again later!", "info")
	end
end

return Ads
