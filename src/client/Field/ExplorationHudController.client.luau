local MenuMotion = require(game:GetService("ReplicatedStorage"):WaitForChild("VoxelHud"):WaitForChild("MenuMotion"))
-- ExplorationHudController: renders HudApi state into StarterGui.ExplorationHUD,
-- scales it per device, animates it and turns input into HudApi.Requests.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local CAS = game:GetService("ContextActionService")
local GuiService = game:GetService("GuiService")

local Folder = RS:WaitForChild("VoxelHud")
local L = require(Folder:WaitForChild("HudLayout"))
local Hud = require(Folder:WaitForChild("HudApi"))
local gui = Players.LocalPlayer:WaitForChild("PlayerGui"):WaitForChild("ExplorationHUD")

local G = {}
for name in L.groups do G[name] = gui:WaitForChild(name) end
local TR, Party, Quest, Heal, Summon, Keys = G.TopRight, G.Party, G.Quest, G.Heal, G.Summon, G.Keys
local CUR, NAVF = TR:WaitForChild("Currency"), TR:WaitForChild("Nav")

-- ------------------------------------------------------------ motion helpers
local reduced = false
pcall(function() reduced = GuiService.ReducedMotionEnabled end)
pcall(function()
	GuiService:GetPropertyChangedSignal("ReducedMotionEnabled"):Connect(function()
		reduced = GuiService.ReducedMotionEnabled
	end)
end)

local function tween(o, t, props, style, dir)
	local info = TweenInfo.new(reduced and math.min(t, 0.08) or t, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out)
	local tw = TweenService:Create(o, info, props)
	tw:Play()
	return tw
end
local loops = {}
local function loop(o, t, props)
	local tw = TweenService:Create(o, TweenInfo.new(t, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), props)
	table.insert(loops, tw)
	if not reduced then tw:Play() end
	return tw
end

-- ------------------------------------------------------------ responsive scale
-- desktop: the reference layout, scaled to fit.
-- tablet:  same arrangement, a bit larger, prompt moved off the thumbstick.
-- phone:   party becomes a row under the location (a 5-high column cannot fit
--          above the thumbstick), heal prompt sits above Summon, key hints hidden.
local SlideToggle = require(Folder:WaitForChild("SlideToggle"))
local toggles = {} -- hide/show arrows (party list, top-right buttons, quest tracker)
local scale = 1
local mode = "desktop"
local refreshRing -- set in the party section
local PARTY_HOME = {}
for _, c in Party:GetChildren() do
	if c:IsA("GuiObject") then PARTY_HOME[c] = { c.Position, c.Size } end
end
local partyHomeSize = Party.Size

local function partyRow(on)
	Party.Vine.Visible = not on
	for i = 1, 5 do
		local p, lv, hp = Party["Portrait" .. i], Party["Level" .. i], Party["Hp" .. i]
		if on then
			local x = (i - 1) * 108
			p.Position, p.Size = UDim2.fromOffset(x, 0), UDim2.fromOffset(104, 104)
			lv.Position, lv.Size = UDim2.fromOffset(x, 98), UDim2.fromOffset(104, 30)
			lv.TextXAlignment = Enum.TextXAlignment.Center
			hp.Position, hp.Size = UDim2.fromOffset(x + 14, 132), UDim2.fromOffset(76, 14)
		else
			for _, c in { p, lv, hp } do
				c.Position, c.Size = PARTY_HOME[c][1], PARTY_HOME[c][2]
			end
			lv.TextXAlignment = Enum.TextXAlignment.Left
		end
	end
	Party.Size = on and UDim2.fromOffset(5 * 108, 148) or partyHomeSize
end

local function applyLayout()
	local vs = gui.AbsoluteSize
	if vs.X < 2 then return end
	local touch = UIS.TouchEnabled and not UIS.KeyboardEnabled
	local s = math.min(vs.X / 1920, vs.Y / 1080)
	mode = "desktop"
	if touch then
		if vs.Y < 600 then
			mode = "phone"
			s = math.clamp(vs.Y / 1080 * 1.55, 0.45, 1)
		else
			mode = "tablet"
			s *= 1.15
		end
	end
	scale = s
	partyRow(mode == "phone")
	local tl = L.groups.TopLeft
	for name, g in L.groups do
		local f = G[name]
		local gs = s
		if name == "Party" and mode == "tablet" then gs = s * 0.9 end
		if name == "TopRight" then
			-- never collide with the location banner on narrow screens
			local left = (tl.px + tl.w) * s + 24
			if left + g.w * gs > vs.X then gs = (vs.X - left) / g.w end
		end
		f.UIScale.Scale = gs
		f.AnchorPoint = Vector2.new(g.ax, g.ay)
		f.Position = UDim2.new(g.ax, g.px * gs, g.ay, g.py * gs)
	end
	if mode == "phone" then
		Party.AnchorPoint = Vector2.new(0, 0)
		Party.Position = UDim2.fromOffset(tl.px * s, (tl.py + tl.h + 2) * s)
		local sg = L.groups.Summon
		Heal.AnchorPoint = Vector2.new(0.5, 1)
		Heal.Position = UDim2.new(0.5, 0, 1, (sg.py - sg.h - 6) * s)
	elseif mode == "tablet" then
		Heal.AnchorPoint = Vector2.new(1, 1)
		Heal.Position = UDim2.new(1, -16, 1, -190)
	end
	Keys.Visible = mode == "desktop" and not UIS.GamepadEnabled
	if refreshRing then refreshRing() end
	for _, t in toggles do t:rebase() end
