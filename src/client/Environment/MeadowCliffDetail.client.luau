-- Client-only cliff geometry tier. The server keeps the authored meshes and collision.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ContentProvider = game:GetService("ContentProvider")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local FOLDER = "Starting Valley • Gray rock cliffs"
local ORIGINAL_MESH = "rbxassetid://0"
local ORIGINAL_TEXTURE = "rbxassetid://0"
-- Keep the authored close silhouette on every tier. High uses the baked atlas only at long range.
local distantRange, distantSquared, nearSquared = 160, 160^2, 140^2
local previousRange
local CAMERA_REFRESH_SQUARED = 4 ^ 2
local CPU_BUDGET = 0.002

local player = Players.LocalPlayer
local graphics = ReplicatedStorage:WaitForChild("MeadowGraphics", 15)
local assets = ReplicatedStorage:WaitForChild("MeadowCliffMeshes", 15)
local cliffs = Workspace:WaitForChild(FOLDER, 15)
if not player or not graphics or not assets or not cliffs then return end

local original = assets:WaitForChild("Original", 10)
local lowDetail = assets:WaitForChild("LowDetail", 10)
local function validTemplate(part)
	return part and part:IsA("MeshPart") and part.MeshId ~= "" and part.TextureID ~= ""
		and part.CollisionFidelity == Enum.CollisionFidelity.Box
end
if not validTemplate(original) or not validTemplate(lowDetail) or original.MeshId ~= ORIGINAL_MESH
	or original.TextureID ~= ORIGINAL_TEXTURE or original.MeshId == lowDetail.MeshId then
	warn("Cliff detail assets do not match the authored Box collision templates; keeping authored meshes")
	return
end
local MeadowGraphics = require(graphics)

local CELL_SIZE = 80
local grid, owner, index = {}, {}, {}
local addedParts, queuedCells = {}, {}
local currentCell, cursor, repeatCell = nil, 1, false
local authored = setmetatable({}, {__mode = "k"})
local failed, warned = false, false
local preloadState = "idle"
local lastLow, lastEye

local function cellKey(position)
	return Vector3.new(math.floor(position.X/CELL_SIZE), 0, math.floor(position.Z/CELL_SIZE))
end

local function schedule(cell)
	if cell == currentCell then
		repeatCell = true
	elseif not cell.queued then
		cell.queued = true
		table.insert(queuedCells, cell)
	end
end

local function scheduleAround(eye)
	local low = cellKey(eye - Vector3.new(distantRange, 0, distantRange))
	local high = cellKey(eye + Vector3.new(distantRange, 0, distantRange))
	for x=low.X, high.X do
		for z=low.Z, high.Z do
			local cell = grid[Vector3.new(x,0,z)]
			if cell then schedule(cell) end
		end
	end
end

local function isOriginal(part)
	return part:IsA("MeshPart") and part.MeshId == ORIGINAL_MESH and part.TextureID == ORIGINAL_TEXTURE
		and part.Anchored and part.CollisionFidelity == Enum.CollisionFidelity.Box
		and part.CFrame.Rotation == CFrame.identity and part.Material == Enum.Material.SmoothPlastic
		and part.MaterialVariant == "" and part.Color == Color3.new(1, 1, 1)
		and part.Transparency == 0 and not part.DoubleSided and #part:GetChildren() == 0
end

local function add(part)
	if owner[part] or not part:IsDescendantOf(cliffs) then return end
	if not authored[part] and not isOriginal(part) then return end
	local key = cellKey(part.Position)
	local cell = grid[key]
	if not cell then
		cell = {key = key, parts = {}}
		grid[key] = cell
	end
	local parts = cell.parts
	table.insert(parts, part)
	owner[part], index[part] = cell, #parts
	table.insert(addedParts, part)
end

