local MenuMotion = require(game:GetService("ReplicatedStorage"):WaitForChild("VoxelHud"):WaitForChild("MenuMotion"))
-- BattleHudController v3: renders VoxelHud.BattleApi state into the Battle HUD.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")
local SoundService = game:GetService("SoundService")

local Folder = RS:WaitForChild("VoxelHud")
local Battle = require(Folder:WaitForChild("BattleApi"))
local L = require(Folder:WaitForChild("BattleLayout"))
local HL = require(Folder:WaitForChild("HudLayout"))
local PartyList = require(Folder:WaitForChild("PartyList"))
local gui = Players.LocalPlayer:WaitForChild("PlayerGui"):WaitForChild("BattleHUD")
local S = Battle.State
local G = {}
for name in L.groups do G[name] = gui:WaitForChild(name) end
local CMDS = { "Fight", "Bag", "Voxels", "Run" }
local Cmds, Moves = G.Commands:WaitForChild("Cmds"), G.Commands:WaitForChild("Moves")
local Tip = G.Commands:WaitForChild("Tooltip")
local Theme = require(Folder:WaitForChild("BattleTheme"))
local MoveButton = require(Folder:WaitForChild("MoveButton"))
pcall(function() require(Folder:WaitForChild("StatBanner")).preload() end) -- "<Stat> rose!/fell!" banner sprites
local rows = {} -- MoveButton rows, one per move

local reduced = false
pcall(function() reduced = GuiService.ReducedMotionEnabled end)
local function tween(o, t, props, style, dir)
	local tw = TweenService:Create(o, TweenInfo.new(reduced and math.min(t, 0.06) or t, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out), props)
	tw:Play()
	return tw
end

-- ------------------------------------------------------------ sound cues (built-in Studio sounds, quiet)
local function sound(id, vol, speed)
	return {id=id, volume=vol, speed=speed or 1}
end
local sHover = sound("rbxasset://sounds/volume_slider.ogg", 0.15, 1.6)
local sClick = sound("rbxasset://sounds/volume_slider.ogg", 0.35, 1.1)
local sHit = sound("rbxasset://sounds/impact_water.mp3", 0.12, 1.4)
local sSwoosh = sound("rbxasset://sounds/swoosh.wav", 0.12, 1.25)
local function play(cue)
 if Players.LocalPlayer:GetAttribute("VW_sound")==false then return end
 if not cue.sound then
  local sound=Instance.new("Sound")
  sound.SoundId, sound.Volume, sound.PlaybackSpeed=cue.id, cue.volume, cue.speed
  sound.Parent=script
  cue.sound=sound
 end
 SoundService:PlayLocalSound(cue.sound)
end

-- ------------------------------------------------------------ party list: the Exploration HUD component
local party = PartyList.mount(gui, "Party")
party.reduced = reduced
local partyBase = party.frame.Size.X.Offset
local SlideToggle = require(Folder:WaitForChild("SlideToggle"))
local partyToggle
party.Clicked:Connect(function(i, v)
	if v and i ~= S.active and S.canAct then play(sClick); Battle.OnSwitch:Fire(i, v) end
end)

