--!strict
-- The Fuse Machine: three of your brainrots go in, and one that earns more than all three together
-- comes out. What comes out is never a surprise: the window shows it before you press FUSE.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Economy = require(Shared:WaitForChild("Economy"))
local Bases = require(script.Parent.Bases)
local Sessions = require(script.Parent.Sessions)
local Trades = require(script.Parent.Trades)

local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local REACH = 45 -- studs from the machine

local Fuse = {}

function Fuse.fuse(session: Sessions.Session, ids: any)
	if type(ids) ~= "table" or session.race or Trades.busy(session.player) then
		return
	end
	local root = session.player.Character and session.player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local zone = (Workspace :: any).Map.Fuse.Zone :: BasePart
	if not root or (root.Position - zone.Position).Magnitude > REACH then
		return
	end
	local kinds, used, level = {}, {}, math.huge
	for i = 1, Config.Fuse.needs do
		local id = ids[i]
		local item = if type(id) == "number" and not used[id] then (Sessions.item(session, id)) else nil
		if not item then
			return
		end
		used[id] = true
		table.insert(kinds, item.kind)
		level = math.min(level, item.level)
	end
	local result, price = Economy.fuse(kinds)
	if not result then
		return
	end
	if not Sessions.pay(session, price) then
		Sessions.note(session.player, `You need ${Economy.short(price - session.data.money)} more`, "bad")
		return
	end
	for id in used do
		Sessions.take(session, id)
	end
	Sessions.give(session, result, level)
	Bases.show(session)
	Remotes.Race:FireClient(session.player, "fused", result)
end

return Fuse
