-- Rush (cute, 2026-12-01): butt wiggle -> crouch -> ZOOM -> BONK (contact 1.06) -> rebound hop home with a full BACKFLIP
-- -> land squash -> proud. Beats Fox.Rush = {.78,.28,1.12}. `forward` is a fraction of the gap to the foe (scaled by reach).
local function ease(t) t=math.clamp(t,0,1);return t*t*(3-2*t) end
local TAU=math.pi*2
local wiggle={squash=-.06,lift=-.03,pitch=-.10,head=-.06,ear=.25,tail=.55,lb=.14,rb=.14,lf=-.06,rf=-.06}
local crouch={forward=-.05,squash=-.15,lift=-.09,pitch=-.22,head=-.16,ear=-.40,tail=.30,lb=.55,rb=.55,lf=.22,rf=.22}
local zoom={forward=.55,squash=.10,lift=.10,pitch=.04,head=-.12,ear=-.65,tail=-.45,lf=.65,rf=.65,lb=-.55,rb=-.55}
local bonk={forward=.90,squash=-.14,lift=.04,pitch=-.18,head=-.30,ear=-.35,tail=-.2,lf=.35,rf=.35,lb=-.2,rb=-.2}
local rebound={forward=.80,squash=.12,lift=.10,pitch=.10,head=.15,ear=.30,tail=.40,lf=-.2,rf=-.2,lb=.3,rb=.3}
local air={forward=.20,squash=.05,lift=.05,head=.10,ear=.35,tail=.55,lf=-.35,rf=-.35,lb=.35,rb=.35}
local land={forward=0,squash=-.18,lift=-.06,pitch=-.06,head=-.08,ear=-.10,tail=.30,lf=-.15,rf=-.15,lb=.15,rb=.15}
local bounce={squash=.07,lift=.04,pitch=.03,head=.10,ear=.30,tail=.45,lf=-.04,rf=-.04,lb=.05,rb=.05}
local settle={squash=-.04,lift=-.015,pitch=-.02,head=-.03,ear=.05,tail=.35,lb=.04,rb=.04}
local proud={squash=.05,lift=.025,pitch=.08,head=.22,ear=.32,tail=.55,flair=.25}
local relax={squash=.015,pitch=.03,head=.08,ear=.12,tail=.22,flair=.08}
-- landing -> idle (v2, user: "too abrupt"): land squash -> springy bounce -> small settle dip -> proud -> relax -> ease out to idle
-- well before the acting window ends (beats recover 1.12 -> window 2.18 s), so nothing snaps.
local keys={{0,{}},{.12,wiggle},{.70,wiggle},{.78,crouch,true},{.90,zoom,true},{1.06,bonk,true},{1.14,rebound},{1.52,air},{1.60,land},{1.70,bounce},{1.80,settle},{1.92,proud},{2.04,relax},{2.16,{}}}
local function play(p,time,fwd)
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
    p[k]=(p[k] or 0)+(a+(b-a)*f)*(k=="forward" and fwd or 1)
   end
   return
  end
  left=right
 end
end
local poses={}
function poses.Rush(p,age,reach)
 if age>=2.16 then return end
 play(p,age,math.max(.3,reach or 1))
 -- butt wiggle: hips roll side to side, tail swishes, ears bounce
 if age>.1 and age<.74 then
  local u=math.sin(math.pi*math.clamp((age-.1)/.64,0,1))
  p.roll+=math.sin(age*26)*.12*u;p.twist=(p.twist or 0)+math.sin(age*26)*.10*u
  p.tail+=math.sin(age*26+1)*.45*u;p.ear+=math.sin(age*13)*.12*u;p.lift+=math.abs(math.sin(age*13))*.03*u
 end
 -- zoom: little speed shiver
 if age>.8 and age<1.06 then p.roll+=math.sin(age*60)*.03 end
 -- rebound hop home: high arc + a full BACKFLIP (constant speed after a short ease-in, lands upright)
 if age>1.12 and age<1.6 then
  local u=(age-1.12)/.48
  p.lift+=math.sin(math.pi*u)*1.8 -- high arc so the whole flip happens in the air
  -- ease in AND out: half linear spin + half sine ease, so the flip slows into the landing instead of stopping dead
  local e=.5*u+.5*(1-math.cos(math.pi*u))/2
  p.pitch+=TAU*e
 end
 -- proud wag after landing
 if age>1.64 and age<2.14 then local u=math.sin(math.pi*(age-1.64)/.5);p.tail+=math.sin(age*18)*.28*u;p.ear+=math.sin(age*9)*.06*u end
end
return poses
