--[[
	Camara  (LocalScript -> ponlo en StarterPlayer > StarterPlayerScripts)

	Deja la cámara fija mirando la alfombra roja, esconde los menús de Roblox
	y pone el letrero de arriba.
]]

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local StarterGui = game:GetService("StarterGui")

local POSICION = Vector3.new(0, 5, -38) -- dónde está la cámara
local MIRA_A = Vector3.new(0, 4, -12) -- hacia dónde mira
local ZOOM = 50 -- más chico = más cerca

local camara = workspace.CurrentCamera
RunService:BindToRenderStep("CamaraTikTok", Enum.RenderPriority.Camera.Value + 1, function()
	camara.CameraType = Enum.CameraType.Scriptable
	camara.FieldOfView = ZOOM
	camara.CFrame = CFrame.lookAt(POSICION, MIRA_A)
end)

task.spawn(function()
	for _ = 1, 10 do
		if pcall(StarterGui.SetCoreGuiEnabled, StarterGui, Enum.CoreGuiType.All, false) then
			break
		end
		task.wait(0.5)
	end
end)

local gui = Instance.new("ScreenGui")
gui.Name = "LetreroTikTok"
gui.IgnoreGuiInset = true
gui.ResetOnSpawn = false

local letrero = Instance.new("TextLabel")
letrero.Size = UDim2.new(0.9, 0, 0.08, 0)
letrero.Position = UDim2.new(0.05, 0, 0.03, 0)
letrero.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
letrero.BackgroundTransparency = 0.4
letrero.Font = Enum.Font.FredokaOne
letrero.TextScaled = true
letrero.TextColor3 = Color3.new(1, 1, 1)
letrero.Text = "💬 Escribe tu usuario de Roblox en el chat y manda una 🌹 para salir en la alfombra roja"
letrero.Parent = gui
Instance.new("UICorner").Parent = letrero

gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
