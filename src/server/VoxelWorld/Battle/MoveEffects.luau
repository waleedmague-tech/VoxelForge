-- Data-driven move effects. A move definition may carry Effects = { {kind=..., ...}, ... } next to its BehaviorId.
-- Each effect: chance (1-100, default 100) and target ("foe" | "self", default "foe" for damaging moves, "self" for self moves).
--   status     {status="burn"|"paralyzed"|"poisoned"|"sleep"|"chilled"|"shocked"|"dazed", turns=2 (sleep only)}
--   stat       {stat="atk"|"def"|"sp"|"speed"|"acc", stages=-1..+2}   (acc: -1 = hits 3/4 as often, -2 = 3/5, -3 = 1/2)
--   weather    {weather="rain"|"sun"|"sand"|"hail", turns=5}
--   drain      {percent=33}   heal the attacker by a share of the damage dealt
--   recoil     {percent=25}   the attacker loses a share of the damage dealt
--   heal       {percent=50}   restore a share of max HP
--   selfSleep  {turns=2, heal=100, guard=50}   heal, then sleep; takes guard% less damage while asleep (Hibernate)
--   recharge   {}             the attacker loses its next action
--   charge     {}             the move spends a turn gathering power, then hits on the next action
local E = {}

E.statuses = {burn = true, paralyzed = true, poisoned = true, sleep = true, chilled = true, shocked = true, dazed = true}
E.stats = {atk = true, def = true, sp = true, speed = true, acc = true} -- acc: Pokemon-style accuracy stages (Howl)
E.weathers = {rain = true, sun = true, sand = true, hail = true}

-- stage multiplier, Pokemon style: +1 = 1.5x, +2 = 2x, -1 = 0.67x, -2 = 0.5x
function E.mult(unit, stat)
 local s = unit.mods and unit.mods[stat] or 0
 return s >= 0 and (2 + s) / 2 or 2 / (2 - s)
end

local function roll(effect)
 return math.random(100) <= (effect.chance or 100)
end

-- does this move need a turn to charge before it hits?
function E.has(move, kind)
 for _, effect in move.Effects or {} do if effect.kind == kind then return effect end end
end

function E.apply(b, i, j, actor, target, move, damage, emit, actorMaxHP, isSelf)
 for _, effect in move.Effects or {} do
  local onSelf = effect.target == "self" or (effect.target == nil and isSelf)
  local unit, slot = actor, i
  if not onSelf then unit, slot = target, j end
  local kind = effect.kind
  if kind == "charge" then continue end
  if not onSelf and (not unit or unit.hp <= 0) then continue end
  if not roll(effect) then continue end
  if kind == "status" then
   if not unit.status then
    unit.status = effect.status
    if effect.status == "sleep" then unit.sleepTurns = effect.turns or 2 end
    if effect.status == "poisoned" then unit.poisonCount = 0 end
    emit(b, "status", i, slot, unit.species.." is "..effect.status)
   end
  elseif kind == "stat" then
   unit.mods = unit.mods or {}
   local before = unit.mods[effect.stat] or 0
   local after = math.clamp(before + effect.stages, -3, 3)
   if after ~= before then
    unit.mods[effect.stat] = after
    local word = ({atk = "Attack", def = "Defense", sp = "Special", speed = "Speed", acc = "Accuracy"})[effect.stat] or effect.stat
    emit(b, "status", i, slot, unit.species.."'s "..word..(after > before and " rose" or " fell"))
   end
  elseif kind == "weather" then
   b.weather = effect.turns or 5
   b.weatherKind = effect.weather
   emit(b, "status", i, i, ({rain = "Rain began to fall", sun = "The sun blazes", sand = "A sandstorm kicks up", hail = "Hail starts to fall"})[effect.weather] or effect.weather)
  elseif kind == "drain" then
   if damage > 0 then actor.hp = math.min(actorMaxHP, actor.hp + math.ceil(damage * (effect.percent or 33) / 100)) end
  elseif kind == "recoil" then
   if damage > 0 then
    actor.hp = math.max(0, actor.hp - math.max(1, math.floor(damage * (effect.percent or 25) / 100)))
    emit(b, "damage", i, i, "Recoil • "..actor.hp.." HP").hp = actor.hp
   end
  elseif kind == "heal" then
   unit.hp = math.min(actorMaxHP, unit.hp + math.ceil(actorMaxHP * (effect.percent or 50) / 100))
   local cue = emit(b, "heal", i, slot, move.DisplayName or "Recovered"); cue.hp = unit.hp
  elseif kind == "selfSleep" then
   actor.hp = math.min(actorMaxHP, actor.hp + math.ceil(actorMaxHP * (effect.heal or 100) / 100))
   local cue = emit(b, "heal", i, i, move.DisplayName or "Recovered"); cue.hp = actor.hp
   actor.status = "sleep"; actor.sleepTurns = effect.turns or 2; actor.sleepGuard = (effect.guard or 0) / 100
   emit(b, "status", i, i, actor.species.." fell into a deep sleep")
  elseif kind == "recharge" then
   actor.recharging = true
  end
 end
end


-- accuracy stage multiplier, Pokemon style: +1 = 4/3, -1 = 3/4, -2 = 3/5, -3 = 1/2
function E.accMult(unit)
 local s = unit.mods and unit.mods.acc or 0
 return s >= 0 and (3 + s) / 3 or 3 / (3 - s)
end

return E
