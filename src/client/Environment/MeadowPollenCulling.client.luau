-- Only materialize authored ambient pollen close to this camera. Accent emitters
-- stay in Workspace and continue using normal engine streaming.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local Tags = game:GetService("CollectionService")
local Graphics = require(RS:WaitForChild("MeadowGraphics"))
local environment = RS:WaitForChild("Presentation"):WaitForChild("Environment")
local Layout = require(environment:WaitForChild("PollenLayout"))
local templates = environment:WaitForChild("PollenTemplates")

local visuals = Instance.new("Folder")
visuals.Name = "LocalMeadowPollen"
visuals.Parent = workspace
local cells, retiring = {}, {}
local dirty, running = true, true
local function drop(entry)
	retiring[entry] = nil
	entry.cell.live[entry.offset] = nil
	entry.host:Destroy()
end

local function register(marker)
	if cells[marker] or not marker:IsA("BasePart") or not marker:IsDescendantOf(workspace) then return end
	local cell = {center=marker.Position, radius=marker.Size.Magnitude*.5, live={}}
	cells[marker] = cell
	dirty = true
end

local function unregister(marker)
	local cell = cells[marker]
	if not cell then return end
	cells[marker] = nil
	for _, entry in cell.live do drop(entry) end
end

local added = Tags:GetInstanceAddedSignal(Layout.Tag):Connect(register)
local removed = Tags:GetInstanceRemovedSignal(Layout.Tag):Connect(unregister)
for _, marker in Tags:GetTagged(Layout.Tag) do register(marker) end
script.Destroying:Connect(function()
	running = false
	added:Disconnect()
	removed:Disconnect()
	visuals:Destroy()
end)

local function retire(entry, now)
	if retiring[entry] then return end
	entry.emitter.Enabled = false
	-- Existing particles finish their authored lifetime in the old volume.
	retiring[entry] = now + entry.emitter.Lifetime.Max / math.max(0.001, entry.emitter.TimeScale)
end

local function setActive(cell, data, offset, active, now)
	local entry = cell.live[offset]
	if not active then
		if entry then retire(entry, now) end
		return
	end
	if entry then
		if retiring[entry] then
			retiring[entry] = nil
			entry.emitter.Enabled = true
		end
		return
	end
	local variant = tostring(buffer.readu8(data, offset+60))
	local template = templates:FindFirstChild(variant)
	if not template then dirty = true return end -- Template replication can finish after a streamed cell.
	local host = template:Clone()
	host.Name = "Meadow Pollen"
	Layout.configure(host, data, offset)
	cell.live[offset] = {host=host, emitter=host["Drifting Pollen"], cell=cell, offset=offset}
	host.Parent = visuals
end

local lastEye, lastForward, lastNear
local baseFovTangent = math.tan(math.rad(35))
local function refresh(camera, now)
	local eye, forward = camera.CFrame.Position, camera.CFrame.LookVector
	local zoom = math.max(1, camera.ViewportSize.Y/1080 * baseFovTangent/math.tan(math.rad(camera.FieldOfView*.5)))
	local low = Graphics.lowEffects(Players.LocalPlayer)
	local near, far = (low and 120 or 220)*zoom, (low and 145 or 245)*zoom
	if not dirty and lastNear == near and (eye-lastEye).Magnitude < 2 and forward:Dot(lastForward) > .997 then return end
	lastEye, lastForward, lastNear, dirty = eye, forward, near, false
	local deadline = os.clock() + .002
	for marker, cell in cells do
		local offset = cell.center-eye
		if offset:Dot(offset) > (far+cell.radius)^2 then
			for _, entry in cell.live do retire(entry, now) end
			cell.data = nil
		else
			if not cell.data and not cell.invalid then
				local encoded = marker:GetAttribute("PollenRecords")
				if encoded then
					local ok, data = pcall(Layout.decode, encoded)
					if ok then cell.data = data else cell.invalid = true warn("Invalid pollen cell", marker.Name, data) end
				else
					dirty = true
				end
			end
			local data = cell.data
			if data then
				for at=0, buffer.len(data)-1, Layout.Stride do
					local delta = Layout.position(data, at)-eye
					local dist2 = delta:Dot(delta)
					local entry = cell.live[at]
					local active = entry ~= nil and not retiring[entry]
					local range = active and far or near
					-- Preserve a full near field and a generous peripheral margin.
					-- A particle definitely far behind the camera cannot reach the visible volume.
					local behind = delta:Dot(forward)
					local backMargin = active and .67 or .50
					local hidden = dist2 > (near*.6)^2 and behind < 0 and behind*behind > dist2*backMargin^2
					setActive(cell, data, at, dist2 <= range*range and not hidden, now)
					if os.clock() >= deadline then
						task.wait()
						if not running then return end
						if not cells[marker] then break end
						deadline = os.clock() + .002
					end
				end
			end
		end
	end
end

while running do
	local now = os.clock()
	for entry, expires in retiring do
		if now >= expires then drop(entry) end
	end
	local camera = workspace.CurrentCamera
	if camera then refresh(camera, now) end
	task.wait(.4)
end
