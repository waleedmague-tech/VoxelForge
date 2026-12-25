-- Hand-authored poses for Fox's Rush, its target, and Fox's Flare.
local pi=math.pi
local function ease(t) t=math.clamp(t,0,1);return t*t*(3-2*t) end
-- Rush (ghost wolf version, see FoxRushGhostWolf): the fox rears and howls with the spirit,
-- rakes the ground twice on the scrape beats (.245/.535, the second one splits the ground),
-- coils, then a low arcing leap ends in a right-claw swipe at contact (1.06) and a rebound hop home.
-- Forward travel is expressed as a fraction of the gap to the defender.
local rushLaunch={
 {0,{}},
 {.07,{lift=.03,pitch=.10,head=.22,ear=-.10,tail=.25,rf=.20}},
 {.17,{lift=.09,pin=-.55,pitch=.24,head=.52,look=.06,ear=-.34,tail=.48,rf=.42,lf=.30,lb=-.12,rb=-.10,squash=.04}},
 {.215,{lift=.07,pin=-.55,pitch=.16,head=.30,ear=-.25,tail=.40,rf=.96,lf=.18,lb=-.05,rb=.06,roll=.10}},
 {.245,{lift=-.04,pitch=-.20,head=-.16,roll=.14,twist=.06,rf=-.58,lf=.14,lb=.26,rb=.20,tail=.12,ear=-.22,squash=-.06},true},
 {.31,{lift=-.02,pitch=-.13,head=-.10,roll=.09,rf=-.40,lf=.10,lb=.24,rb=.18,tail=.06,ear=-.18}},
 {.43,{lift=.05,pin=-.45,pitch=.10,head=.10,roll=-.10,lf=.98,rf=-.08,lb=.18,rb=.26,tail=.30,ear=-.26}},
 {.505,{lift=.06,pin=-.45,pitch=.14,head=.02,roll=-.14,twist=-.06,lf=1.05,rf=.05,lb=.22,rb=.30,tail=.36,ear=-.30}},
 {.535,{lift=-.07,pitch=-.27,head=-.24,roll=-.17,twist=-.08,lf=-.66,rf=.12,lb=.38,rb=.30,tail=-.06,ear=-.30,squash=-.08},true},
 {.60,{lift=-.06,pitch=-.24,head=-.20,roll=-.10,lf=-.46,rf=.10,lb=.42,rb=.36,tail=-.04,ear=-.28}},
 {.70,{forward=-.09,lift=-.17,pin=-.30,pitch=-.36,head=-.26,lf=.28,rf=.24,lb=.80,rb=.74,tail=-.20,ear=-.36,squash=-.10}},
 {.78,{forward=-.10,lift=-.18,pin=-.30,pitch=-.38,head=-.28,lf=.30,rf=.26,lb=.84,rb=.78,tail=-.24,ear=-.38,squash=-.11}},
 {.83,{forward=.10,lift=.10,pin=-.70,pitch=.10,head=-.22,lf=.40,rf=.55,lb=-.92,rb=-.84,tail=.34,ear=-.40,squash=.07},true},
 {.93,{forward=.50,lift=.26,pin=-.80,pitch=-.06,head=-.12,side=-.05,roll=-.08,lf=.70,rf=.82,lb=-.55,rb=-.62,tail=.42,ear=-.40,squash=.05},true},
 {1.012,{forward=.86,lift=.14,pin=-.66,pitch=-.22,head=-.04,side=-.04,roll=.06,twist=.08,lf=.50,rf=1.05,lb=.20,rb=.05,tail=.16,ear=-.30},true},
}
local rushContact={forward=1,lift=.06,pin=-.25,pitch=-.30,head=.06,roll=.20,twist=.16,lf=.55,rf=.95,lb=-.26,rb=-.40,tail=-.30,ear=-.22}
local rushHitKeys={
 { 1.060,rushContact,true },
 { 1.120,{forward=.98,lift=.02,pin=-.30,pitch=-.26,head=-.06,roll=.30,twist=.24,lf=.40,rf=-.30,lb=-.20,rb=-.32,tail=-.48,ear=-.25} },
 { 1.200,{forward=.70,lift=.30,pin=-.85,pitch=.20,head=.18,roll=-.10,twist=.10,lf=.55,rf=.50,lb=.40,rb=.32,tail=.40,ear=-.10} },
 { 1.290,{forward=.18,lift=.12,pin=-.60,pitch=.10,head=.22,roll=-.06,lf=-.30,rf=-.22,lb=.20,rb=.12,tail=.30,ear=.20} },
 { 1.340,{forward=.02,lift=-.05,pitch=-.06,head=.30,look=.10,lf=.12,rf=.10,lb=-.08,rb=-.06,tail=.35,ear=.36,squash=-.07} },
 { 1.400,{head=.08,ear=.12,tail=.10} },
}
local rushMissKeys={
 { 1.060,{forward=.97,lift=.10,pin=-.55,side=-.40,roll=-.22,pitch=-.30,twist=-.12,lf=.88,rf=.98,lb=-.19,rb=-.32,tail=.18,ear=-.30},true },
 { 1.142,{forward=.88,lift=-.12,pin=-.54,side=-.52,roll=-.32,pitch=-.24,lf=.40,rf=-.20,lb=.39,rb=.24,tail=-.55,ear=-.36} },
 { 1.244,{forward=.39,lift=.10,pin=-.43,side=-.22,roll=.18,head=.23,look=.27,lf=-.30,rf=.43,lb=.28,rb=-.20,tail=-.20} },
 { 1.328,{forward=.06,head=.27,look=.20,ear=.32,lf=.31,rf=-.29,lb=-.18,rb=.16,tail=.19} },
 { 1.400,{} },
}
local defenderHit={
 {0,{forward=0,pitch=.12,head=.37,roll=.19,wing=-.27,ear=-.35}},
 {.22,{forward=0,pitch=.12,head=.37,roll=.19,wing=-.27,ear=-.35}},
 {.43,{forward=-.37,pitch=.25,head=.24,roll=.32,wing=.52,lf=.40,rb=-.43,tail=-.31,lift=.06,pin=-.27}},
 {.73,{forward=-.17,pitch=-.13,head=.09,roll=-.19,wing=.23,rf=.26,lb=-.35,tail=.18}},
 {1,{}},
}
local defenderDodge={
 {0,{}},
 {.22,{side=-.26,pitch=-.12,roll=-.31,twist=.24,wing=.25,lf=.48,rb=-.44}},
 {.43,{side=-.63,lift=.12,pin=-.42,roll=-.23,head=.19,look=.39,wing=.44,rf=.32,lb=-.38}},
 {.72,{side=-.32,pitch=.08,roll=.18,head=.13,wing=.20,lf=-.28,rb=.31}},
 {1,{}},
}

