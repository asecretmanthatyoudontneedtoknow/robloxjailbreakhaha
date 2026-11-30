local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Debris = game:GetService("Debris")
local Lighting = game:GetService("Lighting")

local Rules = require(script.Parent.Rules)
local Guard = require(script.Parent.Guard)

local world = workspace:WaitForChild("Prison")
local bricks = world:WaitForChild("Bricks")
local markers = world:WaitForChild("Markers")
local cover = world:WaitForChild("Cover")
local passageLock = world:WaitForChild("PassageLock")
local lamp = world:WaitForChild("InspectionLight")
local gate = world:WaitForChild("Gate")
local guard = Guard.new(world)
local random = Random.new()

Lighting.ClockTime = 17
Lighting.Brightness = 1.35
Lighting.Ambient = Color3.fromRGB(105, 112, 123)
Lighting.OutdoorAmbient = Color3.fromRGB(147, 153, 155)

local gameState = Instance.new("Folder")
gameState.Name = "Camera07"
gameState:SetAttribute("Goal", Rules.passageSize ^ 2)
gameState:SetAttribute("BrickCount", Rules.rows * Rules.columns)

local strike = Instance.new("RemoteEvent")
strike.Name = "Strike"
strike.Parent = gameState

local notice = Instance.new("RemoteEvent")
notice.Name = "Notice"
notice.Parent = gameState

local brickByIndex = {}
local indexByBrick = {}
local baseColor = {}
for row = 1, Rules.rows do
	for column = 1, Rules.columns do
		local brick = bricks:WaitForChild(string.format("R%dC%d", row, column))
		local index = Rules.index(row, column)
		brickByIndex[index] = brick
		indexByBrick[brick] = index
		baseColor[brick] = brick.Color
	end
end

local gatePositions = {}
for _, bar in gate:GetChildren() do
	if bar:IsA("BasePart") then
		gatePositions[bar] = bar.CFrame
	end
end

local function setGate(open)
	local shift = open and Vector3.new(5.1, 0, 0) or Vector3.zero
	for bar, original in gatePositions do
		bar.CFrame = original + shift
	end
end

local function makePrompt(marker, action, object, key, pad, distance)
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = action
	prompt.ObjectText = object
	prompt.KeyboardKeyCode = key
	prompt.GamepadKeyCode = pad
	prompt.MaxActivationDistance = distance
	prompt.RequiresLineOfSight = false
	prompt.Parent = marker
	return prompt
end

local coverPrompt = makePrompt(markers.Laundry, "Опустить", "Штора для белья", Enum.KeyCode.Q, Enum.KeyCode.ButtonY, 8)
local exitPrompt = makePrompt(markers.Exit, "Выбраться", "Выход", Enum.KeyCode.E, Enum.KeyCode.ButtonX, 7)
local profiles = {}
local wall
local covered = false
local flagged = false
local lockedUntil = 0
local phase = "IDLE"
local phaseStart = 0
local phaseEnd = 0
local round = 0

local function clock()
	return workspace:GetServerTimeNow()
end

local function tell(player, message)
	notice:FireClient(player, message)
end

local function syncPlayer(player, profile)
	player:SetAttribute("Tokens", profile.coins)
	player:SetAttribute("Tool", Rules.tools[profile.level].name)
	player:SetAttribute("Escaped", profile.escaped)
end

local function characterRoot(player)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if root and humanoid and humanoid.Health > 0 then
		return root
	end
	return nil
end

local function movePlayer(player, target)
	local root = characterRoot(player)
	if root then
		root.AssemblyLinearVelocity = Vector3.zero
		root.AssemblyAngularVelocity = Vector3.zero
		player.Character:PivotTo(target)
	end
end

local function isCell(root)
	local pos = root.Position
	return math.abs(pos.X) < 15.3 and pos.Z >= -10.9 and pos.Z < 11.2 and pos.Y > 0 and pos.Y < 12.5
end

local function isNear(root, marker, distance)
	return (root.Position - marker.Position).Magnitude <= distance
end

local function canUseCell(player, marker, distance)
	local profile = profiles[player]
	local root = characterRoot(player)
	return profile and not profile.escaped and phase ~= "WON" and root
		and isCell(root) and isNear(root, marker, distance)
end

local function renderBrick(index)
	local brick = brickByIndex[index]
	local health = wall.health[index]
	local solid = health > 0
	brick:SetAttribute("Health", health)
	brick:SetAttribute("MaxHealth", Rules.brickHealth)
	brick.Transparency = solid and 0 or 1
	brick.CanCollide = solid
	brick.CanQuery = solid
	brick.CastShadow = solid
	brick.Color = baseColor[brick]:Lerp(Color3.fromRGB(61, 40, 34), (1 - health / Rules.brickHealth) * .72)
end

local function renderProgress()
	local open = wall.best == Rules.passageSize ^ 2
	passageLock.CanCollide = not open
	passageLock.CanQuery = false
	exitPrompt.Enabled = open and phase ~= "WON"
	gameState:SetAttribute("PassageOpen", open)
	gameState:SetAttribute("Cleared", wall.best)
	gameState:SetAttribute("Removed", wall.removed)
