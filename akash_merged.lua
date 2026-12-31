repeat task.wait() until game:IsLoaded()

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local StarterGui = game:GetService("StarterGui")

local player = Players.LocalPlayer
local camera = workspace.CurrentCamera

local RED = RED or Color3.fromRGB(255, 0, 0)
local YELLOW = Color3.fromRGB(255, 255, 0)
local BLUE = Color3.fromRGB(0, 120, 255)
local WHITE = Color3.fromRGB(255, 255, 255)
local CASH_GREEN = Color3.fromRGB(50, 255, 80)
local PRINTER_GREEN = Color3.fromRGB(0, 255, 0)

local make = make or function(class, props, parent)
	local obj = Instance.new(class)
	for k, v in pairs(props or {}) do obj[k] = v end
	if parent then obj.Parent = parent end
	return obj
end

local gui = gui or (function()
	local pg = player:WaitForChild("PlayerGui")
	local existing = pg:FindFirstChild("AkashMenu")
	if existing then return existing end
	local sg = make("ScreenGui", { Name = "AkashMenu", ResetOnSpawn = false }, pg)
	local frame = make("Frame", {
		Name = "Main",
		Size = UDim2.fromOffset(320, 380),
		Position = UDim2.new(0, 20, 0.5, -190),
		BackgroundColor3 = Color3.fromRGB(20, 20, 24)
	}, sg)
	make("TextLabel", {
		Size = UDim2.new(1, 0, 0, 42),
		BackgroundTransparency = 1,
		Text = "AKASH MENU",
		TextColor3 = RED,
		TextSize = 32,
		Font = Enum.Font.GothamBold
	}, frame)
	return sg
end)()

local main = main or gui:FindFirstChild("Main") or gui:FindFirstChildOfClass("Frame")

pages = pages or {}
if not pages.Main then
	pages.Main = make("ScrollingFrame", {
		Name = "MainPage",
		Position = UDim2.fromOffset(10, 50),
		Size = UDim2.new(1, -20, 1, -60),
		BackgroundTransparency = 1,
		ScrollBarThickness = 6,
		CanvasSize = UDim2.fromOffset(0, 0),
		AutomaticCanvasSize = Enum.AutomaticSize.Y
	}, main)
end
if not pages.Settings then
	pages.Settings = make("Frame", {
		Name = "SettingsPage",
		Position = UDim2.fromOffset(10, 50),
		Size = UDim2.new(1, -20, 1, -60),
		BackgroundTransparency = 1,
		Visible = false
	}, main)
end