end
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(applyLayout)
UIS.LastInputTypeChanged:Connect(applyLayout)
applyLayout()
toggles.party = SlideToggle.attach({ gui = gui, frame = Party, side = "left", style = "plain", hideAt = Vector2.new(0.66, 0.968), hideOffset = Vector2.new(22, 0) }) -- just past the vine's end leaf
do -- currency (gold + prisms) and the nav buttons hide separately
	local cp, mi = L.items.coin_pill, L.items.icon_Menu
	toggles.currency = SlideToggle.attach({ gui = gui, frame = CUR, side = "right", style = "plain", hideAt = Vector2.new(0, 0),
		hideOffset = Vector2.new(cp.x - 24, cp.y + cp.h * 0.5) })
	toggles.nav = SlideToggle.attach({ gui = gui, frame = NAVF, side = "right", style = "plain", hideAt = Vector2.new(0, 0),
		hideOffset = Vector2.new(mi.x + mi.w + 10, mi.y + mi.h * 0.5) })
end

local function punch(f, amount)
	local sc = f:FindFirstChildOfClass("UIScale")
	local base = sc.Scale
	tween(sc, 0.07, { Scale = base * amount }).Completed:Wait()
	tween(sc, 0.22, { Scale = base }, Enum.EasingStyle.Back)
end

-- ------------------------------------------------------------ currency
local coinsLbl, gemsLbl = CUR:WaitForChild("Coins"), CUR:WaitForChild("Gems")
local shown = { coins = 0, gems = 0 }
local function fmt(n)
	local s = tostring(math.floor(n + 0.5))
	return (s:reverse():gsub("(%d%d%d)", "%1,"):reverse():gsub("^,", ""))
end
local countToken = {}
local function countTo(lbl, key, target)
	-- only the newest call may write the label, and it always lands on the real value
	countToken[key] = (countToken[key] or 0) + 1
	local token = countToken[key]
	local from = shown[key]
	shown[key] = target
	if from == target or reduced then
		lbl.Text = fmt(target)
		return
	end
	local v = Instance.new("NumberValue")
	v.Value = from
	v.Parent = gui
	v.Changed:Connect(function(x) if countToken[key] == token then lbl.Text = fmt(x) end end)
	tween(v, 0.6, { Value = target })
	task.delay(0.65, function()
		v:Destroy()
		if countToken[key] == token then lbl.Text = fmt(target) end
	end)
end
G.TopLeft:WaitForChild("LocationButton").Activated:Connect(function() Hud.Requests.Navigate:Fire("Map") end)
CUR:WaitForChild("BuyCoins").Activated:Connect(function() Hud.Requests.BuyCurrency:Fire("Coins") end)
CUR:WaitForChild("BuyGems").Activated:Connect(function() Hud.Requests.BuyCurrency:Fire("Gems") end)

-- ------------------------------------------------------------ navigation
local NAV = { "Shop", "Voxels", "Satchel", "Quests", "Camp", "Menu" }
local function navigate(n)
	local holder = NAVF:FindFirstChild("Nav_" .. n)
	task.spawn(function()
		local sc = holder.Icon.UIScale
		tween(sc, 0.06, { Scale = 0.92 }).Completed:Wait()
		tween(sc, 0.25, { Scale = 1 }, Enum.EasingStyle.Back)
	end)
	Hud.Requests.Navigate:Fire(n)
end
for _, n in NAV do
	local holder = NAVF:WaitForChild("Nav_" .. n)
	local icon, glow = holder.Icon, holder.Glow
	local btn = NAVF:WaitForChild("Btn_" .. n)
	btn.MouseEnter:Connect(function()
		tween(icon, 0.18, { Position = UDim2.new(0.5, 0, 0.5, -5) }, Enum.EasingStyle.Back)
		tween(icon.UIScale, 0.18, { Scale = 1.07 }, Enum.EasingStyle.Back)
		tween(glow, 0.2, { ImageTransparency = 0.55 })
	end)
	btn.MouseLeave:Connect(function()
		tween(icon, 0.2, { Position = UDim2.fromScale(0.5, 0.5) })
		tween(icon.UIScale, 0.2, { Scale = 1 })
		tween(glow, 0.25, { ImageTransparency = 1 })
	end)
	btn.MouseButton1Down:Connect(function() tween(icon.UIScale, 0.06, { Scale = 0.94 }) end)
	btn.Activated:Connect(function() navigate(n) end)
