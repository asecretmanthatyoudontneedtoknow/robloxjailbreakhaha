local Guard = {}
Guard.__index = Guard

local INK = Color3.fromRGB(36, 49, 57)
local UNIFORM = Color3.fromRGB(46, 81, 88)
local BRASS = Color3.fromRGB(242, 183, 88)
local SKIN = Color3.fromRGB(202, 155, 105)

function Guard.new(parent)
	local model = Instance.new("Model")
	model.Name = "Сержант Пломба"
	model.Parent = parent

	local pieces = {}
	local function block(name, x, y, z, w, h, d, color, swing)
		local part = Instance.new("Part")
		part.Name = name
		part.Size = Vector3.new(w, h, d)
		part.Color = color
		part.Anchored = true
		part.CanCollide = false
		part.CanQuery = false
		part.CanTouch = false
		part.TopSurface = Enum.SurfaceType.Smooth
		part.BottomSurface = Enum.SurfaceType.Smooth
		part.Parent = model
		table.insert(pieces, { part = part, offset = CFrame.new(x, y, z), swing = swing or 0 })
		return part
	end

	block("Jacket", 0, 3.15, 0, 1.9, 1.85, 1, UNIFORM)
	block("Belt", 0, 2.4, -.02, 1.97, .27, 1.08, INK)
	block("Badge", .52, 3.58, -.53, .29, .32, .1, BRASS)
	local head = block("Head", 0, 4.58, 0, 1.15, 1.1, 1, SKIN)
	block("Cap", 0, 5.18, -.01, 1.31, .34, 1.14, INK)
	block("Visor", 0, 5.01, -.36, 1.33, .12, .8, INK)
	block("Left eye", -.24, 4.67, -.51, .13, .17, .05, INK)
	block("Right eye", .24, 4.67, -.51, .13, .17, .05, INK)
	block("Mouth", 0, 4.34, -.51, .31, .06, .05, INK)
	block("Left arm", -1.26, 3.15, 0, .54, 1.65, .68, UNIFORM, -1)
	block("Right arm", 1.26, 3.15, 0, .54, 1.65, .68, UNIFORM, 1)
	block("Left boot", -.48, 1.11, -.05, .78, 2.22, .89, INK, 1)
	block("Right boot", .48, 1.11, -.05, .78, 2.22, .89, INK, -1)

	local torch = block("Flashlight", 1.12, 2.49, -.74, .43, .43, .63, BRASS)
	local beam = Instance.new("SpotLight")
	beam.Face = Enum.NormalId.Front
	beam.Angle = 56
	beam.Range = 24
	beam.Color = BRASS
	beam.Brightness = 3
	beam.Shadows = true
	beam.Parent = torch

	local plate = Instance.new("BillboardGui")
	plate.Size = UDim2.fromOffset(170, 31)
	plate.StudsOffsetWorldSpace = Vector3.new(0, 1.22, 0)
	plate.MaxDistance = 34
	plate.Parent = head
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundColor3 = INK
	label.BackgroundTransparency = .12
	label.BorderSizePixel = 0
	label.Font = Enum.Font.GothamBold
	label.Text = "СЕРЖАНТ ПЛОМБА"
	label.TextColor3 = BRASS
	label.TextSize = 13
	label.Parent = plate

	local self = setmetatable({ pieces = pieces, beam = beam }, Guard)
	self:pose(-21, false, 0, false)
	return self
end

function Guard:pose(z, walking, now, outgoing)
	local x = math.clamp((z + 10) / 10, 0, 1) * 1.35
	local y = walking and math.abs(math.sin(now * 9)) * .1 or 0
	local angle = outgoing and 0 or math.pi
	local base = CFrame.new(x, y, z) * CFrame.Angles(0, angle, 0)
	local step = walking and math.sin(now * 9) * .29 or 0
	for _, piece in self.pieces do
		piece.part.CFrame = base * piece.offset * CFrame.Angles(piece.swing * step, 0, 0)
	end
	self.beam.Enabled = z > -20 and not outgoing
end

return Guard
