--!strict
-- PartyList: the shared Voxel party list component (vine, round portraits, crown,
-- level labels, HP bars, "?" empty slots, gold active ring). The visuals are the
-- Exploration HUD's own Party frame; mount() clones that exact frame from
-- StarterGui.ExplorationHUD so every screen shows the identical component.
local RS = game:GetService("ReplicatedStorage")
local SG = game:GetService("StarterGui")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local L = require(RS:WaitForChild("VoxelHud"):WaitForChild("HudLayout"))

local PORTRAIT = { bunny = 1, dino = 2, panda = 3, fox = 4, frost = 5 }
local PR_DISC = "rbxassetid://0" -- same discs as the exploration party rail
local PR_LEADER = "rbxassetid://0"
local function mark(slot) -- the "?" shown while a slot is empty
	local m = slot:FindFirstChild("Mark")
	if not m then
		m = Instance.new("TextLabel")
		m.Name = "Mark"; m.BackgroundTransparency = 1; m.Text = "?"; m.TextScaled = true
		m.FontFace = Font.new("rbxasset://fonts/families/Nunito.json", Enum.FontWeight.Heavy)
		m.TextColor3 = Color3.fromRGB(226, 220, 255); m.TextTransparency = 0.08
		m.AnchorPoint = Vector2.new(0.5, 0.5); m.Position = UDim2.fromScale(0.5, 0.5); m.Size = UDim2.fromScale(0.34, 0.34)
		m.ZIndex = slot.ZIndex + 1; m.Parent = slot
	end
	return m
end
local PartyList = {}
PartyList.__index = PartyList

local function tween(o, t, props, style)
	local tw = TweenService:Create(o, TweenInfo.new(t, style or Enum.EasingStyle.Quad, Enum.EasingDirection.Out), props)
	tw:Play()
	return tw
end

-- Clones the Exploration HUD party frame into parent. Returns a PartyList.
function PartyList.mount(parent: Instance, name: string?)
	local source = SG:WaitForChild("ExplorationHUD"):WaitForChild("Party")
	local frame = source:Clone()
	frame.Name = name or "Party"
	frame.AnchorPoint = Vector2.new(0, 0)
	frame.Parent = parent
	return PartyList.wrap(frame)
end

