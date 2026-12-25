-- Mend: cute "curl up, look up at the flower, stretch up as it blooms, happy wiggle in the sparkle rain".
-- Beats Fox.Mend = {.65,.25,1.0}: flower .6, bloom .65, burst .9, heart 1.0, settle 1.9.
local function ease(t) t=math.clamp(t,0,1);return t*t*(3-2*t) end
local curl={squash=-.16,lift=-.06,head=-.22,ear=-.30,tail=.55,lf=-.18,rf=-.18,lb=.14,rb=.14,pitch=-.06}
local look={squash=.04,lift=.02,pitch=.12,head=.34,ear=.25,tail=.35,lf=-.04,rf=-.04}
local stretch={squash=.16,lift=.10,pitch=.18,head=.40,ear=.45,tail=.70,lf=.22,rf=.22,wing=.6,flair=.5}
local happy={squash=.06,lift=.03,pitch=.06,head=.20,ear=.35,tail=.60,flair=.25}
local keys={{0,{}},{.15,curl},{.5,look},{.68,stretch,true},{.95,happy},{1.7,happy},{1.95,{}}}
local function play(p,time)
 local left=keys[1]
 for _,right in keys do
  if left~=right and time<=right[1] then
   local f=math.clamp((time-left[1])/(right[1]-left[1]),0,1)
   if right[3] then f=1-(1-f)^3 else f=ease(f) end
   local seen={}
   for k in left[2] do seen[k]=true end
   for k in right[2] do seen[k]=true end
   for k in seen do local a,b=left[2][k] or 0,right[2][k] or 0;p[k]=(p[k] or 0)+(a+(b-a)*f) end
   return
  end
  left=right
 end
end
local poses={}
function poses.Mend(p,age)
 if age>=1.95 then return end
 play(p,age)
 -- head follows the swirling petals
 if age>.15 and age<.6 then p.look=(p.look or 0)+math.sin(age*14)*.15 end
 -- happy wiggle + tail wag in the sparkle rain
 if age>.95 and age<1.7 then
  local u=1-(age-.95)/.75
  p.tail+=math.sin(age*20)*.35*u;p.roll+=math.sin(age*10)*.03*u;p.lift+=math.abs(math.sin(age*10))*.03*u;p.ear+=math.sin(age*14)*.1*u
 end
end
return poses
