-- Harden: same cute plant-and-puff body motion as Brace.
-- Brace: cute "plant paws, puff up, hop as the shield pops, proud wiggle". Beats Fox.Brace = {.55,.20,.95}.
local function ease(t) t=math.clamp(t,0,1);return t*t*(3-2*t) end
local plant={squash=-.15,lift=-.05,head=-.14,ear=-.38,tail=.12,lf=-.22,rf=-.22,lb=.16,rb=.16,pitch=-.03}
local gather={squash=.10,lift=.02,pitch=.08,head=.20,ear=.10,tail=.45,flair=.3,lf=-.10,rf=-.10,wing=.3}
local pop={squash=.18,lift=.14,pitch=.12,head=.30,ear=.48,tail=.85,lf=.28,rf=.28,lb=-.12,rb=-.12,wing=.7,flair=.55}
local proud={squash=.05,lift=.03,pitch=.07,head=.22,ear=.32,tail=.55,lf=-.06,rf=-.06,flair=.2}
local keys={{0,{}},{.12,plant},{.45,gather},{.58,pop,true},{.80,proud},{1.45,proud},{1.7,{}}}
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
function poses.Harden(p,age)
 if age>=1.7 then return end
 play(p,age)
 -- little shiver while gathering
 if age>.2 and age<.55 then local u=(age-.2)/.35;p.roll+=math.sin(age*48)*.02*u;p.ear+=math.sin(age*40)*.08*u end
 -- happy tail wag + tiny bounce while the shield wobbles
 if age>.8 and age<1.5 then
  local u=1-(age-.8)/.7
  p.tail+=math.sin(age*22)*.35*u;p.lift+=math.abs(math.sin(age*11))*.03*u;p.head+=math.sin(age*11)*.04*u
 end
end
return poses
