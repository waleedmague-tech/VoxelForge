-- Wait for a real open request, then fetch a complete screen into this player's GUI.
-- The public API retains newer state while the private hierarchy is arriving.
local Players=game:GetService("Players")
local endpoint=script.Parent:WaitForChild("RequestScreen")
return function(api, field, name)
 local gui=Players.LocalPlayer:WaitForChild("PlayerGui")
 local deadline=os.clock()+12
 while true do
  if not api.State[field] then deadline=0 end
  while not api.State[field] do api.Changed.Event:Wait() end
  if deadline==0 then deadline=os.clock()+12 end
  local ok,expected=pcall(endpoint.InvokeServer,endpoint,name)
  if ok and type(expected)=="number" then
   local screen=gui:WaitForChild(name,5)
   if screen then
    -- Replication may deliver the root before its controls. Count additions only
    -- during initial delivery; controllers may change the tree after this returns.
    local count=#screen:GetDescendants()
    if count<expected then
     local added=screen.DescendantAdded:Connect(function() count+=1 end)
     local untilTime=os.clock()+5
     while count<expected and screen.Parent and os.clock()<untilTime do task.wait(.05) end
     added:Disconnect()
    end
    if screen.Parent and count>=expected then return screen end
   end
  end
  if os.clock()>=deadline then
   warn("[Menu delivery] Could not receive "..name.."; reopening retries")
   repeat local changed=api.Changed.Event:Wait() until changed==field and api.State[field]
   deadline=os.clock()+12
  else
   task.wait(.3)
  end
 end
end
