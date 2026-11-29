--[[
	EscenarioTikTok  (Script normal -> ponlo en ServerScriptService)

	Arma una alfombra roja y saca el avatar de quien mandó regalo en tu live.
	Necesita:
	  - Home > Game Settings > Security > "Allow HTTP Requests" = ON
	  - El puente (iniciar.bat) abierto en tu PC
]]

local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local MarketplaceService = game:GetService("MarketplaceService")
local TweenService = game:GetService("TweenService")
local Lighting = game:GetService("Lighting")
local Debris = game:GetService("Debris")

------------------------------------------------------------------ AJUSTES
local PUENTE = "http://localhost:3000"
local SEGUNDOS_POSANDO = 7 -- cuánto se queda cada avatar al frente
local INICIO = Vector3.new(0, 4, 40) -- donde empieza la alfombra (al fondo)
local FINAL = Vector3.new(0, 4, -20) -- donde se para a posar (cerca de la cámara)
local MIRANDO_CAMARA = CFrame.Angles(0, 0, 0) -- mira hacia -Z (hacia la cámara)

local ANIM = {
	caminar = "rbxassetid://507777826",
	quieto = "rbxassetid://507766388",
	saludar = "rbxassetid://507770239",
	bailar = "rbxassetid://507771019",
	festejar = "rbxassetid://507770677",
}

------------------------------------------------------------------ ESCENARIO
local function parte(props)
	local p = Instance.new("Part")
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	for k, v in pairs(props) do
		p[k] = v
	end
	return p
end

local function crearEscenario()
	local carpeta = Instance.new("Folder")
	carpeta.Name = "EscenarioTikTok"

	parte({
		Name = "Suelo", Size = Vector3.new(200, 1, 200), Position = Vector3.new(0, -0.5, 10),
		Color = Color3.fromRGB(20, 20, 24), Material = Enum.Material.SmoothPlastic, Parent = carpeta,
	})
	parte({
		Name = "Alfombra", Size = Vector3.new(12, 0.2, 76), Position = Vector3.new(0, 0.1, 10),
		Color = Color3.fromRGB(170, 10, 25), Material = Enum.Material.Fabric, Parent = carpeta,
	})
	parte({
		Name = "Fondo", Size = Vector3.new(60, 30, 1), Position = Vector3.new(0, 15, 49),
		Color = Color3.fromRGB(255, 40, 120), Material = Enum.Material.Neon, Transparency = 0.3, Parent = carpeta,
	})

	-- postes dorados con luz a los lados
	for z = -24, 44, 8 do
		for _, x in ipairs({ -7.5, 7.5 }) do
			local poste = parte({
				Name = "Poste", Size = Vector3.new(0.6, 3.5, 0.6), Position = Vector3.new(x, 1.75, z),
				Color = Color3.fromRGB(230, 180, 50), Material = Enum.Material.Metal, Parent = carpeta,
			})
			local luz = Instance.new("PointLight")
			luz.Range = 12
			luz.Brightness = 1.5
			luz.Color = Color3.fromRGB(255, 220, 150)
			luz.Parent = poste
		end
	end

	-- de noche para que brillen las luces
	Lighting.ClockTime = 0
	Lighting.Ambient = Color3.fromRGB(90, 80, 100)
	Lighting.OutdoorAmbient = Color3.fromRGB(90, 80, 100)

	carpeta.Parent = workspace

	-- esconder la Baseplate y el SpawnLocation de la plantilla
	local base = workspace:FindFirstChild("Baseplate")
	if base then
		base.Transparency = 1
	end
	for _, d in ipairs(workspace:GetDescendants()) do
		if d:IsA("SpawnLocation") then
			d.Transparency = 1
			d.CanCollide = false
			for _, dec in ipairs(d:GetChildren()) do
				if dec:IsA("Decal") then
					dec.Transparency = 1
				end
			end
		end
	end
end

-- tu propio personaje se queda escondido detrás de la cámara
Players.PlayerAdded:Connect(function(jugador)
	jugador.CharacterAdded:Connect(function(personaje)
		local raiz = personaje:WaitForChild("HumanoidRootPart")
		task.wait()
		raiz.Anchored = true
		personaje:PivotTo(CFrame.new(0, 4, -70))
	end)
end)