end

local function setCovered(value)
	covered = value
	cover.Material = Enum.Material.Fabric
	cover.Size = Vector3.new(18.5, value and 12 or .33, .16)
	cover.Position = Vector3.new(0, value and 6.4 or 12.25, 10.17)
	cover.CanQuery = value
	cover.Sign.Enabled = value
	coverPrompt.ActionText = value and "Поднять" or "Опустить"
	gameState:SetAttribute("Covered", value)
end

local function setPhase(value, now, duration)
	phase = value
	phaseStart = now
	phaseEnd = now + duration
	gameState:SetAttribute("PhaseEnd", phaseEnd)
	gameState:SetAttribute("Phase", phase)
	local color = Color3.fromRGB(225, 189, 114)
	if value == "WARNING" then
		color = Color3.fromRGB(255, 146, 65)
	elseif value == "APPROACH" or value == "CHECK" or value == "LEAVE" then
		color = Color3.fromRGB(241, 83, 63)
	elseif value == "WON" then
		color = Color3.fromRGB(124, 250, 164)
	end
	lamp.Color = color
	lamp.Glow.Color = color
end

local function resetRound(now, active)
	round += 1
	wall = Rules.newWall(random:NextInteger(1, Rules.passageSize * Rules.columns))
	flagged = false
	lockedUntil = 0
	gameState:SetAttribute("Round", round)
	gameState:SetAttribute("LockedUntil", lockedUntil)
	for index in brickByIndex do
		renderBrick(index)
	end
	setCovered(false)
	setGate(false)
	guard:pose(-21, false, now, false)
	setPhase(active and "QUIET" or "IDLE", now, 42)
	renderProgress()
	for player, profile in profiles do
		profile.coins = 0
		profile.level = 1
		profile.escaped = false
		profile.lastStrike = 0
		syncPlayer(player, profile)
		movePlayer(player, markers.Cell.CFrame * CFrame.Angles(0, math.pi, 0))
	end
	gameState:SetAttribute("EscapedCount", 0)
end

local function giveFine(now)
	if flagged then
		return
	end
	flagged = true
	lockedUntil = now + 12
	gameState:SetAttribute("LockedUntil", lockedUntil)
	notice:FireAllClients("Пломба заметил следы! У стены штраф и 12 сек. простоя.")
	for player, profile in profiles do
		local root = characterRoot(player)
		if not profile.escaped and root and isCell(root) then
			profile.coins = math.max(0, profile.coins - 6)
			syncPlayer(player, profile)
		end
	end
end

local function inspect(now)
	if not covered then
		for _, health in wall.health do
			if health < Rules.brickHealth then
				giveFine(now)
				return
			end
		end
	end
end

coverPrompt.Triggered:Connect(function(player)
	if not canUseCell(player, markers.Laundry, 9) then
		return
	end
	setCovered(not covered)
	if phase == "CHECK" then
		inspect(clock())
	end
end)

for level = 2, #Rules.tools do
	local tool = Rules.tools[level]
	local marker = level == 2 and markers.Crowbar or markers.Hammer
	local key = level == 2 and Enum.KeyCode.E or Enum.KeyCode.F
	local pad = level == 2 and Enum.KeyCode.ButtonX or Enum.KeyCode.ButtonB
	local prompt = makePrompt(marker, "Купить", string.format("%s · %d жет.", tool.name, tool.cost), key, pad, 6)
	prompt.Triggered:Connect(function(player)
		if not canUseCell(player, marker, 7) then
			return
		end
		local profile = profiles[player]
		local bought, message = Rules.purchase(profile, level)
		if bought then
			syncPlayer(player, profile)
		end
		tell(player, message)
	end)
end

local function countTeam(now)
	local total, escaped = 0, 0
	for _, profile in profiles do
		total += 1
		if profile.escaped then
			escaped += 1
		end
	end
	gameState:SetAttribute("TeamSize", total)
	gameState:SetAttribute("EscapedCount", escaped)
	if total == 0 then
		if phase ~= "IDLE" then
			resetRound(now, false)
		end
	elseif escaped == total and phase ~= "WON" then
		exitPrompt.Enabled = false
		setGate(false)
		guard:pose(-21, false, now, false)
		setPhase("WON", now, 12)
	end
end

exitPrompt.Triggered:Connect(function(player)
	local profile = profiles[player]
	local root = characterRoot(player)
	if not profile or profile.escaped or phase == "WON" or not root
		or wall.best < Rules.passageSize ^ 2
		or root.Position.Z < 20 or not isNear(root, markers.Exit, 7) then
		return
	end
	profile.escaped = true
	syncPlayer(player, profile)
	movePlayer(player, markers.Yard.CFrame + Vector3.new(random:NextNumber(-4, 4), 0, 0))
	notice:FireAllClients(player.DisplayName .. " на свободе!")
	countTeam(clock())
end)

local reach = 13
local lineOfSight = RaycastParams.new()
lineOfSight.FilterType = Enum.RaycastFilterType.Include
lineOfSight.FilterDescendantsInstances = { bricks, cover, world.Architecture }