local function ensureScrolling(container)
	if not container then return end
	if container:IsA("ScrollingFrame") then
		container.ScrollBarThickness = container.ScrollBarThickness > 0 and container.ScrollBarThickness or 6
		container.AutomaticCanvasSize = Enum.AutomaticSize.Y
	end
	if not container:FindFirstChildOfClass("UIListLayout") then
		make("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }, container)
	end
end
ensureScrolling(pages.Main)

local row = row or function(parent)
	local r = make("Frame", { Size = UDim2.new(1, -8, 0, 48), BackgroundColor3 = Color3.fromRGB(32, 32, 38) }, parent)
	make("UICorner", { CornerRadius = UDim.new(0, 8) }, r)
	return r
end

local box = box or function(class, props, parent)
	props = props or {}
	props.BackgroundColor3 = props.BackgroundColor3 or Color3.fromRGB(50, 50, 58)
	props.TextColor3 = props.TextColor3 or WHITE
	props.Font = props.Font or Enum.Font.GothamBold
	props.TextSize = props.TextSize or 14
	local obj = make(class, props, parent)
	make("UICorner", { CornerRadius = UDim.new(0, 6) }, obj)
	return obj
end

local text = text or function(class, parent, txt, pos, size, color, tSize)
	return make(class, {
		Text = txt, Position = pos, Size = size,
		TextColor3 = color or WHITE, TextSize = tSize or 15,
		Font = Enum.Font.GothamBold, BackgroundTransparency = 1
	}, parent)
end

local toggle = toggle or function(parent, label, cb)
	local r = row(parent)
	local state = false
	local btn = box("TextButton", {
		Text = label .. ": OFF",
		Size = UDim2.new(1, -16, 1, -10),
		Position = UDim2.fromOffset(8, 5)
	}, r)
	btn.Activated:Connect(function()
		state = not state
		btn.Text = label .. (state and ": ON" or ": OFF")
		if cb then cb(state) end
	end)
end

local show = show or function(name)
	for k, page in pairs(pages) do
		if typeof(page) == "Instance" and page:IsA("GuiObject") then
			page.Visible = (k == name)
		end
	end
end

-- Aimbot config (matching message 2.txt)
local LOCK_RADIUS = 150
local TARGET_PART = "Head"
local MAX_DISTANCE = 500
local teamCheck = false

local aimEnabled = false
local isTrackingActive = false
local currentTarget = nil

-- ESP config
local espEnabled = true
local wantedEnabled = true
local lawEnabled = true
local cashEnabled = true
local printerEnabled = true
local nameMode = "displayname"
local lawTeams = { Police = true, Military = true, Mi5 = true }

pcall(function()
	StarterGui:SetCore("SendNotification", { Title = "System Notification", Text = "Author: SynX2025 (Merged)", Duration = 5 })
end)

-- FOV Circle Gui
local aimGui = Instance.new("ScreenGui")
aimGui.Name = "InstantLockGui"
aimGui.ResetOnSpawn = false
aimGui.Enabled = aimEnabled
aimGui.Parent = player:WaitForChild("PlayerGui")

local fovCircle = Instance.new("Frame")
fovCircle.Name = "FOVCircle"
fovCircle.AnchorPoint = Vector2.new(0.5, 0.5)
fovCircle.Position = UDim2.new(0.5, 0, 0.5, 0)
fovCircle.Size = UDim2.new(0, LOCK_RADIUS * 2, 0, LOCK_RADIUS * 2)
fovCircle.BackgroundTransparency = 1
fovCircle.Parent = aimGui

local uiCorner = Instance.new("UICorner")
uiCorner.CornerRadius = UDim.new(1, 0)
uiCorner.Parent = fovCircle

local uiStroke = Instance.new("UIStroke")
uiStroke.Thickness = 2
uiStroke.Color = Color3.fromRGB(255, 0, 0)
uiStroke.Transparency = 0.3
uiStroke.Parent = fovCircle

local function addSwitch(labelText, defaultState, accentColor, onChange)
	local r = row(pages.Main)
	local color = accentColor or RED
	local sw = box("TextButton", { Text = "", Position = UDim2.fromOffset(10, 9), Size = UDim2.fromOffset(52, 30) }, r)
	local knob = make("Frame", {
		Position = UDim2.fromOffset(defaultState and 26 or 4, 4),
		Size = UDim2.fromOffset(22, 22),
		BackgroundColor3 = defaultState and color or WHITE
	}, sw)
	make("UICorner", { CornerRadius = UDim.new(1, 0) }, knob)
	local lbl = text("TextLabel", r, labelText .. (defaultState and ": ON" or ": OFF"), UDim2.fromOffset(74, 0), UDim2.new(1, -80, 1, 0), defaultState and color or WHITE, 15)
	lbl.TextXAlignment = Enum.TextXAlignment.Left

	local state = defaultState
	local function setState(newState, silent)
		state = newState
		knob.Position = UDim2.fromOffset(state and 26 or 4, 4)
		knob.BackgroundColor3 = state and color or WHITE
		lbl.Text = labelText .. (state and ": ON" or ": OFF")
		lbl.TextColor3 = state and color or WHITE
		if not silent and onChange then onChange(state) end
	end
	sw.Activated:Connect(function() setState(not state) end)
	return setState
end

-- ESP helpers
local function getCashValue(plr)
	local stats = plr:FindFirstChild("leaderstats")
	local cash = stats and stats:FindFirstChild("Dosh")
	if cash and (cash:IsA("IntValue") or cash:IsA("NumberValue")) then return cash.Value end
end

local function getRoleColor(plr)
	local stats = plr:FindFirstChild("Stats")
	if wantedEnabled then
		local wanted = stats and stats:FindFirstChild("Wanted")
		if wanted and wanted:IsA("BoolValue") and wanted.Value then return RED end
	end
	local team = stats and stats:FindFirstChild("Team")
	if team and team:IsA("StringValue") then
		if team.Value == "Prime Minister" then return YELLOW end
		if lawEnabled and lawTeams[team.Value] then return BLUE end
	end
	return WHITE
end

local function applyHighlight(char, color)
	if not char:IsDescendantOf(workspace) then return end
	local hl = char:FindFirstChild("GetReal") or Instance.new("Highlight")
	hl.Name, hl.DepthMode, hl.Parent = "GetReal", Enum.HighlightDepthMode.AlwaysOnTop, char
	hl.FillColor, hl.OutlineColor, hl.Enabled = color, color, espEnabled
end

local function applyNameESP(plr, color)
	local char = plr.Character
	local head = char and char:FindFirstChild("Head")
	if not head then return end

	local bb = head:FindFirstChild("NameESP")
	if not bb then
		bb = Instance.new("BillboardGui")
		bb.Name, bb.Size, bb.AlwaysOnTop = "NameESP", UDim2.new(0, 200, 0, 76), true
		local nameLbl = Instance.new("TextLabel")
		nameLbl.Name, nameLbl.BackgroundTransparency = "NameLabel", 1
		nameLbl.Size, nameLbl.Position = UDim2.new(1, 0, 0, 24), UDim2.fromOffset(0, 24)
		nameLbl.Font, nameLbl.TextSize, nameLbl.TextStrokeTransparency = Enum.Font.SourceSansBold, 16, 0.5
		nameLbl.Parent, bb.Parent = bb, head
	end

	local nameLbl = bb:FindFirstChild("NameLabel")
	if not nameLbl then return end
	local myRoot = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	local dist = myRoot and (myRoot.Position - head.Position).Magnitude or 0
	local nameText = nameMode == "username" and plr.Name or (nameMode == "both" and string.format("%s (%s)", plr.DisplayName, plr.Name) or plr.DisplayName)

	nameLbl.Text = string.format("%s [%dm]", nameText, math.floor(dist))
	nameLbl.TextColor3 = color
	nameLbl.Visible = espEnabled
	bb.StudsOffset = Vector3.new(0, 2 + math.clamp(dist / 50, 0, 5), 0)

	local showWanted = espEnabled and wantedEnabled and color == RED
	local wantedLbl = bb:FindFirstChild("WantedLabel")
	if showWanted and not wantedLbl then
		wantedLbl = Instance.new("TextLabel")
		wantedLbl.Name, wantedLbl.BackgroundTransparency, wantedLbl.Text = "WantedLabel", 1, "WANTED"
		wantedLbl.Size, wantedLbl.Position = UDim2.new(1, 0, 0, 26), UDim2.fromOffset(0, -2)
		wantedLbl.Font, wantedLbl.TextSize, wantedLbl.TextColor3, wantedLbl.TextStrokeTransparency = Enum.Font.GothamBold, 24, RED, 0.15
		wantedLbl.Parent = bb
	end
	if wantedLbl then wantedLbl.Visible = showWanted end

	local cashVal = getCashValue(plr)
	local showCash = espEnabled and cashEnabled and cashVal ~= nil and dist <= 100
	local cashLbl = bb:FindFirstChild("CashLabel")
	if showCash and not cashLbl then
		cashLbl = Instance.new("TextLabel")
		cashLbl.Name, cashLbl.BackgroundTransparency = "CashLabel", 1
		cashLbl.Size, cashLbl.Position = UDim2.new(1, 0, 0, 22), UDim2.fromOffset(0, 48)
		cashLbl.Font, cashLbl.TextSize, cashLbl.TextColor3, cashLbl.TextStrokeTransparency = Enum.Font.GothamBold, 18, CASH_GREEN, 0.2
		cashLbl.Parent = bb
	end
	if cashLbl then
		if showCash then cashLbl.Text = "£" .. tostring(cashVal) end
		cashLbl.Visible = showCash
	end
end

local laptopsFolder, printerChildConn, trackedPrinters = nil, nil, {}

local function clearPrinterVisuals(model)
	if not model then return end
	local old = model:FindFirstChild("PrinterHighlight")
	if old then old:Destroy() end
	local mainPart = model.PrimaryPart or model:FindFirstChild("Main")
	local oldLabel = mainPart and mainPart:FindFirstChild("PrinterLabel")
	if oldLabel then oldLabel:Destroy() end
end

local function applyPrinterESP(model)
	if not model:IsA("Model") or not model.Name:lower():find("money printer", 1, true) then return end
	trackedPrinters[model] = true
	if not (espEnabled and printerEnabled) then clearPrinterVisuals(model) return end

	local hl = model:FindFirstChild("PrinterHighlight") or Instance.new("Highlight")
	hl.Name, hl.Adornee, hl.FillColor, hl.OutlineColor = "PrinterHighlight", model, RED, RED
	hl.FillTransparency, hl.OutlineTransparency, hl.DepthMode, hl.Parent = 0.3, 0, Enum.HighlightDepthMode.AlwaysOnTop, model
	hl.Enabled = true

	local mainPart = model.PrimaryPart or model:FindFirstChild("Main")
	if not mainPart then return end
	local bGui = mainPart:FindFirstChild("PrinterLabel")
	if not bGui then
		bGui = Instance.new("BillboardGui")
		bGui.Name, bGui.Adornee, bGui.Size, bGui.StudsOffset, bGui.AlwaysOnTop, bGui.Parent = "PrinterLabel", mainPart, UDim2.fromOffset(200, 35), Vector3.new(0, 3, 0), true, mainPart
		local lbl = Instance.new("TextLabel")
		lbl.Name, lbl.Size, lbl.BackgroundTransparency, lbl.Text = "Label", UDim2.fromScale(1, 1), 1, "MONEY PRINTER"
		lbl.TextColor3, lbl.TextStrokeTransparency, lbl.Font, lbl.TextSize, lbl.Parent = PRINTER_GREEN, 0, Enum.Font.GothamBold, 20, bGui
	end
	bGui.Enabled = true
end

local function refreshPrinters()
	if not laptopsFolder then return end
	for model in pairs(trackedPrinters) do
		if model.Parent ~= laptopsFolder then trackedPrinters[model] = nil else applyPrinterESP(model) end
	end
	for _, model in ipairs(laptopsFolder:GetChildren()) do
		if not trackedPrinters[model] then applyPrinterESP(model) end
	end
end

local function refreshPlayersESP()
	for _, plr in ipairs(Players:GetPlayers()) do
		if plr ~= player and plr.Character then
			local color = getRoleColor(plr)
			applyHighlight(plr.Character, color)
			applyNameESP(plr, color)
		end
	end
end

local function cleanupAllESP()
	for _, plr in ipairs(Players:GetPlayers()) do
		local char = plr.Character
		if char then
			local hl = char:FindFirstChild("GetReal")
			if hl then hl:Destroy() end
			local bb = char:FindFirstChild("Head") and char.Head:FindFirstChild("NameESP")
			if bb then bb:Destroy() end
		end
	end
	for model in pairs(trackedPrinters) do
		clearPrinterVisuals(model)
		trackedPrinters[model] = nil
	end
end

-- UI Controls
local setAimEnabled = addSwitch("Aim Bot", aimEnabled, RED, function(state)
	aimEnabled = state
	aimGui.Enabled = state
	isTrackingActive = false
	currentTarget = nil
end)

local setEspEnabled = addSwitch("ESP Display", espEnabled, WHITE, function(state)
	espEnabled = state
	refreshPlayersESP()
	refreshPrinters()
end)
addSwitch("Wanted", wantedEnabled, RED, function(state) wantedEnabled = state; refreshPlayersESP() end)
addSwitch("Law Enforcement", lawEnabled, BLUE, function(state) lawEnabled = state; refreshPlayersESP() end)
addSwitch("Cash", cashEnabled, CASH_GREEN, function(state) cashEnabled = state; refreshPlayersESP() end)
addSwitch("Printers", printerEnabled, PRINTER_GREEN, function(state) printerEnabled = state; refreshPrinters() end)

local nameRow = row(pages.Main)
local nameBtn = box("TextButton", { Text = "Name Mode: " .. nameMode, Position = UDim2.fromOffset(10, 6), Size = UDim2.new(1, -20, 1, -12) }, nameRow)
local function cycleNameMode()
	nameMode = nameMode == "displayname" and "username" or (nameMode == "username" and "both" or "displayname")
	nameBtn.Text = "Name Mode: " .. nameMode
	refreshPlayersESP()
end
nameBtn.Activated:Connect(cycleNameMode)

-- Aimbot target search (same as message 2.txt)
local function findTargetInRadius()
	local screenCenter = Vector2.new(camera.ViewportSize.X / 2, camera.ViewportSize.Y / 2)
	local closestTarget = nil
	local shortestDistance = LOCK_RADIUS

	for _, plr in ipairs(Players:GetPlayers()) do
		if plr ~= player and not (teamCheck and player.Team and plr.Team == player.Team) and plr.Character then
			local targetPart = plr.Character:FindFirstChild(TARGET_PART)
			local humanoid = plr.Character:FindFirstChildOfClass("Humanoid")
			local localRoot = player.Character and player.Character:FindFirstChild("HumanoidRootPart")

			if targetPart and humanoid and humanoid.Health > 0 and localRoot then
				local distanceBetween = (targetPart.Position - localRoot.Position).Magnitude
				if distanceBetween <= MAX_DISTANCE then
					local screenPos, onScreen = camera:WorldToViewportPoint(targetPart.Position)
					if onScreen then
						local screenDistance = (screenCenter - Vector2.new(screenPos.X, screenPos.Y)).Magnitude
						if screenDistance < shortestDistance then
							shortestDistance = screenDistance
							closestTarget = targetPart
						end
					end
				end
			end
		end
	end
	return closestTarget
end

local function isRightClick(input)
	return input.UserInputType == Enum.UserInputType.MouseButton2
end

local inputBeganConn = UIS.InputBegan:Connect(function(input, processed)
	if input.KeyCode == Enum.KeyCode.RightShift or input.KeyCode == Enum.KeyCode.RightControl then
		gui.Enabled = not gui.Enabled
		return
	end
	if processed then return end

	if input.KeyCode == Enum.KeyCode.F1 or input.UserInputType == Enum.UserInputType.MouseButton3 then
		setAimEnabled(not aimEnabled)
		return
	elseif input.KeyCode == Enum.KeyCode.RightBracket then
		setEspEnabled(not espEnabled)
		return
	elseif input.KeyCode == Enum.KeyCode.LeftBracket then
		cycleNameMode()
		return
	end

	if aimEnabled and isRightClick(input) then
		isTrackingActive = true
		currentTarget = nil
	end
end)

local inputEndedConn = UIS.InputEnded:Connect(function(input)
	if isRightClick(input) then
		isTrackingActive = false
		currentTarget = nil
	end
end)

task.spawn(function()
	laptopsFolder = workspace:WaitForChild("Laptops", 10)
	if not laptopsFolder then return end
	refreshPrinters()
	printerChildConn = laptopsFolder.ChildAdded:Connect(function(child)
		task.delay(0.1, function() if child.Parent == laptopsFolder then applyPrinterESP(child) end end)
	end)
end)

local cashConnections = {}
local function bindCashListener(plr)
	if plr == player then return end
	task.spawn(function()
		local stats = plr:WaitForChild("leaderstats", 15)
		local cash = stats and stats:WaitForChild("Dosh", 15)
		if not cash then return end
		if cashConnections[plr] then cashConnections[plr]:Disconnect() end
		cashConnections[plr] = cash:GetPropertyChangedSignal("Value"):Connect(function()
			if plr.Character then applyNameESP(plr, getRoleColor(plr)) end
		end)
	end)
end
for _, plr in ipairs(Players:GetPlayers()) do bindCashListener(plr) end
local playerAddedConn = Players.PlayerAdded:Connect(bindCashListener)
local playerRemovingConn = Players.PlayerRemoving:Connect(function(plr)
	if cashConnections[plr] then cashConnections[plr]:Disconnect(); cashConnections[plr] = nil end
end)

-- Instant rendering layer (per frame, sticky lock like message 2.txt)
local renderConn = RunService.RenderStepped:Connect(function()
	camera = workspace.CurrentCamera
	if not camera then return end

	if aimEnabled and isTrackingActive then
		if not currentTarget or not currentTarget.Parent then
			currentTarget = findTargetInRadius()
		else
			local character = currentTarget.Parent
			local humanoid = character and character:FindFirstChildOfClass("Humanoid")
			local localRoot = player.Character and player.Character:FindFirstChild("HumanoidRootPart")

			if not humanoid or humanoid.Health <= 0 or not localRoot then
				currentTarget = nil
			else
				local distanceBetween = (currentTarget.Position - localRoot.Position).Magnitude
				if distanceBetween > MAX_DISTANCE then
					currentTarget = nil
				end
			end
		end

		if currentTarget and currentTarget.Parent then
			local character = currentTarget.Parent
			local humanoid = character and character:FindFirstChildOfClass("Humanoid")
			local localRoot = player.Character and player.Character:FindFirstChild("HumanoidRootPart")

			if humanoid and humanoid.Health > 0 and localRoot then
				local distanceBetween = (currentTarget.Position - localRoot.Position).Magnitude
				if distanceBetween <= MAX_DISTANCE then
					camera.CFrame = CFrame.lookAt(camera.CFrame.Position, currentTarget.Position)
				else
					currentTarget = nil
				end
			else
				currentTarget = nil
			end
		end
	else
		currentTarget = nil
	end
end)

local elapsed = 0
local heartbeatConn = RunService.Heartbeat:Connect(function(dt)
	elapsed += dt
	if elapsed >= 0.5 then elapsed = 0; refreshPlayersESP() end
end)

gui.Destroying:Connect(function()
	inputBeganConn:Disconnect(); inputEndedConn:Disconnect(); renderConn:Disconnect(); heartbeatConn:Disconnect()
	playerAddedConn:Disconnect(); playerRemovingConn:Disconnect()
	if printerChildConn then printerChildConn:Disconnect() end
	for plr, conn in pairs(cashConnections) do conn:Disconnect(); cashConnections[plr] = nil end
	cleanupAllESP()
	aimGui:Destroy()
end)

toggle(pages.Settings, "Big title", function(on)
	local lbl = main and main:FindFirstChildOfClass("TextLabel")
	if lbl then lbl.TextSize = on and 38 or 32 end
end)

refreshPlayersESP()
show("Main")
```[cite: 3, 4]

Loadstring call wahi rakhna:
```lua
loadstring(game:HttpGet("https://raw.githubusercontent.com/akashchaudhary7278-glitch/akash-scripts/refs/heads/main/akash_merged.lua"))()
