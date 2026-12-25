local P=require(script.Parent.Profiles)
local C=require(script.Parent.Content)
local Behaviors = require(script.MoveBehaviors)
local Abilities = require(script.Abilities)
local Effects = require(script.MoveEffects)
local none = {}
for id, move in C.moveDefinitions do
 local behavior = assert(Behaviors[move.BehaviorId], "Moves."..id.." unknown BehaviorId "..move.BehaviorId)
 assert(move.Class ~= "self" or behavior.selfAction or behavior.resolve or move.Effects, "Moves."..id.." requires a selfAction or resolve hook, or Effects")
 for _, effect in move.Effects or {} do
  assert(Effects.statuses[effect.status] or effect.kind ~= "status", "Moves."..id.." unknown status "..tostring(effect.status))
  assert(Effects.stats[effect.stat] or effect.kind ~= "stat", "Moves."..id.." unknown stat "..tostring(effect.stat))
  assert(Effects.weathers[effect.weather] or effect.kind ~= "weather", "Moves."..id.." unknown weather "..tostring(effect.weather))
 end
end
for id, creature in C.creatureDefinitions do
 assert(Abilities[creature.Ability], "Creatures."..id.." unknown Ability "..tostring(creature.Ability))
 assert(not creature.SecondaryAbility or Abilities[creature.SecondaryAbility], "Creatures."..id.." unknown SecondaryAbility "..tostring(creature.SecondaryAbility))
end
local B={}
function B.team(owner,party,voxels,side)
 local t={owner=owner,side=side,units={},active=1}
 for _,id in party do local v=P.copy(voxels[id]);v.stage=0;table.insert(t.units,v) end
 for i,v in t.units do if v.hp>0 then t.active=i;break end end
 return t
end
function B.enemy(list,lv,side)
 local t={owner="",side=side or 2,units={},active=1}
 for _,s in list do
  table.insert(t.units,P.voxel(s,lv))
 end
 return t
end
function B.new(mode,teams,key)
 local b={id=P.guid(),turn=1,mode=mode,teams=teams,key=key,events={},deadline=os.time()+60,weather=0,field=0}
 for _,t in teams do assert(t.units[t.active].hp>0,"Heal your team first") end
 return b
end
function B.active(b,i) local t=b.teams[i];return t.units[t.active] end
local function event(b,kind,from,to,detail)
 local cue={kind=kind,from=from,to=to,text=detail}
 table.insert(b.events,cue)
 return cue
