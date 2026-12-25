-- MoveButton: one reusable move button. Every look comes from BattleTheme + the move data.
--   local row = MoveButton.create(movesFrame, index)      -- clones Moves.MoveTemplate
--   MoveButton.apply(row, move, { canAct = true, typeName = "Fire", touch = false })
--   MoveButton.layout(rows)                               -- stacks rows, shrinks them past 4
-- move = { name, type, pp, maxPp, icon? (image id or {image, offset, size}), disabled? }
local TweenService = game:GetService("TweenService")
local Theme = require(script.Parent:WaitForChild("BattleTheme"))
local MB = {}

MB.TOP, MB.STEP, MB.RIGHT, MB.FIT = 108, 93, 836, 4 -- design px inside the Commands group
local WHITE = Color3.new(1, 1, 1)

function MB.create(moves, i)
	local row = moves.MoveTemplate:Clone()
	row.Name = "Move" .. i
	row.LayoutOrder = i
	row.Visible = true
	row.Parent = moves
	-- subtle elemental breathing on the outer glow
	TweenService:Create(row.Face.Glow, TweenInfo.new(1.8 + (i % 3) * 0.2, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
		{ ImageTransparency = 0.82 }):Play()
	return row
end

function MB.layout(rows)
	local n = #rows
	local k = n <= MB.FIT and 1 or MB.FIT / n
	for i, row in rows do
		row.Position = UDim2.fromOffset(MB.RIGHT, MB.TOP + (i - 1) * MB.STEP * k)
		row.RowScale.Scale = k
	end
end

local function setImage(lbl, v)
	if type(v) == "table" then
		lbl.Image = v.image or v[1] or ""
		lbl.ImageRectOffset = v.offset or v[2] or Vector2.zero
		lbl.ImageRectSize = v.size or v[3] or Vector2.zero
	else
		lbl.Image = v or ""
		lbl.ImageRectOffset, lbl.ImageRectSize = Vector2.zero, Vector2.zero
	end
end

function MB.apply(row, m, opts)
	opts = opts or {}
	local face = row.Face
	if not m then row.Visible = false; face.Active = false; return end
	row.Visible = true
	local th, key = Theme.type(m.type)
	local depleted = m.pp ~= nil and m.pp <= 0
	local off = depleted or m.disabled == true
	local main = off and Theme.depleted.main or th.main
	local dark = off and Theme.depleted.dark or th.dark
	face:SetAttribute("Main", main)
	row:SetAttribute("Type", key)
	face.Rim.ImageColor3, face.Glow.ImageColor3, face.DiamondRim.ImageColor3 = main, main, main
	face.Focus.ImageColor3 = main:Lerp(WHITE, 0.6)
	face.TipGem.ImageColor3 = main:Lerp(WHITE, 0.55)
	face.Fill.ImageColor3 = dark:Lerp(main, 0.16) -- a little of the element colour shows through the glass
	face.DiamondFill.ImageColor3 = dark:Lerp(main, 0.12)
	face.Divider1.BackgroundColor3 = main:Lerp(WHITE, 0.6)
	face.Divider2.BackgroundColor3 = main:Lerp(WHITE, 0.6)
	local icon = m.icon or Theme.icon(th)
	setImage(face.Icon, icon)
	face.Icon.ImageTransparency = off and 0.5 or 0
	face.MoveName.Text = m.name or "—"
	face.MoveName.Stroke.Color = dark
	face.MoveName.TextTransparency = off and 0.35 or 0
	local chip = face.Chip
	local c1, c2 = th.chip[1], th.chip[2]
	if off then c1, c2 = c1:Lerp(Theme.depleted.main, 0.7), c2:Lerp(Theme.depleted.dark, 0.6) end
	chip.UIGradient.Color = ColorSequence.new(c1, c2)
	setImage(chip.Icon, icon)
	chip.Type.Text = opts.typeName or th.name
	chip.Type.Stroke.Color = c2:Lerp(Color3.new(), 0.45)
	local pp = face.Pp
	pp.Text = tostring(m.pp or "-") .. "/" .. tostring(m.maxPp or "-") .. " PP"
	local low = m.maxPp and m.pp and m.pp / math.max(m.maxPp, 1) <= 0.25
	pp.TextColor3 = (depleted and Theme.depleted.pp) or (low and Theme.lowPp) or Theme.ppText
	face.Info.Visible = opts.touch == true
	face.Active = opts.canAct ~= false -- still hoverable when depleted/disabled so the tooltip works; picking is refused
	row:SetAttribute("Off", off)
end

return MB