end
local badge = NAVF:WaitForChild("Badge_Quests")
local function renderBadges()
	local on = Hud.State.badges.Quests == true
	if on and not badge.Visible then
		badge.Visible = true
		badge.UIScale.Scale = 0.2
		tween(badge.UIScale, 0.35, { Scale = 1 }, Enum.EasingStyle.Back)
	elseif not on then
		badge.Visible = false
	end
end

-- ------------------------------------------------------------ party
local PORTRAIT = { bunny = 1, dino = 2, panda = 3, fox = 4, frost = 5 }
local PR_DISC = "rbxassetid://0" -- the disc every party slot sits on
local PR_LEADER = "rbxassetid://0" -- the party leader's disc
local function mark(slot) -- the "?" shown while a slot is empty
	local m = slot:FindFirstChild("Mark")
	if not m then
		m = Instance.new("TextLabel")
		m.Name = "Mark"
		m.BackgroundTransparency = 1
		m.Text = "?"
		m.FontFace = Font.new("rbxasset://fonts/families/Nunito.json", Enum.FontWeight.Heavy)
		m.TextScaled = true
		m.TextColor3 = Color3.fromRGB(226, 220, 255)
		m.TextTransparency = 0.08
		m.AnchorPoint = Vector2.new(0.5, 0.5)
		m.Position = UDim2.fromScale(0.5, 0.5)
		m.Size = UDim2.fromScale(0.34, 0.34)
		m.ZIndex = slot.ZIndex + 1
		m.Parent = slot
	end
	return m
end
local ring, ringGlow = Party:WaitForChild("ActiveRing"), Party:WaitForChild("ActiveGlow")
local activeSlot = 1
local function moveRing(i, instant)
	activeSlot = i
	for j = 1, 5 do -- the leader gets its own disc instead of the old gold ring
		local sj = Party["Portrait" .. j]
		sj.Image = (j == i and not sj:GetAttribute("Empty")) and PR_LEADER or PR_DISC
	end
	local slot = Party["Portrait" .. i]
	local pos, size = slot.Position, slot.Size
	local c = UDim2.fromOffset(pos.X.Offset + size.X.Offset / 2, pos.Y.Offset + size.Y.Offset / 2)
	ringGlow.Size = UDim2.fromOffset(size.X.Offset * 1.15, size.X.Offset * 1.15)
	if instant then
		ring.Position, ring.Size, ringGlow.Position = pos, size, c
	else
		tween(ring, 0.3, { Position = pos, Size = size }, Enum.EasingStyle.Back)
		tween(ringGlow, 0.3, { Position = c })
	end
end
refreshRing = function() moveRing(activeSlot, true) end
loop(ring, 1.4, { ImageTransparency = 0.3 })
ringGlow.ImageTransparency = 0.75
loop(ringGlow, 1.4, { ImageTransparency = 0.45 })

local function hpColor(fill, frac)
	local g = fill:FindFirstChildOfClass("UIGradient")
	if frac < 0.35 then
		g.Color = ColorSequence.new(Color3.fromRGB(255, 170, 90), Color3.fromRGB(230, 70, 50))
	else
		g.Color = ColorSequence.new(Color3.fromRGB(196, 255, 102), Color3.fromRGB(88, 200, 52))
	end
