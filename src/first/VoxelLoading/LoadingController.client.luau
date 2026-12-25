-- LoadingController (ReplicatedFirst): shows the VOXEL WORLD loading screen as soon as the client starts.
-- Frontend only. Everything it shows comes from LoadingApi; it never invents progress.
local ReplicatedFirst = game:GetService("ReplicatedFirst")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local ContentProvider = game:GetService("ContentProvider")
local GuiService = game:GetService("GuiService")

local reduced = false
pcall(function() reduced = GuiService.ReducedMotionEnabled end)
local function tween(o, t, props, style, dir)
	local tw = TweenService:Create(o, TweenInfo.new(reduced and math.min(t, 0.06) or t, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out), props)
	tw:Play()
	return tw
end
local function sweep(shineImg, t)
	if reduced or not shineImg then return end
	local g = shineImg.UIGradient
	g.Offset = Vector2.new(-1, 0)
	tween(g, t or 0.7, { Offset = Vector2.new(1, 0) }, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
end

local folder = script.Parent
local Api = require(folder:WaitForChild("LoadingApi"))
local template = folder:WaitForChild("LoadingScreen")
local Preloader = require(folder:WaitForChild("UiPreloader"))
local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")
local S = Api.State

local PETAL = "rbxassetid://0"
local SPARKLE = "rbxassetid://0"
local MASKS = {
	mountain = "rbxassetid://0", sprout = "rbxassetid://0",
	crate = "rbxassetid://0", crystal = "rbxassetid://0",
}
local ICONS = {
	mountain = "rbxassetid://0", sprout = "rbxassetid://0",
	crate = "rbxassetid://0", crystal = "rbxassetid://0",
}
local REF_CENTERS = { 638, 766, 900, 1030 }
local ROW_Y, FILL_W = 727, 658
local DONE_DISC, ACTIVE_DISC = Color3.fromRGB(32, 24, 60), Color3.fromRGB(150, 88, 232)

local gui, loop
local vis, cover = 0, 1          -- content visibility / backdrop opacity (both 0..1)
local disp = 0                   -- displayed progress (eases toward S.progress)
local zoom = 1
local statics, anim = {}, {}
local stageFx, petals = {}, {}
local msgCur, msgFrom, msgTo, msgT = nil, nil, nil, 1
local openedAt, outro = 0, false
local introDone = false
local exiting = false            -- Finish() was called; waiting for UI images before the exit plays
local preloadStarted = false

-- Download every UI image while the screen is up; the "ui" part of the bar is real image progress.
local function startPreload()
	if preloadStarted then return end
	preloadStarted = true
	task.spawn(function()
		local t0 = os.clock()
		local done, total = Preloader.Run(function(d, n)
			if not S.uiDone then Api.SetPart("ui", n > 0 and d / n or 1) end
		end)
		Api.SetPart("ui", 1)
		S.uiDone = true
		Api.PreloadStats = { done = done, total = total, warmed = 0, ready = 0, tiles = 0, seconds = os.clock() - t0 }
		folder:SetAttribute("PreloadStats", string.format("%d/%d processed in %.2fs; no texture cache", done, total, os.clock() - t0))
	end)
end
local W, F, P, T                 -- World / Front / Panel / Track of the current screen
local worldZoom = Instance.new("NumberValue") -- extra zoom on the artwork for the intro and exit
worldZoom.Value = 1
local function introScale(o)
	local u = o:FindFirstChild("Intro") or Instance.new("UIScale")
	u.Name = "Intro"; u.Parent = o
	return u
end

local function lerp(a, b, k) return a + (b - a) * k end
local function setT(o, prop, v) o[prop] = 1 - (1 - v) * vis end
local function sound(name)
	local s = gui and gui.Sounds:FindFirstChild(name)
	if s then
		if s.SoundId == "" then s.SoundId = s:GetAttribute("OnDemandSoundId") or "" end
		if s.SoundId ~= "" then s:Play() end
	end
	return s
end

local function centersFor(n)
	if n == #REF_CENTERS then return REF_CENTERS end
	local c, gap = {}, 130
	for i = 1, n do c[i] = 834 + (i - (n + 1) / 2) * gap end
	return c
end

-- (Re)build the stage row for the current stage list.
local function buildStages()
	local row = gui.Front.Stages
	local proto = row:FindFirstChild("Stage1")
	for _, ch in row:GetChildren() do if ch.Name:match("^Conn") or (ch.Name:match("^Stage") and ch ~= proto) then ch:Destroy() end end
	stageFx = {}
	local list = S.stages
	local c = centersFor(#list)
	local function line(name, x0, x1)
		local l = Instance.new("Frame"); l.Name = name; l.BorderSizePixel = 0
		l.Position = UDim2.fromOffset(x0, ROW_Y - 1); l.Size = UDim2.fromOffset(x1 - x0, 2)
		l.BackgroundColor3 = Color3.fromRGB(206, 182, 236); l.BackgroundTransparency = .5; l.Parent = row
	end
	line("ConnLead", c[1] - 64, c[1] - 39); line("ConnTrail", c[#c] + 41, c[#c] + 65)
	for i = 1, #list do
		local f = i == 1 and proto or proto:Clone()
		f.Name = "Stage" .. i; f.Position = UDim2.fromOffset(c[i], ROW_Y); f.Parent = row
		local icon = list[i].icon
		f.Icon.Image = ICONS[icon] or icon
		f.Icon.Shine.Image = MASKS[icon] or ""
		local fx = { frame = f, icon = f.Icon, halo = f.Halo, disc = f.Disc, pop = f.Pop, iconT = .6, haloT = 1, discT = 1, discC = DONE_DISC, popV = 0, state = "pending", introV = Instance.new("NumberValue") }
		fx.introV.Value = 1
		stageFx[i] = fx
		anim[f.Icon] = true; anim[f.Halo] = true; anim[f.Disc] = true
		if i < #list then
			line("ConnLine" .. i, c[i] + 38, c[i + 1] - 39)
			local d = Instance.new("Frame"); d.Name = "ConnDiamond" .. i; d.AnchorPoint = Vector2.new(.5, .5)
			d.Position = UDim2.fromOffset((c[i] + c[i + 1]) / 2, ROW_Y); d.Size = UDim2.fromOffset(9, 9); d.Rotation = 45
			d.BackgroundColor3 = Color3.fromRGB(232, 214, 255); d.BackgroundTransparency = .9; d.BorderSizePixel = 0; d.ZIndex = 2
			local st = Instance.new("UIStroke"); st.Color = Color3.fromRGB(214, 190, 240); st.Thickness = 1.5; st.Transparency = .3; st.Parent = d
			d.Parent = row; fx.diamond = d; fx.diaT = .9; anim[d] = true
		end
	end
end

local function stageState(i)
	if outro or i < S.stage then return "done" elseif i == S.stage then return "active" end
	return "pending"
end

local function setMessage(text, instant)
	if msgCur and msgCur.Text == text then return end
	local Pn = gui.Front.Panel
	local nextLbl = (msgCur == Pn.MessageA) and Pn.MessageB or Pn.MessageA
	nextLbl.Text = text
	if instant or not msgCur then
		msgFrom, msgTo, msgT = (msgCur ~= nextLbl) and msgCur or nil, nextLbl, 1
	else
		msgFrom, msgTo, msgT = msgCur, nextLbl, 0
	end
	msgCur = nextLbl
end

local function collectStatics()
	statics = {}
	for _, d in gui:GetDescendants() do
		if anim[d] or d.Name == "Backdrop" or d.Name == "Flash" then continue end
		if d:IsA("ImageLabel") then table.insert(statics, { d, "ImageTransparency", d.ImageTransparency }) end
		if d:IsA("GuiObject") and d.BackgroundTransparency < 1 then table.insert(statics, { d, "BackgroundTransparency", d.BackgroundTransparency }) end
		if d:IsA("UIStroke") and not d.Parent:IsA("TextLabel") then table.insert(statics, { d, "Transparency", d.Transparency }) end
		if d:IsA("TextLabel") and not anim[d] then table.insert(statics, { d, "TextTransparency", d.TextTransparency }) end
	end
end

local function respawnPetal(p, anywhere)
	local left = math.random() < .55
	p.x = left and math.random(-60, 470) or math.random(1140, 1720)
	p.y = anywhere and math.random(-40, 900) or -math.random(30, 220)
	p.vy = math.random(26, 58); p.wind = math.random(4, 22) * (left and 1 or -.4)
	p.size = math.random(14, 30); p.spin = math.random(-50, 50); p.rot = math.random(0, 360)
	p.phase = math.random() * 6.28; p.sway = math.random(10, 26)
end

local function finish()
	if outro or exiting or not gui then return end
	exiting = true
	task.spawn(function()
		-- the game says it is ready; hold until the UI art is downloaded too (never longer than PreloadTimeout)
		Api.SetPart("game", 1)
		local w0 = os.clock()
		-- HUD art that is still downloading streams in after the screen; holding the player longer only feels slow
		while gui and not S.uiDone and os.clock() - w0 < math.max(Api.Config.PreloadTimeout or 30, 30) do task.wait() end
		Api.SetPart("ui", 1)
		S.uiDone = true
		if not gui then return end
		outro = true
		local t0 = os.clock()
		while disp < .995 and os.clock() - t0 < .6 do task.wait() end
		sound("Chime")
		task.wait(.12)
		sound("Whoosh")
		-- EXIT: stages pop away right to left, the bar and panel drop, the logo pops then zips away,
		-- and the world zooms through a soft flash into the game.
		local n = #stageFx
		for i, fx in stageFx do
			task.delay((n - i) * 0.05, function() tween(fx.introV, 0.22, { Value = 0 }, Enum.EasingStyle.Back, Enum.EasingDirection.In) end)
		end
		task.delay(0.12, function()
			tween(introScale(T), 0.28, { Scale = 0 }, Enum.EasingStyle.Back, Enum.EasingDirection.In)
			tween(T, 0.28, { Position = T.Position + UDim2.fromOffset(0, 60) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		end)
		task.delay(0.2, function()
			tween(introScale(P), 0.28, { Scale = 0 }, Enum.EasingStyle.Back, Enum.EasingDirection.In)
			tween(P, 0.28, { Position = P.Position + UDim2.fromOffset(0, 60) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		end)
		task.delay(0.28, function()
			local L = F.LogoRoot
			tween(L.Breath, 0.12, { Scale = 1.12 }, Enum.EasingStyle.Quad).Completed:Wait()
			tween(L.Breath, 0.3, { Scale = 0 }, Enum.EasingStyle.Back, Enum.EasingDirection.In)
			tween(L, 0.3, { Rotation = 8 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		end)
		task.wait(0.4)
		gui.Flash.BackgroundTransparency = .8
		tween(gui.Flash, 0.45, { BackgroundTransparency = 1 })
		tween(worldZoom, 0.45, { Value = 1.18 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		local t1 = os.clock()
		while os.clock() - t1 < .45 do
			local k = (os.clock() - t1) / .45
			local e = k * k * (3 - 2 * k)
			vis = 1 - e; cover = 1 - e
			task.wait()
		end
		vis, cover = 0, 0
		task.wait()
		if loop then loop:Disconnect(); loop = nil end
		for _, name in { "Whoosh", "Chime" } do
			local snd = gui.Sounds[name]; snd.Parent = game:GetService("SoundService"); game:GetService("Debris"):AddItem(snd, 4)
		end
		gui:Destroy(); gui = nil
		W, F, P, T = nil, nil, nil, nil
		statics, anim, stageFx, petals = {}, {}, {}, {}
		msgCur, msgFrom, msgTo = nil, nil, nil
		folder:SetAttribute("OverlaySeconds", os.clock() - openedAt)
		S.open = false; S.finished = true; S.finishing = false
		Api.OnFinished:Fire()
	end)
end

local function open()
	if loop then loop:Disconnect(); loop = nil end
	if gui then gui:Destroy() end
	pcall(function() ReplicatedFirst:RemoveDefaultLoadingScreen() end)
	anim, statics, petals = {}, {}, {}
	vis, cover, zoom, disp, outro, msgCur, msgFrom, msgTo, msgT = 0, 1, 1, 0, false, nil, nil, nil, 1
	openedAt = os.clock()
	exiting = false
	startPreload()

	gui = template:Clone()
	gui.Enabled = true
	gui.Parent = playerGui
	W, F = gui.World, gui.Front
	P, T = F.Panel, F.Track
	introDone = false

	buildStages()
	for _, n in { "MessageA", "MessageB" } do anim[P[n]] = true; P[n].TextTransparency = 1 end
	for _, d in W.Waterfalls:GetDescendants() do if d:IsA("GuiObject") then anim[d] = true end end
	for _, d in W.Lanterns:GetChildren() do anim[d] = true end
	
	anim[T.Fill] = true; anim[T.Fill.Head] = true; anim[T.Fill.Sparkle1] = true; anim[T.Fill.Sparkle2] = true
	for i = 1, 18 do
		local img = Instance.new("ImageLabel")
		img.Name = "Petal" .. i; img.Image = PETAL; img.BackgroundTransparency = 1; img.AnchorPoint = Vector2.new(.5, .5)
		img.Parent = W.Petals
		local p = { gui = img }; respawnPetal(p, true); petals[i] = p; anim[img] = true
	end
	collectStatics()
	setMessage(S.message, true)

	local thisGui = gui
	-- fade the artwork in once it is downloaded (never wait longer than 1.2 s: a blank screen reads as frozen)
	local ready = false
	task.spawn(function() pcall(function() ContentProvider:PreloadAsync({ gui }) end); ready = true end)
	task.delay(1.2, function() ready = true end)
	-- LOGO, the way mobile game title screens do it: it drops in stretched, stamps down with a squash,
	-- a short screen shake + light burst + glint sells the impact. Idle it stays still, with a quick
	-- squash-and-stretch "heartbeat", a glow flare, a few sparkles and a glint every few seconds.
	local logoImg = F.LogoRoot.Logo
	local LW, LH = 650, 346
	logoImg.AnchorPoint = Vector2.new(.5, 1); logoImg.Position = UDim2.new(.5, 0, 1, 0)
	local function shape(sx, sy, t, style, dir)
		if t == 0 then logoImg.Size = UDim2.fromOffset(LW * sx, LH * sy) return end
		return tween(logoImg, t, { Size = UDim2.fromOffset(LW * sx, LH * sy) }, style, dir)
	end
	local function burst(n, dist)
		for i = 1, n do
			local sp = Instance.new("ImageLabel")
			sp.Image = SPARKLE; sp.BackgroundTransparency = 1; sp.AnchorPoint = Vector2.new(.5, .5)
			sp.ImageColor3 = Color3.fromRGB(255, 240, 200); sp.ZIndex = 3
			local a = (i / n) * math.pi * 2 + math.random() * .5
			local ox, oy = 325 + math.cos(a) * 230, 190 + math.sin(a) * 120
			sp.Position = UDim2.fromOffset(ox, oy); sp.Size = UDim2.fromOffset(0, 0); sp.Parent = F.LogoRoot
			local sz = math.random(22, 36)
			tween(sp, .45, { Position = UDim2.fromOffset(ox + math.cos(a) * dist, oy + math.sin(a) * dist * .6), Size = UDim2.fromOffset(sz, sz), Rotation = 90 })
			task.delay(.25, function() if sp.Parent then tween(sp, .3, { ImageTransparency = 1, Size = UDim2.fromOffset(0, 0) }) end end)
			game:GetService("Debris"):AddItem(sp, .7)
		end
	end
	local function flare(peak, t)
		F.LogoGlow.ImageTransparency = peak
		tween(F.LogoGlow, t, { ImageTransparency = .66 })
	end
	local function shake(amp, t)
		task.spawn(function()
			local t0 = os.clock()
			while os.clock() - t0 < t and gui == thisGui do
				local k = 1 - (os.clock() - t0) / t
				F.Position = UDim2.new(.5, (math.random() * 2 - 1) * amp * k, .5, (math.random() * 2 - 1) * amp * k)
				task.wait()
			end
			F.Position = UDim2.fromScale(.5, .5)
		end)
	end

	-- INTRO: the world zooms in and settles, the logo bursts in with a twist,
	-- the panel and bar rise into place, then the stages pop in one by one.
	local logoHome, panelHome, trackHome = F.LogoRoot.Position, P.Position, T.Position
	local pI, tI = introScale(P), introScale(T)
	worldZoom.Value = 1
	if not reduced then
		F.LogoRoot.Position = logoHome - UDim2.fromOffset(0, 320); shape(.86, 1.2, 0)
		pI.Scale = 0; tI.Scale = 0
		P.Position = panelHome + UDim2.fromOffset(0, 70); T.Position = trackHome + UDim2.fromOffset(0, 70)
		for _, fx in stageFx do fx.introV.Value = 0 end
		worldZoom.Value = 1.12
	end
	task.spawn(function()
		while gui == thisGui and not ready do task.wait() end
		if gui ~= thisGui then return end
		if reduced then introDone = true return end
		tween(worldZoom, 1.1, { Value = 1 }, Enum.EasingStyle.Quint)
		task.wait(0.25)
		-- drop (stretched) -> stamp (squash) -> spring back, with shake, flare, burst and a glint
		tween(F.LogoRoot, 0.28, { Position = logoHome }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		task.wait(0.28)
		if gui ~= thisGui then return end
		shape(1.16, .78, 0)
		shape(1, 1, 0.45, Enum.EasingStyle.Back)
		shake(10, 0.3); flare(.12, .8); burst(12, 90)
		task.delay(0.25, function() if gui == thisGui then sweep(logoImg.Shine, 0.7) end end)
		task.wait(0.2)
		tween(pI, 0.45, { Scale = 1 }, Enum.EasingStyle.Back); tween(P, 0.45, { Position = panelHome }, Enum.EasingStyle.Quint)
		task.wait(0.12)
		tween(tI, 0.45, { Scale = 1 }, Enum.EasingStyle.Back); tween(T, 0.45, { Position = trackHome }, Enum.EasingStyle.Quint)
		task.wait(0.12)
		for _, fx in stageFx do
			tween(fx.introV, 0.35, { Value = 1 }, Enum.EasingStyle.Back)
			task.wait(0.07)
		end
		task.wait(0.3)
		introDone = true
	end)

	-- LOGO idle: still, then a quick heartbeat every few seconds (stretch up, squash, spring back)
	task.spawn(function()
		while gui == thisGui do
			task.wait(3.6)
			if gui ~= thisGui or outro or reduced or not introDone then continue end
			shape(.96, 1.07, .1, Enum.EasingStyle.Quad, Enum.EasingDirection.Out).Completed:Wait()
			if gui ~= thisGui or outro then continue end
			shape(1.06, .94, .09, Enum.EasingStyle.Quad, Enum.EasingDirection.In).Completed:Wait()
			if gui ~= thisGui or outro then continue end
			shape(1, 1, .35, Enum.EasingStyle.Back)
			flare(.3, .6); burst(6, 55); sweep(logoImg.Shine, .6)
		end
	end)

	-- journal: jumps up, spins, comes back down and lands with a little squash
	task.spawn(function()
		local J = P.Journal
		local home = J.Position
		while gui == thisGui do
			task.wait(2.6)
			if gui ~= thisGui or outro or reduced or not introDone then continue end
			J.Rotation = 0
			tween(J, 0.26, { Position = home - UDim2.fromOffset(0, 24) }, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
			tween(J, 0.52, { Rotation = 360 }, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut)
			task.wait(0.26)
			tween(J, 0.26, { Position = home }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			task.wait(0.26)
			J.Rotation = 0
			J.Pop.Scale = 0.9
			tween(J.Pop, 0.3, { Scale = 1 }, Enum.EasingStyle.Back)
		end
	end)
	-- a shine rolls across the logo, panel, bar and the lit stages every few seconds
	task.spawn(function()
		while gui == thisGui do
			task.wait(4)
			if gui ~= thisGui or outro or not introDone then continue end
			sweep(P.Shine, 0.8); sweep(P.Journal.Book.Shine, 0.6); task.wait(0.25)
			if gui ~= thisGui then break end
			sweep(T.Shine, 0.8); task.wait(0.25)
			for _, fx in stageFx do
				if gui ~= thisGui then break end
				if fx.state ~= "pending" then sweep(fx.icon.Shine, 0.5) end
				task.wait(0.08)
			end
		end
	end)


	local lastVis = -1
	loop = RunService.RenderStepped:Connect(function(dt)
		if not gui then return end
		local t = os.clock()
		dt = math.min(dt, 1 / 20)
		if ready and not outro and vis < 1 then vis = math.min(1, vis + dt / .6) end

		-- fit: artwork covers the screen, UI is contained (and allowed to crop the empty sides on narrow screens)
		local vs = gui.AbsoluteSize
		local c = math.max(vs.X / 1672, vs.Y / 941) * 1.035
		W.Cover.Scale = c * worldZoom.Value
		F.Fit.Scale = math.min(vs.Y / 941, vs.X / 960) * zoom
		gui.Backdrop.BackgroundTransparency = 1 - cover

		-- parallax: the world drifts slowly, blossoms sway a little more
		W.Position = UDim2.new(.5, math.sin(t * .13) * 9 * c, .5, math.cos(t * .11) * 5 * c)
		W.BlossomTL.Position = UDim2.fromOffset(math.sin(t * .5) * 2.5, math.cos(t * .43) * 1.5)
		W.BlossomTL.Rotation = math.sin(t * .6) * .6
		W.BlossomTR.Position = UDim2.fromOffset(1180 + math.sin(t * .47 + 1) * 2.5, math.cos(t * .41 + 2) * 1.5)
		W.BlossomTR.Rotation = math.sin(t * .55 + 1) * -.6

		-- waterfalls and lanterns
		for i, f in { W.Waterfalls.UpperFall, W.Waterfalls.LowerFall } do
			local h = f.AbsoluteSize.Y / math.max(c, 1e-3)
			f.Shimmer.Position = UDim2.fromOffset(0, -h + ((t * (i == 1 and 70 or 55)) % h))
			setT(f.Shimmer, "BackgroundTransparency", .35)
		end
		setT(W.Waterfalls.FoamUpper, "ImageTransparency", .45 + math.sin(t * 2.3) * .12)
		setT(W.Waterfalls.FoamLower, "ImageTransparency", .4 + math.sin(t * 1.9 + 1) * .12)
		for i, l in W.Lanterns:GetChildren() do
			setT(l, "ImageTransparency", .36 + math.noise(t * 2.2, i * 7.3) * .3 + math.sin(t * 1.3 + i) * .05)
		end

		-- falling petals
		for _, p in petals do
			p.y += p.vy * dt
			p.x += (p.wind + math.cos(t * 1.1 + p.phase) * p.sway) * dt
			p.rot += p.spin * dt
			if p.y > 980 or p.x > 1760 or p.x < -100 then respawnPetal(p, false) end
			local img = p.gui
			img.Position = UDim2.fromOffset(p.x, p.y)
			img.Size = UDim2.fromOffset(p.size, p.size * (.75 + .25 * math.abs(math.sin(t * 1.7 + p.phase))))
			img.Rotation = p.rot
			setT(img, "ImageTransparency", .08 + math.clamp((p.y - 760) / 220, 0, 1) * .9)
		end

		-- message crossfade
		if msgTo then
			msgT = math.min(1, msgT + dt / .5)
			-- old line leaves in the first half, new line arrives in the second half (no overlap)
			local a = math.clamp(msgT * 2, 0, 1); local b = math.clamp(msgT * 2 - 1, 0, 1)
			a = a * a; b = 1 - (1 - b) * (1 - b)
			if msgFrom then msgFrom.Position = UDim2.fromOffset(272, 44 - 10 * a); setT(msgFrom, "TextTransparency", a); setT(msgFrom.UIStroke, "Transparency", .55 + .45 * a) end
			msgTo.Position = UDim2.fromOffset(272, 44 + 10 * (1 - b)); setT(msgTo, "TextTransparency", 1 - b); setT(msgTo.UIStroke, "Transparency", 1 - .45 * b)
		end

		-- progress bar
		disp += (S.progress - disp) * (1 - math.exp(-dt * (outro and 9 or 4.5)))
		if outro then disp = math.max(disp, math.min(1, disp + dt * 2)) end
		local fw = disp * FILL_W
		local fill = T.Fill
		fill.Size = UDim2.fromOffset(math.max(fw, 40), 40)
		setT(fill, "ImageTransparency", 1 - math.clamp(fw / 40, 0, 1))
		setT(fill.Head, "ImageTransparency", fw < 40 and 1 or (.45 + math.sin(t * 3.2) * .12))
		for k, sp in { fill.Sparkle1, fill.Sparkle2 } do
			local u = ((t * .26) + (k - 1) * .5) % 1
			sp.Position = UDim2.new(0, 14 + u * math.max(fw - 28, 0), .5, 0)
			local s = 24 + math.sin(t * 6 + k * 2) * 6
			sp.Size = UDim2.fromOffset(s, s); sp.Rotation = math.sin(t * 2 + k) * 15
			setT(sp, "ImageTransparency", fw < 70 and 1 or (1 - math.clamp(math.min(u, 1 - u) * 7, 0, 1) * .95))
		end
		local allDone = S.uiDone and (S.parts.game or 0) >= 1
		local pct = math.floor(disp * 100 + .5)
		if not allDone then pct = math.min(pct, 99) end -- 100% only once the game and every UI image are ready
		T.Percent.Text = string.format("%d%%", pct)

		-- stages light up as loading moves along
		local k = 1 - math.exp(-dt * 7)
		for i, fx in stageFx do
			local st = stageState(i)
			if st ~= fx.state then
				if st == "done" or st == "active" then fx.popV = 1 end
				if st == "done" and fx.state ~= "done" and vis > .5 then sound("Chime") end
				fx.state = st
			end
			local pulse = math.sin(t * 3 + i) * .12
			local iconT = st == "pending" and .62 or 0
			local haloT = st == "active" and (.3 + pulse) or 1
			local discT = (st == "done" and i == S.stage - 1 and not outro) and .4 or (st == "done" and 1) or (st == "active" and .18 or 1)
			fx.iconT = lerp(fx.iconT, iconT, k); fx.haloT = lerp(fx.haloT, haloT, k); fx.discT = lerp(fx.discT, discT, k)
			fx.disc.BackgroundColor3 = fx.disc.BackgroundColor3:Lerp(st == "active" and ACTIVE_DISC or DONE_DISC, k)
			fx.popV = math.max(0, fx.popV - dt * 2.4)
			fx.pop.Scale = (1 + math.sin(fx.popV * math.pi) * .22) * fx.introV.Value
			setT(fx.icon, "ImageTransparency", fx.iconT); setT(fx.halo, "ImageTransparency", fx.haloT); setT(fx.disc, "BackgroundTransparency", fx.discT)
			fx.icon.ImageColor3 = st == "pending" and Color3.fromRGB(205, 190, 235) or Color3.new(1, 1, 1)
			if fx.diamond then
				fx.diaT = lerp(fx.diaT, st == "done" and .5 or .92, k)
				setT(fx.diamond, "BackgroundTransparency", fx.diaT)
			end
		end

		-- everything that does not animate simply follows the overall fade
		if vis ~= lastVis then
			for _, s in statics do s[1][s[2]] = 1 - (1 - s[3]) * vis end
			lastVis = vis
		end

		if not outro and os.clock() - openedAt > (Api.Config.FailsafeSeconds or 90) then finish() end
	end)
end

Api.Changed:Connect(function(key)
	if key == "open" then open(); return end
	if not gui then return end
	if key == "message" then setMessage(S.message, false)
	elseif key == "stages" then buildStages(); collectStatics()
	elseif key == "finishing" and S.finishing then finish() end
end)

open()
