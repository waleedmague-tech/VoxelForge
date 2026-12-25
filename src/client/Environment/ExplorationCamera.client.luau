local Workspace = game:GetService("Workspace")
local cameraConnection
local function bindCamera()
 if cameraConnection then cameraConnection:Disconnect() end
 local camera = Workspace.CurrentCamera
 if not camera then return end
 local function apply()
  if camera.CameraType == Enum.CameraType.Custom then camera.FieldOfView = 65 end
 end
 cameraConnection = camera:GetPropertyChangedSignal("CameraType"):Connect(apply)
 apply()
end
Workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(bindCamera)
bindCamera()
