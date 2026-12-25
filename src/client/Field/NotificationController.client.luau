-- NotificationController: renders VoxelHud.NotifyApi with one reusable template (StarterGui.Notifications.Stack.Notice).
-- Queue + priority, duplicate merging, stacking, adaptive width, themed art, VFX and SFX - all from data.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local TextService = game:GetService("TextService")
local SoundService = game:GetService("SoundService")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")

local Folder = RS:WaitForChild("VoxelHud")
local Notify = require(Folder:WaitForChild("NotifyApi"))
local Fx = require(Folder:WaitForChild("UiFx"))
local gui = Players.LocalPlayer:WaitForChild("PlayerGui"):WaitForChild("Notifications")
local Stack = gui:WaitForChild("Stack")
local TEMPLATE = Stack:WaitForChild("Notice")
local C = Notify.Config

local ART = {}
for k, v in gui:GetAttributes() do if k:sub(1, 4) == "Art_" then ART[k:sub(5)] = v end end

local reduced = Fx.Reduced()
local function tween(o, t, props, style, dir)
	local tw = TweenService:Create(o, TweenInfo.new(reduced and math.min(t, 0.06) or t, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out), props)
	tw:Play()
	return tw
end

-- ------------------------------------------------------------ helpers
local TEXT_X, PILL_X, PILL_LEFT, PILL_RIGHT = 378, 214, 164, 300 -- text start, pill start, pill padding before/after text
local STEP = 250                                                  -- vertical distance between stacked notices
local FONT = TEMPLATE.Text.FontFace

local function deep(base, over)
	local out = {}
	for k, v in base or {} do out[k] = v end
	for k, v in over or {} do out[k] = v end
	return out
end
local function resolve(data)
	local ty = Notify.Types[data.type or ""] or {}
	local d = deep(ty, data)
	d.fx = deep({ bounce = true, ribbon = true, shine = true, sparkles = true, star = true }, deep(ty.fx, data.fx))
	local th = d.theme
	if type(th) ~= "table" then th = Notify.Themes[th or "default"] or Notify.Themes.default end
	d.themeT = deep(Notify.Themes.default, th)
	-- per-notification colour overrides
	for _, k in { "gradient", "color", "text", "highlight", "stroke", "art" } do
		if data[k .. "Color"] ~= nil then d.themeT[k] = data[k .. "Color"] end
	end
	if data.gradient then d.themeT.gradient = data.gradient; d.themeT.art = d.themeT.art == "default" and "neutral" or d.themeT.art end
	d.count = d.count or 1
	if d.icon == nil then d.icon = C.DefaultIcon end
	d.duration = d.duration or C.Duration
	d.priority = d.priority or 0
	if d.merge ~= false and not d.key then d.key = tostring(d.type) .. "|" .. tostring(d.text or d.icon) end
	return d
end

local function esc(s) return (tostring(s):gsub("&", "&amp;"):gsub("<", "&lt;"):gsub(">", "&gt;")) end
local function hex(c) return string.format("#%02X%02X%02X", math.floor(c.R * 255 + 0.5), math.floor(c.G * 255 + 0.5), math.floor(c.B * 255 + 0.5)) end
-- returns rich text and the plain text (for measuring)
local function markup(d)
	local th = d.themeT
	local segs = d.segments
	if not segs then
		segs = {}
		local s = tostring(d.text or ""):gsub("{count}", tostring(d.count))
		local i = 1
		while i <= #s do
			local a, b, inner = s:find("%[(.-)%]", i)
			if not a then table.insert(segs, { text = s:sub(i) }); break end
			if a > i then table.insert(segs, { text = s:sub(i, a - 1) }) end
			table.insert(segs, { text = inner, highlight = true })
			i = b + 1
		end
	end
	local rich, plain = {}, {}
	for _, sg in segs do
		local txt = tostring(sg.text or ""):gsub("{count}", tostring(d.count))
		table.insert(plain, txt)
		local col = sg.color or (sg.highlight and th.highlight) or nil
		local piece = esc(txt)
		if col then piece = '<font color="' .. hex(col) .. '">' .. piece .. "</font>" end
		if sg.italic then piece = "<i>" .. piece .. "</i>" end
		table.insert(rich, piece)
	end
	return table.concat(rich), table.concat(plain)
