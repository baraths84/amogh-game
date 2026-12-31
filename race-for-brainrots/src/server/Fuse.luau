--!strict
-- The Fuse Machine: three of your brainrots go in, and one comes out. It can earn
-- less or more than they did. The window shows all four and their chances before you press FUSE.
-- Money can be bought with Robux, so Roblox counts this as a paid random item: where those aren't
-- allowed, there is no chance in it and you always get the BETTER one.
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
local random = Random.new()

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
	local ways, price = Economy.fuse(kinds)
	if not ways then
		return
	end
	if not Sessions.pay(session, price) then
		Sessions.note(session.player, `You need ${Economy.short(price - session.data.money)} more`, "bad")
		return
	end
	for id in used do
		Sessions.take(session, id)
	end
	local way = if session.maySpin then Economy.fuseWay(random:NextNumber()) else 2
	local result = ways[way]
	local item = Sessions.give(session, result, level)
	if item then
		item.fused = session.maySpin -- came out by chance, so it can't be traded
	end
	Bases.show(session)
	Remotes.Race:FireClient(session.player, "fused", result, way)
end

return Fuse
