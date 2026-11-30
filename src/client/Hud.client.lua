local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local player = Players.LocalPlayer
local state = ReplicatedStorage:WaitForChild("Camera07")
local strike = state:WaitForChild("Strike")
local notice = state:WaitForChild("Notice")
local world = workspace:WaitForChild("Prison")
local bricks = world:WaitForChild("Bricks")

local INK = Color3.fromRGB(22, 33, 36)
local CARD = Color3.fromRGB(32, 48, 50)
local OFFWHITE = Color3.fromRGB(245, 237, 207)
local SOFT = Color3.fromRGB(196, 213, 201)
local GOLD = Color3.fromRGB(249, 194, 101)
local GREEN = Color3.fromRGB(133, 224, 171)
local RED = Color3.fromRGB(255, 146, 118)

local screen = Instance.new("ScreenGui")
screen.Name = "Camera07"
screen.ResetOnSpawn = false
screen.DisplayOrder = 5
screen.Parent = player:WaitForChild("PlayerGui")

local function panel(parent, name, color, size, position)
	local frame = Instance.new("Frame")
	frame.Name = name
	frame.BackgroundColor3 = color
	frame.BorderSizePixel = 0
	frame.Size = size
	frame.Position = position
	frame.Parent = parent
	return frame
end

local function round(frame, radius)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, radius)
	corner.Parent = frame
end

local function label(parent, name, size, position, textSize, color, bold)
	local text = Instance.new("TextLabel")
	text.Name = name
	text.Size = size
	text.Position = position
	text.BackgroundTransparency = 1
	text.TextColor3 = color
	text.Font = bold and Enum.Font.GothamBold or Enum.Font.GothamMedium
	text.TextSize = textSize
	text.TextXAlignment = Enum.TextXAlignment.Left
	text.TextYAlignment = Enum.TextYAlignment.Center
	text.Parent = parent
	return text
end

local card = panel(screen, "Cell status", INK, UDim2.new(1, -24, 0, 173), UDim2.fromOffset(12, 10))
card.BackgroundTransparency = .07
card.Active = true
round(card, 14)
local width = Instance.new("UISizeConstraint")
width.MaxSize = Vector2.new(365, 173)
width.Parent = card

local accent = panel(card, "Section stripe", GOLD, UDim2.fromOffset(4, 28), UDim2.fromOffset(11, 12))
round(accent, 2)
local title = label(card, "Title", UDim2.fromOffset(170, 26), UDim2.fromOffset(22, 10), 22, OFFWHITE, true)
title.Text = "КАМЕРА 07"
local badge = label(card, "Tokens", UDim2.fromOffset(80, 22), UDim2.new(1, -93, 0, 13), 14, GOLD, true)
badge.TextXAlignment = Enum.TextXAlignment.Right

local objective = label(card, "Team objective", UDim2.new(1, -28, 0, 20), UDim2.fromOffset(13, 44), 13, OFFWHITE, true)
local track = panel(card, "Progress track", CARD, UDim2.new(1, -26, 0, 6), UDim2.fromOffset(13, 69))
round(track, 3)
local fill = panel(track, "Progress fill", GOLD, UDim2.fromScale(0, 1), UDim2.fromScale(0, 0))
round(fill, 3)

local situation = label(card, "Inspection", UDim2.new(1, -25, 0, 21), UDim2.fromOffset(13, 81), 14, GOLD, true)
local kit = label(card, "Equipment", UDim2.new(1, -25, 0, 18), UDim2.fromOffset(13, 105), 13, SOFT, false)
local help = label(card, "Controls", UDim2.new(1, -25, 0, 35), UDim2.fromOffset(13, 129), 12, SOFT, false)
help.TextWrapped = true
help.TextYAlignment = Enum.TextYAlignment.Top