-- ------------------------------------------------------------ layout
local scale = 1
local function applyLayout()
	local vs = gui.AbsoluteSize
	if vs.X < 2 then return end
	local touch = UIS.TouchEnabled and not UIS.KeyboardEnabled
	local s = math.min(vs.X / 1920, vs.Y / 1080)
	local phone = touch and vs.Y < 600
	if phone then s = math.clamp(vs.Y / 1080 * 1.5, 0.42, 1) elseif touch then s *= 1.1 * 0.75 else s *= 0.75 end
	scale = s
	-- phones: commands/plates a little smaller so nothing collides and the field stays open
	local PHONE = { Ally = 0.82, Commands = 0.8, Enemy = 0.85, Turn = 0.7 }
	local DESK = { Commands = 0.95 / 0.75 } -- the larger choices / move list from the battle reference
	for name, g in L.groups do
		local gs = s * (phone and PHONE[name] or DESK[name] or 1)
		G[name].UIScale.Scale = gs
		local up = ({ Turn = 26, Enemy = 22 })[name] or 0 -- turn plate + enemy plate sit a little higher
		G[name].Position = UDim2.new(g.ax, g.px * gs, g.ay, (g.py - up) * gs)
	end
	local ps = s * (L.party.w / partyBase) * (phone and 0.62 or 1)
	party.frame.UIScale.Scale = ps
	-- party list: vertically centred on the left, always clear of your voxel's plate
	local ph = party.frame.Size.Y.Offset * ps
	local ag = L.groups.Ally
	local ags = G.Ally.UIScale.Scale
	local allyTop = vs.Y + ag.py * ags - ag.h * ags
	local py = math.clamp((vs.Y - ph) / 2, 8, math.max(8, allyTop - ph - 8))
	party.frame.Position = UDim2.fromOffset(L.party.x * s, py)
	if partyToggle then partyToggle:rebase() end
	-- narrow screens: centre the turn plate in the gap between the party list and the enemy plate
	local tg = L.groups.Turn
	local tw = tg.w * G.Turn.UIScale.Scale
	local enemyLeft = vs.X - (L.groups.Enemy.w * G.Enemy.UIScale.Scale) + L.groups.Enemy.px * G.Enemy.UIScale.Scale
	if vs.X / 2 + tw / 2 > enemyLeft - 8 then
		local partyRight = L.party.x * s + partyBase * ps
		G.Turn.Position = UDim2.new(0, (partyRight + enemyLeft) / 2, 0, (tg.py - 26) * G.Turn.UIScale.Scale)
	end
end
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(applyLayout)
UIS.LastInputTypeChanged:Connect(applyLayout)
applyLayout()

-- ------------------------------------------------------------ helpers
local function pop(o, k)
	local sc = o:FindFirstChildOfClass("UIScale")
	if not sc or reduced then return end
	task.spawn(function()
		tween(sc, 0.06, { Scale = k or 0.9 }).Completed:Wait()
		tween(sc, 0.3, { Scale = 1 }, Enum.EasingStyle.Back)
	end)
