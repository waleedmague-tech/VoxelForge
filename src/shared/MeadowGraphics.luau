local Graphics={}
function Graphics.lowEffects(player)
 return player~=nil and (player:GetAttribute("MeadowGraphicsLowFX")==true
  or player:GetAttribute("MeadowLowFX")==true or player:GetAttribute("VW_lowFX")==true)
end

-- Seconds of actual render work. Wall-clock frame intervals also include time
-- throttled in the background or waiting at the player's chosen frame cap.
Graphics.sampleInterval=2
function Graphics.sample(tier, streak, seconds)
 if seconds<=0 then return tier,0 end
 if seconds>.026 then
  streak=math.max(streak,0)+1
  if streak>=4 then return math.max(1,tier-1),0 end
 elseif seconds<.013 then
  streak=math.min(streak,0)-1
  if streak<=-12 then return math.min(3,tier+1),0 end
 else
  streak=0
 end
 return tier,streak
end

function Graphics.remotePoseInterval(player)
 if Graphics.lowEffects(player) then return 1/15 end
 if player:GetAttribute("MeadowCosmeticTier")==2 then return 1/20 end
 return 1/24
end
return Graphics
