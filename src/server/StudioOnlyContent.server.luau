-- Dev-only content lives in Workspace so it is easy to edit, but live players should never download it.
-- On a live server this removes it before anyone joins (StreamingEnabled would otherwise send it: the lab sits next to spawn).
-- In Studio nothing changes, so the Fox VFX Lab keeps working for testing.
if game:GetService("RunService"):IsStudio() then return end
for _, name in { "FoxVFXLab", "MoveShowcase" } do
	local dev = workspace:FindFirstChild(name)
	if dev then dev:Destroy() end
end
