-- Ember: the cute "rear back and spit" charge. Same style for every family (fields a rig lacks are ignored).
-- Beats (AnimationCatalog Ember = {1.0,.38,.7}): charge 0-1.0, snap .86-.98, launch 1.0, contact 1.38, end 2.08.
-- Story: little dip (anticipation) -> hop up onto hind legs, head raised, ears perk, mouth open (the fireball grows
-- in front of the mouth) -> wiggly build-up that speeds up -> deep inhale -> fast head-down snap + body lunge
-- (squash/stretch) -> recoil -> happy bounce -> settle. Keys use rig fields (head + = up, pitch + = rear up).
local function ease(t) t=math.clamp(t,0,1);return t*t*(3-2*t) end

local dip={squash=-.10,lift=-.04,head=-.14,ear=-.30,tail=.20,lf=-.12,rf=-.12,jaw=0,pitch=-.04}
local rear={squash=.06,lift=.06,pitch=.13,head=.30,ear=.32,tail=.40,lf=.42,rf=.30,lb=-.10,rb=-.10,jaw=.32,wing=.35,gill=.30,flair=.25}
local inhale={squash=-.05,lift=.05,pitch=.17,head=.40,ear=.42,tail=.55,lf=.50,rf=.40,lb=-.14,rb=-.14,jaw=.38,wing=.55,gill=.45,flair=.40,forward=-.05}
local snap={squash=.12,forward=.20,lift=.02,pin=-.30,pitch=-.20,head=-.32,ear=-.42,tail=-.45,lf=.70,rf=.62,lb=-.30,rb=-.32,jaw=.62,wing=.85,gill=.70,flair=.70}
local recoil={squash=-.07,forward=.10,pitch=-.08,head=-.12,ear=-.20,tail=-.20,lf=.25,rf=.20,jaw=.25,wing=.30}
local hop={squash=.05,lift=.08,head=.12,ear=.30,tail=.25,lf=.28,rf=.28,jaw=.10,pin=-.20}
local keys={
 {0,{}},
 {.14,dip},
 {.40,rear,true},
 {.70,rear},
 {.86,inhale},
 {.98,snap,true},  -- the shot
 {1.16,snap},
 {1.34,recoil},
 {1.52,hop,true},
 {1.70,{squash=-.04}},
 {2.05,{}},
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
function poses.Ember(p,age,reach)
 play(p,age,math.min(reach or 1,1.3))
 -- build-up: a happy wiggle that speeds up and grows until the inhale, plus tiny bounces
 if age>.40 and age<.90 then
  local u=(age-.40)/.50
  local w=math.sin(age*(10+u*u*34))*(.015+.035*u)
  p.look=(p.look or 0)+w*2.2;p.roll+=w*.8;p.tail+=w*5;p.ear+=w*2.5;p.wing+=w*3
  p.lift+=math.abs(math.sin(age*(9+u*14)))*.025*(1-u*.4)
 end
 -- recovery: a quick tail wag and ear flick
 if age>1.34 and age<2.0 then
  local u=(age-1.34)/.66
  p.tail+=math.sin(age*22)*.35*(1-u);p.ear+=math.sin(age*18)*.12*(1-u)
 end
end
return poses
