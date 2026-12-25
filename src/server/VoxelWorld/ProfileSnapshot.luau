-- The server owns this projection. Extend the relevant record when a client needs a new field.
-- Progression data is serialized by stable IDs. No Instances or references to save tables cross this interface.
local Snapshot = {version = 1}

local function scalar(value)
 local kind = type(value)
 if kind == "number" or kind == "string" or kind == "boolean" then
  return value
 end
 return nil
end

local function collection(project)
 return function(values)
  if type(values) ~= "table" then return nil end
  local result = {}
  for key, value in values do
   if type(key) == "number" or type(key) == "string" then
    result[key] = project(value)
   end
  end
  return result
 end
end

local function record(fieldList, children)
 local fields = string.split(fieldList, " ")
 local nested = children or {}
 return function(source)
  if type(source) ~= "table" then return nil end
  local result = {}
  for _, key in fields do
   result[key] = scalar(source[key])
  end
  for key, project in nested do
   result[key] = project(source[key])
  end
  return result
 end
end

local values = collection(scalar)
local creature = record("id species level xp genes trait ability friendship hp status stage rare prism favorite held nickname traded maxHP", {
 moves = values, pp = values, history = values,
})
local team = record("owner side active", {units = collection(creature)})
local event = record("kind from to text species unit label level rare move hp amount immune critical item id")
local battle = record("id turn mode key deadline weather field outcome zone", {
 teams = collection(team), events = collection(event),
})

Snapshot.team = team
Snapshot.profile = record("version rev starterId origin coins helper mount lastWaypoint visitedCamp gatherAt puzzle titleDefenses", {
 voxels = collection(creature), party = values, bag = values, seen = values, caught = values,
 rareCaught = values, badges = values, travel = values, furniture = values, quests = values,
 collectionClaims = values, teamPresets = collection(values),
 settings = record("effects motion sound"),
 fieldNotes = record("day claimed", {species = values}),
 egg = record("species genes trait ready", {parents = values}), farm = record("ready"),
 battle = battle,
})

return table.freeze(Snapshot)
