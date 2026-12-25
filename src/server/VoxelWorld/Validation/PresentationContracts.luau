-- Studio authoring check. Reads data modules only; it does not start renderers or play audio.
return function(content, presentation, bank)
 assert(game:GetService("RunService"):IsStudio(), "Studio only")
 local animations = require(presentation.Animations.AnimationCatalog)
 local cues = require(presentation.SFX.MeadowSoundCues)
 local renderers = require(presentation.VFX.MoveRenderers)
 local problems = {}
 local function check(ok, path, message)
  if not ok then table.insert(problems, path .. " " .. message) end
 end
 local function moduleAt(folder, name)
  local child = type(name)=="string" and folder:FindFirstChild(name)
  return child and child:IsA("ModuleScript")
 end
 for move in content.moves do
  local beat = animations.beats[move]
  check(type(beat)=="table" and type(beat[1])=="number" and type(beat[2])=="number" and type(beat[3])=="number", "Animations.beats."..move, "has no authored timing; check the generic timing fallback")
  check(cues.moves[move], "SFX.moves."..move, "has no registered cue set")
 end
 for id,clip in cues.clips do
  check(type(clip)=="table" and type(clip[1])=="number" and clip[1]>0 and type(clip[3])=="number" and clip[3]>0, "SFX.clips."..id,"requires an asset ID and positive duration")
 end
 for _,field in {"moves","actions","ui","notices","moveAccents"} do
  for key,entry in cues[field] do
   local names=type(entry)=="table" and entry or {entry}
   for _,name in names do check(cues.clips[name],"SFX."..field.."."..key,"references unknown clip "..tostring(name)) end
  end
 end
 for species,moves in renderers do
  check(content.species[species],"VFX."..species,"references unknown species")
  for move,def in moves do
   local path="VFX."..species.."."..move
   if type(def)~="table" then check(false,path,"requires a renderer definition");continue end
   check(content.moves[move],path,"references unknown move")
   local folder=presentation.VFX:FindFirstChild("Renderers")
   check((folder and moduleAt(folder,def.module)) or moduleAt(bank,def.module),path,"requires renderer "..tostring(def.module))
   if def.package then
    local packages=game.ServerStorage:FindFirstChild("PresentationPackages")
    local package=type(def.package)=="string" and packages and packages:FindFirstChild(def.package)
    check(package and package:IsA("Folder"),path,"requires private package "..tostring(def.package))
   end
   if def.assetFolder then
    local folder=bank:FindFirstChild(def.assetFolder)
    check(folder and moduleAt(folder,def.assetModule),path,"requires "..def.assetFolder.."/"..tostring(def.assetModule))
   end
  end
 end
 for species,moves in animations.attackPoses do
  check(content.species[species],"Animations.attackPoses."..species,"references unknown species")
  for move,provider in moves do
   check(content.moves[move] and moduleAt(presentation.Animations,provider),"Animations.attackPoses."..species.."."..move,"requires a registered move and pose module "..tostring(provider))
  end
 end
 for reaction,provider in animations.reactionPoses do
  check(moduleAt(presentation.Animations,provider),"Animations.reactionPoses."..reaction,"requires pose module "..tostring(provider))
 end
 table.sort(problems)
 return problems
end