-- Drives an existing party frame (the Exploration HUD's, or a mounted clone).
function PartyList.wrap(frame: Frame)
	local self = setmetatable({ frame = frame, active = 1, clicked = Instance.new("BindableEvent"), reduced = false }, PartyList)
	self.Clicked = self.clicked.Event -- (index: number, voxel: table?)
	self.ring, self.glow = frame:WaitForChild("ActiveRing"), frame:WaitForChild("ActiveGlow")
	self.party = {}
	for i = 1, 5 do
		local slot = frame:WaitForChild("Portrait" .. i)
		local sc = slot:FindFirstChildOfClass("UIScale") or Instance.new("UIScale", slot)
		slot.MouseEnter:Connect(function() tween(sc, 0.15, { Scale = 1.06 }, Enum.EasingStyle.Back) end)
		slot.MouseLeave:Connect(function() tween(sc, 0.15, { Scale = 1 }) end)
		slot.Activated:Connect(function() self.clicked:Fire(i, self.party[i]) end)
	end
	local t0 = os.clock()
	self.conn = RunService.RenderStepped:Connect(function()
		if self.reduced or not frame.Parent then return end
		local t = os.clock() - t0
		self.ring.ImageTransparency = 0.15 + (math.sin(t * 2.2) + 1) * 0.08
		self.glow.ImageTransparency = 0.45 + math.sin(t * 2.2) * 0.12
	end)
	return self
end

function PartyList:_moveRing(i: number, animate: boolean)
	local slot = self.frame["Portrait" .. i]
	local pos, size = slot.Position, slot.Size
	local c = UDim2.fromOffset(pos.X.Offset + size.X.Offset / 2, pos.Y.Offset + size.Y.Offset / 2)
	self.glow.Size = UDim2.fromOffset(size.X.Offset * 1.15, size.X.Offset * 1.15)
	if animate and self.active ~= i then
		tween(self.ring, 0.3, { Position = pos, Size = size }, Enum.EasingStyle.Back)
		tween(self.glow, 0.3, { Position = c })
		local sc = slot:FindFirstChildOfClass("UIScale")
		if sc then sc.Scale = 0.85; tween(sc, 0.35, { Scale = 1 }, Enum.EasingStyle.Back) end
	else
		self.ring.Position, self.ring.Size, self.glow.Position = pos, size, c
	end
	self.active = i
end

-- party: { {id, species, level, hp, maxHp, paint?} }, activeIndex: number?
function PartyList:render(party: { any }, activeIndex: number?, animate: boolean?)
	self.party = party
	local f = self.frame
	for i = 1, 5 do
		local v = party[i]
		local slot, lv, hp = f["Portrait" .. i], f["Level" .. i], f["Hp" .. i]
		slot.Visible, lv.Visible, hp.Visible = true, true, v ~= nil
		lv.TextColor3 = v and Color3.new(1, 1, 1) or Color3.fromRGB(160, 156, 205)
		local art = slot:FindFirstChild("Art")
		local stale = slot:FindFirstChild("Medallion")
		if stale then stale:Destroy() end
		slot.Image = PR_DISC
		mark(slot).Visible = v == nil
		if not v then
			if art then art:Destroy() end
			slot:SetAttribute("PaintedSpecies", nil)
			lv.Text = "Empty"
			continue
		end
		if slot:GetAttribute("PaintedSpecies") ~= v.species then
			if art then art:Destroy() end
			art = Instance.new("Frame")
			art.Name = "Art"
			art.BackgroundTransparency = 1
			art.AnchorPoint = Vector2.new(0.5, 0.5)
			art.Position = UDim2.fromScale(0.5, 0.5)
			art.Size = UDim2.fromScale(0.6, 0.6)
			art.ZIndex = slot.ZIndex + 1
			art.Parent = slot
			if v.paint then
				pcall(v.paint, art)
			else
				local im = Instance.new("ImageLabel")
				im.BackgroundTransparency = 1; im.Size = UDim2.fromScale(1, 1)
				im.Image = L.items["portrait_" .. (PORTRAIT[v.species] or 1)].id
				im.Parent = art
			end
			for _, d in art:GetDescendants() do if d:IsA("GuiObject") then d.ZIndex = slot.ZIndex + 1 end end
			slot:SetAttribute("PaintedSpecies", v.species)
		end
		lv.Text = "Lv." .. (v.level or 1)
		local frac = math.clamp((v.hp or 0) / math.max(v.maxHp or 1, 1), 0, 1)
		local g = hp.Fill:FindFirstChildOfClass("UIGradient")
		if g then
			g.Color = frac < 0.35 and ColorSequence.new(Color3.fromRGB(255, 170, 90), Color3.fromRGB(230, 70, 50))
				or ColorSequence.new(Color3.fromRGB(196, 255, 102), Color3.fromRGB(88, 200, 52))
		end
		if animate then tween(hp.Fill, 0.35, { Size = UDim2.fromScale(frac, 1) }) else hp.Fill.Size = UDim2.fromScale(frac, 1) end
		slot.ImageTransparency = (v.hp or 1) <= 0 and 0.5 or 0
	end
	local a = activeIndex or 1
	local show = party[a] ~= nil and a <= 5
	self.ring.Visible, self.glow.Visible = false, false -- the leader disc replaces the old gold ring
	if show then f["Portrait" .. a].Image = PR_LEADER; self:_moveRing(a, animate == true) end
end

function PartyList:destroy()
	if self.conn then self.conn:Disconnect() end
	self.frame:Destroy()
end

return PartyList
