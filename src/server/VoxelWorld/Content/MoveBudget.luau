-- Move power budget. Every move with a Tier spends points on power and effects; drawbacks give points back.
-- A move over its tier's budget, or an effect a tier may not have, is reported by MoveBudget.check.
-- Tier: "common" | 1 | 2 | 3 | 4 | "trademark" (one species, learned early) | "signature" (one legendary or final form) | "support"
local Budget = {}

Budget.limits = {common = 10, [1] = 12, [2] = 18, [3] = 26, [4] = 36, trademark = 16, signature = 40, support = 22}

-- points per 1% chance of each status on the foe
local statusCost = {sleep = .30, paralyzed = .20, burn = .12, shocked = .12, poisoned = .10, chilled = .10, dazed = .08}

-- which tiers may use which effects (the user's rule: low, common moves only deal damage)
local plainOnly = {common = true, [1] = true}
local heavyStatus = {sleep = true, paralyzed = true}
local heavyAllowed = {[3] = true, [4] = true, trademark = true, signature = true, support = true}

local function effectCost(e, isSelfMove)
 local chance = (e.chance or 100) / 100
 local onSelf = e.target == "self" or (e.target == nil and isSelfMove)
 local k = e.kind
 if k == "status" then
  local c = (statusCost[e.status] or .1) * (e.chance or 100)
  return onSelf and -c or c
 elseif k == "stat" then
  local good = (onSelf and e.stages > 0) or (not onSelf and e.stages < 0)
  return (good and 5 or -4) * math.abs(e.stages) * chance
 elseif k == "weather" then return 6
 elseif k == "drain" then return (e.percent or 33) / 8
 elseif k == "heal" then return (e.percent or 50) / 5
 elseif k == "selfSleep" then return (e.heal or 100) / 5 + (e.guard or 0) / 10 - (e.turns or 2) * 7
 elseif k == "recoil" then return -(e.percent or 25) / 5
 elseif k == "recharge" then return -10
 elseif k == "charge" then return -8
 end
 return 0
end

function Budget.points(move)
 local isSelf = move.Class == "self"
 local p = (move.Power or 0) + (100 - (move.Accuracy or 100)) / -5 + (move.Priority or 0) * 6
 for _, e in move.Effects or {} do p += effectCost(e, isSelf) end
 return math.floor(p * 10 + .5) / 10
end

function Budget.check(id, move)
 local issues = {}
 local tier = move.Tier
 if tier == nil then return nil, nil, issues end -- legacy move, not budgeted yet
 local limit = Budget.limits[tier]
 if not limit then table.insert(issues, id..": unknown Tier "..tostring(tier)); return nil, nil, issues end
 local points = Budget.points(move)
 if points > limit then table.insert(issues, ("%s: %.1f points over tier %s budget %d"):format(id, points, tostring(tier), limit)) end
 if plainOnly[tier] and (move.Effects and #move.Effects > 0 or (move.BehaviorId or "direct") ~= "direct") then
  table.insert(issues, id..": tier "..tostring(tier).." moves deal plain damage only")
 end
 for _, e in move.Effects or {} do
  if e.kind == "status" and heavyStatus[e.status] and not heavyAllowed[tier] and e.target ~= "self" then
   table.insert(issues, id..": "..e.status.." is reserved for tier 3+, trademark, signature and support moves")
  end
  if tier == 2 and e.kind == "status" and (e.chance or 100) > 20 then
   table.insert(issues, id..": tier 2 status effects are capped at a 20% chance")
  end
 end
 return points, limit, issues
end

function Budget.checkAll(moves)
 local all = {}
 for id, move in moves do
  local _, _, issues = Budget.check(id, move)
  for _, line in issues do table.insert(all, line) end
 end
 table.sort(all)
 return all
end

return Budget
