-- On a phone, with four players in the server.
local w = newWorld({}, { friends = 1, touch = true, view = Vector2.new(844, 390), fps = 20 })
local p, root, hum = w.join(7)
w.client(p)
for i = 1, 3 do w.join(20 + i, i * 6, 90) end
w.run(3)
local gui = p.PlayerGui.Game
check("everyone has a base", #w.workspace.Bases:GetChildren() == 4)
check("only one friend means one racer", w.session(p).friends == 1)
local plots = w.shared("Plots")
local closest = 1e9
for i = 1, 4 do for j = i + 1, 4 do closest = math.min(closest, (plots.place(i).Position - plots.place(j).Position).Magnitude) end end
check("bases don't touch", closest > plots.Width + 12)
for player, session in w.server("Sessions").all do w.server("Race").begin(session) end
w.run(6.5)
check("four races at once", w.session(p).race ~= nil)
check("the HUSS button is there", gui.Dash.Visible)
local prompt
for _, one in w.workspace.Map.Upgrades:GetDescendants() do if one.Name == "Open" then prompt = one end end
prompt.PromptShown:Fire()
check("a phone gets a button to hold at a shop", gui.Hold.Visible and gui.Hold.Words.Text == "HOLD TO\nUPGRADE")
w.service("UserInputService").PreferredInput = Enum.PreferredInput.KeyboardAndMouse
w.run(0.2)
check("with a keyboard it's only holding E", not gui.Hold.Visible and gui.Sprint.Words.Text == "[Shift] SPRINT" and gui.Sprint.Size.Y.Offset < 40)
w.service("UserInputService").PreferredInput = Enum.PreferredInput.Touch
w.run(0.2)
check("and with fingers the button is back", gui.Hold.Visible and gui.Sprint.Words.Text == "SPRINT")
prompt.PromptHidden:Fire()
check("which goes away again", not gui.Hold.Visible)
hum.MoveDirection = Vector3.new(1, 0, 0)
local x = root.Position.X
gui.Dash.Activated:Fire()
w.run(0.3, nil, root, hum)
check("and husses", root.Position.X > x + 12)
local cfg, sounds = w.shared("Config"), w.screen("Sounds")
check("the huss is the uploaded sound", w.service("SoundService"):FindFirstChild("HussVoice").SoundId == "rbxassetid://102579593338204")
cfg.HussSound = 55
cfg.HussChoices = { { id = 66, name = "Hup" }, { id = 77, name = "Hah" } }
local names = {}
for i = 1, 4 do names[i] = sounds.nextHuss() end
local voice = w.service("SoundService"):FindFirstChild("HussVoice")
check("TEST goes through the huss sounds", string.find(table.concat(names, "|"), "Your own huss sound") ~= nil and string.find(table.concat(names, "|"), "Hah") ~= nil)
check("a huss plays one", voice ~= nil and voice.SoundId ~= "" and voice.plays >= 1)
w.run(241)
local all = true
for _, session in w.server("Sessions").all do all = all and session.race == nil and session.data.races == 2 end
check("all of them end", all)
w.run(35)
