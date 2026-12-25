--!strict
-- SlideToggle: hide a HUD cluster off the screen edge with an arrow, and bring it back
-- with a second arrow that waits at that edge.
--
--   local t = SlideToggle.attach({ gui = screenGui, frame = groupFrame, side = "left",
--       hideAt = Vector2.new(1, 0.5), hideOffset = Vector2.new(30, 0) })
--   t:rebase()   -- after your layout code sets frame.Position
--
-- side: "left" | "right" | "down" | "up" (the edge it slides to).
-- arrowless = true: no arrows, only slid by SlideToggle.setGroupHidden (menus opening).
-- Two reasons to be off screen: the player's arrow (hidden) and a menu being open
-- (forced). The frame is off screen if either is set; the show arrow only shows for the
-- player's own choice, and only while no menu is open.
local TweenService = game:GetService("TweenService")
local GuiService = game:GetService("GuiService")
local RunService = game:GetService("RunService")

local SlideToggle = {}
SlideToggle.__index = SlideToggle

local function tween(o, t, props, style, dir)
	local reduced = false
	pcall(function() reduced = GuiService.ReducedMotionEnabled end)
	local tw = TweenService:Create(o, TweenInfo.new(reduced and 0.05 or t, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out), props)
	tw:Play()
	return tw
end

local TAB = { [">"] = "rbxassetid://0", ["<"] = "rbxassetid://0" }
function SlideToggle.plainArrow(parent: Instance, dir: string, size: number)
	local b = Instance.new("TextButton")
	b.Name = "Arrow"; b.BackgroundTransparency = 1; b.AutoButtonColor = false
	b.Text = dir == ">" and "\u{203A}" or "\u{2039}"
	b.FontFace = Font.new("rbxasset://fonts/families/Nunito.json", Enum.FontWeight.Heavy)
	b.TextSize = size * 1.7; b.TextColor3 = Color3.new(1, 1, 1); b.TextTransparency = 0.05
	b.AnchorPoint = Vector2.new(0.5, 0.5); b.Size = UDim2.fromOffset(size * 0.6, size); b.ZIndex = 20; b.Selectable = true
	local st = Instance.new("UIStroke"); st.Color = Color3.fromRGB(26, 14, 40); st.Thickness = 2; st.Transparency = 0.35; st.Parent = b
	local sc = Instance.new("UIScale"); sc.Parent = b
	b.MouseEnter:Connect(function() tween(sc, 0.15, { Scale = (b:GetAttribute("BaseScale") or 1) * 1.15 }, Enum.EasingStyle.Back) end)
	b.MouseLeave:Connect(function() tween(sc, 0.15, { Scale = b:GetAttribute("BaseScale") or 1 }) end)
	b.MouseButton1Down:Connect(function() tween(sc, 0.06, { Scale = (b:GetAttribute("BaseScale") or 1) * 0.9 }) end)
	b.Parent = parent
	return b
end

function SlideToggle.arrow(parent: Instance, dir: string, size: number)
	local b = Instance.new("ImageButton")
	b.Name = "Arrow"; b.BackgroundTransparency = 1; b.AutoButtonColor = false
	b.Image = TAB[dir]
	b.AnchorPoint = Vector2.new(0.5, 0.5); b.Size = UDim2.fromOffset(size * 0.75, size)
	b.ZIndex = 20; b.Selectable = true; b.ImageTransparency = 0.08
	local sc = Instance.new("UIScale"); sc.Parent = b
	b.MouseEnter:Connect(function()
		tween(sc, 0.15, { Scale = (b:GetAttribute("BaseScale") or 1) * 1.1 }, Enum.EasingStyle.Back)
		tween(b, 0.15, { ImageTransparency = 0 })
	end)
	b.MouseLeave:Connect(function()
		tween(sc, 0.15, { Scale = b:GetAttribute("BaseScale") or 1 })
		tween(b, 0.15, { ImageTransparency = 0.08 })
	end)
	b.MouseButton1Down:Connect(function() tween(sc, 0.06, { Scale = (b:GetAttribute("BaseScale") or 1) * 0.9 }) end)
	b.Parent = parent
	return b
end

-- every toggle on a ScreenGui, so a menu can slide them all off together
local registry: { [Instance]: { any } } = setmetatable({}, { __mode = "k" }) :: any

