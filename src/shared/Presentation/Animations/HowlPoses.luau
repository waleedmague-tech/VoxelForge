-- Howl (2026-12-01, shared support move, same for every Voxelmon): crouch -> big inhale -> head thrown up, jaw wide,
-- body shaking with the howl -> proud settle. Beats {.55,.30,1.15}: howl starts .55, all keys back to idle by 1.95 (window 2.0).
local function ease(t) t=math.clamp(t,0,1);return t*t*(3-2*t) end
local crouch={squash=-.14,lift=-.06,pitch=-.16,head=-.28,ear=-.35,tail=-.2,lf=.25,rf=.25,lb=.18,rb=.18}
local inhale={squash=.09,lift=.02,pitch=.1,head=.18,jaw=.18,ear=.05,tail=.2,lf=-.05,rf=-.05}
local howl={squash=.12,lift=.06,pitch=.22,head=.75,jaw=.95,ear=-.55,tail=.55,lf=-.32,rf=-.32,lb=.12,rb=.12,flair=.35}
local hold={squash=.08,lift=.04,pitch=.18,head=.62,jaw=.8,ear=-.45,tail=.45,lf=-.25,rf=-.25,flair=.25}
local proud={squash=.04,lift=.02,pitch=.06,head=.2,jaw=.05,ear=.25,tail=.4,flair=.1}
local keys={{0,{}},{.3,crouch,true},{.5,inhale},{.6,howl,true},{1.25,hold},{1.5,proud},{1.95,{}}}
local function play(p,time)
 local left=keys[1]
 for _,right in keys do
  if left~=right and time<=right[1] then
   local f=math.clamp((time-left[1])/(right[1]-left[1]),0,1)
   if right[3] then f=1-(1-f)^3 else f=ease(f) end
   local seen={}
   for k in left[2] do seen[k]=true end
   for k in right[2] do seen[k]=true end
   for k in seen do local a,b=left[2][k] or 0,right[2][k] or 0; p[k]=(p[k] or 0)+(a+(b-a)*f) end
   return
  end
  left=right
 end
end
local poses={}
function poses.Howl(p,age)
 if age>=1.95 then return end
 play(p,age)
 -- the howl shakes the whole body (fast, small), fading out by the settle
 if age>.58 and age<1.3 then
  local u=math.sin(math.pi*math.clamp((age-.58)/.72,0,1))
  p.head+=math.sin(age*58)*.035*u; p.roll+=math.sin(age*47)*.025*u; p.squash+=math.sin(age*64)*.012*u
  p.ear+=math.sin(age*31)*.06*u; p.tail+=math.sin(age*22)*.12*u
 end
 -- inhale: chest swells a touch
 if age>.3 and age<.6 then p.squash+=math.sin(math.pi*(age-.3)/.3)*.03 end
end
return poses
