-- Compile named authoring records into the stable arrays used by existing clients and saves.
local Catalog = {}
local statNames = {"HP", "Attack", "Defense", "Special", "Speed"}

local function read(folder)
 local records = {}
 for _, child in folder:GetChildren() do
  if child:IsA("ModuleScript") then
   assert(records[child.Name] == nil, folder:GetFullName().." has duplicate ID "..child.Name)
   local definition = require(child)
   assert(type(definition) == "table", child:GetFullName().." must return a definition table")
   records[child.Name] = definition
  end
 end
 return records
end

function Catalog.install(content, owner)
 content.moveDefinitions = read(owner.Moves)
 content.moves = {}
 for id, move in content.moveDefinitions do
  assert(type(move.BehaviorId) == "string" and move.BehaviorId ~= "", "Moves."..id.." requires BehaviorId")
  local legacy = {move.Element, move.Class, move.Power, move.Accuracy, move.Priority, move.Uses}
  if move.BehaviorId ~= "direct" then legacy[7] = move.BehaviorId end
  content.moves[id] = legacy
 end

 local definitions = read(owner.Creatures)
 local resolving = {}
 content.creatureDefinitions = {}
 content.species = {}
 content.evolution = {}
 content.secondaryAbility = {}
 content.dispositions = {}
 local function resolve(id)
  local known = content.creatureDefinitions[id]
  if known then return known end
  local raw = assert(definitions[id], "Missing base creature "..tostring(id))
  assert(not resolving[id], "Cycle in Creatures."..id..".BaseSpecies")
  resolving[id] = true
  local base = raw.BaseSpecies and resolve(raw.BaseSpecies)
  local creature = table.clone(raw)
  creature.Stats = {}
  for _, field in statNames do
   local value = raw.Stats and raw.Stats[field] or base and base.Stats[field]
   assert(type(value) == "number", "Creatures."..id..".Stats."..field.." is missing")
   creature.Stats[field] = value + (raw.StatBonuses and raw.StatBonuses[field] or 0)
  end
  for _, field in {"Element","Ability","Travel","FieldSkill","Learnset"} do
   creature[field] = raw[field] or base and base[field]
   assert(creature[field] ~= nil, "Creatures."..id.." requires "..field)
  end
  assert(type(creature.Model) == "string" and creature.Model ~= "", "Creatures."..id.." requires Model")
  content.creatureDefinitions[id] = creature
  resolving[id] = nil
  return creature
 end
 for id in definitions do
  local creature = resolve(id)
  local s = creature.Stats
  content.species[id] = {creature.Model, creature.Element, s.HP, s.Attack, s.Defense, s.Special, s.Speed,
   creature.Ability, creature.Learnset, creature.Travel, creature.FieldSkill}
  content.secondaryAbility[id] = creature.SecondaryAbility
  if creature.Disposition then content.dispositions[id] = {creature.Disposition.Kind, creature.Disposition.Speed} end
  if creature.Evolution then
   local e = creature.Evolution
   content.evolution[id] = {e.Method, e.Requirement, e.Into}
  end
 end
end

return Catalog