function SlideToggle.attach(opts)
	local self = setmetatable({}, SlideToggle)
	self.gui, self.frame, self.side = opts.gui, opts.frame, opts.side
	self.hidden = false   -- the player's arrow
	self.forced = false   -- a menu is open
	self.base = self.frame.Position
	self.t = Instance.new("NumberValue") -- 0 = home, 1 = off screen
	self.Changed = Instance.new("BindableEvent")
	self.arrowless = opts.arrowless == true
	local list = registry[self.gui] or {}
	registry[self.gui] = list
	table.insert(list, self)
	if not self.arrowless then
		local size = opts.size or 52
		local out = self.side == "left" and "<" or ">"
		local back = self.side == "left" and ">" or "<"
		local make = opts.style == "plain" and SlideToggle.plainArrow or SlideToggle.arrow
		if opts.hideButton then
			self.hideArrow = opts.hideButton
		else
			local at, off = opts.hideAt or Vector2.new(self.side == "left" and 1 or 0, 0.5), opts.hideOffset or Vector2.new(0, 0)
			self.hideArrow = make(self.frame, out, size)
			self.hideArrow.Position = UDim2.new(at.X, off.X, at.Y, off.Y)
		end
		self.showArrow = make(self.gui, back, size)
		self.showArrow.Name = "ShowArrow_" .. self.frame.Name
		self.showArrow.Visible = false
		self.showScale = self.showArrow:FindFirstChildOfClass("UIScale")
		self.hideArrow.Activated:Connect(function() if not self.forced then self:setHidden(true) end end)
		self.showArrow.Activated:Connect(function() if not self.forced then self:setHidden(false) end end)
	end
	-- only does work while something can change (sliding or waiting to measure)
	self.conn = RunService.RenderStepped:Connect(function() self:_apply() end)
	self.frame.Destroying:Connect(function() self.conn:Disconnect() end)
	return self
end

local function canMeasure(self)
	local g = self.gui
	return g.Enabled and g.AbsoluteSize.X > 2 and self.frame.AbsoluteSize.X > 0 and self.frame.Visible
end

-- screen px -> the frame's Position units (ancestor UIScales stretch Position offsets)
local function ancestorScale(self)
	local k, p = 1, self.frame.Parent
	while p and p ~= self.gui do
		local s = p:FindFirstChildOfClass("UIScale")
		if s then k *= s.Scale end
		p = p.Parent
	end
	return math.max(k, 0.01)
end

-- measure the whole cluster (frame + everything drawn inside it) while it sits at home
function SlideToggle:_measure()
	if not canMeasure(self) then return end
	local f, g = self.frame, self.gui
	local l, t = f.AbsolutePosition.X, f.AbsolutePosition.Y
	local r, b = l + f.AbsoluteSize.X, t + f.AbsoluteSize.Y
	for _, d in f:GetDescendants() do
		if d:IsA("GuiObject") and d.Visible and d.AbsoluteSize.X > 0 then
			local p, s = d.AbsolutePosition, d.AbsoluteSize
			l = math.min(l, p.X); t = math.min(t, p.Y)
			r = math.max(r, p.X + s.X); b = math.max(b, p.Y + s.Y)
		end
	end
	local gp, gs = g.AbsolutePosition, g.AbsoluteSize
	local m: any = { l = l - gp.X, r = r - gp.X, t = t - gp.Y, b = b - gp.Y, gw = gs.X, gh = gs.Y, k = ancestorScale(self) }
	local a = self.hideArrow
	if a then
		m.cy = a.AbsolutePosition.Y - gp.Y + a.AbsoluteSize.Y / 2
		m.aw = a.AbsoluteSize.X
		m.as = a.AbsoluteSize.X / math.max(a.Size.X.Offset, 1)
	end
	self.m = m
end

