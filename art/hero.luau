do
 local orig=SOURCES["client/Kairo"] local PEOPLE,GLOW
 SOURCES["client/Kairo"]=function(script,game,require) PEOPLE=require(script.Parent.People) GLOW=require(script.Parent.Glow) return orig(script,game,require) end
 local s=newServer({}) local pl=s.join(90,0,-60) s.client(pl) s.frames(10)
 local T,I=Color3.fromRGB(80,226,214),Color3.fromRGB(44,42,98)
 local LOOK={skin=Color3.fromRGB(222,178,142),hair=Color3.fromRGB(38,32,58),eyes=Color3.fromRGB(64,206,200),top=I,trim=T,legs=Color3.fromRGB(32,32,62),shoes=Color3.fromRGB(26,26,40),style="Topknot",outfit="Ninja",shorts=false,scale=1}
 local base=PEOPLE.idle(0)
 local function with(t) local n={} for k,v in base do n[k]=v end for k,v in t do n[k]=v end return n end
 local P={
  power=with{leftLeg=.25,rightLeg=-.1,leftKnee=.45,rightKnee=.4,leftArm=-.15,rightArm=-.15,leftElbow=.95,rightElbow=.95,spread=.62,step=.34,lean=.05},
  blast=with{leftLeg=.75,rightLeg=-.55,leftKnee=.7,rightKnee=.25,leftArm=-.6,rightArm=1.55,leftElbow=1.3,rightElbow=.05,spread=.18,step=.1,lean=.22,twist=.35},
  cross=with{leftLeg=.3,rightLeg=-.25,leftKnee=.35,rightKnee=.3,leftArm=1.15,rightArm=1.35,leftElbow=1.5,rightElbow=1.35,spread=-.1,step=.18,lean=.12},
  fly=with{leftLeg=-.35,rightLeg=.55,leftKnee=.7,rightKnee=1.2,leftArm=-.7,rightArm=2.5,leftElbow=.4,rightElbow=.15,spread=.35,step=.1,lean=.35},
 }
 local function put(tag,look,pose)
  local q=PEOPLE.build(tag,look) q.folder.Parent=s.workspace local parts,places={},{}
  PEOPLE.place(q,CFrame.new(0,0,0),pose,parts,places)
  for i,p in parts do p.CFrame=places[i] print(`SC\t{tag}\tP\tE\t{n(places[i])}\t{p.Size.X},{p.Size.Y},{p.Size.Z}\t{rgb(p.props.Color)}\t{p.Transparency or 0}\t{p.props.Material=="Material.Neon" and 1 or 0}\t{p.Name}`) end
 end
 for k,v in P do put(k,LOOK,v) end
 for i=1,4 do put("foe"..i,PEOPLE.look(i*3+1,1),if i%2==0 then P.blast else P.power) end
end
