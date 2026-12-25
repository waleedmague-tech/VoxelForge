-- Passive ability hooks. All numerical rules match the authored battle balance.
return {
 Kindle = {boostsAttack = function(actor, move, battle, maxHP)
  return move.Element == "ember" and actor.hp < maxHP / 2
 end},
 Current = {boostsAttack = function(actor, move, battle)
  return battle.weather > 0 and (battle.weatherKind == nil or battle.weatherKind == "rain") and move.Element == "tide"
 end},
 Sturdy = {limitDamage = function(target, maxHP, damage)
  if target.hp == maxHP then return math.min(damage, target.hp - 1) end
  return damage
 end},
 Tailwind = {speedBonus = 2},
 Quickstep = {speedBonus = 2},
 Regrowth = {endTurn = function(actor, maxHP)
  if actor.hp > 0 then actor.hp = math.min(maxHP, actor.hp + 1) end
 end},
}