end
local function renderParty(animate)
	local p = Hud.State.party
	for i = 1, 5 do
		local v = p[i]
		local slot, lv, hp = Party["Portrait" .. i], Party["Level" .. i], Party["Hp" .. i]
		-- one disc for every slot; the voxel's own icon sits inside it
		slot.Visible, lv.Visible, hp.Visible = true, true, v ~= nil
		slot.Image = PR_DISC
		local stale = slot:FindFirstChild("Medallion")
		if stale then stale:Destroy() end
		slot:SetAttribute("Empty", v == nil)
		lv.TextColor3 = v and Color3.new(1, 1, 1) or Color3.fromRGB(160, 156, 205)
		if not v then
			local art = slot:FindFirstChild("Art")
			if art then art:Destroy() end
			slot:SetAttribute("PaintedSpecies", nil)
			mark(slot).Visible = true
			lv.Text = "Empty"
		end
		if v then
			mark(slot).Visible = false
			if slot:GetAttribute("PaintedSpecies") ~= v.species then
				local old = slot:FindFirstChild("Art")
				if old then old:Destroy() end
				local art = Instance.new("Frame")
				art.Name = "Art"
				art.BackgroundTransparency = 1
				art.AnchorPoint = Vector2.new(0.5, 0.5)
				art.Position = UDim2.fromScale(0.5, 0.5)
				art.Size = UDim2.fromScale(0.6, 0.6) -- standard icon size inside the disc
				art.ZIndex = slot.ZIndex + 1
				art.Parent = slot
				if v.paint then
					local ok, err = pcall(v.paint, art)
					if not ok then warn("ExplorationHUD portrait", err) end
				else
					local im = Instance.new("ImageLabel")
					im.BackgroundTransparency = 1
					im.Image = L.items["portrait_" .. (PORTRAIT[v.species] or 1)].id
					im.Size = UDim2.fromScale(1, 1)
					im.Parent = art
				end
				for _, d in art:GetDescendants() do
					if d:IsA("GuiObject") then d.ZIndex = slot.ZIndex + 1 end
				end
				slot:SetAttribute("PaintedSpecies", v.species)
			end
			lv.Text = "Lv." .. v.level
			local frac = math.clamp(v.hp / math.max(v.maxHp, 1), 0, 1)
			hpColor(hp.Fill, frac)
			if animate then
				tween(hp.Fill, 0.35, { Size = UDim2.fromScale(frac, 1) })
			else
				hp.Fill.Size = UDim2.fromScale(frac, 1)
			end
			if v.id == Hud.State.activeId then moveRing(i) end
		end
	end
	ring.Visible = false
	ringGlow.Visible = false
end
for i = 1, 5 do
	local slot = Party:WaitForChild("Portrait" .. i)
	slot.MouseEnter:Connect(function() tween(slot.UIScale, 0.15, { Scale = 1.06 }, Enum.EasingStyle.Back) end)
	slot.MouseLeave:Connect(function() tween(slot.UIScale, 0.15, { Scale = 1 }) end)
	slot.Activated:Connect(function()
		local v = Hud.State.party[i]
		if v then Hud.Requests.SetActiveVoxel:Fire(v.id) else Hud.Requests.Navigate:Fire("Voxels") end
	end)
end

-- ------------------------------------------------------------ quest tracker
local trk = Quest:WaitForChild("Tracker")
local collapsed = false
local function renderQuest(animate)
	local qd = Hud.State.quest
	Quest.Visible = qd ~= nil
	if not qd then return end
	trk.Title.Text = qd.title
	trk.Progress.Text = qd.progress .. " / " .. qd.goal
	local frac = math.clamp(qd.progress / math.max(qd.goal, 1), 0, 1)
	if animate then
		tween(trk.Bar.Fill, 0.5, { Size = UDim2.fromScale(frac, 1) }, Enum.EasingStyle.Cubic)
	else
		trk.Bar.Fill.Size = UDim2.fromScale(frac, 1)
	end
end
Quest:WaitForChild("Expand").Visible = false
toggles.quest = SlideToggle.attach({ gui = gui, frame = Quest, side = "right", hideButton = trk:WaitForChild("Toggle") })
toggles.quest.Changed.Event:Connect(function(hidden) collapsed = hidden; Hud.Requests.ToggleQuestTracker:Fire(hidden) end)
-- the clusters without arrows still slide away when a menu opens
toggles.topLeft = SlideToggle.attach({ gui = gui, frame = G.TopLeft, side = "left", arrowless = true })
toggles.heal = SlideToggle.attach({ gui = gui, frame = Heal, side = "down", arrowless = true })
toggles.summon = SlideToggle.attach({ gui = gui, frame = Summon, side = "down", arrowless = true })
toggles.keys = SlideToggle.attach({ gui = gui, frame = Keys, side = "down", arrowless = true })

-- MeadowHUD says whether the HUD is wanted (a menu, battle or the starter screen turns it off).
-- Instead of popping out, everything slides off its edge; it slides back when the menu closes.
do
	local token = 0
	local first = true
	local function onWanted()
		local wanted = gui:GetAttribute("HudWanted")
		if wanted == nil then return end
		token += 1
		local my = token
		if wanted then
			gui.Enabled = true
			if first then SlideToggle.setGroupHidden(gui, false, true) else
				task.defer(function() if token == my then SlideToggle.setGroupHidden(gui, false) end end)
			end
		else
			if first or not gui.Enabled then
				SlideToggle.setGroupHidden(gui, true, true)
				gui.Enabled = false
			else
				SlideToggle.setGroupHidden(gui, true)
				task.delay(0.5, function() if token == my then gui.Enabled = false end end)
			end
		end
		first = false
	end
	gui:GetAttributeChangedSignal("HudWanted"):Connect(onWanted)
	onWanted()
end

