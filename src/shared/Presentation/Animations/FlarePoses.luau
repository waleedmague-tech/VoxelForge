-- Flare: unique "fire twirl, puff, roar-and-advance, final blast, proud pose". Style: vault Move Animation Method.
-- Beats (AnimationCatalog Flare = {1.05,.25,1.3}): twirl 0-.75, puff .75-1.05, roar 1.05-2.0 (reaches foe 1.3),
-- final thrust 2.0-2.12, proud pose 2.12-2.35, settle to 2.6. twist = TAU after the spin (same facing as 0).
local function ease(t) t=math.clamp(t,0,1);return t*t*(3-2*t) end
local TAU=math.pi*2

local crouch={squash=-.12,lift=-.04,head=-.14,ear=-.30,tail=.20,lf=-.12,rf=-.12,pitch=-.04}
local SPIN0,SPIN1=.10,.40
local spinA={squash=.06,lift=.10,head=.10,ear=-.50,tail=.70,flair=.6,lf=.35,rf=.35,lb=-.25,rb=-.25,wing=.7,gill=.6,pin=-.6}
local spinB={squash=0,lift=.02,head=.05,ear=-.40,tail=.40,flair=.3,lf=.15,rf=.15,lb=-.1,rb=-.1,wing=.3,pin=-.2}
local land={squash=-.14,lift=-.04,head=-.08,ear=-.20,tail=.25,lf=-.18,rf=.18,lb=.12,rb=-.12}
local puff={squash=.14,lift=.04,pitch=.10,head=.26,ear=.20,tail=.60,flair=.4,lf=.20,rf=.16,wing=.5,gill=.7}
local roar={squash=-.06,forward=.10,pitch=-.08,head=-.05,ear=-.60,tail=-.45,lf=.40,rf=.30,lb=-.34,rb=-.30,jaw=.80,wing=.9,gill=.8,flair=.7}
local advance={squash=-.05,forward=.24,pitch=-.07,head=-.06,ear=-.62,tail=-.50,lf=.36,rf=.30,lb=-.30,rb=-.30,jaw=.78,wing=.85,gill=.8,flair=.7}
local thrust={squash=.12,forward=.34,pitch=-.16,head=-.18,ear=-.70,tail=-.60,lf=.62,rf=.55,lb=-.40,rb=-.38,jaw=.95,wing=1,gill=.9,flair=.9,pin=-.3}
local proud={squash=.06,forward=.18,lift=.05,pitch=.10,head=.26,ear=.34,tail=.55,lf=.10,rf=.05,jaw=.10,wing=.2,flair=.2,pin=-.2}
local keys={
 {0,{}},
 {.10,crouch},
 {.25,spinA,true},
 {.40,spinB},
 {.52,land,true},
 {.90,puff},
 {1.08,roar,true},
 {1.30,roar},
 {2.00,advance},
 {2.12,thrust,true},  -- final blast
 {2.32,proud,true},
 {2.60,{}},
}

local function play(p,time,forwardScale)
 local left=keys[1]
 for _,right in keys do
  if left~=right and time<=right[1] then
   local f=math.clamp((time-left[1])/(right[1]-left[1]),0,1)
   if right[3] then f=1-(1-f)^3 else f=ease(f) end
   local seen={}
   for k in left[2] do seen[k]=true end
   for k in right[2] do seen[k]=true end
   for k in seen do
    local a,b=left[2][k] or 0,right[2][k] or 0
    local v=(a+(b-a)*f)*(k=="forward" and forwardScale or 1)
    if k=="pin" then p.pin=math.min(p.pin or 1,1+v) else p[k]=(p[k] or 0)+v end
   end
   return
  end
  left=right
 end
end

local poses={}
function poses.Flare(p,age,reach)
 if age>=2.6 then return end
 play(p,age,math.min(reach or 1,1.3))
 -- the spin: constant speed, a short ease only at the very start, never slows mid-turn
 if age>SPIN0 then
  local u=math.clamp((age-SPIN0)/(SPIN1-SPIN0),0,1)
  local e=u<.15 and (u/.15)^2*.075 or .075+(u-.15)/.85*.925
  p.twist+=TAU*e
 end
 if age>.52 and age<1.08 then
  local u=(age-.52)/.56
  p.squash+=math.abs(math.sin(age*26))*.04*u;p.roll+=math.sin(age*40)*.02*u;p.ear+=math.sin(age*34)*.1*u
 end
 if age>1.08 and age<2.0 then
  p.look=(p.look or 0)+math.sin((age-1.08)*6)*.18
  p.lift+=math.abs(math.sin(age*11))*.025
  p.lf+=math.sin(age*11)*.18;p.rf-=math.sin(age*11)*.18
  local sh=math.noise(age*28,1)*.035
  p.roll+=sh;p.head+=sh*.8;p.tail+=math.sin(age*30)*.15
 end
 if age>2.12 and age<2.6 then
  local u=(age-2.12)/.48
  p.tail+=math.sin(age*20)*.3*(1-u);p.ear+=math.sin(age*16)*.12*(1-u)
 end
end
return poses
