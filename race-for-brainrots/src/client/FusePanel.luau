--!strict
-- The window of the Fuse Machine: tap three of your brainrots, see what they become, and fuse.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Brainrots = require(Shared:WaitForChild("Brainrots"))
local Config = require(Shared:WaitForChild("Config"))
local Economy = require(Shared:WaitForChild("Economy"))
local Hud = require(script.Parent.Hud)
local Panels = require(script.Parent.Panels)
local Runner = require(script.Parent.Runner)
local Sounds = require(script.Parent.Sounds)
local State = require(script.Parent.State)
local Ui = require(script.Parent.Ui)

local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local Ask = Remotes:WaitForChild("Ask") :: RemoteEvent
local PURPLE = Color3.fromRGB(112, 52, 208)
local ZERO = Vector2.zero

local FusePanel = {}
local chosen: { number } = {}

local at = UDim2.fromOffset
local lime = Color3.fromRGB(126,249,17)
local dark = Color3.fromRGB(29,29,45)
function FusePanel.start()
	local panel = Panels.window("Fuse","",798,628,PURPLE)
	Panels.themed(panel,"Fuse Machine",Color3.fromRGB(183,6,243))
	local body=panel.body
	local function box(x:number,y:number,w:number,h:number,c:Color3)
		return Ui.box("Machine",at(x,y),at(w,h),ZERO,c,body,5)
	end
	local function text(s:string,y:number,n:number,c:Color3)
		return Ui.fit(Ui.text("Label",s,at(0,y),at(762,n+10),n,body,c),n)
	end
	local title=text("Bring <font color='#ff4040'>3</font> same Pets to Fuse",5,35,Ui.White)
	title.RichText=true
	local luck=text("Better pets give more Luck!",49,28,lime)
	luck.FontFace=Font.new(Ui.Font.Family,Enum.FontWeight.Heavy,Enum.FontStyle.Italic)
	for i=1,3 do
		local x=127+(i-1)*254
		box(x-16,218,32,if i==2 then 80 else 110,Ui.Ink)
		box(x-32,221,64,12,lime)
		if i~=2 then
			box(if i==1 then x-11 else x-151,314,162,33,Ui.Ink).Rotation=if i==1 then 12 else -12
			box(if i==1 then 256 else 494,312,12,59,lime)
		end
	end
	local out=box(270,266,222,173,dark)
	local slots = {}
	for i=1,3 do
		slots[i]=box(9+(i-1)*254,99,236,122,dark)
	end
	local fuse=Ui.button("Fuse","3 Pets Left",at(169,451),at(424,63),ZERO,lime,body,32)
	local note=text("Tap + to choose a brainrot",523,18,Ui.White)
	local picker=box(0,3,762,557,dark)
	picker.ZIndex=8
	picker.Visible=false
	local hint=Ui.text("Hint","Pick three matching brainrots",at(8,6),at(604,55),24,picker)
	local back=Ui.button("Back","Back",at(620,10),at(126,46),ZERO,Ui.Red,picker,22)
	back.Activated:Connect(function() picker.Visible=false end)
	local bag=Panels.grid("Bag",at(10,72),at(740,473),135,picker)
	local last=""
	panel.frame:GetPropertyChangedSignal("Visible"):Connect(function()
		if not panel.frame.Visible then
			table.clear(chosen)
			picker.Visible=false
			last=""
		end
	end)
	local function draw(state:State.State)
		local owned={}
		local stamp=""
		for _,item in state.items do
			owned[item.id]=item
			stamp ..= `{item.id}.{item.kind}.{item.level}/`
		end
		for i=#chosen,1,-1 do
			if not owned[chosen[i]] then table.remove(chosen,i) end
		end
		local kinds={}
		for _,id in chosen do table.insert(kinds,owned[id].kind) end
		local first=kinds[1]
		local result,price=Economy.fuse(kinds)
		local n=3-#chosen
		local chance=if first then Brainrots.RarityById[Brainrots.ById[first].rarity].order*5 else 0
		luck.Text=if first then `{chance}% Luck • Chance of an extra level!` else "Better pets give more Luck!"
		Ui.say(fuse,if n>0 then `{n} Pet{if n==1 then "" else "s"} Left` elseif result then `Fuse • ${Economy.short(price)}` else "No higher result")
		fuse.BackgroundColor3=if result and state.money<price then Ui.Grey else lime
		note.Text=if result then "Fusing consumes all three. The result keeps the lowest input level." else "Tap + to choose. Tap a selected pet to remove it."
		local key=stamp..table.concat(chosen,",")
		if key==last and key~="" then return end
		last=key
		Panels.clear(out)
		Ui.model(result or "shell_egg",at(23,4),at(176,161),out,true)
		Ui.text("Mystery","?",at(65,42),at(92,86),68,out)
		for i,slot in slots do
			Panels.clear(slot)
			local kind=kinds[i]
			if kind then
				local b=Ui.button("Remove","",at(6,6),at(224,110),ZERO,Ui.Panel,slot)
				Ui.model(kind,at(63,0),at(98,81),b)
				Ui.fit(Ui.text("Name",Brainrots.ById[kind].name,at(3,79),at(218,28),19,b),19)
				b.Activated:Connect(function() table.remove(chosen,i) if State.now then draw(State.now) end end)
			else
				Ui.text("Empty","Empty",at(3,3),at(230,42),30,slot)
				Ui.button("Pick","+",at(37,50),at(162,60),ZERO,lime,slot,46).Activated:Connect(function() picker.Visible=true end)
			end
		end
		Panels.clear(bag)
		local count=0
		for _,item in state.items do
			local one=Brainrots.ById[item.kind]
			if one.limited or one.bound or table.find(chosen,item.id) or (first and item.kind~=first) then continue end
			count+=1
			local b=Panels.cell(item.kind,count,bag,`Lv {item.level} • {if item.slot then "Active" else "Stored"}`)
			b.Activated:Connect(function()
				if #chosen<3 then
					table.insert(chosen,item.id)
					picker.Visible=false
					if State.now then draw(State.now) end
				end
			end)
		end
		hint.Text=if count==0 then "No matching pets available" elseif first then "Choose another "..Brainrots.ById[first].name else "Choose your first pet"
	end
	panel.draw=draw
	fuse.Activated:Connect(function()
		if #chosen<3 then picker.Visible=true return end
		Ask:FireServer("fuse",table.clone(chosen))
	end);
	(Remotes:WaitForChild("Race") :: RemoteEvent).OnClientEvent:Connect(function(what: string, kind: any)
		if what == "fused" then
			table.clear(chosen)
			Panels.close()
			local one = Brainrots.ById[kind]
			Sounds.rise(Brainrots.RarityById[one.rarity].order)
			Hud.alert(`{string.upper(one.name)}!\n${Economy.rate(one.income)} A SECOND`, Brainrots.RarityById[one.rarity].color)
			task.delay(3, function()
				Hud.alert(nil)
			end)
		end
	end)
	-- Walking away closes it
	local zone = Workspace:WaitForChild("Map"):WaitForChild("Fuse"):WaitForChild("Zone") :: BasePart
	RunService.Heartbeat:Connect(function()
		if Panels.opened() == "Fuse" then
			local root = Runner.body()
			if Runner.racing or (root and (root.Position - zone.Position).Magnitude > 26) then
				table.clear(chosen)
				Panels.close()
			end
		end
	end)
end

return FusePanel
