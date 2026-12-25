local policy=require(script.Parent.WorldStreaming)
-- A prefab inserted with its children already present can be classified once.
-- Empty builders can call prepare() after assembly. No player movement listeners.
workspace.DescendantAdded:Connect(function(instance)
 if instance:IsA("Model") and not instance:FindFirstChildOfClass("Humanoid") and instance:FindFirstChildWhichIsA("BasePart",true) then
  policy.prepare(instance)
 end
end)