end
local function switched(b,i,text)
 local v=B.active(b,i)
 event(b,"switch",i,i,text)
 local cue=b.events[#b.events]
 cue.species=v.species;cue.unit=v.id;cue.label=v.nickname or v.species;cue.level=v.level;cue.rare=v.rare==true
end
function B.targets(b,i)
 local out={} for j,t in b.teams do if t.side~=b.teams[i].side and B.active(b,j).hp>0 then table.insert(out,j) end end return out
end
function B.legal(b,i,a)
 assert(not b.outcome and type(a)=="table","Battle finished")
 local v=B.active(b,i)
 assert(v.hp>0,"Voxel fainted")
 if a.kind=="switch" then
  local t=b.teams[i];assert(t.units[a.index] and a.index~=t.active and t.units[a.index].hp>0,"Choose a healthy reserve");return
 end
 assert(a.kind=="move","Choose a move")
 local usable=false for _,id in v.moves do if (v.pp[id] or 0)>0 then usable=true;break end end
 assert((a.move=="Struggle" and not usable) or (table.find(v.moves,a.move) and (v.pp[a.move] or 0)>0),"Move unavailable")
 local other=b.teams[a.target]
 assert(other and other.side~=b.teams[i].side and other.units[other.active].hp>0,"Invalid target")
end
function B.ai(b,i)
 local v=B.active(b,i);local targets=B.targets(b,i);local target=targets[1]
 local maxHP=P.stats(v).hp
 local targetElement=target and C.creatureDefinitions[B.active(b,target).species].Element
 if v.hp<maxHP*.25 and math.random()<.35 then
  for n,u in b.teams[i].units do if n~=b.teams[i].active and u.hp>P.stats(u).hp*.7 then return {kind="switch",index=n} end end
 end
 local best="Struggle";local score=-1
 for _,m in v.moves do if (v.pp[m] or 0)>0 then
  local d=C.moveDefinitions[m];local x=d.Power*(targetElement and (C.match[d.Element] or none)[targetElement] or 1)+math.random()*4
  if (Behaviors[d.BehaviorId].aiHeal or Effects.has(d,"heal") or Effects.has(d,"selfSleep")) and v.hp<maxHP*.4 then x+=22 end
  if x>score then best=m;score=x end
 end end
 return {kind="move",target=target,move=best}
end
local function act(b,i,a)
 local t=b.teams[i];local v=B.active(b,i)
 if v.hp<=0 then return end
 if a.kind=="pass" then return end
 if a.kind=="switch" then t.active=a.index;switched(b,i,"Sent "..B.active(b,i).species);return end
 if v.recharging then v.recharging=nil;event(b,"status",i,i,v.species.." must recharge");return end
 if v.status=="sleep" then
  v.sleepTurns=(v.sleepTurns or 1)-1
  if v.sleepTurns>0 then event(b,"status",i,i,v.species.." is fast asleep");return end
  v.status=nil;v.sleepTurns=nil;v.sleepGuard=nil;event(b,"status",i,i,"Woke up; missed this action");return
 end
 if v.status=="paralyzed" and math.random(100)<=25 then event(b,"status",i,i,v.species.." is paralyzed and can't move");return end
 local charged=false
 if v.charging then a={kind="move",move=v.charging.move,target=v.charging.target};v.charging=nil;charged=true end
 local m=C.moveDefinitions[a.move];local behavior=Behaviors[m.BehaviorId];local target=a.target
 if not target or B.active(b,target).hp<=0 then target=B.targets(b,i)[1] end
 if not target then return end
 if a.move~="Struggle" and not charged then v.pp[a.move]-=1 end
 if not charged and Effects.has(m,"charge") then
  v.charging={move=a.move,target=target}
  event(b,"windup",i,i,a.move).species=v.species
  event(b,"status",i,i,v.species.." is gathering power")
  return
 end
 local u=B.active(b,target)
 local recipient=m.Class=="self" and i or target
 event(b,"windup",i,recipient,a.move).species=v.species
 if m.Class~="self" then event(b,m.Class=="special" and "ranged" or "strike",i,target,a.move) end
 local accuracy=(m.Accuracy-(v.status=="dazed" and 15 or 0))*(m.Class=="self" and 1 or Effects.accMult(v)) -- Howl lowers accuracy stages
 if math.random(100)>accuracy then event(b,"miss",i,recipient,"Missed").move=a.move;return end
 if behavior.resolve then
  behavior.resolve(b,i,target,v,u,m,a.move,event)
  return
 end
 if m.Class=="self" and m.Effects then
  Effects.apply(b,i,target,v,u,m,0,event,P.stats(v).hp,true)
  return
 end
 if m.Class=="self" then
  local hp=behavior.selfAction(v,P.stats(v).hp)
  local recovery=event(b,"heal",i,i,a.move)
  recovery.move=a.move;recovery.hp=hp
  return
 end
 local stat=P.stats(v);local strength=(m.Class=="special" and stat.sp or stat.atk)*Effects.mult(v,m.Class=="special" and "sp" or "atk")
 local affinity=(C.match[m.Element] or none)[C.creatureDefinitions[u.species].Element] or 1
 local crit=math.random(12)==1
 local attackerAbility=Abilities[v.ability] or none
 local defenderAbility=Abilities[u.ability] or none
 local ability=attackerAbility.boostsAttack and attackerAbility.boostsAttack(v,m,b,stat.hp)
 local defenderStats=P.stats(u)
 local power=m.Power+strength*.7-defenderStats.def*Effects.mult(u,"def")*.35
 local rain=b.weather>0 and (b.weatherKind==nil or b.weatherKind=="rain");local sun=b.weather>0 and b.weatherKind=="sun"
 local sky=(rain and m.Element=="ember" and .8 or 1)*(sun and m.Element=="ember" and 1.2 or 1)*(sun and m.Element=="tide" and .8 or 1)
 local asleep=u.status=="sleep" and u.sleepGuard and (1-u.sleepGuard) or 1
 local dmg=math.floor(math.max(2,power)*affinity*(crit and 1.5 or 1)*(ability and 1.25 or 1)/(behavior.ignoresGuard and 1 or (1+.25*(u.stage or 0)))*(b.field>0 and m.Element=="stone" and 1.2 or 1)*sky*asleep)
 if defenderAbility.limitDamage then dmg=defenderAbility.limitDamage(u,defenderStats.hp,dmg) end
 local before=u.hp
 u.hp=math.max(0,u.hp-dmg)
 local hit=event(b,"impact",i,target,tostring(dmg)..(crit and affinity>0 and " critical" or "").." damage")
 hit.move=a.move;hit.hp=u.hp;hit.amount=before-u.hp;hit.immune=affinity==0;hit.critical=crit and affinity>0
 event(b,"damage",i,target,u.species.." • "..u.hp.." HP")
 b.events[#b.events].hp=u.hp
 if affinity~=1 then event(b,"affinity",i,target,affinity==0 and "Immune" or affinity>1 and "Strong hit" or "Resisted") end
 if behavior.afterHit then behavior.afterHit(b,i,target,v,u,dmg,event,stat.hp) end
 if m.Effects and affinity>0 then Effects.apply(b,i,target,v,u,m,before-u.hp,event,stat.hp,false) end
 if u.held=="Charm" and u.hp>0 and u.hp<=defenderStats.hp/3 then u.hp+=5;u.held=nil;event(b,"heal",target,target,"Charm restored 5 HP").hp=u.hp end
end
function B.round(b,commands)
 local order={};b.events={}
 for i,t in b.teams do if B.active(b,i).hp>0 then
  local a=commands[i] or B.ai(b,i)
  if a.kind~="pass" then B.legal(b,i,a) end
  local v=B.active(b,i)
  table.insert(order,{i=i,a=a,priority=a.kind=="switch" and 5 or a.kind=="pass" and 4 or (v.charging and C.moveDefinitions[v.charging.move] or C.moveDefinitions[a.move]).Priority,speed=P.stats(v).speed*Effects.mult(v,"speed")*(v.status=="shocked" and .55 or v.status=="chilled" and .7 or v.status=="paralyzed" and .5 or 1)+((Abilities[v.ability] or none).speedBonus or 0),tie=math.random()})
 end end
 table.sort(order,function(x,y) if x.priority~=y.priority then return x.priority>y.priority elseif x.speed~=y.speed then return x.speed>y.speed else return x.tie>y.tie end end)
 for _,o in order do act(b,o.i,o.a) end
 local alive={}
 for i,t in b.teams do
  local v=B.active(b,i)
  if v.hp>0 and v.status=="burn" then v.hp=math.max(0,v.hp-3);event(b,"damage",i,i,"Burn • "..v.hp.." HP");b.events[#b.events].hp=v.hp end
  if v.hp>0 and v.status=="poisoned" then
   v.poisonCount=(v.poisonCount or 0)+1
   v.hp=math.max(0,v.hp-math.max(1,math.floor(P.stats(v).hp*v.poisonCount/16)));event(b,"damage",i,i,"Poison • "..v.hp.." HP");b.events[#b.events].hp=v.hp
  end
  if v.hp>0 and b.weather>0 and (b.weatherKind=="sand" or b.weatherKind=="hail") then
   local immune=C.creatureDefinitions[v.species].Element==(b.weatherKind=="sand" and "stone" or "ice")
   if not immune then v.hp=math.max(0,v.hp-2);event(b,"damage",i,i,(b.weatherKind=="sand" and "Sandstorm" or "Hail").." • "..v.hp.." HP");b.events[#b.events].hp=v.hp end
  end
  local ability=Abilities[v.ability] or none
  if v.hp>0 and ability.endTurn then ability.endTurn(v,P.stats(v).hp) end
  if v.hp<=0 then
   event(b,"faint",i,i,v.species.." fainted")
   for n,res in t.units do if res.hp>0 then t.active=n;switched(b,i,res.species.." steps in");break end end
  end
  if B.active(b,i).hp>0 then alive[t.side]=true end
 end
 if not alive[1] and not alive[2] then b.outcome="Draw" elseif not alive[1] then b.outcome="Side2" elseif not alive[2] then b.outcome="Side1" end
 b.turn+=1;b.deadline=os.time()+60;b.weather=math.max(0,b.weather-1);b.field=math.max(0,b.field-1)
 if b.weather==0 then b.weatherKind=nil end
end
function B.sync(p,t)
 for _,u in t.units do
  local v=p.voxels[u.id]
  if v then v.hp=u.hp;v.status=u.status;v.pp=P.copy(u.pp);v.held=u.held end
 end
end
return B