local function scatter(brick)
	for i = 1, 4 do
		local chip = Instance.new("Part")
		chip.Name = "Brick chip"
		chip.Size = Vector3.one * random:NextNumber(.14, .31)
		chip.Color = brick.Color
		chip.Material = Enum.Material.Brick
		chip.CanCollide = false
		chip.CanQuery = false
		chip.CanTouch = false
		chip.CFrame = CFrame.new(brick.Position + Vector3.new(random:NextNumber(-.6, .6), random:NextNumber(-.6, .6), -.7))
		chip.Parent = world
		chip:SetNetworkOwner(nil)
		chip.AssemblyLinearVelocity = Vector3.new(random:NextNumber(-6, 6), random:NextNumber(3, 9), -random:NextNumber(4, 8))
		Debris:AddItem(chip, .55)
	end
end

strike.OnServerEvent:Connect(function(player, brick)
	local profile = profiles[player]
	if not profile or profile.escaped or phase == "WON" or typeof(brick) ~= "Instance" then
		return
	end
	local index = indexByBrick[brick]
	if not index or wall.health[index] == 0 then
		return
	end
	local root = characterRoot(player)
	if not root or not isCell(root) or not isNear(root, brick, reach) or covered then
		return
	end
	local now = clock()
	local tool = Rules.tools[profile.level]
	if now < lockedUntil or now - profile.lastStrike < tool.cooldown then
		return
	end
	local head = player.Character:FindFirstChild("Head")
	local from = head and head.Position or root.Position
	local ray = workspace:Raycast(from, brick.Position - from, lineOfSight)
	if not ray or ray.Instance ~= brick then
		return
	end
	profile.lastStrike = now
	local remaining, pay, foundCache = Rules.hit(wall, index, tool)
	renderBrick(index)
	if remaining == 0 then
		profile.coins += pay
		syncPlayer(player, profile)
		scatter(brick)
		local alreadyOpen = gameState:GetAttribute("PassageOpen")
		renderProgress()
		if foundCache then
			tell(player, "Тайник! +" .. Rules.cachePay .. " жет. сверх награды.")
		end
		if not alreadyOpen and wall.best == Rules.passageSize ^ 2 then
			notice:FireAllClients("Проход готов! В тоннеле сверните направо.")
		end
	end
	if phase == "CHECK" then
		inspect(now)
	end
end)

local function watchCharacter(player, character)
	local root = character:WaitForChild("HumanoidRootPart", 8)
	local profile = profiles[player]
	if not root or not profile or player.Character ~= character then
		return
	end
	if profile.escaped then
		movePlayer(player, markers.Yard.CFrame)
	end
end

local function addPlayer(player)
	if profiles[player] then
		return
	end
	local profile = { coins = 0, level = 1, escaped = phase == "WON", lastStrike = 0 }
	profiles[player] = profile
	syncPlayer(player, profile)
	player.CharacterAdded:Connect(function(character)
		watchCharacter(player, character)
	end)
	if player.Character then
		task.spawn(watchCharacter, player, player.Character)
	end
	if phase == "IDLE" then
		resetRound(clock(), true)
	end
	countTeam(clock())
end

resetRound(clock(), false)
gameState.Parent = ReplicatedStorage
Players.PlayerAdded:Connect(addPlayer)
Players.PlayerRemoving:Connect(function(player)
	profiles[player] = nil
	countTeam(clock())
end)
for _, player in Players:GetPlayers() do
	addPlayer(player)
end

local patrolEnd = 3.4
local nextFrame = 0
RunService.Heartbeat:Connect(function()
	local now = clock()
	if now < nextFrame then
		return
	end
	nextFrame = now + 1 / 22
	if phase == "APPROACH" or phase == "LEAVE" then
		local progress = math.clamp((now - phaseStart) / (phaseEnd - phaseStart), 0, 1)
		local outgoing = phase == "LEAVE"
		local z = outgoing and (patrolEnd + (-21 - patrolEnd) * progress)
			or (-21 + (patrolEnd + 21) * progress)
		guard:pose(z, true, now, outgoing)
	end
	if now < phaseEnd then
		return
	end
	if phase == "QUIET" then
		setPhase("WARNING", now, 9)
	elseif phase == "WARNING" then
		setGate(true)
		flagged = false
		setPhase("APPROACH", now, 4)
	elseif phase == "APPROACH" then
		guard:pose(patrolEnd, false, now, false)
		setPhase("CHECK", now, 4)
		inspect(now)
	elseif phase == "CHECK" then
		setPhase("LEAVE", now, 4)
	elseif phase == "LEAVE" then
		setGate(false)
		guard:pose(-21, false, now, false)
		for player, profile in profiles do
			local root = characterRoot(player)
			if root and not profile.escaped and root.Position.Z < -10.9 then
				movePlayer(player, markers.Cell.CFrame * CFrame.Angles(0, math.pi, 0))
			end
		end
		setPhase("QUIET", now, random:NextInteger(37, 52))
	elseif phase == "WON" then
		resetRound(now, true)
		countTeam(now)
	end
end)
