--!strict
-- Aura forms: power up for a few seconds to train faster and hit harder. How a
-- form looks depends on your rebirths, and is drawn in src/client/Forms.luau.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Sessions = require(script.Parent.Sessions)

local formRemote = Sessions.remote("Form")

local Forms = {}

local function finish(player: Player, session: Sessions.Session)
	session.formUntil = 0
	player:SetAttribute("FormUntil", nil)
end

formRemote.OnServerEvent:Connect(function(player: Player)
	local session = Sessions.all[player]
	local now = os.clock()
	if
		not session
		or not Sessions.rootOf(player)
		or session.data.aura < Config.FormAura
		or session.station
		or now < session.formReady
	then
		return
	end
	session.formUntil = now + Config.FormSeconds
	session.formReady = now + Config.FormSeconds + Config.FormCooldown
	session.data.forms += 1
	local time = Workspace:GetServerTimeNow()
	player:SetAttribute("FormUntil", time + Config.FormSeconds)
	player:SetAttribute("FormReadyAt", time + Config.FormSeconds + Config.FormCooldown)
end)

function Forms.start()
	task.spawn(function()
		while true do
			task.wait(0.1)
			for player, session in Sessions.all do
				if session.formUntil > 0 and (os.clock() >= session.formUntil or session.station or not Sessions.rootOf(player)) then
					finish(player, session)
				end
			end
		end
	end)
end

return Forms
