--!strict
-- The button for a helmet in return for an ad. It says what they do and what they get, and it's only
-- there when Roblox has an ad for this player. Nobody ever has to press it.
local AdService = game:GetService("AdService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Items = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Items"))
local Hud = require(script.Parent.Hud)
local Runner = require(script.Parent.Runner)
local State = require(script.Parent.State)
local Ui = require(script.Parent.Ui)

local Ask = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Ask") :: RemoteEvent
local FIRST_RACES = 3 -- new players learn the game first
local AGAIN = 120 -- seconds until Roblox is asked again

local AdView = {}

function AdView.start()
	local item = Items.Products.helm
	local studio = RunService:IsStudio()
	if item.id == 0 and not studio then
		return
	end
	local button = Ui.button("WatchAd", "", UDim2.fromOffset(14, 134), UDim2.fromOffset(236, 62), Vector2.zero, Color3.fromRGB(128, 48, 206), Hud.gui, 20)
	Ui.round(button, 12)
	local icon = Ui.icon("helmet", UDim2.fromOffset(6, 5), UDim2.fromOffset(52, 52), button)
	local does = Ui.text("Do", "WATCH AN AD", UDim2.fromOffset(62, 5), UDim2.new(1, -68, 0, 26), 21, button, Ui.Yellow)
	local get = Ui.text("Get", "Bonk Helmet for 5 min", UDim2.fromOffset(62, 31), UDim2.new(1, -68, 0, 24), 14, button)
	get.TextWrapped = false
	button.Visible = false
	-- A phone has less room between the free lucky block and the Shop button
	local small = false
	local function fit()
		small = Hud.touch()
		button.Position, button.Size = UDim2.fromOffset(14, if small then 128 else 134), UDim2.fromOffset(236, if small then 46 else 62)
		icon.Position, icon.Size = UDim2.fromOffset(6, if small then 2 else 5), if small then UDim2.fromOffset(42, 42) else UDim2.fromOffset(52, 52)
		does.Position, get.Position = UDim2.fromOffset(56, if small then -1 else 5), UDim2.fromOffset(56, if small then 19 else 31)
		does.TextSize = if small then 18 else 21
		does.Size, get.Size = UDim2.new(1, -60, 0, 26), UDim2.new(1, -60, 0, 24)
	end
	fit()

	local there, never = studio, false
	local nextLook, looking = 0, false
	-- Is there an ad for them? Some players, countries and devices never get one.
	local function look()
		looking = true
		local ok, result = pcall(function()
			return AdService:GetAdAvailabilityNowAsync(Enum.AdFormat.RewardedVideo)
		end)
		local says = if ok and result then result.AdAvailabilityResult else nil
		there = says == Enum.AdAvailabilityResult.IsAvailable
		never = says == Enum.AdAvailabilityResult.PlayerIneligible or says == Enum.AdAvailabilityResult.DeviceIneligible
			or says == Enum.AdAvailabilityResult.PublisherIneligible or says == Enum.AdAvailabilityResult.ExperienceIneligible
		nextLook = os.clock() + AGAIN
		looking = false
	end
	button.Activated:Connect(function()
		button.Visible = false
		if not studio then
			there, nextLook = false, os.clock() + AGAIN
		end
		Ask:FireServer("ad")
	end)
	RunService.Heartbeat:Connect(function()
		local state = State.now
		local fits = state ~= nil and state.races >= FIRST_RACES and state.tips.prizes == true and not Runner.racing and not Hud.quieted()
			and (state.boosts.helm or 0) - (os.clock() - state.boostsAt) <= 0
		if fits and not studio and not never and not looking and os.clock() >= nextLook then
			task.spawn(look)
		end
		if Hud.touch() ~= small then
			fit()
		end
		button.Visible = fits and there and Hud.free()
	end)
end

return AdView
