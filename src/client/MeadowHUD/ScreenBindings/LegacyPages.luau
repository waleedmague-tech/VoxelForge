-- Adapter from HUD navigation state to the existing legacy page registry.
return function(Menus, context, input, gui)
 function context.page(title)
  local previous=context.root:FindFirstChild("Shade")
  if previous then previous:Destroy() end
  local list=Menus.page(context,title)
  if input:GetLastInputType().Name:match("^Gamepad") then
   task.defer(function()
    if not list.Parent or gui.SelectedObject and gui.SelectedObject:IsDescendantOf(list) then return end
    for _,button in list:GetChildren() do
     if button:IsA("TextButton") and button.Selectable then gui.SelectedObject=button;break end
    end
   end)
  end
  return list
 end
 context.row=Menus.row
 context.party=function() context.open("Party") end
 return Menus.show(context)
end