------------------------------------------------------------------ AVATAR
local function crearAvatar(nombreRoblox)
	local ok, userId = pcall(Players.GetUserIdFromNameAsync, Players, nombreRoblox)
	if not ok then
		return nil, "El usuario de Roblox no existe: " .. nombreRoblox
	end
	local ok2, desc = pcall(Players.GetHumanoidDescriptionFromUserId, Players, userId)
	if not ok2 then
		return nil, "No se pudo leer el avatar de " .. nombreRoblox
	end
	local ok3, modelo = pcall(Players.CreateHumanoidModelFromDescription, Players, desc, Enum.HumanoidRigType.R15)
	if not ok3 then
		return nil, "No se pudo crear el avatar de " .. nombreRoblox
	end

	modelo.Name = nombreRoblox
	local animate = modelo:FindFirstChild("Animate")
	if animate then
		animate:Destroy()
	end
	local hum = modelo:FindFirstChildOfClass("Humanoid")
	hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	if not hum:FindFirstChildOfClass("Animator") then
		Instance.new("Animator").Parent = hum
	end
	return modelo, desc
end

local function animar(modelo, clave, repetir)
	local hum = modelo:FindFirstChildOfClass("Humanoid")
	local anim = Instance.new("Animation")
	anim.AnimationId = ANIM[clave]
	local pista = hum:FindFirstChildOfClass("Animator"):LoadAnimation(anim)
	pista.Looped = repetir or false
	pista:Play(0.2)
	return pista
end

local cachePrecios = {}
local function obtenerPrendas(desc)
	local ids, vistos = {}, {}
	local function agregar(id)
		if id and id ~= 0 and not vistos[id] then
			vistos[id] = true
			table.insert(ids, id)
		end
	end
	for _, acc in ipairs(desc:GetAccessories(true)) do
		agregar(acc.AssetId)
	end
	agregar(desc.Shirt)
	agregar(desc.Pants)
	agregar(desc.GraphicTShirt)
	agregar(desc.Face)

	local prendas = {}
	for _, id in ipairs(ids) do
		if cachePrecios[id] == nil then
			local ok, info = pcall(MarketplaceService.GetProductInfo, MarketplaceService, id, Enum.InfoType.Asset)
			cachePrecios[id] = (ok and info and info.PriceInRobux) or 0
		end
		table.insert(prendas, { id = id, precio = cachePrecios[id] })
	end
	table.sort(prendas, function(a, b)
		return a.precio > b.precio
	end)
	return prendas
end

------------------------------------------------------------------ CARTELES
local function conComas(n)
	local s = tostring(math.floor(n))
	local r
	repeat
		s, r = s:gsub("^(%d+)(%d%d%d)", "%1,%2")
	until r == 0
	return s
end

local function texto(padre, props)
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.Font = Enum.Font.FredokaOne
	t.TextScaled = true
	t.TextColor3 = Color3.new(1, 1, 1)
	t.TextStrokeTransparency = 0
	for k, v in pairs(props) do
		t[k] = v
	end
	t.Parent = padre
	return t
end

local function crearCarteles(modelo, nick)
	local cabeza = modelo:FindFirstChild("Head")
	local raiz = modelo:FindFirstChild("HumanoidRootPart")

	local arriba = Instance.new("BillboardGui")
	arriba.Name = "Cartel"
	arriba.Adornee = cabeza
	arriba.Size = UDim2.fromOffset(320, 100)
	arriba.StudsOffset = Vector3.new(0, 3.2, 0)
	arriba.AlwaysOnTop = true
	arriba.Parent = modelo

	texto(arriba, { Text = nick, Size = UDim2.fromScale(1, 0.5) })
	local contador = texto(arriba, {
		Name = "Contador", Text = "R$ 0", Size = UDim2.fromScale(1, 0.5), Position = UDim2.fromScale(0, 0.5),
		TextColor3 = Color3.fromRGB(90, 255, 120),
	})

	local lados = {}
	for i, x in ipairs({ -4.5, 4.5 }) do
		local lado = Instance.new("BillboardGui")
		lado.Name = "Prendas" .. i
		lado.Adornee = raiz
		lado.Size = UDim2.fromOffset(110, 460)
		lado.StudsOffset = Vector3.new(x, 0.5, 0)
		lado.AlwaysOnTop = true
		lado.Parent = modelo
		local lista = Instance.new("UIListLayout")
		lista.HorizontalAlignment = Enum.HorizontalAlignment.Center
		lista.VerticalAlignment = Enum.VerticalAlignment.Center
		lista.Padding = UDim.new(0, 6)
		lista.Parent = lado
		lados[i] = lado
	end
	return contador, lados
