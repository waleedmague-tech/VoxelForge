local C={}
C.partyLimit=6
C.collectionLimit=48
C.stackLimit=99
require(script.Catalog).install(C, script)
C.match={leaf={tide=2,ember=.5},ember={leaf=2,tide=.5},stone={ember=2,air=0},tide={stone=2,leaf=.5},air={leaf=2},electric={tide=2,air=2,stone=.5},ice={leaf=2,air=2,ember=.5},psychic={stone=1.5},ghost={plain=.5}}
local encounters = require(script.Encounters)
C.zones, C.loot, C.trainers = encounters.zones, encounters.loot, encounters.trainers
local economy = require(script.Economy)
C.items, C.recipes, C.shops = economy.items, economy.recipes, economy.shops
C.quest={species=2,trainer="Scout",reward=24}
function C.surveySpeciesText()
 return C.quest.species==2 and "two" or tostring(C.quest.species)
end
function C.surveyDescription()
 return "Catch "..C.surveySpeciesText().." species and defeat "..C.quest.trainer
end
function C.canCompleteSurvey(caught,badges)
 return caught>=C.quest.species and badges[C.trainers[C.quest.trainer].badge]==true
end
local function whole(value, minimum)
 return type(value) == "number" and value < math.huge and value >= minimum and value % 1 == 0
end

function C.validate(models)
 for id, move in C.moves do
  local where = "Content.moves." .. id
  assert(type(move[1]) == "string" and move[1] ~= "", where .. " requires an element")
  assert(move[2] == "physical" or move[2] == "special" or move[2] == "self", where .. " has an unknown class")
  assert(whole(move[3], 0), where .. " has invalid power")
  assert(whole(move[4], 0) and move[4] <= 100, where .. " accuracy must be 0–100")
  assert(type(move[5]) == "number" and move[5] % 1 == 0, where .. " requires a finite integer priority")
  assert(whole(move[6], 1), where .. " requires positive uses")
 end
 for id, species in C.species do
  if models and not models:FindFirstChild(species[1]) then warn("Voxel model missing: " .. species[1]) end
  for slot = 3, 7 do assert(whole(species[slot], 1), "Content.species." .. id .. " invalid stat at " .. slot) end
  assert(type(species[9]) == "table" and #species[9] > 0, "Content.species." .. id .. " requires at least one learnable move")
  local seen = {}
  for _, move in species[9] do
   assert(C.moves[move] and not seen[move], "Content.species." .. id .. " unknown or duplicate move " .. tostring(move))
   seen[move] = true
  end
 end
 for id,e in C.evolution do
  local method,requirement,target=table.unpack(e)
  local valid=method=="item" and C.items[requirement]~=nil
   or method=="trade" or (method=="level" or method=="friendship") and whole(requirement,1)
  assert(valid and C.species[target] and target~=id,"Content.evolution."..id.." invalid method, requirement or target")
 end
 for id, list in C.zones do
  assert(#list > 0, "Content.zones." .. id .. " requires a spawn")
  for index, entry in list do
   assert(C.species[entry[1]] and whole(entry[2], 1) and whole(entry[3], 1) and whole(entry[4], entry[3]), "Content.zones." .. id .. " invalid spawn at " .. index)
  end
 end
 local badges={}
 for id,trainer in C.trainers do
  assert(type(trainer.badge)=="string" and trainer.badge~="","Content.trainers."..id.." missing badge")
  badges[trainer.badge]=true
 end
 for id, trainer in C.trainers do
  assert(not trainer.needs or badges[trainer.needs],"Content.trainers."..id.." unknown prerequisite badge")
  assert(#trainer.team > 0 and whole(trainer.level, 1) and whole(trainer.reward, 0), "Content.trainers." .. id .. " invalid team, level or reward")
  for _, species in trainer.team do assert(C.species[species], "Content.trainers." .. id .. " unknown species " .. tostring(species)) end
 end
 assert(C.trainers[C.quest.trainer] and whole(C.quest.reward, 0) and whole(C.quest.species, 1), "Content.quest has an invalid trainer, reward or species goal")
 for id, item in C.items do assert(whole(item[1], 0), "Content.items." .. id .. " requires a nonnegative price") end
 local offered = {}
 for _, id in C.shops do
  assert(C.items[id] and not offered[id], "Content.shops has unknown or duplicate item " .. tostring(id))
  offered[id] = true
 end
 for item, recipe in C.recipes do
  assert(C.items[item] and next(recipe), "Content.recipes." .. item .. " requires an output and ingredients")
  for ingredient, quantity in recipe do assert(C.items[ingredient] and whole(quantity, 1), "Content.recipes." .. item .. " invalid ingredient " .. tostring(ingredient)) end
 end
 for zone in C.zones do assert(type(C.loot[zone])=="table","Content.loot."..zone.." requires a reward table (may be empty)") end
 for zone, rewards in C.loot do
  assert(C.zones[zone], "Content.loot has unknown zone " .. zone)
  for id, quantity in rewards do assert(C.items[id] and whole(quantity, 1), "Content.loot." .. zone .. " invalid reward " .. tostring(id)) end
 end
end
C.collectionRewards={
 standard={1,3,6,9},
 rare={1,2,4,6},
 coins={15,35,65,100},
}
return C