end

local function measure(plain, size, width)
	local p = Instance.new("GetTextBoundsParams")
	p.Text = plain; p.Font = FONT; p.Size = size; p.Width = width or 100000
	local ok, v = pcall(function() return TextService:GetTextBoundsAsync(p) end)
	return ok and v or Vector2.new(#plain * size * 0.55, size)
end

-- sounds: one cached Sound per id/pitch
local sndFolder = Instance.new("Folder"); sndFolder.Name = "NotifySounds"; sndFolder.Parent = SoundService
local function playSound(d)
	if d.sound == false then return end
	local def = d.sound
	if type(def) == "string" and Notify.Sounds[def] then def = Notify.Sounds[def] end
	if type(def) == "string" then def = { id = def } end
	if type(def) ~= "table" or not def.id then return end
	local vol, pitch = d.volume or def.volume or 0.3, d.pitch or def.pitch or 1
	local name = def.id .. "@" .. pitch
	local s = sndFolder:FindFirstChild(name)
	if not s then
		s = Instance.new("Sound"); s.Name = name; s.SoundId = def.id; s.PlaybackSpeed = pitch; s.Parent = sndFolder
	end
	s.Volume = vol
	SoundService:PlayLocalSound(s)
end

-- ------------------------------------------------------------ one notice
local function applyTheme(n, th)
	local neutral = th.art == "neutral"
	local parts = { { n.Diamond, "diamond" }, { n.Ribbon, "ribbon" } }
	for _, k in { "L", "M", "R" } do table.insert(parts, { n.Pill[k], "pill" }) end
	for _, part in parts do
		local img, key = part[1], part[2]
		img.Image = neutral and ART[key .. "Neutral"] or ART[key]
		img.ImageColor3 = th.color or Color3.new(1, 1, 1)
		local g = img:FindFirstChild("Tint")
		if neutral and th.gradient then
			-- vertical, so the three pill pieces line up seamlessly
			if not g then g = Instance.new("UIGradient"); g.Name = "Tint"; g.Rotation = 90; g.Parent = img end
			g.Color = typeof(th.gradient) == "ColorSequence" and th.gradient or ColorSequence.new(th.gradient)
		elseif g then g:Destroy() end
	end
	n.Text.TextColor3 = th.text
	n.Text.UIStroke.Color = th.stroke
	n.Star.ImageColor3 = th.highlight:Lerp(Color3.new(1, 1, 1), 0.55)
end

-- text + width (pill stretches in its middle, the ends keep their shape)
local function layoutText(n, d)
	local rich, plain = markup(d)
	local size, lines = 64, 1
	local b = measure(plain, size)
	if b.X > C.MaxTextWidth then size = 54; b = measure(plain, size) end
	if b.X > C.MaxTextWidth then size = 46; b = measure(plain, size, C.MaxTextWidth); lines = 2 end
	local tw = math.min(b.X, C.MaxTextWidth)
	n.Text.TextSize = size
	n.Text.TextWrapped = lines > 1
	n.Text.LineHeight = lines > 1 and 0.95 or 1
	n.Text.Text = rich
	n.Text.Size = UDim2.fromOffset(tw + 12, lines > 1 and 120 or 110)
	local pillW = math.max(542, PILL_LEFT + tw + PILL_RIGHT)
	n.Pill.Size = UDim2.fromOffset(pillW, 202)
	-- three pieces: the middle stretches, the ends keep their shape
	local mid = pillW - 200 - 342
	for _, pre in { "", "Shine" } do
		n.Pill[pre .. "M"].Size = UDim2.fromOffset(mid, 202)
		n.Pill[pre .. "R"].Position = UDim2.fromOffset(200 + mid, 0)
	end
	n:SetAttribute("PillW", pillW)
	n.Size = UDim2.fromOffset(PILL_X + pillW, 308)
	return PILL_X + pillW
end

local active, queue = {}, {}
local relayout

local function bounce(n)
	if reduced then return end
	local ic = n.Icon
	ic.UIScale.Scale = 0.35; ic.Rotation = -10
	tween(ic.UIScale, 0.22, { Scale = 1.14 }, Enum.EasingStyle.Quad).Completed:Once(function()
		tween(ic.UIScale, 0.32, { Scale = 1 }, Enum.EasingStyle.Back)
	end)
	tween(ic, 0.5, { Rotation = 0 }, Enum.EasingStyle.Elastic)
end
-- one travelling highlight across the three pill pieces (each piece's gradient is offset to stay continuous)
local function sweep(n)
	if reduced then return end
	local W = n:GetAttribute("PillW") or 902
	local v = Instance.new("NumberValue"); v.Value = -0.15
	local pieces = { n.Pill.ShineL, n.Pill.ShineM, n.Pill.ShineR }
	v.Changed:Connect(function(g)
		if not n.Parent then return end -- dismissed mid-sweep
		for _, p in pieces do
			local ug = p:FindFirstChild("UIGradient")
			local x0, w = p.Position.X.Offset, p.Size.X.Offset
			if ug and w > 0 then ug.Offset = Vector2.new((g * W - (x0 + w / 2)) / w, 0) end
		end
	end)
	tween(v, 0.85, { Value = 1.15 }, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut).Completed:Once(function() v:Destroy() end)
end

local renderConnection
local animate
local function stopRendering()
	if renderConnection then renderConnection:Disconnect(); renderConnection = nil end
end
local function present(rec)
	local d = rec.d
	local n = TEMPLATE:Clone()
	n.Name = "N_" .. tostring(d.key or os.clock())
	n.Visible = true
	rec.n = n
	applyTheme(n, d.themeT)
	n.Icon.Image = d.icon or ""
	n.Icon.ImageColor3 = d.iconColor or Color3.new(1, 1, 1)
	n.Icon.Size = UDim2.fromOffset(236 * (d.iconScale or 1), 236 * (d.iconScale or 1))
	n.Ribbon.Visible = d.fx.ribbon ~= false
	n.Star.Visible = d.fx.star ~= false
	for _, k in { "ShineL", "ShineM", "ShineR" } do
		n.Pill[k].Visible = d.fx.shine ~= false
		n.Pill[k].UIGradient.Offset = Vector2.new(-2, 0)
	end
	rec.width = layoutText(n, d)
	local ns = Instance.new("UIScale"); ns.Name = "Pop"; ns.Parent = n
	n.AnchorPoint = Vector2.new(0.5, 0)
	table.insert(active, 1, rec)
	if not renderConnection then renderConnection = RunService.RenderStepped:Connect(animate) end
	relayout(true)
	n.Parent = Stack
	-- entrance
	local home = n.Position
	n.GroupTransparency = 1
	local enter = d.enter or "slide"
	if enter == "pop" then ns.Scale = 0.6; tween(ns, 0.4, { Scale = 1 }, Enum.EasingStyle.Back)
	elseif enter == "drop" then n.Position = home - UDim2.fromOffset(0, 90); tween(n, 0.5, { Position = home }, Enum.EasingStyle.Back); ns.Scale = 1.08; tween(ns, 0.5, { Scale = 1 })
	else n.Position = home + UDim2.fromOffset(160, 0); tween(n, 0.42, { Position = home }, Enum.EasingStyle.Quint) end
	tween(n, 0.3, { GroupTransparency = 0 })
	if d.fx.bounce ~= false then bounce(n) end
	if d.fx.shine ~= false then task.delay(0.3, function() if n.Parent then sweep(n) end end) end
	if d.fx.sparkles ~= false and not reduced then
		rec.stopFx = Fx.Particles(n.Fx, {{
			img = "rbxassetid://0", color = d.themeT.highlight:Lerp(Color3.new(1, 1, 1), 0.5),
			motion = "twinkle", rate = 1.8, size = {22, 40}
		}})
	end
	playSound(d)
	rec.expires = os.clock() + d.duration
	Notify.Shown:Fire(d)
end

local pump
local function dismiss(rec)
	local i = table.find(active, rec)
	if not i then return end
	table.remove(active, i)
	if #active == 0 then stopRendering() end
	if rec.stopFx then rec.stopFx() end
	local n = rec.n
	tween(n, 0.3, { Position = n.Position + UDim2.fromOffset(140, 0), GroupTransparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	task.delay(0.32, function() n:Destroy() end)
	Notify.Dismissed:Fire(rec.d)
	relayout(false)
	task.delay(0.12, pump)
end

relayout = function(instant)
	for i, rec in active do
		local pos = UDim2.new(0.5, 0, 0, (i - 1) * (STEP + C.Spacing))
		if rec.n.Parent == nil or instant and i == 1 then rec.n.Position = pos
		else tween(rec.n, 0.35, { Position = pos }, Enum.EasingStyle.Quint) end
	end
end

local phone = false
local function maxVisible() return phone and (C.MaxVisiblePhone or C.MaxVisible) or C.MaxVisible end
pump = function()
	while #active < maxVisible() and #queue > 0 do
		present(table.remove(queue, 1))
	end
end

-- merge into a visible or queued notice with the same key
local function merge(d)
	if d.merge == false or not d.key then return false end
	for _, rec in active do
		if rec.d.key == d.key then
			local count = rec.d.count + d.count
			rec.d = d; rec.d.count = count
			layoutText(rec.n, rec.d)
			if d.icon then rec.n.Icon.Image = d.icon end
			rec.expires = os.clock() + d.duration
			if not reduced then
				rec.n.Pop.Scale = 1.07
				tween(rec.n.Pop, 0.35, { Scale = 1 }, Enum.EasingStyle.Back)
				bounce(rec.n); sweep(rec.n)
			end
			playSound(d)
			return true
		end
	end
	for _, rec in queue do
		if rec.d.key == d.key then rec.d.count += d.count; return true end
	end
	return false
end

local function request(data)
	if type(data) == "string" then data = { text = data } end
	local d = resolve(data)
	if merge(d) then return end
	local rec = { d = d }
	-- queue sorted by priority (stable)
	local at = #queue + 1
	for i, q in queue do if d.priority > q.d.priority then at = i; break end end
	table.insert(queue, at, rec)
	if #active >= maxVisible() then
		-- a more important notice bumps the least important one (oldest first among equals)
		local low
		for i = #active, 1, -1 do
			local r = active[i]
			if r.d.priority < d.priority and (not low or r.d.priority < low.d.priority) then low = r end
		end
		if low then dismiss(low) end
	else
		pump()
	end
end

-- ------------------------------------------------------------ fit + idle animation + expiry
local function fit()
	local vs = gui.AbsoluteSize
	if vs.Y < 2 then return end
	phone = UIS.TouchEnabled and not UIS.KeyboardEnabled and vs.Y < 600
	Stack.UIScale.Scale = C.Scale * math.clamp(vs.Y / 1080, 0.5, 2) * (phone and (C.PhoneScale or 1) or 1)
	Stack.Position = C.Anchor
end
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
fit()

local t0 = os.clock()
local nextSweep = 0
animate = function()
	local now = os.clock()
	for i = #active, 1, -1 do
		local rec = active[i]
		if rec.expires and now >= rec.expires then dismiss(rec) end
	end
	if reduced then return end
	local t = now - t0
	for k, rec in active do
		local n = rec.n
		if rec.d.fx.ribbon ~= false then
			n.Ribbon.Rotation = math.sin(t * 1.3 + k) * 5
			n.Ribbon.ImageTransparency = 0.1 + (math.sin(t * 2.1 + k) + 1) * 0.12
		end
		if rec.d.fx.star ~= false then
			n.Star.Rotation = t * 35
			n.Star.UIScale.Scale = 0.85 + (math.sin(t * 3 + k) + 1) * 0.12
		end
	end
	if now >= nextSweep then
		nextSweep = now + 2.6
		for _, rec in active do if rec.d.fx.shine ~= false then sweep(rec.n) end end
	end
end
script.Destroying:Connect(stopRendering)
gui.Destroying:Connect(stopRendering)
Notify.Requested:Connect(request)
Notify.Cleared:Connect(function()
	table.clear(queue)
	for i = #active, 1, -1 do dismiss(active[i]) end
end)