-- ------------------------------------------------------------ interaction prompt
local function renderInteraction()
	local it = Hud.State.interaction
	if it then
		Heal.Label.Text = it.text
		if not Heal.Visible then
			Heal.Visible = true
			local sc = Heal.UIScale
			local base = sc.Scale
			sc.Scale = base * 0.85
			tween(sc, 0.25, { Scale = base }, Enum.EasingStyle.Back)
		end
	else
		Heal.Visible = false
	end
end
local function interact()
	local it = Hud.State.interaction
	if not it or not Heal.Visible then return end
	task.spawn(punch, Heal, 0.94)
	Hud.Requests.Interact:Fire(it.id)
end
Heal:WaitForChild("Button").Activated:Connect(interact)

-- ------------------------------------------------------------ summon
-- Idle: one per-frame loop (float + sway + glow breathing + sparks orbiting
-- through the ring in 3D). Actions: hover lift, press squash, summon charge +
-- burst, recall spin + implosion, a warmer glow while a companion is out.
local Body = Summon:WaitForChild("Body")
local crystal, cglow, bglow = Body:WaitForChild("Crystal"), Body.CrystalGlow, Body.BackGlow
local sparks = { Body:WaitForChild("Spark1"), Body.Spark2, Body.Spark3 }
local burstRing, shineGrad = Body.BurstRing, Body.Shine.UIGradient
local recallBtn = Summon:WaitForChild("Recall")
local core = L.items.summon_core
local ccx, ccy = core.x + core.w / 2, core.y + core.h / 2
local sbg = L.items.summon_bg
local RF = sbg.w / (944 - 660) -- reference px -> group px
local ringX, ringY = sbg.x + (845 - 660) * RF, sbg.y + (792 - 698) * RF
local ringRX, ringRY = 96 * RF, 19 * RF
local c0 = crystal.Position
local mv = Instance.new("Vector3Value") -- x = lift px, y = extra glow, z = warmth (companion out)
local spin = Instance.new("NumberValue") -- extra crystal rotation during a summon
local t0 = os.clock()
MenuMotion.bind(gui, script, false, function()
	if not Summon.Visible or not gui.Enabled then return end
	local t = os.clock() - t0
	local lift, extra, warm = mv.Value.X, mv.Value.Y, mv.Value.Z
	if reduced then
		crystal.Position = c0 + UDim2.fromOffset(0, -lift)
		crystal.Rotation = 0
		for _, s in sparks do s.ImageTransparency = 1 end
		return
	end
	crystal.Position = c0 + UDim2.fromOffset(0, math.sin(t * 2.4) * 4 - lift)
	crystal.Rotation = math.sin(t * 1.2) * 3 + spin.Value
	cglow.ImageTransparency = math.clamp(0.42 - extra + math.sin(t * 2.4) * 0.1 - warm * 0.12, 0, 1)
	bglow.ImageTransparency = math.clamp(0.62 - extra * 0.6 + math.sin(t * 1.2) * 0.06 - warm * 0.1, 0, 1)
	cglow.ImageColor3 = Color3.fromRGB(170, 230, 255):Lerp(Color3.fromRGB(255, 226, 160), warm)
	for i, s in sparks do
		local a = t * 0.95 + i * (math.pi * 2 / 3)
		local depth = math.sin(a) -- > 0 means in front of the crystal
		s.Position = UDim2.fromOffset(ringX + math.cos(a) * ringRX, ringY + depth * ringRY)
		s.ZIndex = depth > 0 and 6 or 3
		local sz = 13 + 9 * (depth + 1) / 2
		s.Size = UDim2.fromOffset(sz, sz)
		s.ImageTransparency = 0.55 - 0.45 * (depth + 1) / 2
		s.Rotation = t * 90 + i * 40
	end
end)
-- shine sweep across the pill every few seconds
MenuMotion.periodic(gui, script, 4.5, function()
	if not reduced and Summon.Visible and gui.Enabled then
		shineGrad.Offset = Vector2.new(-1, 0)
		tween(shineGrad, 0.9, { Offset = Vector2.new(1, 0) }, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
	end
end)

local function setMotion(lift, extra, time, style)
	tween(mv, time or 0.2, { Value = Vector3.new(lift, extra, mv.Value.Z) }, style or Enum.EasingStyle.Quad)
end
local bodyScale = Body.UIScale
local summonBtn = Summon:WaitForChild("SummonButton")
local hovering = false
summonBtn.MouseEnter:Connect(function()
	hovering = true
	tween(bodyScale, 0.18, { Scale = 1.04 }, Enum.EasingStyle.Back)
	setMotion(3, 0.12, 0.2)
end)
summonBtn.MouseLeave:Connect(function()
	hovering = false
	tween(bodyScale, 0.2, { Scale = 1 })
	setMotion(0, 0, 0.25)
end)
summonBtn.MouseButton1Down:Connect(function() tween(bodyScale, 0.07, { Scale = 0.96 }) end)
summonBtn.MouseButton1Up:Connect(function()
	tween(bodyScale, 0.2, { Scale = hovering and 1.04 or 1 }, Enum.EasingStyle.Back)
end)

local function ringPulse(fromK, toK, startT, time, color)
	burstRing.ImageColor3 = color
	burstRing.Size = UDim2.fromOffset(core.w * fromK, core.w * fromK)
	burstRing.ImageTransparency = startT
	tween(burstRing, time, { Size = UDim2.fromOffset(core.w * toK, core.w * toK), ImageTransparency = 1 }, Enum.EasingStyle.Quart)
end
local function sparkBurst(color, inward)
	for i = 1, 10 do
		local s = sparks[1]:Clone()
		s.Name = "Burst"
		s.ImageColor3 = color
		s.ZIndex = 8
		local a = i / 10 * math.pi * 2 + math.random() * 0.3
		local far = UDim2.fromOffset(ccx + math.cos(a) * 120, ccy + math.sin(a) * 80)
		local near = UDim2.fromOffset(ccx, ccy)
		s.Position = inward and far or near
		s.Size = UDim2.fromOffset(inward and 10 or 22, inward and 10 or 22)
		s.ImageTransparency = inward and 0.4 or 0
		s.Parent = Body
		tween(s, inward and 0.4 or 0.6, {
			Position = inward and near or far,
			ImageTransparency = 1,
			Size = UDim2.fromOffset(inward and 20 or 6, inward and 20 or 6),
		}, Enum.EasingStyle.Quart)
		task.delay(0.7, s.Destroy, s)
	end
end
local busy = false
local spinTween
local function spinCrystal(deg, t)
	if spinTween then spinTween:Cancel() end
	spin.Value = 0
	spinTween = tween(spin, t or 0.45, { Value = deg }, Enum.EasingStyle.Quart)
	spinTween.Completed:Connect(function(state) if state == Enum.PlaybackState.Completed then spin.Value = 0 end end)
end
local function summonFx()
	if busy then return end
	busy = true
	task.spawn(function()
		task.spawn(punch, Body.Label, 0.92)
		setMotion(6, 0.4, 0.12)
		if not reduced then
			spinCrystal(360, 0.45) -- one quick full turn
			ringPulse(1, 4.6, 0.05, 0.55, Color3.fromRGB(200, 240, 255))
			sparkBurst(Color3.fromRGB(210, 244, 255), false)
		end
		task.wait(0.3)
		setMotion(hovering and 3 or 0, 0, 0.45, Enum.EasingStyle.Sine)
		task.wait(0.2)
		busy = false
	end)
end
local function summon()
	summonFx()
	Hud.Requests.Summon:Fire(Hud.State.activeId)
end
local recallTween
local function recallFx()
	task.spawn(function()
		local sc = recallBtn.UIScale
		tween(sc, 0.07, { Scale = 0.88 }).Completed:Wait()
		tween(sc, 0.3, { Scale = 1 }, Enum.EasingStyle.Back)
	end)
	if not reduced then
		-- always a full turn from 0 and back to exactly 0, so it never ends crooked
		if recallTween then recallTween:Cancel() end
		recallBtn.Rotation = 0
		recallTween = tween(recallBtn, 0.5, { Rotation = -360 }, Enum.EasingStyle.Quint)
		recallTween.Completed:Connect(function() recallBtn.Rotation = 0 end)
		ringPulse(4.2, 0.8, 0.5, 0.4, Color3.fromRGB(255, 220, 245))
		sparkBurst(Color3.fromRGB(255, 214, 246), true)
		spinCrystal(-360, 0.45)
	end
end
local function recall()
	if Hud.State.canRecall == false then return end
	recallFx()
	Hud.Requests.Recall:Fire()
end
summonBtn.Activated:Connect(summon)
recallBtn.Activated:Connect(recall)
recallBtn.MouseEnter:Connect(function()
	if recallBtn.Active then tween(recallBtn.UIScale, 0.15, { Scale = 1.08 }, Enum.EasingStyle.Back) end
end)
recallBtn.MouseLeave:Connect(function() tween(recallBtn.UIScale, 0.15, { Scale = 1 }) end)
local wasSummoned
local function renderSummoned()
	local st = Hud.State
	Body.Label.Text = st.summonLabel or "Summon"
	local can = st.canRecall ~= false
	recallBtn.Image = recallBtn:GetAttribute(can and "OnImage" or "OffImage") or recallBtn.Image
	recallBtn.Active = can
	Summon.Visible = not st.summonHidden
	tween(mv, 0.5, { Value = Vector3.new(mv.Value.X, mv.Value.Y, st.summoned and 1 or 0) }, Enum.EasingStyle.Sine)
	tween(crystal, 0.4, { ImageColor3 = st.summoned and Color3.fromRGB(255, 255, 255) or Color3.fromRGB(226, 234, 248) })
	if wasSummoned ~= nil and st.summoned ~= wasSummoned and not reduced then
		if st.summoned then
			task.delay(0.15, summonFx) -- the companion actually came out
		else
			recallFx()
		end
	end
	wasSummoned = st.summoned
end

-- ------------------------------------------------------------ toasts
local toastHost = Instance.new("Frame")
toastHost.Name = "Toasts"
toastHost.BackgroundTransparency = 1
toastHost.AnchorPoint = Vector2.new(1, 0)
toastHost.Size = UDim2.fromOffset(460, 300)
toastHost.Parent = gui
local tl = Instance.new("UIListLayout")
tl.HorizontalAlignment = Enum.HorizontalAlignment.Right
tl.Padding = UDim.new(0, 10)
tl.SortOrder = Enum.SortOrder.LayoutOrder
tl.Parent = toastHost
Instance.new("UIScale").Parent = toastHost
local function placeToasts()
	local q = L.groups.Quest
	toastHost.UIScale.Scale = scale
	toastHost.Position = UDim2.new(1, -24 * scale, 0, (q.py + q.h + 8) * scale)
end
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(placeToasts)
placeToasts()
local order = 0
Hud.Notified:Connect(function(msg)
	order += 1
	local f = Instance.new("Frame")
	f.LayoutOrder = order
	f.AutomaticSize = Enum.AutomaticSize.X
	f.Size = UDim2.fromOffset(0, 52)
	f.BackgroundColor3 = Color3.fromRGB(22, 20, 48)
	f.BackgroundTransparency = 1
	local c = Instance.new("UICorner"); c.CornerRadius = UDim.new(1, 0); c.Parent = f
	local st = Instance.new("UIStroke"); st.Thickness = 2; st.Color = Color3.new(1, 1, 1); st.Transparency = 1; st.Parent = f
	local gr = Instance.new("UIGradient")
	gr.Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 170, 230)), ColorSequenceKeypoint.new(0.5, Color3.fromRGB(255, 255, 255)), ColorSequenceKeypoint.new(1, Color3.fromRGB(140, 230, 255)) })
	gr.Parent = st
	local pad = Instance.new("UIPadding"); pad.PaddingLeft = UDim.new(0, 24); pad.PaddingRight = UDim.new(0, 24); pad.Parent = f
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.AutomaticSize = Enum.AutomaticSize.X
	t.Size = UDim2.fromScale(0, 1)
	t.FontFace = Font.new("rbxasset://fonts/families/Nunito.json", Enum.FontWeight.ExtraBold)
	t.TextSize = 24
	t.TextColor3 = Color3.new(1, 1, 1)
	t.TextTransparency = 1
	t.Text = msg
	t.Parent = f
	f.Parent = toastHost
	tween(f, 0.25, { BackgroundTransparency = 0.12 })
	tween(st, 0.25, { Transparency = 0.15 })
	tween(t, 0.25, { TextTransparency = 0 })
	task.delay(3, function()
		tween(f, 0.3, { BackgroundTransparency = 1 })
		tween(st, 0.3, { Transparency = 1 })
		tween(t, 0.3, { TextTransparency = 1 }).Completed:Wait()
		f:Destroy()
	end)
