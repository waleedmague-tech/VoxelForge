-- Only opt-in static brush fill participates. Gameplay lights and animated fixtures
-- keep their own controllers. Hysteresis is measured beyond the light's influence.
local Players = game:GetService("Players")
local Tags = game:GetService("CollectionService")
local Graphics = require(game:GetService("ReplicatedStorage"):WaitForChild("MeadowGraphics"))
local player = Players.LocalPlayer
local TAG = "MeadowStaticFillLight"
local CELL = 96
local ENTER = {160, 256}
local EXIT = {192, 288}
local cells, owners, active = {}, {}, {}
local maximumRange = 0
local tier = 3
local added, removed, worker
local previousEye

local function cellKey(point)
 return Vector3.new(math.floor(point.X/CELL), 0, math.floor(point.Z/CELL))
end

local function setVisible(light, visible)
 active[light] = visible or nil
 if light.Enabled ~= visible then light.Enabled = visible end
end

local function inRange(light, eye, threshold)
 local delta = light.Parent.Position-eye
 return delta:Dot(delta) <= (threshold+light.Range)^2
end

local function register(light)
 if owners[light] or not light:IsA("PointLight") or not light.Enabled then return end
 local host = light.Parent
 if not host or not host:IsA("BasePart") or not host.Anchored or not host:IsDescendantOf(workspace) then return end
 local key = cellKey(host.Position)
 local cell = cells[key]
 if not cell then cell={}; cells[key]=cell end
 owners[light] = key
 cell[light] = true
 maximumRange = math.max(maximumRange, light.Range)
 local camera = workspace.CurrentCamera
 setVisible(light, not camera or inRange(light,camera.CFrame.Position,EXIT[tier]))
end

local function unregister(light)
 local key = owners[light]
 if not key then return end
 local cell = cells[key]
 cell[light] = nil
 if not next(cell) then cells[key] = nil end
 owners[light],active[light] = nil,nil
 -- Tagged lights are authored enabled. Restore on tag removal, stream-out or tier change.
 if not light.Enabled then light.Enabled=true end
end

local function step()
 local camera = workspace.CurrentCamera
 if not camera then return end
 local eye = camera.CFrame.Position
 if previousEye and (previousEye-eye).Magnitude<4 then return end
 previousEye = eye
 for light in active do
  if not light.Parent then unregister(light)
  elseif not inRange(light,eye,EXIT[tier]) then setVisible(light,false) end
 end
 local r = ENTER[tier]+maximumRange
 local min,max = cellKey(eye-Vector3.new(r,0,r)),cellKey(eye+Vector3.new(r,0,r))
 for x=min.X,max.X do
  for z=min.Z,max.Z do
   local cell = cells[Vector3.new(x,0,z)]
   if cell then
    for light in cell do
     if not active[light] and light.Parent and inRange(light,eye,ENTER[tier]) then setVisible(light,true) end
    end
   end
  end
 end
end

local function stop()
 if added then added:Disconnect(); removed:Disconnect(); added,removed=nil,nil end
 if worker then task.cancel(worker);worker=nil end
 for light in owners do unregister(light) end
 maximumRange, previousEye = 0,nil
end

local function refresh()
 local nextTier = Graphics.lowEffects(player) and 1 or player:GetAttribute("MeadowCosmeticTier") or 3
 if nextTier==tier then return end
 local wasFull = tier==3
 tier=nextTier
 previousEye=nil
 if tier==3 then stop();return end
 if wasFull then
  added=Tags:GetInstanceAddedSignal(TAG):Connect(register)
  removed=Tags:GetInstanceRemovedSignal(TAG):Connect(unregister)
  for _,light in Tags:GetTagged(TAG) do register(light) end
  worker=task.spawn(function() while true do step();task.wait(.35) end end)
 else
  step()
 end
end
local signals = {}
for _,key in {"MeadowCosmeticTier","MeadowGraphicsLowFX","MeadowLowFX","VW_lowFX"} do
 table.insert(signals,player:GetAttributeChangedSignal(key):Connect(refresh))
end
script.Destroying:Connect(function()
 for _,signal in signals do signal:Disconnect() end
 stop()
end)
refresh()
