-- Explicit quality wins. Automatic tiers only change after sustained measured
-- render work, with slower recovery to avoid oscillation in borderline scenes.
local player=game:GetService("Players").LocalPlayer
local stats=game:GetService("Stats")
local settings=UserSettings():GetService("UserGameSettings")
local graphics=require(game:GetService("ReplicatedStorage"):WaitForChild("MeadowGraphics"))
local sampler
local function apply(tier)
 if player:GetAttribute("MeadowCosmeticTier")~=tier then player:SetAttribute("MeadowCosmeticTier",tier) end
 if player:GetAttribute("MeadowGraphicsLowFX")~=(tier==1) then player:SetAttribute("MeadowGraphicsLowFX",tier==1) end
end
local function stop()
 if sampler and coroutine.status(sampler)~="dead" then task.cancel(sampler) end
 sampler=nil
end
local function update()
 stop()
 local level=settings.SavedQualityLevel.Value
 if level>0 then
  apply(level<=3 and 1 or level<=6 and 2 or 3)
  return
 end
 local tier,streak=3,0
 apply(tier)
 sampler=task.spawn(function()
  while true do
   task.wait(graphics.sampleInterval)
   local work=math.max(stats.RenderCPUFrameTime,stats.RenderGPUFrameTime)
   tier,streak=graphics.sample(tier,streak,work)
   apply(tier)
  end
 end)
end
local changed=settings:GetPropertyChangedSignal("SavedQualityLevel"):Connect(update)
script.Destroying:Connect(function() changed:Disconnect();stop() end)
update()
