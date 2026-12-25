-- Gust (Gale Cyclone): attacker crouch/brace -> inhale tremble -> freeze -> lunge -> recover, and the defender's stagger.
-- Beats (AnimationCatalog Gust = {1.75,.40,1.25}): freeze 1.45-1.70, lunge 1.70-1.95, contact 2.15, end 3.40.
-- Keys use the rig fields from MeadowChoreography (fractions of rig height). Works for every family:
-- fields a family lacks (wing, gill, ear...) are ignored by its rig.
local pi=math.pi
local function ease(t) t=math.clamp(t,0,1);return t*t*(3-2*t) end

local brace={squash=-.10,lift=-.07,pitch=.20,head=-.18,ear=-.38,tail=.34,lf=.34,rf=.30,lb=-.22,rb=-.20,wing=-.42,gill=.30,jaw=.10,twist=-.04}
local coil={forward=-.12,squash=-.14,lift=-.10,pitch=.26,head=-.24,ear=-.46,tail=.46,lf=.42,rf=.40,lb=-.34,rb=-.30,wing=-.60,gill=.42,jaw=.14,flair=-.30}
local lunge={forward=.42,lift=.10,pin=-.55,pitch=-.30,head=.22,ear=-.30,tail=-.42,lf=.82,rf=.95,lb=-.48,rb=-.52,wing=.95,gill=.70,jaw=.55,flair=.85,roll=-.06}
local follow={forward=.34,lift=.04,pin=-.30,pitch=-.22,head=.14,ear=-.20,tail=-.30,lf=.55,rf=.60,lb=-.20,rb=-.24,wing=.60,gill=.45,jaw=.30,flair=.55}
local attack={
 {0,{}},
 {.35,brace},
 {1.40,brace},
 {1.58,coil},
 {1.70,coil},       -- the freeze: held exactly
 {1.86,lunge,true},
 {2.15,lunge},
 {2.45,follow},
 {3.40,{}},
}
local stagger={
 {0,{}},
 {.10,{forward=-.42,lift=.14,pin=-.40,pitch=.34,head=.55,roll=.32,ear=-.55,tail=-.50,lf=.55,rf=.45,wing=.70,gill=.40,jaw=.25},true},
 {.32,{forward=-.62,lift=.04,pin=-.20,pitch=.18,head=.30,roll=-.22,twist=.14,ear=-.40,tail=-.35,lf=-.30,rf=.40,lb=.30,rb=-.20,wing=.40}},
 {.55,{forward=-.40,lift=-.03,pitch=-.10,head=-.10,roll=.10,ear=-.20,tail=.10,lf=.20,rf=-.18,squash=-.06}},
 {.80,{forward=-.14,head=.08,ear=.10,tail=.12}},
 {1,{}},
}

local function play(p,keys,time,forwardScale,strength)
 local left=keys[1]
 for _,right in keys do
  if left~=right and time<=right[1] then
   local f=math.clamp((time-left[1])/(right[1]-left[1]),0,1)
   if right[3] then f=1-(1-f)^3 else f=ease(f) end
   local seen={}
   for k,v in left[2] do seen[k]=true end
   for k,v in right[2] do seen[k]=true end
   for k in seen do
    local a,b=left[2][k] or 0,right[2][k] or 0
    local v=(a+(b-a)*f)*strength*(k=="forward" and forwardScale or 1)
    if k=="pin" then p.pin=math.min(p.pin or 1,1+v) else p[k]=(p[k] or 0)+v end
   end
   return
  end
  left=right
 end
end

local poses={}
function poses.Gust(p,age,reach,outcome,beat)
 play(p,attack,age,math.min(reach or 1,1.4),1)
 -- the inhale: a tremble that speeds up until the freeze, then nothing moves
 if age>.35 and age<1.58 then
  local u=(age-.35)/1.23
  local w=math.sin(age*(14+u*u*40))*(.012+.03*u)
  p.roll+=w;p.head+=w*1.6;p.wing+=w*4;p.gill+=math.abs(w)*6;p.tail+=w*3
 end
end
function poses.gustHit(p,t,critical)
 play(p,stagger,t,1,critical and 1.18 or 1)
 local shake=(1-ease(t/.6))*math.sin(t*90)*.035
 p.roll+=shake;p.head+=shake
end
return poses