local toast = panel(screen, "Notification", INK, UDim2.new(1, -34, 0, 53), UDim2.new(.5, 0, .83, 0))
toast.AnchorPoint = Vector2.new(.5, .5)
toast.BackgroundTransparency = .07
round(toast, 12)
local toastWidth = Instance.new("UISizeConstraint")
toastWidth.MaxSize = Vector2.new(515, 53)
toastWidth.Parent = toast
local toastText = label(toast, "Message", UDim2.new(1, -26, 1, -6), UDim2.fromOffset(13, 3), 16, OFFWHITE, true)
toastText.TextWrapped = true
toastText.TextXAlignment = Enum.TextXAlignment.Center
toast.Visible = false

local target = label(screen, "Aim status", UDim2.fromOffset(218, 25), UDim2.new(.5, 0, .69, 0), 14, OFFWHITE, true)
target.AnchorPoint = Vector2.new(.5, .5)
target.TextXAlignment = Enum.TextXAlignment.Center
target.TextStrokeTransparency = .45
target.Visible = false

local aimGui = Instance.new("ScreenGui")
aimGui.Name = "Camera07Aim"
aimGui.ResetOnSpawn = false
aimGui.IgnoreGuiInset = true
aimGui.DisplayOrder = screen.DisplayOrder
aimGui.Parent = screen.Parent

local reticle = panel(aimGui, "Gamepad crosshair", OFFWHITE, UDim2.fromOffset(6, 6), UDim2.fromScale(.5, .5))
reticle.AnchorPoint = Vector2.new(.5, .5)
round(reticle, 3)
reticle.Visible = false

local highlight = Instance.new("Highlight")
highlight.FillColor = GOLD
highlight.FillTransparency = .78
highlight.OutlineColor = OFFWHITE
highlight.OutlineTransparency = .05
highlight.DepthMode = Enum.HighlightDepthMode.Occluded
highlight.Enabled = false
highlight.Parent = world

local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Include
rayParams.FilterDescendantsInstances = { world }

local function brickAt(point)
	local camera = workspace.CurrentCamera
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if not camera or not root or root.Position.Z >= 11.2 or root.Position.Z < -10.9
		or state:GetAttribute("Covered") or workspace:GetServerTimeNow() < (state:GetAttribute("LockedUntil") or 0)
		or player:GetAttribute("Escaped") then
		return nil
	end
	local ray = camera:ViewportPointToRay(point.X, point.Y)
	local hit = workspace:Raycast(ray.Origin, ray.Direction * 130, rayParams)
	local brick = hit and hit.Instance
	if brick and brick.Parent == bricks and (root.Position - brick.Position).Magnitude <= 13
		and (brick:GetAttribute("Health") or 0) > 0 then
		return brick
	end
	return nil
end

local lastTouch
local lastTouchTime = 0
local function aimPoint()
	local last = UserInputService:GetLastInputType()
	local gamepad = last.Name:match("^Gamepad") ~= nil
	if gamepad then
		local camera = workspace.CurrentCamera
		return camera and camera.ViewportSize / 2, true
	elseif last == Enum.UserInputType.Touch then
		return os.clock() < lastTouchTime + 1.3 and lastTouch or nil, false
	end
	return UserInputService:GetMouseLocation(), false
end

local function hitAt(point)
	local brick = point and brickAt(point)
	if brick then
		strike:FireServer(brick)
	end
end

UserInputService.InputBegan:Connect(function(input, consumed)
	if consumed then
		return
	end
	if input.UserInputType == Enum.UserInputType.MouseButton1 then
		hitAt(UserInputService:GetMouseLocation())
	elseif input.KeyCode == Enum.KeyCode.ButtonR2 then
		local camera = workspace.CurrentCamera
		hitAt(camera and camera.ViewportSize / 2)
	end
end)

UserInputService.TouchTap:Connect(function(positions, consumed)
	if not consumed then
		lastTouch = positions[1]
		lastTouchTime = os.clock()
		hitAt(lastTouch)
	end
end)