end)

-- ------------------------------------------------------------ input
local function flashKey(i)
	local f = Keys:FindFirstChild("Flash" .. i)
	if not f then return end
	f.BackgroundTransparency = 0.75
	f.UIStroke.Transparency = 0
	tween(f, 0.35, { BackgroundTransparency = 1 })
	tween(f.UIStroke, 0.35, { Transparency = 1 })
end
local function bind(name, fn, ...)
	CAS:BindAction(name, function(_, st)
		if st == Enum.UserInputState.Begin then fn() end
		return Enum.ContextActionResult.Sink
	end, false, ...)
end
if gui:GetAttribute("HostHandlesInput") then
	-- the game binds these keys itself; the HUD only shows the feedback
	local FLASH = { [Enum.KeyCode.Tab] = 1, [Enum.KeyCode.Q] = 2, [Enum.KeyCode.V] = 3 }
	UIS.InputBegan:Connect(function(input, processed)
		if UIS:GetFocusedTextBox() or not gui.Enabled then return end
		local k = input.KeyCode
		if FLASH[k] then flashKey(FLASH[k]) end
		if k == Enum.KeyCode.E and Heal.Visible then task.spawn(punch, Heal, 0.94) end
		if k == Enum.KeyCode.R and Summon.Visible then summonFx() end
	end)
