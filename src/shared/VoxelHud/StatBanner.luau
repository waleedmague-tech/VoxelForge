--!strict
-- StatBanner: "<Stat> rose!/fell!" battle banners, 1:1 from the user's reference sheet (2026-12-01).
-- Sprites were cut from the sheet (black -> alpha, 2x), uploaded as group decals; ids below are the images.
-- StatBanner.show("defense", true)  -> slides in with a bounce, drifts up, fades. Several stack upward.
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local GuiService = game:GetService("GuiService")
local ContentProvider = game:GetService("ContentProvider")
local IMG = {
	attack = { rose = 0, fell = 0 },
	defense = { rose = 0, fell = 0 },
	speed = { rose = 0, fell = 0 },
	accuracy = { rose = 0, fell = 0 },
	evasion = { rose = 0, fell = 0 },
	spattack = { rose = 0, fell = 0 },
	spdefense = { rose = 0, fell = 0 },
}
local ASPECT = 1200 / 198
local M = {}
M.Images = IMG
local gui: ScreenGui? = nil
local live: { ImageLabel } = {}
local function screen(): ScreenGui
	if gui and gui.Parent then return gui end
	local g = Instance.new("ScreenGui")
	g.Name = "StatBanners"; g.IgnoreGuiInset = true; g.ResetOnSpawn = false; g.DisplayOrder = 40
	g.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	g.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	gui = g
	return g
end
function M.preload()
	local list = {}
	for _, pair in IMG do
		for _, id in pair do local im = Instance.new("ImageLabel"); im.Image = "rbxassetid://" .. id; table.insert(list, im) end
	end
	task.spawn(function() pcall(ContentProvider.PreloadAsync, ContentProvider, list) end)
end
local function tw(o: Instance, t: number, props: { [string]: any }, style: Enum.EasingStyle?, dir: Enum.EasingDirection?)
	local x = TweenService:Create(o, TweenInfo.new(t, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out), props)
	x:Play()
	return x
end
function M.show(stat: string, rose: boolean)
	local pair = IMG[string.lower(stat)]
	if not pair then return end
	local g = screen()
	local vs = g.AbsoluteSize
	local s = math.clamp(math.min(vs.X / 1920, vs.Y / 1080), .45, 1.4)
	local w = 600 * s
	local h = w / ASPECT
	local reduced = false
	pcall(function() reduced = GuiService.ReducedMotionEnabled end)
	-- stack above any banner still on screen
	local slot = 0
	for _, b in live do if b.Parent then slot += 1 end end
	local y = .22 + 0 * slot
	local im = Instance.new("ImageLabel")
	im.Name = stat .. (rose and "Rose" or "Fell")
	im.BackgroundTransparency = 1; im.Image = "rbxassetid://" .. (rose and pair.rose or pair.fell)
	im.AnchorPoint = Vector2.new(.5, .5); im.Size = UDim2.fromOffset(w, h)
	im.Position = UDim2.new(.5, reduced and 0 or -44 * s, y, -slot * h * 1.05)
	im.ImageTransparency = 1
	local sc = Instance.new("UIScale"); sc.Scale = reduced and 1 or .82; sc.Parent = im
	im.Parent = g
	table.insert(live, im)
	local base = im.Position
	tw(im, .2, { ImageTransparency = 0 })
	if not reduced then
		tw(sc, .38, { Scale = 1 }, Enum.EasingStyle.Back)
		tw(im, .38, { Position = UDim2.new(.5, 0, base.Y.Scale, base.Y.Offset) }, Enum.EasingStyle.Back)
	end
	task.delay(.42, function()
		if not im.Parent then return end
		if not reduced then tw(im, 1.25, { Position = UDim2.new(.5, 0, base.Y.Scale, base.Y.Offset - 34 * s) }, Enum.EasingStyle.Sine, Enum.EasingDirection.Out) end
		task.delay(.75, function() if im.Parent then tw(im, .5, { ImageTransparency = 1 }) end end)
		task.delay(1.3, function()
			im:Destroy()
			for i = #live, 1, -1 do if live[i] == im then table.remove(live, i) end end
		end)
	end)
end
return M
