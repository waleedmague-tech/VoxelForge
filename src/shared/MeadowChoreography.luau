-- Poses use a feet origin and -Z forward. Distances are fractions of rig height.
local Score={}
local pi=math.pi
local function ease(t) t=math.clamp(t,0,1);return t*t*(3-2*t) end
Score.ease=ease
local animations = game:GetService("ReplicatedStorage"):WaitForChild("Presentation"):WaitForChild("Animations")
local catalog = require(animations:WaitForChild("AnimationCatalog"))
local families,gait,beats=catalog.families,catalog.gaits,catalog.beats
Score.beats=beats
function Score.beat(move,species)
 local overrides=catalog.speciesBeats[species]
 return (overrides and overrides[move]) or beats[move] or beats.Rush
end
function Score.markers(move,species)
 local set=catalog.markers[species]
 return set and set[move]
end

local function loadPoseSet(definitions)
 local result={}
 for key,moduleName in definitions do
  local module=animations:FindFirstChild(moduleName)
  if module and module:IsA("ModuleScript") then
   local ok,poses=pcall(require,module)
   if ok and type(poses)=="table" and type(poses[key])=="function" then result[key]=poses[key]
   else warn("Animation override unavailable: "..moduleName.."."..key) end
  else warn("Missing animation override: "..moduleName) end
 end
 return result
end
local attackPoses={}
for species,definitions in catalog.attackPoses do attackPoses[species]=loadPoseSet(definitions) end
local reactionPoses=loadPoseSet(catalog.reactionPoses)
local function neutral()
 return {forward=0,lift=0,pitch=0,roll=0,twist=0,head=0,look=0,ear=0,tail=0,wing=0,
  lf=0,rf=0,lb=0,rb=0,squash=0,side=0,jaw=0,gill=0,pin=1,flair=0}
end
function Score.idle(species,clock,speed,mode,look)
 local p=neutral();local family=families[species] or species;local profile=gait[species] or gait.Fox
 local t=clock*profile[1];speed=math.clamp(speed or 0,0,1);look=look or 0
 local phase=t*(mode=="battle" and 3.1 or 2.3);local step=math.sin(t*9);local heft=profile[3]
 local listen=math.max(0,math.sin(t*.95))^9;local soft=mode=="portrait" and .48 or 1
 p.squash=math.sin(phase)*.009*soft;p.head=math.sin(phase+.5)*.042*soft;p.look=look*.48+math.sin(t*1.3)*.05
 p.lf=step*.56*speed*profile[2];p.rb=p.lf*.89;p.rf=-p.lf;p.lb=-p.rb
 p.lift=math.abs(math.cos(t*9))*.049*speed/heft;p.pin=1-speed*.20
 p.ear=listen*.32+math.sin(t*2.1)*.055;p.tail=math.sin(t*3.9)*.20
 if species=="Fox" then
  p.squash=0
  p.head+=(mode=="battle" and .065 or -.10*listen)
  p.ear=listen*.24+math.sin(t*2.1)*.035
  p.tail=math.sin(t*3.4)*(.20+speed*.14)
  p.twist=step*.055*speed
 elseif family=="Fox" then
  p.head+=(mode=="battle" and .065 or -.15*listen);p.tail=math.sin(t*4.7)*(.29+speed*.14);p.twist=step*.075*speed
 elseif family=="Stag" then
  p.head+=(mode=="battle" and .12 or -.30*listen);p.look+=math.sin(t*.67)*.12;p.ear+=math.sin(t*1.8)*.10
 elseif family=="Cairnback" then
  p.ear*=.3;p.head-=.075+listen*.08;p.roll=math.sin(t*2.25)*.032+step*.065*speed;p.tail*=.53
 elseif family=="Kitelet" then
  p.lift+=.08+.045*math.sin(phase);p.pin=0;p.wing=math.sin(t*(speed>.14 and 13 or 6))*(.24+.34*speed);p.head+=.17*listen;p.roll=math.sin(t*2.6)*.06
 else
  p.gill=.2+.16*math.sin(phase);p.tail=math.sin(t*4.6)*(.31+.17*speed);p.twist=math.sin(t*3.4)*(.065+.15*speed)
 end
 return p
