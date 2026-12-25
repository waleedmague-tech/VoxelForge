-- Downloads all UI art while the loading screen is up, so every menu looks right the first time it opens.
-- 1) the saved id list + StarterGui, 2) the live menus once the client scripts have built them.
local ContentProvider = game:GetService("ContentProvider")
local StarterGui = game:GetService("StarterGui")
local Players = game:GetService("Players")

local UiPreloader = {}

local seen = {}
local function addTo(ids, v)
	if type(v) == "number" then v = "rbxassetid://" .. v end
	if type(v) ~= "string" then return end
	for n in v:gmatch("rbxassetid://(%d+)") do
		local id = "rbxassetid://" .. n
		if #n >= 6 and n ~= "0" and not seen[id] then seen[id] = true; table.insert(ids, id) end
	end
end
local function scan(ids, root)
	if not root then return end
	for _, d in root:GetDescendants() do
		if d:IsA("ImageLabel") or d:IsA("ImageButton") then
			addTo(ids, d.Image)
			if d:IsA("ImageButton") then addTo(ids, d.HoverImage); addTo(ids, d.PressedImage) end
			for _, v in d:GetAttributes() do if type(v) == "string" then addTo(ids, v) end end -- number attributes are settings, not images
		end
	end
end

function UiPreloader.Collect()
	local ids = {}
	scan(ids, script.Parent:FindFirstChild("LoadingScreen"))
	local ok, list = pcall(require, script.Parent:WaitForChild("UiAssetList", 5))
	if ok and type(list) == "table" then for _, id in list do addTo(ids, id) end end
	if not game:IsLoaded() then game.Loaded:Wait() end
	scan(ids, StarterGui)
	return ids
end

-- what the menu scripts built at runtime that the saved list does not know about yet
local function collectLive()
	local ids = {}
	local pg = Players.LocalPlayer and Players.LocalPlayer:FindFirstChild("PlayerGui")
	scan(ids, pg)
	return ids
end

local function load(ids, onEach)
	if #ids == 0 then return end
	local BATCH, threads = 40, 0
	for i = 1, #ids, BATCH do
		local chunk = table.move(ids, i, math.min(i + BATCH - 1, #ids), 1, {})
		threads += 1
		task.spawn(function()
			local ok, err = pcall(ContentProvider.PreloadAsync, ContentProvider, chunk, onEach)
			if not ok then warn("UI art preload: " .. tostring(err)) end
			threads -= 1
		end)
	end
	while threads > 0 do task.wait() end
end

-- Roblox only finishes an image the first time it is drawn. Draw every one once, tiny and
-- hidden under the loading screen (DisplayOrder 1000), so menus never flicker on first open.
local function warm(ids, onFrac)
	local pg = Players.LocalPlayer and Players.LocalPlayer:FindFirstChild("PlayerGui")
	if not pg or #ids == 0 then return end
	local sg = Instance.new("ScreenGui")
	sg.Name = "UiWarmup"; sg.DisplayOrder = 999; sg.IgnoreGuiInset = true; sg.ResetOnSpawn = false
	local labels = {}
	for i, id in ids do
		local im = Instance.new("ImageLabel")
		im.BackgroundTransparency = 1; im.ImageTransparency = 0.97; im.Image = id
		im.Size = UDim2.fromOffset(8, 8)
		im.Position = UDim2.fromOffset(((i - 1) % 100) * 9, math.floor((i - 1) / 100) * 9)
		im.Parent = sg
		table.insert(labels, im)
	end
	sg.Parent = pg
	local t0 = os.clock()
	while os.clock() - t0 < 4 do
		local n = 0
		for _, im in labels do if im.IsLoaded then n += 1 end end
		if onFrac then onFrac(n / #labels) end
		if n == #labels then break end
		task.wait(0.1)
	end
	task.wait(0.1)
	sg:Destroy()
end

-- Progress is one 0..1 value for the whole job, so the bar only says 100% when it is all done:
--   0.00-0.75 downloading the saved list, 0.75-0.85 menu art found live, 0.85-1.00 warm-up draw.
function UiPreloader.Run(onProgress)
	local shown = 0
	local function report(f)
		f = math.clamp(f, 0, 1)
		if f > shown then shown = f end -- never goes backwards
		if onProgress then onProgress(shown, 1) end
	end
	report(0)
	local ids = UiPreloader.Collect()
	local done = 0
	load(ids, function() done += 1; report(0.75 * done / math.max(#ids, 1)) end)
	report(0.75)
	for pass = 1, 2 do
		task.wait(1.5)
		local live = collectLive()
		local d2 = 0
		local base = 0.75 + (pass - 1) * 0.05
		load(live, function() d2 += 1; report(base + 0.05 * d2 / math.max(#live, 1)) end)
		report(base + 0.05)
		table.move(live, 1, #live, #ids + 1, ids)
		done += #live
	end
	warm(ids, function(f) report(0.85 + 0.15 * f) end)
	report(1)
	return done, #ids
end

return UiPreloader
