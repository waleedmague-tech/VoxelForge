-- Edit-time tool. The original Parts remain editable in ServerStorage.WorldPollenSource.
local RS = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local RunService = game:GetService("RunService")
local Layout = require(RS.Presentation.Environment.PollenLayout)

local properties = string.split("Acceleration Brightness Color Drag EmissionDirection Enabled FlipbookFramerate FlipbookLayout FlipbookMode FlipbookSizeX FlipbookSizeY FlipbookStartRandom LightEmission LightInfluence Lifetime LockedToPart Orientation Rate RotSpeed Rotation Shape ShapeInOut ShapePartial ShapeStyle Size Speed SpreadAngle Squash Texture TimeScale Transparency VelocityInheritance WindAffectsDrag ZOffset", " ")
local function matches(a, b)
	for _, key in properties do
		if a[key] ~= b[key] then return false end
	end
	return true
end

local function ordinary(host)
	if host.Name ~= "Meadow Pollen" or not host:IsA("Part") or host.Shape ~= Enum.PartType.Block
		or not host.Archivable or not host.Anchored or host.Transparency ~= 1 or host.CanCollide
		or host.CanQuery or host.CanTouch or #host:GetJoints() > 0 or next(host:GetAttributes()) then return end
	for _, tag in host:GetTags() do
		if tag ~= "_BrushtoolBrushed" then return end
	end
	local children = host:GetChildren()
	local emitter = children[1]
	if #children == 1 and emitter:IsA("ParticleEmitter") and emitter.Archivable and emitter.Enabled
		and emitter.Name == "Drifting Pollen" and emitter.Texture == "rbxassetid://0"
		and emitter.Rate <= 2 and not next(emitter:GetAttributes()) and #emitter:GetTags() == 0
		and #emitter:GetChildren() == 0 then return emitter end
end

local function newFolder(name)
	local f = Instance.new("Folder")
	f.Name = name
	return f
end

return function()
	assert(not RunService:IsRunning(), "Rebuild pollen only in Edit")
	local env = RS.Presentation.Environment
	local oldCells = workspace:FindFirstChild("MeadowPollenCells")
	local oldTemplates = env:FindFirstChild("PollenTemplates")
	local sources = ServerStorage:FindFirstChild("WorldPollenSource") or newFolder("WorldPollenSource")
	for _, existing in {oldCells, oldTemplates} do
		assert(existing:GetAttribute("PollenBake") == true, "Unexpected existing pollen output")
	end
	assert(sources:IsA("Folder"), "Unexpected pollen source container")
	local cells, templates = newFolder("MeadowPollenCells"), newFolder("PollenTemplates")
	cells:SetAttribute("PollenBake", true)
	templates:SetAttribute("PollenBake", true)
	local groups, prototypes, pending, restored = {}, {}, {}, {}
	local count, cellCount, bytes = 0, 0, 0
	for _, parent in {sources, workspace} do
		for i, host in parent:GetChildren() do
			local emitter = ordinary(host)
			if emitter then
				local variant
				for j, prototype in prototypes do
					if matches(prototype, emitter) then variant = j break end
				end
				if not variant then
					variant = #prototypes + 1
					assert(variant <= 255, "Pollen template limit exceeded")
					prototypes[variant] = emitter
					local template = host:Clone()
					for _, tag in template:GetTags() do template:RemoveTag(tag) end
					template.Name = tostring(variant)
					template.CFrame = CFrame.identity
					template.Parent = templates
				end
				local p = host.Position
				local key = ("%d_%d_%d"):format(math.floor(p.X/96), math.floor(p.Y/96), math.floor(p.Z/96))
				local group = groups[key]
				if not group then
					group = {records={}, min=p, max=p}
					groups[key] = group
				end
				table.insert(group.records, {host=host, template=variant})
				-- Sphere bounds include all corners of a rotated emission volume.
				local radius = host.Size.Magnitude * .5
				local pad = Vector3.new(radius, radius, radius)
				group.min = group.min:Min(p - pad)
				group.max = group.max:Max(p + pad)
				count += 1
				if parent ~= sources then table.insert(pending, host) end
			elseif parent == sources then
				table.insert(restored, host)
			end
			if i % 750 == 0 then task.wait() end
		end
	end
	local probe = Instance.new("Part")
	for key, group in groups do
		local encoded = Layout.encode(group.records)
		local data = Layout.decode(encoded)
		assert(buffer.len(data) == #group.records * Layout.Stride, "Pollen count mismatch")
		for i, row in group.records do
			local off = (i-1) * Layout.Stride
			Layout.configure(probe, data, off)
			assert(probe.CFrame:FuzzyEq(row.host.CFrame, 0.00001) and probe.Size:FuzzyEq(row.host.Size, 0.00001)
				and buffer.readu8(data,off+60) == row.template, "Pollen layout round-trip failed")
		end
		local marker = Instance.new("Part")
		marker.Name = key
		marker.Anchored, marker.CanCollide, marker.CanTouch, marker.CanQuery = true, false, false, false
		marker.CastShadow, marker.Transparency = false, 1
		marker.Size = (group.max - group.min):Max(Vector3.one)
		marker.Position = (group.max + group.min) * .5
		marker:SetAttribute("PollenRecords", encoded)
		marker:AddTag(Layout.Tag)
		marker.Parent = cells
		bytes += #encoded
		cellCount += 1
		if cellCount % 20 == 0 then task.wait() end
	end
	probe:Destroy()
	-- Commit only after every placement and template index round-tripped.
	sources:SetAttribute("EditorOnlyWorldSource", true)
	sources.Parent = ServerStorage
	for i, host in pending do
		host.Parent = sources
		if i % 250 == 0 then task.wait() end
	end
	for i, host in restored do
		host.Parent = workspace
		if i % 250 == 0 then task.wait() end
	end
	if oldCells then oldCells:Destroy() end
	if oldTemplates then oldTemplates:Destroy() end
	templates.Parent = env
	cells.Parent = workspace
	return {placements=count, cells=cellCount, templates=#prototypes, encodedBytes=bytes}
end