local toastUntil = 0
notice.OnClientEvent:Connect(function(message)
	toastText.Text = message
	toastUntil = os.clock() + 4
	toast.Visible = true
end)

local refreshAt = 0
RunService.RenderStepped:Connect(function()
	local localTime = os.clock()
	if localTime < refreshAt then
		return
	end
	refreshAt = localTime + .07
	toast.Visible = localTime < toastUntil
	local now = workspace:GetServerTimeNow()
	local phase = state:GetAttribute("Phase")
	local seconds = math.max(0, math.ceil((state:GetAttribute("PhaseEnd") or now) - now))
	local locked = math.max(0, math.ceil((state:GetAttribute("LockedUntil") or 0) - now))
	local isCovered = state:GetAttribute("Covered")
	local goal = state:GetAttribute("Goal") or 9
	local cleared = state:GetAttribute("Cleared") or 0
	local passage = state:GetAttribute("PassageOpen")
	local escaped = player:GetAttribute("Escaped")
	local point, gamepad = aimPoint()

	badge.Text = string.format("%d жет.", player:GetAttribute("Tokens") or 0)
	kit.Text = string.format("%s   /   штора %s", player:GetAttribute("Tool") or "Ложка", isCovered and "опущена" or "поднята")
	fill.Size = UDim2.fromScale(math.clamp(cleared / goal, 0, 1), 1)
	fill.BackgroundColor3 = passage and GREEN or GOLD

	if phase == "WON" then
		objective.Text = "Вся команда на свободе!"
	elseif escaped then
		objective.Text = string.format("Спаслись %d из %d. Жди друзей во дворе.",
			state:GetAttribute("EscapedCount") or 0, state:GetAttribute("TeamSize") or 1)
	elseif passage then
		objective.Text = "Проход открыт. В тоннеле направо."
	else
		objective.Text = string.format("Квадрат 3 × 3 от пола   ·   %d/%d", cleared, goal)
	end

	if phase == "WON" then
		situation.TextColor3 = GREEN
		situation.Text = string.format("Следующий раунд через %d сек.", seconds)
	elseif locked > 0 then
		situation.TextColor3 = RED
		situation.Text = string.format("Штраф · Разборка через %d сек.", locked)
	elseif phase == "WARNING" then
		situation.TextColor3 = RED
		situation.Text = string.format("Проверка через %d сек. · Опусти штору!", seconds)
	elseif phase == "APPROACH" or phase == "CHECK" then
		situation.TextColor3 = RED
		situation.Text = "Пломба проверяет камеру"
	elseif phase == "LEAVE" then
		situation.TextColor3 = GOLD
		situation.Text = "Пломба возвращается на пост"
	else
		situation.TextColor3 = GOLD
		situation.Text = string.format("До тревоги %d сек.", seconds)
	end
	accent.BackgroundColor3 = situation.TextColor3

	if phase == "WON" or escaped then
		help.Text = "Жетоны и инструменты обновятся в новом раунде."
	elseif passage then
		help.Text = "Пройди через стену до зелёной двери и нажми «Выбраться»."
	elseif isCovered then
		help.Text = "Подними штору у ящика «Бельё», чтобы продолжить разборку."
	else
		local inputType = UserInputService:GetLastInputType()
		local control = gamepad and "RT" or (inputType == Enum.UserInputType.Touch and "Касание" or "ЛКМ")
		help.Text = control .. " по кирпичу · Инструменты в мастерской · Штора у ящика «Бельё»"
	end
	local brick = point and brickAt(point)
	highlight.Adornee = brick
	highlight.Enabled = brick ~= nil
	target.Visible = brick ~= nil
	reticle.Visible = gamepad and not escaped and phase ~= "WON"
	if brick then
		target.Text = string.format("Прочность кирпича %d/%d", brick:GetAttribute("Health"), brick:GetAttribute("MaxHealth") or 5)
	end
end)