end
-- Poses at the compression and release extremes. Group accents are added
-- independently so ears, forefeet and tail can finish a gesture on different beats.
local keys={
 -- forward, lift, trunk pitch, head pitch, foreleg, twist, squash, signature
 breath={{-.12,0,-.12,-.22,-.28,.09,-.14,-.52},{.19,.015,.11,.24,.16,-.04,.045,.56}},
 plant={{-.04,.015,.14,.25,-.11,-.16,.03,.33},{.09,-.02,-.18,-.40,.31,.12,-.085,-.40}},
 dash={{-.10,-.02,-.19,.16,-.40,0,-.15,-.22},{.73,.06,.11,-.13,.78,0,.075,.58}},
 scramble={{-.08,0,.14,.23,-.52,-.22,-.12,-.53},{.73,.095,-.13,.12,.83,.33,.06,.69}},
 stamp={{-.06,.055,.29,.18,.68,-.13,-.04,.42},{.075,-.035,-.15,-.22,-.05,.05,-.15,-.48}},
 pitch={{-.10,0,.18,.29,-.48,-.36,-.068,-.55},{.12,.055,-.16,-.16,.95,.36,.04,.67}},
 wave={{-.07,-.01,-.15,-.18,-.14,-.21,-.10,-.49},{.12,.024,.10,.18,.29,.25,.025,.53}},
 shake={{-.025,.015,.12,.31,-.10,-.21,-.09,.34},{.025,.115,.18,-.08,.31,.38,.11,-.58}},
 sweep={{-.08,.028,.15,.16,-.08,-.35,-.08,-.80},{.08,.20,-.13,-.09,.43,.31,.07,.90}},
 snap={{-.055,-.02,-.17,-.15,-.28,.16,-.13,-.63},{.04,.095,.25,.31,.61,-.20,.07,.73}},
 rake={{-.075,.035,.17,.20,.55,-.18,-.05,.42},{.105,-.018,-.19,-.27,.11,.22,-.093,-.41}},
 weave={{-.06,.03,.09,.22,.12,-.32,-.04,-.44},{.02,.10,.11,-.10,.31,.33,.04,.46}},
 flick={{-.06,.01,-.12,.09,-.23,-.42,-.09,-.91},{.04,.036,.12,.18,.42,.42,.07,1.10}},
 brace={{-.04,.01,.14,.21,.16,.02,-.04,.19},{-.045,-.026,-.22,-.08,-.38,0,-.15,-.24}},
 bloom={{0,-.02,-.14,-.22,-.20,.03,-.14,-.36},{.025,.10,.23,.27,.47,-.05,.085,.50}},
}
local neutralKey={0,0,0,0,0,0,0,0}
function Score.performance(p,species,move,age,reach,outcome)
 local score=Score.beat(move,species);if not score then return end
 local prep,travel,recover,_,style=table.unpack(score)
 local moves=attackPoses[species]
 local override=(moves and moves[move]) or (attackPoses["*"] and attackPoses["*"][move])
 if override then override(p,age,reach,outcome,score);return end
 local poses=keys[style] or keys.dash;local a,b,t
 -- Release crosses the muzzle on the apex, after the last, short part of the anticipation.
 local inhale=prep*.73
 if age<inhale then a,b,t=neutralKey,poses[1],ease(age/inhale)
 elseif age<prep then a,b,t=poses[1],poses[2],ease((age-inhale)/(prep-inhale))
 elseif age<prep+travel then a,b,t=poses[2],poses[2],1
 else a,b,t=poses[2],neutralKey,ease((age-prep-travel)/recover) end
 local function c(i)return a[i]+(b[i]-a[i])*t end
 local family=families[species] or species
 local heavy=family=="Cairnback" and .64 or 1
 local follow=math.sin(math.clamp((age-prep+.06)/(travel+recover),0,1)*pi)
 p.forward+=c(1)
 if style=="dash" or style=="scramble" then
  local u=math.clamp((age-prep)/travel,0,1);local v=math.clamp((age-prep-travel)/recover,0,1)
  p.forward=(age<prep and math.min(0,c(1)) or (reach or 1)*ease(u)*(1-ease(v)))
 end
 p.lift+=c(2)*heavy;p.pitch+=c(3);p.head+=c(4);p.rf+=c(5);p.lf+=c(5)*(style=="stamp" and -.14 or .63);p.rb-=c(5)*.3;p.lb+=c(5)*.24
 p.twist+=c(6);p.squash+=c(7);p.flair=c(8);p.tail+=c(8)*.67-follow*.19
 p.ear+=c(8)*.46-follow*.16;p.jaw+=math.max(0,c(4))+.17*follow;p.wing+=c(8)*.58;p.gill+=math.abs(c(8))*.47
 p.pin=(c(2)>.045 and .20 or 1);p.roll+=c(6)*.30
 if style=="stamp" or style=="rake" then p.pin=1;p.rf=age>=prep and .01 or p.rf end
 if style=="breath" then
  p.look-=c(6)*.5;p.lb-=c(8)*.29
  local recoil=math.sin(math.clamp((age-prep)/(.55*travel),0,1)*pi)
  p.forward-=recoil*.075;p.head+=recoil*.13;p.tail-=recoil*.27
  p.tail-=math.sin(math.clamp((age-prep-travel)/recover,0,1)*pi)*.20
 elseif style=="plant" then
  local planted=math.sin(math.clamp(age/prep,0,1)*pi)
  p.rf+=planted*.43;p.ear+=planted*.18
 elseif style=="wave" then
  local gust=math.sin(math.clamp((age-inhale)/(prep+travel-inhale),0,1)*pi)
  p.gill+=gust*.55;p.tail-=gust*.34
 elseif style=="sweep" then
  local down=math.sin(math.clamp((age-prep)/travel,0,1)*pi)
  p.wing-=down*.52;p.side+=down*.055
 end
 if style=="flick" then p.tail+=c(8)*.48 end
