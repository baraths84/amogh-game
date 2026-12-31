-- The wheel, the lucky block, and the theme of the week.
local options = { friends = 2, prizes = true, policy = false }
local w = newWorld({}, options)
local p, root = w.join(7)
w.client(p)
w.run(2)
local s, Spins, Themes, Items, Brainrots = w.session(p), w.shared("Spins"), w.shared("Themes"), w.shared("Items"), w.shared("Brainrots")
local gui = p.PlayerGui.Game
s.data.prizeDay = 1e6
local sum = 0
for _, prize in Spins.List do sum += prize.chance end
check("the chances on the wheel are all of it", sum == 100 and Spins.List[8].chance == 1 and Spins.List[8].kind ~= nil)
for _, theme in Themes.List do
	local all = 0
	for n, prize in theme.block do
		all += prize.chance
		local kind = Brainrots.ById[Themes.kind(theme, n)]
		check("every block brainrot has a look and stays with you", kind.bound and #w.shared("Looks").get(kind.id).pieces > 10)
	end
	check("so are those of every lucky block", all == 100 and w.shared("Looks").get("block_" .. theme.id).height > 4 and Brainrots.ById[Themes.wheelKind(theme)].bound)
end
local monday = 4 * 86400 + 7 * 86400 * 3000
check("a new theme starts every Monday", Themes.at(monday - 1) ~= Themes.at(monday) and Themes.at(monday) == Themes.at(monday + 7 * 86400 - 1))
check("and they come back", Themes.at(monday) == Themes.at(monday + #Themes.List * 7 * 86400))
-- The chances are true
local got, many = {}, 20000
local random = 5
for _ = 1, many do
	random = random * 48271 % 2147483647
	local i = Spins.at(random / 2147483647)
	got[i] = (got[i] or 0) + 1
end
for i, prize in Spins.List do check("the wheel is fair", math.abs((got[i] or 0) / many * 100 - prize.chance) < 1) end

-- Turning it
local wheel = w.workspace.Map.Wheel
local board = wheel.Odds.Words
local shown = 0
for _, one in board:GetChildren() do if one.Name == "Chance" then shown += tonumber(string.match(one.Text, "%d+")) end end
check("the board next to it shows every chance", shown == 100)
check("the first one is free", wheel.Hub.Above.Cost.Text == "1 FREE SPIN!")
local peak = s.data.peak
wheel.Pad.Spin.Triggered:Fire()
w.run(0.3)
check("it turns", s.data.wheelDay > 0 and w.events[#w.events][1] == "wheel")
wheel.Pad.Spin.Triggered:Fire()
w.run(6)
check("you hear what you won", table.concat(w.notes, "|"):find("You won ") ~= nil)
w.ask(p, "spin")
check("a second one isn't on sale without a number", w.notes[#w.notes]:find("on sale") ~= nil)
Items.Products.spin.id, Items.Products.block.id = 881, 882
local market = w.service("MarketplaceService")
local asked = 0
getmetatable(market).__index = (function(old) return function(self, key)
	if key == "PromptProductPurchase" then return function() asked += 1 end end
	return if type(old) == "function" then old(self, key) else old[key]
end end)(getmetatable(market).__index)
w.ask(p, "spin")
check("then Roblox asks for the Robux", asked == 1)
local function receipt(id, product) return market.ProcessReceipt({ PlayerId = 7, PurchaseId = id, ProductId = product }) end
local turns = function() local n = 0 for _, e in w.events do if e[1] == "wheel" then n += 1 end end return n end
local was = turns()
receipt("S1", 881) receipt("S1", 881)
w.run(6)
check("paying turns it once", turns() == was + 1 and s.data.spins == 0)
w.ask(p, "race")
receipt("S2", 881)
check("a paid spin waits while you race", s.data.spins == 1)
check("and is saved", w.server("Data").clean(s.data).spins == 1)
w.server("Race").cancel(s)
s.data.holding = {}
p:SetAttribute("Racing", nil)
s.maySpin = false
w.ask(p, "buy", "block")
check("nobody can buy one where Roblox forbids it", asked == 1)
s.maySpin = true

-- Lucky blocks
root.CFrame = CFrame.new(w.workspace.Map.LuckyEgg.Stand.Position + Vector3.new(0, 3, 8)) w.run(0.5)
w.screen("Panels").show("LuckyBlock")
w.run(0.2)
local theme = Themes.at(w.workspace:GetServerTimeNow())
local odds = 0
for _, row in gui.LuckyBlock:GetDescendants() do if row.Name == "Chance" then odds += tonumber(string.match(row.Text, "%d+")) end end
check("the odds are shown before you buy", odds == 100)
for _, one in gui.LuckyBlock:GetDescendants() do if one.Name == "Buy" then one.Activated:Fire() end end
check("one at a time", asked == 2)
receipt("B1", 882) receipt("B1", 882)
check("exactly one block", #s.data.blocks == 1 and s.data.blocks[1] == theme.id)
s.data.blocks[1] = "lava"
receipt("B2", 882)
check("they're saved with their theme", w.server("Data").clean(s.data).blocks[1] == "lava")
s.dirty = true
w.run(5)
local block = w.workspace:FindFirstChild("LuckyBlock")
check("it falls into your base", block ~= nil and not gui.LuckyBlock.Visible)
local had = #s.data.items
w.ask(p, "open")
w.run(0.5)
local kind = s.data.items[#s.data.items].kind
check("and gives one of its own five", #s.data.items == had + 1 and string.match(kind, "^lava[1-5]$") ~= nil)
w.run(9)
check("then the next one falls", #s.data.blocks == 1 and w.workspace:FindFirstChild("LuckyBlock") ~= nil)
w.ask(p, "open")
w.run(1)
w.ask(p, "open")
check("no block, no brainrot", #s.data.items == had + 2 and #s.data.blocks == 0)

-- Who can't be asked by Roblox gets only the free one
options.policy = nil
local q = w.join(8)
w.run(1)
check("not sure means no", w.session(q).maySpin == false)