else
	bind("Hud_Interact", interact, Enum.KeyCode.E, Enum.KeyCode.ButtonX)
	bind("Hud_Summon", summon, Enum.KeyCode.R, Enum.KeyCode.ButtonY)
	bind("Hud_Menu", function() flashKey(1); navigate("Menu") end, Enum.KeyCode.ButtonSelect)
	-- Roblox's player list claims Tab before ContextActionService, so listen directly
	UIS.InputBegan:Connect(function(input)
		if input.KeyCode == Enum.KeyCode.Tab and not UIS:GetFocusedTextBox() then flashKey(1); navigate("Menu") end
	end)
	bind("Hud_Quests", function() flashKey(2); navigate("Quests") end, Enum.KeyCode.Q)
	bind("Hud_Voxels", function() flashKey(3); navigate("Voxels") end, Enum.KeyCode.V)
end

-- ------------------------------------------------------------ shine sweeps
-- A white silhouette of each element with a moving UIGradient band: nav buttons
-- cascade left to right, party portraits top to bottom, currency pills together.
local function shineLayer(parent, image, pos, size, z, peak)
	local s = Instance.new("ImageLabel")
	s.Name = "ShineSweep"
	s.BackgroundTransparency = 1
	s.Image = image
	s.AnchorPoint = Vector2.new(0.5, 0.5)
	s.Position, s.Size = pos, size
	s.ZIndex = z
	local g = Instance.new("UIGradient")
	g.Rotation = 20
	g.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.4, 1), NumberSequenceKeypoint.new(0.5, peak or 0.55),
		NumberSequenceKeypoint.new(0.6, 1), NumberSequenceKeypoint.new(1, 1) })
	g.Offset = Vector2.new(-1, 0)
	g.Parent = s
	s.Parent = parent
	return g