end

local function mostrarPrendas(prendas, contador, lados)
	local total = 0
	for _, p in ipairs(prendas) do
		total += p.precio
	end

	-- el contador sube hasta el valor total
	local valor = Instance.new("NumberValue")
	valor.Changed:Connect(function(v)
		contador.Text = "R$ " .. conComas(v)
	end)
	TweenService:Create(valor, TweenInfo.new(3, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Value = total }):Play()

	-- iconos a los lados (máximo 12), uno por uno
	for i, p in ipairs(prendas) do
		if i > 12 then
			break
		end
		local lado = lados[(i % 2) + 1]
		local cuadro = Instance.new("Frame")
		cuadro.Size = UDim2.fromOffset(100, 70)
		cuadro.BackgroundTransparency = 1
		cuadro.LayoutOrder = i
		local escala = Instance.new("UIScale")
		escala.Scale = 0
		escala.Parent = cuadro

		local img = Instance.new("ImageLabel")
		img.Size = UDim2.fromOffset(50, 50)
		img.Position = UDim2.new(0.5, -25, 0, 0)
		img.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
		img.BackgroundTransparency = 0.2
		img.Image = ("rbxthumb://type=Asset&id=%d&w=150&h=150"):format(p.id)
		img.Parent = cuadro
		Instance.new("UICorner").Parent = img

		texto(cuadro, {
			Text = p.precio > 0 and ("R$ " .. conComas(p.precio)) or "—",
			Size = UDim2.new(1, 0, 0, 20), Position = UDim2.fromOffset(0, 50),
			TextColor3 = Color3.fromRGB(90, 255, 120),
		})
		cuadro.Parent = lado
		TweenService:Create(escala, TweenInfo.new(0.35, Enum.EasingStyle.Back), { Scale = 1 }):Play()
		task.wait(0.25)
	end
end

------------------------------------------------------------------ ENTRADAS
local function caminarHasta(modelo, velocidad)
	local hum = modelo:FindFirstChildOfClass("Humanoid")
	hum.WalkSpeed = velocidad or 14
	local pista = animar(modelo, "caminar", true)
	hum:MoveTo(FINAL)
	hum.MoveToFinished:Wait()
	pista:Stop(0.2)
end

local function moverAnclado(modelo, destino, segundos, estilo, direccion)
	local raiz = modelo.HumanoidRootPart
	raiz.Anchored = true
	local t = TweenService:Create(raiz, TweenInfo.new(segundos, estilo, direccion), { CFrame = destino })
	t:Play()
	t.Completed:Wait()
	raiz.Anchored = false
end

local ENTRADAS = {}

ENTRADAS.caminar = function(modelo)
	modelo:PivotTo(CFrame.new(INICIO) * MIRANDO_CAMARA)
	modelo.Parent = workspace
	caminarHasta(modelo, 14)
end

ENTRADAS.deslizar = function(modelo)
	modelo:PivotTo(CFrame.new(FINAL + Vector3.new(-40, 0, 0)) * MIRANDO_CAMARA)
	modelo.Parent = workspace
	local brillo = Instance.new("Sparkles")
	brillo.Parent = modelo.HumanoidRootPart
	moverAnclado(modelo, CFrame.new(FINAL) * MIRANDO_CAMARA, 0.8, Enum.EasingStyle.Quart, Enum.EasingDirection.Out)
	Debris:AddItem(brillo, 1.5)
end

