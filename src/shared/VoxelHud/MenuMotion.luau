-- Idle decoration only. Menus keep their own open/close transitions.
local frame = game:GetService("RunService").RenderStepped
local MenuMotion = {}

function MenuMotion.bind(gui, owner, reduced, step)
 if reduced then return end
 local renderConnection
 local function update()
  if gui.Enabled then
   if not renderConnection then renderConnection = frame:Connect(step) end
  elseif renderConnection then
   renderConnection:Disconnect()
   renderConnection = nil
  end
 end
 local enabled = gui:GetPropertyChangedSignal("Enabled"):Connect(update)
 local ownerEnd, screenEnd
 local function stop()
  enabled:Disconnect()
  if renderConnection then renderConnection:Disconnect(); renderConnection = nil end
  if ownerEnd then ownerEnd:Disconnect() end
  if screenEnd then screenEnd:Disconnect() end
 end
 ownerEnd = owner.Destroying:Connect(stop)
 screenEnd = gui.Destroying:Connect(stop)
 update()
end

-- Start decorative work only while its screen is enabled. A worker may yield
-- between stages of a shine cascade, so cancel it on close or destruction.
function MenuMotion.periodic(gui, owner, interval, step)
 local worker
 local function stopWorker()
  if worker and coroutine.status(worker) ~= "dead" then task.cancel(worker) end
  worker = nil
 end
 local function update()
  stopWorker()
  if not gui.Enabled then return end
  worker = task.spawn(function()
   while gui.Enabled do
    task.wait(interval)
    if gui.Enabled then step() end
   end
  end)
 end
 local enabled = gui:GetPropertyChangedSignal("Enabled"):Connect(update)
 local ownerEnd, screenEnd
 local function dispose()
  enabled:Disconnect()
  stopWorker()
  ownerEnd:Disconnect()
  screenEnd:Disconnect()
 end
 ownerEnd = owner.Destroying:Connect(dispose)
 screenEnd = gui.Destroying:Connect(dispose)
 update()
end

return MenuMotion
