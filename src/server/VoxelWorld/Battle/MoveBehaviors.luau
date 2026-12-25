-- Hooks execute only after battle legality and accuracy have been checked.
-- resolve can own a complete custom resolution. afterHit runs after standard damage and before held-item recovery.
local function inflict(status)
 return function(b, actorSlot, targetSlot, actor, target, damage, emit)
  if damage > 0 and not target.status and math.random(100) <= 35 then
   target.status = status
   emit(b, "status", actorSlot, targetSlot, target.species.." is "..status)
  end
 end
end

local behaviors = {
 direct = {},
 wind = {}, -- Gust has no secondary gameplay effect.
 pierce = {ignoresGuard = true},
 guard = {selfAction = function(actor)
  actor.stage = math.min(3, (actor.stage or 0) + 1)
 end},
 heal = {selfAction = function(actor, maxHP)
  actor.hp = math.min(maxHP, actor.hp + 12)
  return actor.hp
 end, aiHeal = true},
 shock = {afterHit = inflict("shocked")},
 chill = {afterHit = inflict("chilled")},
 daze = {afterHit = inflict("dazed")},
 sleep = {afterHit = function(b, i, j, actor, target, damage, emit)
  if damage > 0 then target.status = "sleep"; emit(b, "status", i, j, "Asleep") end
 end},
 burn = {afterHit = function(b, i, j, actor, target, damage, emit)
  if damage > 0 and math.random() < .4 then target.status = "burn"; emit(b, "status", i, j, "Burning") end
 end},
 drain = {afterHit = function(b, i, j, actor, target, damage, emit, maxHP)
  if damage > 0 then actor.hp = math.min(maxHP, actor.hp + math.ceil(damage / 3)) end
 end},
 rain = {afterHit = function(b) b.weather = 4 end},
 field = {afterHit = function(b) b.field = 4 end},
 recoil = {afterHit = function(b, i, j, actor, target, damage, emit)
  actor.hp = math.max(0, actor.hp - 3)
  emit(b, "damage", i, i, "Recoil • "..actor.hp.." HP").hp = actor.hp
 end},
}
return behaviors