end
local function sweep(g, delay)
	task.delay(delay or 0, function()
		g.Offset = Vector2.new(-1, 0)
		tween(g, 0.7, { Offset = Vector2.new(1, 0) }, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
	end)
end
local navShine, partyShine, cashShine = {}, {}, {}
for _, n in NAV do
	local icon = NAVF["Nav_" .. n].Icon
	table.insert(navShine, shineLayer(icon, L.fx["mask_icon_" .. n], UDim2.fromScale(0.5, 0.5), UDim2.fromScale(1, 1), icon.ZIndex + 1, 0.5))
end
for _, k in { "CoinPill", "GemPill" } do
	local pill = CUR[k]
	local p, s = pill.Position, pill.Size
	table.insert(cashShine, shineLayer(CUR, L.fx["mask_" .. (k == "CoinPill" and "coin" or "gem") .. "_pill"],
		UDim2.fromOffset(p.X.Offset + s.X.Offset / 2, p.Y.Offset + s.Y.Offset / 2), s, pill.ZIndex + 1, 0.6))
end
do
	local loc = G.TopLeft.Frame
	local p, s = loc.Position, loc.Size
	table.insert(cashShine, shineLayer(G.TopLeft, L.fx.mask_loc_bg,
		UDim2.fromOffset(p.X.Offset + s.X.Offset / 2, p.Y.Offset + s.Y.Offset / 2), s, loc.ZIndex + 1, 0.6))
end
for i = 1, 5 do
	local slot = Party["Portrait" .. i]
	table.insert(partyShine, shineLayer(slot, L.fx.mask_circle, UDim2.fromScale(0.5, 0.556), UDim2.fromScale(0.7, 0.7), slot.ZIndex + 3, 0.55))
end
MenuMotion.periodic(gui, script, 5, function()
	if reduced or not gui.Enabled then return end
	for _, g in cashShine do sweep(g) end
	task.wait(1.4)
	for i, g in navShine do sweep(g, (i - 1) * 0.09) end
	task.wait(1.4)
	for i, g in partyShine do
		if Party["Portrait" .. i].Visible then sweep(g, (i - 1) * 0.11) end
	end
end)

-- ------------------------------------------------------------ state -> view
local function renderAll(animate)
	G.TopLeft.Location.Text = Hud.State.location
	countTo(coinsLbl, "coins", Hud.State.coins)
	countTo(gemsLbl, "gems", Hud.State.gems)
	renderParty(animate)
	renderQuest(animate)
	renderInteraction()
	renderBadges()
	renderSummoned()
end
Hud.Changed:Connect(function(field)
	if field == "location" then
		G.TopLeft.Location.Text = Hud.State.location
	elseif field == "currency" then
		countTo(coinsLbl, "coins", Hud.State.coins)
		countTo(gemsLbl, "gems", Hud.State.gems)
	elseif field == "party" or field == "hp" or field == "activeId" then
		renderParty(true)
	elseif field == "quest" then
		renderQuest(true)
	elseif field == "interaction" then
		renderInteraction()
	elseif field == "badges" then
		renderBadges()
	elseif field == "summoned" then
		renderSummoned()
	end
end)
renderAll(false)
