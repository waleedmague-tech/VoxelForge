-- Both server gameplay and client presentation resolve species through the same preview bank.
local VoxelModelLookup = {}

local function usableModel(bank, name)
	if type(name) ~= "string" or name == "" then return end
	local candidate = bank:FindFirstChild(name)
	if candidate and candidate:IsA("Model") and candidate.Archivable and candidate:FindFirstChildWhichIsA("BasePart", true) then
		return candidate
	end
end

function VoxelModelLookup.find(bank, species, configuredKey)
	if not bank or type(species) ~= "string" then return end
	return usableModel(bank, bank:GetAttribute("ModelKey_" .. species))
		or usableModel(bank, configuredKey)
		or usableModel(bank, species)
end

local requestedAt = {}
local complete=setmetatable({}, {__mode="k"})
function VoxelModelLookup.clientTemplate(species)
 local shared = game.ReplicatedStorage:FindFirstChild("VoxelStarterPreviews")
 local template = VoxelModelLookup.find(shared, species)
 if template then return template end
 if not shared or type(species) ~= "string" or not shared:GetAttribute("ModelKey_"..species) then return end
 local player = game.Players.LocalPlayer
 local gui = player and player:FindFirstChildOfClass("PlayerGui")
 local bank = gui and gui:FindFirstChild("VoxelModelCache")
 local model = bank and bank:FindFirstChild(species)
 if model then
  if complete[model] then return model end
  local expected = model:GetAttribute("ExpectedDescendants")
  if expected and #model:GetDescendants() >= expected then
   complete[model]=true
   requestedAt[species] = nil
   return model
  end
  return
 end
 local now = os.clock()
 if now < (requestedAt[species] or 0) then return end
 local api = game.ReplicatedStorage:FindFirstChild("VoxelAdventure")
 local request = api and api:FindFirstChild("RequestCreatureModel")
 if request then
  requestedAt[species] = now + 1.5
  request:FireServer(species)
 end
end

return VoxelModelLookup