local function applyKeyPair(p,left,right,time,forwardScale,strength)
 local fraction=math.clamp((time-left[1])/(right[1]-left[1]),0,1)
 if not right[3] then fraction=ease(fraction) end
 for field,value in p do
  local from=left[2][field] or 0
  local to=right[2][field] or 0
  if from~=0 or to~=0 then
   p[field]=value+(from+(to-from)*fraction)*strength*(field=="forward" and forwardScale or 1)
  end
 end
end

local function playKeys(p,keys,time,forwardScale,strength,previous)
 local left=previous or keys[1]
 for _,right in keys do
  if left~=right and time<=right[1] then
   applyKeyPair(p,left,right,time,forwardScale,strength)
   return
  end
  left=right
 end
end

local poses={}
function poses.Rush(p,age,reach,outcome,beat)
  local reachScale=reach or 1
  if age<=rushLaunch[#rushLaunch][1] then
   playKeys(p,rushLaunch,age,reachScale,1)
  else
   playKeys(p,outcome=="miss" and rushMissKeys or rushHitKeys,age,reachScale,1,rushLaunch[#rushLaunch])
  end
end
function poses.Flare(p,age,reach,outcome,beat)
 local prep,travel,recover=table.unpack(beat)
  local wind=ease(age/prep)
  local flight=ease((age-prep)/travel)
  local rest=ease((age-prep-travel)/recover)
  local recoil=math.sin(pi*ease((age-prep)/(.55*travel)))
  local hold=wind*(1-rest)
  p.forward-=.095*hold+.13*recoil
  p.pitch-=.12*hold
  p.head-=.19*hold+.16*recoil
  p.jaw+=.38*wind*(1-flight)
  p.ear-=.24*hold;p.tail-=.26*recoil
end
function poses.rushHit(p,t,critical)
 playKeys(p,defenderHit,t,1,critical and 1.14 or 1)
end
function poses.rushDodge(p,t)
 playKeys(p,defenderDodge,t,1,1)
end
return poses
