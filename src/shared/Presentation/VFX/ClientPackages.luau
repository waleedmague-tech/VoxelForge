-- One transfer per concurrent request. Keep one local template for nearby casts.
local Players = game:GetService("Players")
local Packages = {}
local entries, pins, interests, failures = {}, {}, {}, {}
-- An unused move package is kept this long before it is freed. Two minutes made the next battle re-download it
-- (a visible wait); packages are small next to the cost of a second transfer.
local KEEP_SECONDS = 600
local function transfer(id, entry)
	local function needed() return entry.urgent or (pins[id] or 0) > 0 end
	local player = Players.LocalPlayer
	if not player then return end
	local gui = player:WaitForChild("PlayerGui", 5)
	if not gui then return end
	local request = script.Parent:WaitForChild("RequestPackage", 5)
	if not request then return end
	local name = "MovePackage_" .. id
	local deadline = os.clock() + 20
	if not needed() then return end
	request:FireServer(id)
	local packet = gui:WaitForChild(name, 15)
	if not packet then return end
	local expected = packet:GetAttribute("ExpectedObjects")
	if type(expected) ~= "number" or not needed() then
		request:FireServer(id, packet:GetAttribute("Receipt")); return
	end
	local count = #packet:GetDescendants()
	if count < expected then
		local done = Instance.new("BindableEvent")
		local finished = false
		local function wake()
			if not finished then finished = true; done:Fire() end
		end
		local added = packet.DescendantAdded:Connect(function()
			count += 1
			if count >= expected then wake() end
		end)
		entry.cancelTransfer = wake
		local gone = packet.Destroying:Connect(wake)
		local timeout = task.delay(math.max(0, deadline-os.clock()), wake)
		if not finished then done.Event:Wait() end
		if coroutine.status(timeout) == "suspended" then task.cancel(timeout) end
		entry.cancelTransfer = nil
		added:Disconnect(); gone:Disconnect(); done:Destroy()
	end
	local owned
	if needed() and count >= expected and packet.Parent == gui then owned = packet:Clone() end
	request:FireServer(id, packet:GetAttribute("Receipt"))
	return owned
end

local function scheduleExpiry(id, entry)
	if entry.timer or not entry.package then return end
	entry.timer = task.delay(math.max(0, entry.lastUse + KEEP_SECONDS - os.clock()), function()
		entry.timer = nil
		if entries[id] ~= entry or (pins[id] or 0) > 0 then return end
		if os.clock() - entry.lastUse < KEEP_SECONDS then scheduleExpiry(id, entry); return end
		entries[id] = nil
		entry.package:Destroy()
	end)
end

-- Owners release interest on lead changes, stage disposal or distance sleep.
function Packages.retain(owner, ids)
	local previous = interests[owner] or {}
	for id in previous do
		if not ids[id] then
			pins[id] = (pins[id] or 1) - 1
			if pins[id] <= 0 then
				pins[id] = nil
				local entry = entries[id]
				if entry then
					entry.lastUse = os.clock(); scheduleExpiry(id, entry)
					if not entry.urgent and entry.cancelTransfer then entry.cancelTransfer() end
				end
			end
		end
	end
	for id in ids do if not previous[id] then pins[id] = (pins[id] or 0) + 1 end end
	interests[owner] = next(ids) and ids or nil
end

function Packages.retained(id)
	return (pins[id] or 0) > 0
end

function Packages.peek(id)
 local entry=entries[id]
 if entry and entry.package then
  entry.lastUse=os.clock()
  return entry.package
 end
end

function Packages.status(id)
	local entry = entries[id]
	if not entry then return {state = failures[id] and "failed" or "unrequested"} end
	local asset = entry.package
	return {state = asset and "available" or "replicating", coreReady = asset and asset:GetAttribute("CoreAssetsReady"), detailReady = asset and asset:GetAttribute("DetailAssetsReady"), retained = (pins[id] or 0) > 0}
end

function Packages.acquire(id, speculative)
	if failures[id] and os.clock()-failures[id] < 5 then return end
	local entry = entries[id]
	if entry then
		if not speculative then entry.urgent = true end
		entry.lastUse = os.clock()
		if entry.pending then entry.pending.Event:Wait() end
		return entry.package
	end
	entry = {lastUse = os.clock(), pending = Instance.new("BindableEvent"), urgent = not speculative}
	entries[id] = entry
	local ok, package = pcall(transfer, id, entry)
	if ok then entry.package = package else warn("Presentation package "..id..": "..tostring(package)) end
	local signal = entry.pending; entry.pending = nil
	signal:Fire(); task.defer(function() signal:Destroy() end)
	if not entry.package then
		entries[id] = nil
		if entry.urgent or Packages.retained(id) then failures[id] = os.clock() end
		return
	end
	failures[id] = nil
	scheduleExpiry(id, entry)
	return entry.package
end

return Packages
