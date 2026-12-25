-- Only published atlas images are used in the normal path. Serve a bounded slice
-- of a registered palette fallback when a client's image still hasn't loaded.
local Players = game:GetService("Players")
local bank = game:GetService("ServerStorage"):WaitForChild("MeadowAtlasFallbacks")
local endpoint = game:GetService("ReplicatedStorage"):WaitForChild("MeadowArt"):WaitForChild("ReadAtlasWindow")
local WINDOWS = 4
local CAPACITY = 2
local INTERVAL = 0.18
local budgets, ordered = {}, {}
local function forgetPage(page) ordered[page]=nil end
bank.ChildRemoved:Connect(forgetPage)
bank.DescendantAdded:Connect(function(child) if child.Parent then forgetPage(child.Parent) end end)
bank.DescendantRemoving:Connect(function(child) if child.Parent then forgetPage(child.Parent) end end)
Players.PlayerRemoving:Connect(function(player) budgets[player] = nil end)
endpoint.OnServerInvoke = function(player, name, first)
 if type(name) ~= "string" or #name > 96 or type(first) ~= "number" or first < 1 or first > 4096 or first % 1 ~= 0 then return end
 local now = os.clock()
 local budget = budgets[player]
 if not budget then budget = {time = now, tokens = CAPACITY}; budgets[player] = budget end
 budget.tokens = math.min(CAPACITY, budget.tokens + (now - budget.time) / INTERVAL)
 budget.time = now
 if budget.tokens < 1 then return false, (1 - budget.tokens) * INTERVAL end
 budget.tokens -= 1
 local page = bank:FindFirstChild(name)
 if not page or not page:IsA("Folder") then return end
 local chunks = ordered[page]
 if not chunks then
  chunks = page:GetChildren()
  table.sort(chunks, function(a,b) return a.Name < b.Name end)
  ordered[page] = chunks
 end
 if first > #chunks then return end
 local last = math.min(first + WINDOWS - 1, #chunks)
 local values = table.create(last - first + 1)
 for i = first, last do values[i-first+1] = chunks[i].Value end
 return table.concat(values), last < #chunks and last + 1 or 0, page:GetAttribute("Width"), page:GetAttribute("Height")
end
