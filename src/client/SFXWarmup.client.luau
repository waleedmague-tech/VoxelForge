-- Loads every move voice at client start (VoxelMoveSFX used to be required lazily by the first move cast, so that first
-- move played into sounds that were still downloading and was silent or late).
local RS = game:GetService("ReplicatedStorage")
local ok, V = pcall(function() return require(RS:WaitForChild("Presentation"):WaitForChild("SFX"):WaitForChild("VoxelMoveSFX", 30)) end)
if ok and V then V.ready() end