end
local function sweep(face, t)
	local s = face:FindFirstChild("ShineSweep")
	if not s or reduced then return end
	local g = s.UIGradient
	g.Offset = Vector2.new(-1, 0)
	tween(g, t or 0.7, { Offset = Vector2.new(1, 0) }, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
end
local function shake(f, power)
	if reduced then return end
	task.spawn(function()
		local p0 = f.Position
		for i = 1, 7 do
			local m = (7 - i) / 7 * power
			f.Position = p0 + UDim2.fromOffset(math.random(-10, 10) / 10 * m, math.random(-10, 10) / 10 * m * 0.5)
			task.wait(0.03)
		end
		f.Position = p0
	end)
end
local barMemory = {}
local function setBar(bar, hp, max, animate)
	local frac = math.clamp(hp / math.max(max, 1), 0, 1)
	local prev = barMemory[bar]
	barMemory[bar] = frac
	local fill, ghost = bar.Fill, bar.Ghost
	fill.UIGradient.Color = frac > 0.5 and ColorSequence.new(Color3.fromRGB(150, 246, 110), Color3.fromRGB(70, 200, 70))
		or frac > 0.2 and ColorSequence.new(Color3.fromRGB(255, 232, 130), Color3.fromRGB(236, 160, 40))
		or ColorSequence.new(Color3.fromRGB(255, 160, 140), Color3.fromRGB(220, 60, 70))
	fill.Visible = frac > 0
	if not animate or prev == nil or reduced then
		fill.Size, ghost.Size = UDim2.fromScale(frac, 1), UDim2.fromScale(frac, 1)
		return 0
	end
	if frac < prev then
		ghost.Size = UDim2.fromScale(prev, 1)
		tween(fill, 0.22, { Size = UDim2.fromScale(frac, 1) })
		task.delay(0.35, function() tween(ghost, 0.5, { Size = UDim2.fromScale(frac, 1) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In) end)
		return -1
	elseif frac > prev then
		ghost.Size = UDim2.fromScale(frac, 1)
		tween(fill, 0.55, { Size = UDim2.fromScale(frac, 1) }, Enum.EasingStyle.Sine)
		return 1
	end
	return 0
end
local PORTRAIT = { bunny = 1, dino = 2, panda = 3, fox = 4, frost = 5 }
local function setPortrait(well, v)
	local pic, art = well.Pic, well:FindFirstChild("Art")
	if v.paint then
		pic.Visible = false
		if well:GetAttribute("Species") ~= v.species or not art then
			if art then art:Destroy() end
			art = Instance.new("Frame")
			art.Name = "Art"; art.BackgroundTransparency = 1; art.AnchorPoint = Vector2.new(0.5, 0.5)
			art.Position = UDim2.fromScale(0.5, 0.5); art.Size = UDim2.fromScale(0.6, 0.6); art.ZIndex = 1
			art.Parent = well
			pcall(v.paint, art)
			well:SetAttribute("Species", v.species)
		end
		return
	end
	if art then art:Destroy() end
	well:SetAttribute("Species", nil)
	pic.Visible = true
	if PORTRAIT[v.species] and not v.image then -- the exact art the party list uses, zoomed past its ring
		pic.Image = HL.items["portrait_" .. PORTRAIT[v.species]].id
		pic.AnchorPoint, pic.Position, pic.Size = Vector2.new(0.5, 0.556), UDim2.fromScale(0.5, 0.5), UDim2.fromScale(1.5, 1.5)
	else
		pic.Image = v.image or L.demo_fox
		pic.AnchorPoint, pic.Position, pic.Size = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5), UDim2.fromScale(1.08, 1.08)
	end
end
local STATUS = { BRN = Color3.fromRGB(255, 150, 110), PSN = Color3.fromRGB(200, 140, 255), PAR = Color3.fromRGB(255, 226, 110),
	SLP = Color3.fromRGB(170, 200, 255), FRZ = Color3.fromRGB(160, 240, 255) }

-- ------------------------------------------------------------ render
local function renderPlate(side, animate)
	local grp = G[side == "enemy" and "Enemy" or "Ally"]
	local v = S[side]
	grp.Visible = v ~= nil
	if not v then return end
	local b = grp.Body
	b.NameText.Text = v.name or v.species or "?"
	b.Level.Text = "Lv." .. (v.level or 1)
	b.HpText.Text = math.max(0, math.floor(v.hp or 0)) .. "/" .. (v.maxHp or 1)
	b.TypeIcon.Visible = v.type ~= nil
	if v.type then b.TypeIcon.Image = L.types[v.type] or L.types.normal end
	local st = v.status and tostring(v.status):upper()
	b.Status.Visible = st ~= nil
	if st then
		b.Status.Text = st
		b.Status.BackgroundColor3 = STATUS[st] or Color3.fromRGB(230, 220, 240)
	end
	local function flow() -- type icon, then status, right after the name (TextBounds is in unscaled px)
		local x = b.NameText.Position.X.Offset + b.NameText.TextBounds.X / math.max(grp.UIScale.Scale, 0.01) + 12
		b.TypeIcon.Position = UDim2.new(0, x, 0, b.TypeIcon.Position.Y.Offset)
		if b.TypeIcon.Visible then x += b.TypeIcon.Size.X.Offset + 8 end
		b.Status.Position = UDim2.new(0, x, 0, b.Status.Position.Y.Offset)
	end
	flow()
	if not b.NameText:GetAttribute("Flow") then
		b.NameText:SetAttribute("Flow", true)
		b.NameText:GetPropertyChangedSignal("TextBounds"):Connect(flow)
	end
	b.Tag.Visible = v.tag ~= nil
	if v.tag then
		b.Tag.Text = tostring(v.tag):upper()
		task.defer(function() b.Tag.Size = UDim2.fromOffset(b.Tag.TextBounds.X / math.max(grp.UIScale.Scale, 0.01) + 20, b.Tag.Size.Y.Offset) end)
	end
	if b:FindFirstChild("Xp") then
		b.Xp.Visible, b.XpLabel.Visible = v.xp ~= nil, v.xp ~= nil
		if v.xp then tween(b.Xp.Fill, animate and 0.5 or 0, { Size = UDim2.fromScale(math.clamp(v.xp, 0, 1), 1) }) end
	end
	if b.Portrait:GetAttribute("For") ~= v.id then
		b.Portrait:SetAttribute("For", v.id)
		setPortrait(b.Portrait, v)
		if animate then pop(b.Portrait, 0.7) end
	end
	local d = setBar(b.Hp, v.hp or 0, v.maxHp or 1, animate)
	if d < 0 then
		play(sHit)
		shake(b, side == "enemy" and 12 or 9)
		pop(b.Portrait, 0.88)
		b.Portrait.Bg.BackgroundColor3 = Color3.fromRGB(255, 120, 140)
		tween(b.Portrait.Bg, 0.4, { BackgroundColor3 = Color3.new(1, 1, 1) })
	elseif d > 0 then
		sweep(b.Plate, 0.6)
	end
end
local lastTurn
local function renderTurn(animate)
	local n = G.Turn.Number
	if S.turn == lastTurn then return end
	if lastTurn and animate and not reduced then
		task.spawn(function()
			tween(n.UIScale, 0.12, { Scale = 0.4 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In).Completed:Wait()
			n.Text = tostring(S.turn)
			tween(n.UIScale, 0.4, { Scale = 1 }, Enum.EasingStyle.Back)
			sweep(G.Turn.Plate, 0.6)
		end)
	else
		n.Text = tostring(S.turn)
	end
	lastTurn = S.turn
end
local TYPE_COL = { ember = Color3.fromRGB(255, 190, 150), leaf = Color3.fromRGB(190, 250, 160), tide = Color3.fromRGB(170, 220, 255),
	stone = Color3.fromRGB(236, 214, 186), air = Color3.fromRGB(220, 230, 255), normal = Color3.fromRGB(255, 236, 190) }
local function cap(s) return (s:gsub("^%l", string.upper)) end
local CHIP = { -- type chip colours from the move reference
	ember = { Color3.fromRGB(244, 116, 112), Color3.fromRGB(206, 62, 84) }, normal = { Color3.fromRGB(206, 168, 186), Color3.fromRGB(150, 112, 140) },
	stone = { Color3.fromRGB(222, 190, 132), Color3.fromRGB(170, 130, 80) }, air = { Color3.fromRGB(196, 160, 246), Color3.fromRGB(140, 100, 220) },
	leaf = { Color3.fromRGB(150, 220, 120), Color3.fromRGB(70, 160, 80) }, tide = { Color3.fromRGB(130, 200, 250), Color3.fromRGB(60, 130, 220) },
}
local bindRow -- set below (input section)
local function renderMoves()
	local n = math.max(#S.moves, 1)
	for i = #rows + 1, n do
		rows[i] = MoveButton.create(Moves, i)
		bindRow(i)
	end
	for i = n + 1, #rows do rows[i]:Destroy(); rows[i] = nil end
	MoveButton.layout(rows)
	for i, row in rows do
		local m = S.moves[i]
		local th, key = Theme.type(m and m.type)
		MoveButton.apply(row, m, { canAct = S.canAct, touch = UIS.TouchEnabled,
			typeName = Moves:GetAttribute("TypeName_" .. key) })
	end
end
local function renderCommands()
	for _, n in CMDS do
		local face = Cmds[n].Face
		face.Active = S.canAct
		face.Icon.ImageTransparency = S.canAct and 0 or 0.45
		face.Label.TextTransparency = S.canAct and 0 or 0.45
		face.Rim.ImageTransparency = S.canAct and 0 or 0.5
	end
end
local function renderParty(animate)
	party:render(S.party, S.active, animate)
end

-- ------------------------------------------------------------ tooltip
local tipFor
local function showTip(i)
	local m = S.moves[i]
	if not m then Tip.Visible = false return end
	tipFor = i
	Tip.Title.Text = m.name or "Move"
	local th, key = Theme.type(m.type)
	Tip.Stats.Text = "Power " .. tostring(m.power or "—") .. "   ·   Accuracy " .. (m.accuracy and (m.accuracy .. "%") or "—") .. "   ·   " .. (Moves:GetAttribute("TypeName_" .. key) or th.name)
	Tip.Desc.Text = m.description or ""
	if not Tip.Visible then
		Tip.Visible = true
		Tip.UIScale.Scale = 1
		tween(Tip.UIScale, 0.18, { Scale = 1.15 }, Enum.EasingStyle.Back)
	end
end
local function hideTip(i) if i == nil or tipFor == i then Tip.Visible = false; tipFor = nil end end

-- ------------------------------------------------------------ menu switching
local menu = "commands"
local switching = false
local function faces(frame)
	local out = {}
	for _, c in frame:GetChildren() do if c:FindFirstChild("Face") and c.Visible then table.insert(out, c.Face) end end
	table.sort(out, function(a, b) return a.Parent.LayoutOrder < b.Parent.LayoutOrder end)
	return out
end
local function setMenu(which, instant)
	if which == menu and not instant then return end
	menu = which
	hideTip()
	local show, hide = (which == "moves") and Moves or Cmds, (which == "moves") and Cmds or Moves
	if instant or reduced then
		show.Visible, hide.Visible = true, false
		show.GroupTransparency, hide.GroupTransparency = 0, 1
		return
	end
	switching = true
	play(sSwoosh)
	tween(hide, 0.14, { GroupTransparency = 1 })
	for _, f in faces(hide) do tween(f.UIScale, 0.14, { Scale = 0.88 }) end
	task.delay(0.12, function()
		hide.Visible = false
		show.Visible = true
		show.GroupTransparency = 1
		tween(show, 0.18, { GroupTransparency = 0 })
		for k, f in faces(show) do
			f.UIScale.Scale = 0.8
			if which == "moves" then f.Position = UDim2.new(0.5, 90, 0.5, 0) end -- the move list slides in from the right
			task.delay(0.035 * k, function()
				tween(f.UIScale, 0.28, { Scale = 1 }, Enum.EasingStyle.Back)
				tween(f, 0.32, { Position = UDim2.fromScale(0.5, 0.5) }, Enum.EasingStyle.Back)
			end)
		end
		task.delay(0.3, function()
			switching = false
			for k, f in faces(show) do task.delay(0.07 * k, sweep, f, 0.55) end
		end)
	end)
	if UIS:GetLastInputType().Name:match("^Gamepad") then
		task.delay(0.2, function()
			GuiService.SelectedObject = which == "moves" and Moves.Move1.Face or Cmds.Fight.Face
		end)
	end
end

-- ------------------------------------------------------------ open / close
local isOpen = false
local homes = {}
local function setOpen(open)
	if open == isOpen then return end
	isOpen = open
	local hud = gui.Parent:FindFirstChild("ExplorationHUD")
	if hud and not hud:GetAttribute("HostHandlesInput") then hud.Enabled = not open end
	local list = { Turn = UDim2.fromOffset(0, -180), Enemy = UDim2.fromOffset(640, 0), Ally = UDim2.fromOffset(-760, 0), Commands = UDim2.fromOffset(0, 480) }
	if open then
		lastTurn = nil
		table.clear(barMemory)
		G.Enemy.Body.Portrait:SetAttribute("For", nil); G.Ally.Body.Portrait:SetAttribute("For", nil)
		applyLayout()
		renderTurn(false); renderPlate("enemy", false); renderPlate("ally", false); renderParty(false); renderMoves(); renderCommands()
		setMenu(S.menu or "commands", true)
		gui.Enabled = true
		if reduced then return end
		for n, off in list do
			local f = G[n]
			local home = f.Position
			f.Position = home + off
			task.delay(({ Turn = 0, Enemy = 0.05, Ally = 0.1, Commands = 0.15 })[n], function() tween(f, 0.5, { Position = home }, Enum.EasingStyle.Back) end)
		end
		local pf = party.frame
		local ph = pf.Position
		pf.Position = ph + UDim2.fromOffset(-360, 0)
		task.delay(0.08, function() tween(pf, 0.5, { Position = ph }, Enum.EasingStyle.Back) end)
		for k, f in faces(Cmds) do
			f.UIScale.Scale = 0.6
			task.delay(0.28 + k * 0.06, function() tween(f.UIScale, 0.32, { Scale = 1 }, Enum.EasingStyle.Back) end)
		end
		task.delay(0.85, function() for k, f in faces(Cmds) do task.delay(k * 0.08, sweep, f) end end)
	else
		if reduced then gui.Enabled = false return end
		for n, off in list do tween(G[n], 0.25, { Position = G[n].Position + off }, Enum.EasingStyle.Quad, Enum.EasingDirection.In) end
		tween(party.frame, 0.25, { Position = party.frame.Position + UDim2.fromOffset(-360, 0) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		task.delay(0.27, function()
			if not isOpen then gui.Enabled = false; applyLayout() end
		end)
	end
end

-- ------------------------------------------------------------ input
local function bindFace(face, onActivate, onHover, onLeave)
	local focus = face:FindFirstChild("Focus")
	local function lit(on) -- brighten the rim on hover/focus
		local rim = face:FindFirstChild("Rim")
		if not rim then return end
		local base = face:GetAttribute("Main") or rim.ImageColor3
		if not face:GetAttribute("Main") then face:SetAttribute("Main", base) end
		tween(rim, 0.16, { ImageColor3 = on and base:Lerp(Color3.new(1, 1, 1), 0.4) or base })
	end
	face.MouseEnter:Connect(function()
		if not face.Active then return end
		play(sHover)
		lit(true)
		tween(face.UIScale, 0.16, { Scale = 1.05 }, Enum.EasingStyle.Back)
		tween(face, 0.16, { Position = UDim2.new(0.5, 0, 0.5, -5) }, Enum.EasingStyle.Back)
		sweep(face, 0.5)
		if onHover then onHover() end
	end)
	face.MouseLeave:Connect(function()
		lit(false)
		tween(face.UIScale, 0.16, { Scale = 1 })
		tween(face, 0.16, { Position = UDim2.fromScale(0.5, 0.5) })
		if onLeave then onLeave() end
	end)
	face.MouseButton1Down:Connect(function() if face.Active then tween(face.UIScale, 0.06, { Scale = 0.94 }) end end)
	face.SelectionGained:Connect(function() if focus then focus.Visible = true end; lit(true); if onHover then onHover() end end)
	face.SelectionLost:Connect(function() if focus then focus.Visible = false end; lit(false); if onLeave then onLeave() end end)
	face.Activated:Connect(function()
		if not face.Active or not isOpen or switching or S.reserveOpen then return end
		play(sClick)
		tween(face.UIScale, 0.22, { Scale = 1.05 }, Enum.EasingStyle.Back)
		onActivate()
	end)
end
local function command(n)
	Battle.OnCommand:Fire(n)
	if n == "Fight" then Battle.ShowMoves() elseif n == "Voxels" then Battle.ShowReserve()
	elseif n == "Bag" then
		local ok, Satchel = pcall(require, Folder:FindFirstChild("SatchelApi"))
		if ok and Satchel then Satchel.Open("battle") end
	end
end
for _, n in CMDS do bindFace(Cmds[n].Face, function() command(n) end) end
local function pickMove(i)
	local m = S.moves[i]
	if not m or m.pp == 0 or m.disabled then
		if rows[i] and m then shake(rows[i].Face, 6) end
		return
	end
	Battle.OnMove:Fire(i, m)
end
function bindRow(i)
	local face = rows[i].Face
	bindFace(face, function() pickMove(i) end, function() showTip(i) end, function() hideTip(i) end)
	face.Info.Activated:Connect(function() if tipFor == i then hideTip(i) else showTip(i) end end) -- touch info
end
renderMoves()
local backBtn = Moves.Back
backBtn.MouseEnter:Connect(function() tween(backBtn.UIScale, 0.15, { Scale = 1.06 }, Enum.EasingStyle.Back) end)
backBtn.MouseLeave:Connect(function() tween(backBtn.UIScale, 0.15, { Scale = 1 }) end)
local function goBack() if menu == "moves" then play(sClick); Battle.OnBack:Fire(); Battle.ShowCommands() end end
backBtn.Activated:Connect(goBack)
local KEYS = { [Enum.KeyCode.One] = 1, [Enum.KeyCode.Two] = 2, [Enum.KeyCode.Three] = 3, [Enum.KeyCode.Four] = 4,
	[Enum.KeyCode.Five] = 5, [Enum.KeyCode.Six] = 6 }
UIS.InputBegan:Connect(function(i, gp)
	if gp or not isOpen or UIS:GetFocusedTextBox() then return end
	local hud = gui.Parent:FindFirstChild("ExplorationHUD")
	if hud and hud:GetAttribute("HostHandlesInput") then return end -- the game binds its own keys
	if S.reserveOpen then return end
	local k = KEYS[i.KeyCode]
	if k then
		local target = menu == "moves" and rows[k] or Cmds:FindFirstChild(CMDS[k] or "")
		if not target then return end
		if menu == "moves" then pickMove(k) else command(CMDS[k]) end
		pop(target.Face, 0.92)
	elseif i.KeyCode == Enum.KeyCode.Backspace or i.KeyCode == Enum.KeyCode.ButtonB or i.KeyCode == Enum.KeyCode.Escape then
		goBack()
	end
end)

-- ------------------------------------------------------------ idle: shine cascade + occasional sparkles
local SPARK_SPOTS = { -- (group, x, y) near crystals in the art, design px
	{ "Commands", 0.08, 0.1 }, { "Commands", 0.49, 0.06 }, { "Commands", 0.95, 0.85 }, { "Commands", 0.5, 0.92 },
	{ "Turn", 0.5, 0.08 }, { "Turn", 0.17, 0.5 }, { "Turn", 0.83, 0.5 },
	{ "Enemy", 0.12, 0.15 }, { "Enemy", 0.95, 0.75 }, { "Ally", 0.08, 0.2 }, { "Ally", 0.96, 0.52 },
}
local function sparkle()
	local spot = SPARK_SPOTS[math.random(#SPARK_SPOTS)]
	local g = G[spot[1]]
	local s = Instance.new("ImageLabel")
	s.BackgroundTransparency = 1; s.Image = HL.fx.fx_sparkle; s.AnchorPoint = Vector2.new(0.5, 0.5)
	s.Position = UDim2.fromScale(spot[2] + math.random(-20, 20) / 1000, spot[3] + math.random(-20, 20) / 1000)
	s.Size = UDim2.fromOffset(4, 4); s.ImageColor3 = Color3.fromRGB(255, 240, 255); s.ZIndex = 9; s.ImageTransparency = 0.1
	s.Parent = g
	tween(s, 0.35, { Size = UDim2.fromOffset(26, 26), Rotation = 45 }, Enum.EasingStyle.Back)
	task.delay(0.35, function() tween(s, 0.4, { Size = UDim2.fromOffset(4, 4), ImageTransparency = 1, Rotation = 90 }) end)
	task.delay(0.8, s.Destroy, s)
end
local tick = 0
MenuMotion.periodic(gui, script, 1.6, function()
	tick += 1
	if not isOpen or reduced then return end
	sparkle()
	if tick % 3 == 0 then
		for k, f in faces(menu == "moves" and Moves or Cmds) do task.delay(k * 0.09, function() if isOpen and f:IsDescendantOf(gui) then sweep(f) end end) end
	elseif tick % 3 == 1 then
		sweep(G.Enemy.Body.Plate, 0.8); local plate = G.Ally.Body.Plate
		task.delay(0.2, function() if isOpen and plate:IsDescendantOf(gui) then sweep(plate, 0.8) end end)
	end
end)

-- ------------------------------------------------------------ state -> view
Battle.Changed:Connect(function(field)
	if field == "open" then setOpen(S.open) return end
	if not isOpen then return end
	if field == "turn" then renderTurn(true)
	elseif field == "enemy" then renderPlate("enemy", true)
	elseif field == "ally" then renderPlate("ally", true)
	elseif field == "party" then renderParty(true)
	elseif field == "moves" then renderMoves()
	elseif field == "menu" then setMenu(S.menu)
	elseif field == "canAct" then renderCommands(); renderMoves() end
end)
if S.open then setOpen(true) end