end
function Score.reaction(p,species,kind,t,critical)
 t=math.clamp(t,0,1);local heavy=(gait[species] or gait.Fox)[3]
 local override=reactionPoses[kind]
 if override then override(p,t,critical);return end
 if kind=="rushHit" then kind="hit" elseif kind=="rushDodge" then kind="dodge" end
 if kind=="hit" then
  local q=(1-ease(t))*math.min(1,.52+t*7)*(critical and 1.16 or 1)
  p.forward-=q*.21/heavy;p.head+=q*.44;p.pitch+=q*.26;p.roll+=q*.15;p.lift+=q*.065/heavy;p.lf+=q*.46;p.rf+=q*.37;p.ear-=q*.50;p.tail-=q*.45;p.pin=.38
  local family=families[species] or species
  if family=="Stag" or family=="Fox" then
   local hop=math.sin(math.min(1,t*1.67)*pi)
   p.lift+=hop*.17;p.lf+=hop*.43;p.rf+=hop*.50;p.head+=hop*.12;p.pin=.18
  elseif family=="Brookfin" then p.gill+=q*.52;p.jaw+=q*.23
  elseif family=="Kitelet" then p.wing+=q*.51;p.roll-=q*.22 end
 elseif kind=="faint" then
  local q=ease(t);p.squash-=q*.25;p.head-=q*.65;p.roll+=q*.66;p.pitch-=q*.12;p.lf+=q*.86;p.rf+=q*.72;p.tail+=q*.48
 elseif kind=="dodge" then
  local q=math.sin(t*pi);p.side+=q*.17;p.look+=q*.27;p.roll-=q*.19;p.ear+=q*.22
 elseif kind=="greet" then
  local q=math.sin(t*pi);local dip=math.sin(t*pi*2)*q;local family=families[species] or species
  if species=="Fox" then
   p.rf+=q*.67;p.ear+=q*.28;p.look+=q*.13;p.head+=dip*.16
   p.tail+=math.sin(t*pi*2)*q*.32;p.roll-=q*.07
  elseif family=="Fox" then
   p.rf+=q*.94;p.ear+=q*.52;p.look+=q*.24;p.head+=q*.15
   p.tail+=math.sin(t*pi*4)*q*.72;p.roll-=q*.11;p.lift+=q*.07
  elseif family=="Stag" then
   p.head-=dip*.48;p.pitch-=dip*.11;p.ear+=q*.40;p.look-=q*.21
   p.lf+=math.max(0,-dip)*.23;p.flair+=q*.21
  elseif family=="Cairnback" then
   p.head-=dip*.30;p.roll+=q*.105;p.squash-=q*.075;p.rf-=q*.16;p.lb+=q*.13;p.tail+=dip*.21
  elseif family=="Kitelet" then
   p.wing+=q*.71;p.lift+=q*.17;p.head+=q*.19;p.lf+=q*.42;p.rf+=q*.42;p.pin=0
  else
   p.gill+=q*.77;p.tail+=math.sin(t*pi*2)*q*.68;p.jaw+=q*.18;p.head+=q*.18;p.twist-=dip*.22
  end
 end
end
return Score