function SlideToggle:_offset(): UDim2
	local m = self.m
	if not m then return UDim2.new() end
	local v = self.t.Value
	-- far enough that every piece (glows, arrows, overhangs) is fully past the edge,
	-- but never less than the whole cluster's own reach
	local pad = 60
	if self.side == "left" then return UDim2.fromOffset(-math.max(m.r, m.gw * 0.5) * v / m.k - pad * v / m.k, 0) end
	if self.side == "right" then return UDim2.fromOffset(math.max(m.gw - m.l, m.gw * 0.5) * v / m.k + pad * v / m.k, 0) end
	if self.side == "up" then return UDim2.fromOffset(0, -math.max(m.b, m.gh * 0.5) * v / m.k - pad * v / m.k) end
	return UDim2.fromOffset(0, math.max(m.gh - m.t, m.gh * 0.5) * v / m.k + pad * v / m.k)
end

function SlideToggle:_apply()
	local atHome = self.t.Value == 0 and not self.hidden and not self.forced
	if atHome then
		-- keep the size current while it is on screen (a few times a second is plenty)
		local now = os.clock()
		if not self.m or now - (self.measuredAt or 0) > 0.5 then self.measuredAt = now; self:_measure() end
		if self.frame.Position ~= self.base then self.frame.Position = self.base end
		return
	end
	if not self.m then self:_measure() end
	self.frame.Position = self.base + self:_offset()
	self.lastApplied = self.frame.Position
	self.lastBase = self.base
	if self.showArrow and self.showArrow.Visible then self:_placeShow() end
end

function SlideToggle:_placeShow()
	local m = self.m
	if not m or not self.showArrow or not m.cy then return end
	local half = m.aw / 2
	local inset = self.showArrow:IsA("TextButton") and half + 6 or half * 0.55
	self.showArrow.Size = self.hideArrow.Size
	self.showArrow:SetAttribute("BaseScale", m.as)
	if not self.popping then self.showScale.Scale = m.as end
	self.showArrow.Position = self.side == "left" and UDim2.fromOffset(inset, m.cy) or UDim2.new(1, -inset, 0, m.cy)
end

-- slide to wherever the two flags say it should be
function SlideToggle:_go(instant: boolean?)
	local off = self.hidden or self.forced
	if off and self.t.Value == 0 then self:_measure() end
	if self.tw then self.tw:Cancel(); self.tw = nil end
	local target = off and 1 or 0
	if instant then
		self.t.Value = target
	elseif self.t.Value ~= target then
		if off then
			self.tw = tween(self.t, 0.35, { Value = 1 }, Enum.EasingStyle.Back, Enum.EasingDirection.In)
		else
			self.tw = tween(self.t, 0.4, { Value = 0 }, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
		end
	end
	-- the show arrow: only for the player's own choice, never while a menu is open
	if self.showArrow then
		local want = self.hidden and not self.forced
		if want and not self.showArrow.Visible then
			self.showArrow.Visible = true
			self:_placeShow()
			local final = self.m and self.m.as or 1
			self.popping = true
			self.showScale.Scale = 0.2
			local pt = tween(self.showScale, 0.3, { Scale = final }, Enum.EasingStyle.Back)
			pt.Completed:Connect(function() self.popping = false end)
		elseif not want then
			self.showArrow.Visible = false
		end
	end
	self:_apply()
end

function SlideToggle:setHidden(h: boolean, instant: boolean?)
	if h == self.hidden and not instant then return end
	self.hidden = h
	self:_go(instant)
	self.Changed:Fire(h)
end

function SlideToggle:setForced(f: boolean, instant: boolean?)
	if f == self.forced and not instant then return end
	self.forced = f
	self:_go(instant)
end

-- slide every toggle on a ScreenGui off (true) or back (false)
function SlideToggle.setGroupHidden(gui: Instance, hidden: boolean, instant: boolean?)
	for _, t in registry[gui] or {} do
		if t.frame.Parent then t:setForced(hidden, instant) end
	end
end

-- the layout calls this after writing the frame's home position
function SlideToggle:rebase()
	local p = self.frame.Position
	-- the layout did not touch it: keep the true home instead of the slid spot
	if self.lastApplied and p == self.lastApplied then p = self.lastBase end
	self.base = p
	if self.t.Value == 0 and not self.hidden and not self.forced then
		self.m = nil -- on screen: measure the new size right away
	elseif self.m and self.gui.AbsoluteSize.X > 2 then
		self.m.gw, self.m.gh = self.gui.AbsoluteSize.X, self.gui.AbsoluteSize.Y -- off screen: follow the new screen size
		self.m.k = ancestorScale(self)
	end
	self:_apply()
end

return SlideToggle