ENTRADAS.meteoro = function(modelo)
	modelo:PivotTo(CFrame.new(FINAL + Vector3.new(0, 120, 40)) * MIRANDO_CAMARA)
	modelo.Parent = workspace
	local fuego = Instance.new("Fire")
	fuego.Size = 12
	fuego.Heat = 25
	fuego.Parent = modelo.HumanoidRootPart
	moverAnclado(modelo, CFrame.new(FINAL) * MIRANDO_CAMARA, 1.2, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	fuego:Destroy()
	local boom = Instance.new("Explosion")
	boom.Position = FINAL - Vector3.new(0, 3, 0)
	boom.BlastPressure = 0
	boom.DestroyJointRadiusPercent = 0
	boom.BlastRadius = 10
	boom.Parent = workspace
end

ENTRADAS.celebridad = function(modelo)
	modelo:PivotTo(CFrame.new(INICIO) * MIRANDO_CAMARA)
	modelo.Parent = workspace

	local confeti = Instance.new("ParticleEmitter")
	confeti.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	confeti.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 80, 80)),
		ColorSequenceKeypoint.new(0.5, Color3.fromRGB(255, 230, 80)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(80, 200, 255)),
	})
	confeti.Rate = 40
	confeti.Speed = NumberRange.new(6, 10)
	confeti.SpreadAngle = Vector2.new(60, 60)
	confeti.Parent = modelo.HumanoidRootPart

	-- flashes de cámaras de los paparazzi
	local seguir = true
	task.spawn(function()
		while seguir and modelo.Parent do
			local z = modelo.HumanoidRootPart.Position.Z + math.random(-6, 6)
			local x = (math.random() < 0.5) and -8.5 or 8.5
			local flash = parte({
				Size = Vector3.new(0.6, 0.6, 0.6), Position = Vector3.new(x, math.random(3, 6), z),
				Material = Enum.Material.Neon, Color = Color3.new(1, 1, 1), CanCollide = false, Parent = workspace,
			})
			local luz = Instance.new("PointLight")
			luz.Brightness = 8
			luz.Range = 16
			luz.Parent = flash
			Debris:AddItem(flash, 0.12)
			task.wait(math.random(5, 15) / 100)
		end
	end)

	caminarHasta(modelo, 8)
	seguir = false
	confeti.Enabled = false
	Debris:AddItem(confeti, 3)
end

------------------------------------------------------------------ SHOW
local function mostrar(item)
	local modelo, desc = crearAvatar(item.roblox)
	if not modelo then
		warn("[TikTok] " .. tostring(desc))
		return
	end
	print(("[TikTok] %s sale como %s (%s)"):format(item.nick or "?", item.roblox, item.entrada or "caminar"))

	local prendas = obtenerPrendas(desc)
	local entrada = ENTRADAS[item.entrada] or ENTRADAS.caminar

	local ok, err = pcall(function()
		entrada(modelo)
		local quieto = animar(modelo, "quieto", true)
		local contador, lados = crearCarteles(modelo, item.nick or item.roblox)
		animar(modelo, "saludar")
		mostrarPrendas(prendas, contador, lados)
		task.wait(1)
		local baile = animar(modelo, "bailar", true)
		task.wait(SEGUNDOS_POSANDO)
		baile:Stop()
		quieto:Stop()

		-- se desvanece
		for _, d in ipairs(modelo:GetDescendants()) do
			if d:IsA("BasePart") and d.Name ~= "HumanoidRootPart" then
				TweenService:Create(d, TweenInfo.new(0.6), { Transparency = 1 }):Play()
			elseif d:IsA("Decal") then
				TweenService:Create(d, TweenInfo.new(0.6), { Transparency = 1 }):Play()
			elseif d:IsA("BillboardGui") then
				d.Enabled = false
			end
		end
		task.wait(0.7)
	end)
	if not ok then
		warn("[TikTok] Error mostrando a " .. item.roblox .. ": " .. tostring(err))
	end
	modelo:Destroy()
end

local avisado = false
local function pedirSiguiente()
	local ok, res = pcall(HttpService.GetAsync, HttpService, PUENTE .. "/siguiente", true)
	if not ok then
		if not avisado then
			avisado = true
			warn("[TikTok] No conecta con el puente: " .. tostring(res))
			warn("[TikTok] ¿Abriste iniciar.bat? ¿Activaste 'Allow HTTP Requests' en Game Settings > Security?")
		end
		return nil
	end
	if avisado then
		print("[TikTok] Conectado con el puente ✅")
		avisado = false
	end
	local okJson, datos = pcall(HttpService.JSONDecode, HttpService, res)
	if okJson and type(datos) == "table" and datos.roblox then
		return datos
	end
	return nil
end

crearEscenario()
print("[TikTok] Escenario listo, esperando regalos...")

while true do
	local item = pedirSiguiente()
	if item then
		mostrar(item)
	else
		task.wait(1)
	end
end
