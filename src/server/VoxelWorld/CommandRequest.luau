-- Shared server boundary for VoxelAdventure.Command. Domain rules validate command-specific values.
local Requests={}
local allowedTypes={number=true,string=true,boolean=true}
local maxSafeInteger=9007199254740991
-- Reject unknown commands before profile migration, settlement recovery, filtering, or snapshot projection.
-- Keep this public command vocabulary in sync with the Rules and Social handlers.
local known={}
for _,name in string.split(
 "Snapshot Setting Effects Sandbox QA Travel Wild Trainer Deploy RideStep Mount Dismount "
 .."Move Switch Flee BattleItem Capture Invite Respond LeaveParty Transfer Raid Offer ConfirmTrade CancelTrade MatchMove Forfeit "
 .."Heal Use Equip Unequip Favorite Rename Release Deposit Withdraw Lead SaveTeam ApplyTeam CollectionClaim Learn Evolve "
 .."Buy Sell Craft Gather ResearchClaim Quest Puzzle Breed Hatch Plant Harvest Helper Place Lift"," "
) do known[name]=true end

function Requests.validate(command,arguments,revision)
 if type(command)~="string" or #command==0 or #command>24 or type(arguments)~="table" then
  return "Invalid request"
 end
 if not known[command] then return "Unknown command" end
 if revision~=nil and (type(revision)~="number" or revision<0 or revision>maxSafeInteger or revision%1~=0) then
  return "Invalid revision"
 end
 local count=0
 for key,value in arguments do
  count+=1
  local kind=type(value)
  if count>12 or type(key)~="string" or #key>25 or not allowedTypes[kind] then
   return "Invalid argument"
  end
  if (kind=="string" and #value>120) or (kind=="number" and (value~=value or math.abs(value)>1e15)) then
   return "Invalid argument"
  end
 end
 return nil
end

return Requests