local function remove(part)
	local cell = owner[part]
	if not cell then return end
	local parts, i = cell.parts, index[part]
	local last = parts[#parts]
	parts[#parts] = nil
	if last ~= part then
		parts[i], index[last] = last, i
		if cell == currentCell and i < cursor then table.insert(addedParts, last) end
	end
	owner[part], index[part] = nil, nil
	if #parts == 0 then grid[cell.key] = nil end
end

local function apply(part, state, useLow)
	local template = useLow and lowDetail or original
	part:ApplyMesh(template)
	if part.TextureID ~= template.TextureID then part.TextureID = template.TextureID end
	part.Size = state.size
	-- The imported low mesh is half-turned. Set an exact orthogonal frame rather
	-- than introducing trigonometric drift in the shared box collision axes.
	part.CFrame = useLow and CFrame.fromMatrix(state.frame.Position, -Vector3.xAxis, Vector3.yAxis, -Vector3.zAxis)
		or state.frame
	assert(part.MeshId == template.MeshId and part.CollisionFidelity == Enum.CollisionFidelity.Box,
		"Cliff mesh or collision data did not apply")
end

local function update(part, eye, low)
	local state = authored[part]
	if state and part.MeshId == ORIGINAL_MESH and part.CFrame == state.frame and part.Size == state.size then
		-- Streaming supplied the original again. No restoration is necessary.
		authored[part], state = nil, nil
	end
	local offset = part.Position - eye
	local distance = offset:Dot(offset)
	if state then
		if low and distance >= nearSquared then return end
	elseif not low or distance <= distantSquared or not isOriginal(part) then
		return
	else
		state = {frame = part.CFrame, size = part.Size}
		authored[part] = state
	end
	local useLow = low and distance > distantSquared
	local ok, err = pcall(apply, part, state, useLow)
	if ok then
		if not useLow then authored[part] = nil end
		return
	end
	failed = true
	if not warned then
		warn("Cliff detail swap failed; restoring authored meshes: " .. tostring(err))
		warned = true
	end
	if useLow and pcall(apply, part, state, false) then authored[part] = nil end
end

local function preload()
	if preloadState ~= "idle" then return end
	preloadState = "loading"
	task.spawn(function()
		local fetchFailed = false
		local ok = pcall(ContentProvider.PreloadAsync, ContentProvider, {lowDetail}, function(_, status)
			if status ~= Enum.AssetFetchStatus.Success then fetchFailed = true end
		end)
		preloadState = ok and not fetchFailed and "ready" or "failed"
	end)
end

-- Index only after the preview mesh is ready.
local scan
local function startScan()
	cliffs.DescendantAdded:Connect(add)
	cliffs.DescendantRemoving:Connect(remove)
	scan = {{items = cliffs:GetChildren(), index = 1}}
end
local function scanOne()
	local frame = scan[#scan]
	if not frame then return false end
	local instance = frame.items[frame.index]
	if not instance then
		scan[#scan] = nil
	else
		frame.index += 1
		add(instance)
		if instance:IsA("Folder") or instance:IsA("Model") then
			scan[#scan + 1] = {items = instance:GetChildren(), index = 1}
		end
	end
	return true
end

RunService.Heartbeat:Connect(function()
	local camera = Workspace.CurrentCamera
	if not camera then return end
	local range = MeadowGraphics.lowEffects(player) and 160 or 320
	local rangeChanged = previousRange ~= range
	if rangeChanged then
		previousRange = range
		distantRange, distantSquared, nearSquared = range, range^2, (range-20)^2
	end
	local wantLow = not failed and script:GetAttribute("FullDetail") ~= true
	if wantLow then preload() end
	local low = wantLow and preloadState == "ready"
	if not scan then
		if not low then return end
		startScan()
	end
	local eye = camera.CFrame.Position
	if lastLow ~= low or rangeChanged then
		for _, cell in grid do schedule(cell) end
		lastLow, lastEye = low, eye
	elseif low then
		local movement = eye - lastEye
		if movement:Dot(movement) >= CAMERA_REFRESH_SQUARED then
			-- Only a part within the outer threshold of either camera position
			-- could have crossed either hysteresis boundary. Stream-in is separate.
			scheduleAround(lastEye)
			scheduleAround(eye)
			lastEye = eye
		end
	end
	if #addedParts == 0 and #queuedCells == 0 and not currentCell and (not low or #scan == 0) then return end
	local deadline = os.clock() + CPU_BUDGET
	while os.clock() < deadline do
		local part = table.remove(addedParts)
		if part then
			if owner[part] then update(part, eye, low and not failed) end
		else
			if not currentCell then
				currentCell = table.remove(queuedCells)
				if not currentCell then break end
				cursor, repeatCell = 1, false
			end
			part = currentCell.parts[cursor]
			if part then
				cursor += 1
				update(part, eye, low and not failed)
			else
				local finished = currentCell
				currentCell, finished.queued = nil, false
				if repeatCell and #finished.parts > 0 then schedule(finished) end
			end
		end
	end
	if low then
		while os.clock() < deadline and scanOne() do end
	end
end)
