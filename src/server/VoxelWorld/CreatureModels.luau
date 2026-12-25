-- Server-only template resolution and bounded, owner-only visual delivery.
local RS = game:GetService("ReplicatedStorage")
local Content = require(script.Parent.Content)
local Lookup = require(RS.VoxelModelLookup)
local Delivery = {}
local starterSources = game:GetService("ServerStorage"):WaitForChild("StarterModelSources")
local maxPrivateModels = 12
local budgets = setmetatable({}, {__mode="k"})

function Delivery.resolve(species)
 local definition = Content.species[species]
 if not definition then return end
 local shared = RS:FindFirstChild("VoxelStarterPreviews")
 local library = game.ServerStorage:FindFirstChild("VoxelModels")
 local key = shared and shared:GetAttribute("ModelKey_" .. species)
 local model = Lookup.find(starterSources, species, definition[1]) or (key and Lookup.find(library, key)) or Lookup.find(library, species, definition[1])
 if model then return model end
 local evolution = Content.evolution[species]
 local nextForm = evolution and Content.species[evolution[3]]
 if nextForm then return Lookup.find(shared, evolution[3], nextForm[1]) or Lookup.find(library, evolution[3], nextForm[1]) end
end

function Delivery.clone(template)
 local visual = template:Clone()
 for _,part in visual:GetDescendants() do
  if part:IsA("LuaSourceContainer") then part:Destroy()
  elseif part:IsA("BasePart") then part.Anchored = true end
 end
 return visual
end

function Delivery.initialize(shared)
 for species, definition in Content.species do
  local attribute = "ModelKey_"..species
  local key = shared:GetAttribute(attribute)
  if type(key) ~= "string" or key == "" then shared:SetAttribute(attribute, definition[1]) end
  local template = Delivery.resolve(species)
  if not template then warn("Voxel model missing: "..species)

  end
 end
end

function Delivery.provide(player, species)
 if type(species) ~= "string" or #species > 80 or not Content.species[species] then return end
 local gui = player:FindFirstChildOfClass("PlayerGui")
 if not gui then return end
 local bank = gui:FindFirstChild("VoxelModelCache")
 if bank and bank:FindFirstChild(species) then return end
 local template = Delivery.resolve(species)
 if not template then return end
 if not bank then
  bank = Instance.new("ScreenGui")
  bank.Name = "VoxelModelCache"
  bank.Enabled = false
  bank.ResetOnSpawn = false
  bank.Parent = gui
 end
 local held = bank:GetChildren()
 if #held >= maxPrivateModels then
  local oldest = held[1]
  for _,model in held do
   if model:GetAttribute("DeliveredAt") < oldest:GetAttribute("DeliveredAt") then oldest = model end
  end
  oldest:Destroy()
 end
 local model = Delivery.clone(template)
 model.Name = species
 model:SetAttribute("DeliveredAt", os.clock())
 model:SetAttribute("ExpectedDescendants", #model:GetDescendants())
 model.Parent = bank
end

function Delivery.bind(api)
 local request = Instance.new("RemoteEvent")
 request.Name = "RequestCreatureModel"
 request.OnServerEvent:Connect(function(player, species)
  if type(species) ~= "string" or #species > 80 or not Content.species[species] then return end
  local now = os.clock()
  local budget = budgets[player]
  if not budget then budget = {tokens=8, last=now}; budgets[player] = budget end
  budget.tokens = math.min(8, budget.tokens + (now-budget.last)*3)
  budget.last = now
  if budget.tokens < 1 then return end
  budget.tokens -= 1
  Delivery.provide(player, species)
 end)
 request.Parent = api
end
return Delivery
