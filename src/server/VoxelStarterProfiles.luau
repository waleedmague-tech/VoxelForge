local updateStoredValue = require(script.Parent.VoxelWorld.UpdateStoredValue)
local Http = game:GetService("HttpService")
local Profiles = {}
local allowed = {Stag=true, Fox=true, Cairnback=true}

local function current(profile)
	if profile == nil then return {state="choose"} end
	assert(type(profile) == "table" and (profile.version == 1 or profile.version == 2), "Unsupported profile")
	local id = profile.starterId
	local voxel = profile.voxels[id]
	assert(type(id)=="string" and type(voxel)=="table" and allowed[profile.origin or voxel.species], "Invalid starter record")
	return {state="owned", species=profile.origin or voxel.species, id=id}
end

function Profiles.request(store, key, choice)
	if choice ~= nil and (type(choice) ~= "string" or not allowed[choice]) then return {state="invalid"} end
	local ok, result = pcall(function()
		if choice == nil then return current(store:GetAsync(key)) end
		local id = Http:GenerateGUID(false)
		local existing
		local saved = updateStoredValue(store,key, function(old)
			if old ~= nil then existing=current(old);return nil end
			existing=nil
			return {version=1, starterId=id, party={id}, voxels={
				[id]={species=choice, level=1, xp=0, moves={}}
			}}
		end)
		return existing or current(saved)
	end)
	if ok then return result end
	warn("Voxel starter storage unavailable:", result)
	return {state="retry"}
end

return Profiles
