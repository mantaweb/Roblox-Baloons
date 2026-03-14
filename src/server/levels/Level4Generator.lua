--[[
	Level4Generator (ModuleScript)
	Arthur and the Magical World

	Level 4: Cloud World
	Sky-themed floating platforms high above the ground.
	Features moving cloud platforms, wind gusts, a co-op pressure
	plate puzzle, and a rainbow bridge leading to the exit.
]]

local TweenService = game:GetService("TweenService")

local Level4Generator = {}

-- Layout constants
local SPAWN_POSITION = Vector3.new(0, 105, 0)
local KILL_ZONE_Y = -100
local START_PLATFORM_SIZE = Vector3.new(30, 5, 30)
local START_PLATFORM_Y = 100

-- Cloud platform definitions (15 static clouds)
local CLOUD_PLATFORMS = {
	{ pos = Vector3.new(40, 90, 0), size = Vector3.new(14, 4, 14) },
	{ pos = Vector3.new(-30, 95, 30), size = Vector3.new(16, 3, 12) },
	{ pos = Vector3.new(20, 110, 50), size = Vector3.new(12, 4, 18) },
	{ pos = Vector3.new(-50, 120, 20), size = Vector3.new(20, 5, 15) },
	{ pos = Vector3.new(60, 130, -10), size = Vector3.new(10, 3, 10) },
	{ pos = Vector3.new(-20, 135, -40), size = Vector3.new(18, 4, 14) },
	{ pos = Vector3.new(30, 145, 70), size = Vector3.new(15, 3, 15) },
	{ pos = Vector3.new(-60, 150, 50), size = Vector3.new(12, 4, 20) },
	{ pos = Vector3.new(0, 155, -60), size = Vector3.new(16, 5, 16) },
	{ pos = Vector3.new(50, 160, 40), size = Vector3.new(14, 3, 12) },
	{ pos = Vector3.new(-40, 170, -20), size = Vector3.new(18, 4, 18) },
	{ pos = Vector3.new(70, 175, 10), size = Vector3.new(10, 3, 14) },
	{ pos = Vector3.new(-10, 180, 80), size = Vector3.new(20, 5, 20) },
	{ pos = Vector3.new(40, 190, -30), size = Vector3.new(12, 4, 16) },
	{ pos = Vector3.new(-30, 200, 0), size = Vector3.new(15, 3, 15) },
}

-- Moving cloud platform definitions (6 platforms)
local MOVING_PLATFORMS = {
	{ start = Vector3.new(10, 105, 25), offset = Vector3.new(30, 0, 0), size = Vector3.new(12, 3, 12) },
	{ start = Vector3.new(-40, 115, 0), offset = Vector3.new(0, 0, 40), size = Vector3.new(14, 3, 10) },
	{ start = Vector3.new(30, 140, 30), offset = Vector3.new(-40, 0, 0), size = Vector3.new(10, 3, 10) },
	{ start = Vector3.new(-10, 155, -30), offset = Vector3.new(35, 0, 0), size = Vector3.new(12, 3, 14) },
	{ start = Vector3.new(50, 170, 20), offset = Vector3.new(0, 0, -30), size = Vector3.new(14, 3, 12) },
	{ start = Vector3.new(-50, 185, 30), offset = Vector3.new(40, 0, 0), size = Vector3.new(10, 3, 10) },
}

-- Cloud bridge definitions connecting cloud clusters
local CLOUD_BRIDGES = {
	{ from = Vector3.new(27, 89, 0), to = Vector3.new(-17, 94, 17), width = 4 },
	{ from = Vector3.new(-37, 119, 27), to = Vector3.new(-7, 134, -27), width = 4 },
	{ from = Vector3.new(43, 159, 33), to = Vector3.new(63, 174, 17), width = 4 },
	{ from = Vector3.new(-33, 169, -13), to = Vector3.new(-3, 179, 67), width = 4 },
}

-- Wind gust zones
local WIND_GUSTS = {
	{ pos = Vector3.new(10, 120, 30), size = Vector3.new(20, 30, 10), direction = Vector3.new(40, 0, 0) },
	{ pos = Vector3.new(-30, 150, 0), size = Vector3.new(10, 30, 20), direction = Vector3.new(0, 0, 40) },
	{ pos = Vector3.new(40, 180, -10), size = Vector3.new(15, 30, 15), direction = Vector3.new(-35, 0, 0) },
}

-- Rainbow colors (ROYGBIV)
local RAINBOW_COLORS = {
	Color3.fromRGB(255, 0, 0),     -- Red
	Color3.fromRGB(255, 127, 0),   -- Orange
	Color3.fromRGB(255, 255, 0),   -- Yellow
	Color3.fromRGB(0, 255, 0),     -- Green
	Color3.fromRGB(0, 0, 255),     -- Blue
	Color3.fromRGB(75, 0, 130),    -- Indigo
	Color3.fromRGB(148, 0, 211),   -- Violet
}

-- Coin positions (30 coins floating between platforms)
local COIN_POSITIONS = {
	Vector3.new(20, 98, 12), Vector3.new(35, 93, 5), Vector3.new(-15, 100, 20),
	Vector3.new(-40, 100, 15), Vector3.new(10, 108, 35), Vector3.new(30, 115, 55),
	Vector3.new(-45, 125, 25), Vector3.new(55, 135, -5), Vector3.new(-15, 140, -35),
	Vector3.new(25, 148, 65), Vector3.new(-55, 155, 45), Vector3.new(5, 158, -55),
	Vector3.new(45, 165, 35), Vector3.new(-35, 175, -15), Vector3.new(65, 178, 15),
	Vector3.new(-5, 183, 75), Vector3.new(35, 193, -25), Vector3.new(-25, 198, 5),
	Vector3.new(0, 112, 10), Vector3.new(-20, 128, 10), Vector3.new(40, 142, 0),
	Vector3.new(10, 162, -20), Vector3.new(-50, 172, 40), Vector3.new(60, 168, 0),
	Vector3.new(20, 188, 50), Vector3.new(-40, 195, -10), Vector3.new(0, 145, 40),
	Vector3.new(30, 185, 10), Vector3.new(-15, 175, 60), Vector3.new(50, 150, -20),
}

-- Checkpoint positions (3 checkpoints on larger platforms)
local CHECKPOINT_POSITIONS = {
	Vector3.new(-50, 123, 20),   -- On large cloud at Y=120
	Vector3.new(0, 158, -60),    -- On cloud at Y=155
	Vector3.new(-10, 183, 80),   -- On large cloud at Y=180
}

--[[
	Creates the kill zone below the sky level.

	@param parent Instance
]]
local function createKillZone(parent: Instance)
	local killZone = Instance.new("Part")
	killZone.Name = "KillZone"
	killZone.Size = Vector3.new(500, 10, 500)
	killZone.Position = Vector3.new(0, KILL_ZONE_Y, 0)
	killZone.Anchored = true
	killZone.Transparency = 1
	killZone.CanCollide = false
	killZone:SetAttribute("KillZone", true)
	killZone.Parent = parent

	killZone.Touched:Connect(function(hit)
		local character = hit.Parent
		local humanoid = character and character:FindFirstChildWhichIsA("Humanoid")
		if humanoid and humanoid.Health > 0 then
			humanoid.Health = 0
		end
	end)
end

--[[
	Sets skybox lighting attributes for a bright sky feel.

	@param model Model -- Level model to store attributes on
]]
local function configureLighting(model: Model)
	model:SetAttribute("AmbientColor_R", 170)
	model:SetAttribute("AmbientColor_G", 210)
	model:SetAttribute("AmbientColor_B", 255)
	model:SetAttribute("ClockTime", 10)
	model:SetAttribute("Brightness", 3)
	model:SetAttribute("OutdoorAmbient_R", 200)
	model:SetAttribute("OutdoorAmbient_G", 220)
	model:SetAttribute("OutdoorAmbient_B", 255)
end

--[[
	Creates a cloud platform Part.

	@param name string
	@param position Vector3
	@param size Vector3
	@param parent Instance
	@return Part
]]
local function createCloudPlatform(name: string, position: Vector3, size: Vector3, parent: Instance): Part
	local cloud = Instance.new("Part")
	cloud.Name = name
	cloud.Size = size
	cloud.Position = position
	cloud.Anchored = true
	cloud.Material = Enum.Material.SmoothPlastic
	-- Alternate between white and light gray for variety
	if math.random() > 0.5 then
		cloud.Color = Color3.fromRGB(255, 255, 255)
	else
		cloud.Color = Color3.fromRGB(230, 235, 240)
	end
	cloud.Parent = parent
	return cloud
end

--[[
	Creates a moving cloud platform that tweens back and forth.

	@param index number
	@param config table -- {start, offset, size}
	@param parent Instance
]]
local function createMovingPlatform(index: number, config: { [string]: any }, parent: Instance)
	local platform = createCloudPlatform(
		"MovingCloud_" .. tostring(index),
		config.start,
		config.size,
		parent
	)
	platform.Color = Color3.fromRGB(220, 225, 235)

	local destination = config.start + config.offset
	local tweenInfo = TweenInfo.new(
		4 + index * 0.5,                -- Duration varies per platform
		Enum.EasingStyle.Sine,
		Enum.EasingDirection.InOut,
		-1,                             -- Infinite repeat
		true,                           -- Reverses (PingPong)
		0                               -- No delay
	)
	local tween = TweenService:Create(platform, tweenInfo, { Position = destination })
	tween:Play()
end

--[[
	Creates a thin cloud bridge between two points.

	@param index number
	@param config table -- {from, to, width}
	@param parent Instance
]]
local function createCloudBridge(index: number, config: { [string]: any }, parent: Instance)
	local midPoint = (config.from + config.to) / 2
	local direction = config.to - config.from
	local length = direction.Magnitude

	local bridge = Instance.new("Part")
	bridge.Name = "CloudBridge_" .. tostring(index)
	bridge.Size = Vector3.new(config.width, 1, length)
	bridge.Position = midPoint
	bridge.Anchored = true
	bridge.Material = Enum.Material.SmoothPlastic
	bridge.Color = Color3.fromRGB(240, 245, 250)
	bridge.Transparency = 0.3

	-- Orient bridge to face from -> to
	bridge.CFrame = CFrame.lookAt(midPoint, config.to) * CFrame.new(0, 0, 0)
	bridge.Parent = parent
end

--[[
	Creates a wind gust zone that pushes players sideways.

	@param index number
	@param config table -- {pos, size, direction}
	@param parent Instance
]]
local function createWindGust(index: number, config: { [string]: any }, parent: Instance)
	local gust = Instance.new("Part")
	gust.Name = "WindGust_" .. tostring(index)
	gust.Size = config.size
	gust.Position = config.pos
	gust.Anchored = true
	gust.Transparency = 1
	gust.CanCollide = false
	gust:SetAttribute("WindGust", true)
	gust:SetAttribute("WindDirection_X", config.direction.X)
	gust:SetAttribute("WindDirection_Y", config.direction.Y)
	gust:SetAttribute("WindDirection_Z", config.direction.Z)
	gust.Parent = parent

	gust.Touched:Connect(function(hit)
		local character = hit.Parent
		local humanoid = character and character:FindFirstChildWhichIsA("Humanoid")
		local rootPart = character and character:FindFirstChild("HumanoidRootPart")
		if humanoid and rootPart then
			-- Apply wind velocity to push the player
			local bodyVelocity = rootPart:FindFirstChild("WindForce")
			if not bodyVelocity then
				bodyVelocity = Instance.new("BodyVelocity")
				bodyVelocity.Name = "WindForce"
				bodyVelocity.MaxForce = Vector3.new(4000, 0, 4000)
				bodyVelocity.Velocity = config.direction
				bodyVelocity.Parent = rootPart

				task.delay(0.5, function()
					if bodyVelocity and bodyVelocity.Parent then
						bodyVelocity:Destroy()
					end
				end)
			end
		end
	end)
end

--[[
	Creates the co-op pressure plate puzzle.
	Two pressure plates must be stood on simultaneously to open a gate.

	@param parent Instance
]]
local function createCoopPuzzle(parent: Instance)
	-- Puzzle platform base
	local puzzleBase = createCloudPlatform("CoopPuzzleBase", Vector3.new(-40, 170, -20), Vector3.new(30, 5, 30), parent)
	puzzleBase.Color = Color3.fromRGB(200, 210, 220)

	-- Gate that blocks progress
	local gate = Instance.new("Part")
	gate.Name = "CoopGate"
	gate.Size = Vector3.new(2, 15, 15)
	gate.Position = Vector3.new(-25, 180, -20)
	gate.Anchored = true
	gate.Material = Enum.Material.SmoothPlastic
	gate.Color = Color3.fromRGB(180, 50, 50)
	gate.Transparency = 0.3
	gate:SetAttribute("GateOpen", false)
	gate.Parent = parent

	-- Instruction billboard
	local billboardPart = Instance.new("Part")
	billboardPart.Name = "CoopSign"
	billboardPart.Size = Vector3.new(1, 1, 1)
	billboardPart.Position = Vector3.new(-40, 183, -20)
	billboardPart.Anchored = true
	billboardPart.Transparency = 1
	billboardPart.CanCollide = false
	billboardPart.Parent = parent

	local billboard = Instance.new("BillboardGui")
	billboard.Name = "CoopLabel"
	billboard.Size = UDim2.new(0, 280, 0, 50)
	billboard.StudsOffset = Vector3.new(0, 3, 0)
	billboard.AlwaysOnTop = true
	billboard.Parent = billboardPart

	local label = Instance.new("TextLabel")
	label.Name = "Text"
	label.Size = UDim2.new(1, 0, 1, 0)
	label.BackgroundTransparency = 0.3
	label.BackgroundColor3 = Color3.fromRGB(30, 30, 50)
	label.TextColor3 = Color3.fromRGB(255, 255, 100)
	label.Font = Enum.Font.GothamBold
	label.TextSize = 18
	label.Text = "Both switches must be active!"
	label.TextScaled = true
	label.Parent = billboard

	local cornerRadius = Instance.new("UICorner")
	cornerRadius.CornerRadius = UDim.new(0, 8)
	cornerRadius.Parent = label

	-- Pressure plate A
	local plateA = Instance.new("Part")
	plateA.Name = "PressurePlateA"
	plateA.Size = Vector3.new(6, 1, 6)
	plateA.Position = Vector3.new(-48, 173, -26)
	plateA.Anchored = true
	plateA.Material = Enum.Material.SmoothPlastic
	plateA.Color = Color3.fromRGB(100, 100, 200)
	plateA:SetAttribute("PlateActive", false)
	plateA.Parent = parent

	-- Pressure plate B
	local plateB = Instance.new("Part")
	plateB.Name = "PressurePlateB"
	plateB.Size = Vector3.new(6, 1, 6)
	plateB.Position = Vector3.new(-32, 173, -14)
	plateB.Anchored = true
	plateB.Material = Enum.Material.SmoothPlastic
	plateB.Color = Color3.fromRGB(100, 100, 200)
	plateB:SetAttribute("PlateActive", false)
	plateB.Parent = parent

	-- Track players on each plate
	local function checkPlates()
		local aActive = plateA:GetAttribute("PlateActive")
		local bActive = plateB:GetAttribute("PlateActive")
		if aActive and bActive and not gate:GetAttribute("GateOpen") then
			gate:SetAttribute("GateOpen", true)
			-- Open the gate by tweening it away
			local openTween = TweenService:Create(gate, TweenInfo.new(1, Enum.EasingStyle.Quad), {
				Transparency = 1,
				Position = gate.Position + Vector3.new(0, 20, 0),
			})
			openTween:Play()
			openTween.Completed:Connect(function()
				gate.CanCollide = false
			end)
		end
	end

	local function setupPlate(plate: Part)
		local playersOnPlate = 0

		plate.Touched:Connect(function(hit)
			local character = hit.Parent
			local humanoid = character and character:FindFirstChildWhichIsA("Humanoid")
			if humanoid then
				playersOnPlate += 1
				plate:SetAttribute("PlateActive", true)
				plate.Color = Color3.fromRGB(100, 200, 100)
				checkPlates()
			end
		end)

		plate.TouchEnded:Connect(function(hit)
			local character = hit.Parent
			local humanoid = character and character:FindFirstChildWhichIsA("Humanoid")
			if humanoid then
				playersOnPlate = math.max(0, playersOnPlate - 1)
				if playersOnPlate <= 0 then
					plate:SetAttribute("PlateActive", false)
					plate.Color = Color3.fromRGB(100, 100, 200)
				end
			end
		end)
	end

	setupPlate(plateA)
	setupPlate(plateB)
end

--[[
	Creates the rainbow bridge leading to the exit.

	@param parent Instance
	@return Part -- The final platform at the end of the rainbow bridge
]]
local function createRainbowBridge(parent: Instance): Part
	local bridgeStart = Vector3.new(-20, 200, 10)
	local stepLength = 6
	local stepWidth = 8
	local stepHeight = 2

	for i, color in ipairs(RAINBOW_COLORS) do
		local step = Instance.new("Part")
		step.Name = "RainbowStep_" .. tostring(i)
		step.Size = Vector3.new(stepWidth, stepHeight, stepLength)
		step.Position = bridgeStart + Vector3.new((i - 1) * (stepLength + 1), (i - 1) * 2, 0)
		step.Anchored = true
		step.Material = Enum.Material.Neon
		step.Color = color
		step.Parent = parent
	end

	-- Final exit platform at the end of the rainbow
	local exitPlatform = Instance.new("Part")
	exitPlatform.Name = "ExitPlatform"
	exitPlatform.Size = Vector3.new(20, 5, 20)
	exitPlatform.Position = bridgeStart + Vector3.new(#RAINBOW_COLORS * (stepLength + 1), #RAINBOW_COLORS * 2, 0)
	exitPlatform.Anchored = true
	exitPlatform.Material = Enum.Material.SmoothPlastic
	exitPlatform.Color = Color3.fromRGB(255, 215, 0) -- Gold
	exitPlatform.Parent = parent

	return exitPlatform
end

--[[
	Creates the exit gate on the final platform.

	@param position Vector3
	@param parent Instance
]]
local function createExitGate(position: Vector3, parent: Instance)
	local gate = Instance.new("Part")
	gate.Name = "ExitGate"
	gate.Size = Vector3.new(8, 12, 2)
	gate.Position = position + Vector3.new(0, 8, 0)
	gate.Anchored = true
	gate.Material = Enum.Material.Neon
	gate.Color = Color3.fromRGB(255, 215, 0)
	gate.Transparency = 0.4
	gate:SetAttribute("ExitGate", true)
	gate.Parent = parent

	local billboard = Instance.new("BillboardGui")
	billboard.Name = "ExitLabel"
	billboard.Size = UDim2.new(0, 200, 0, 50)
	billboard.StudsOffset = Vector3.new(0, 4, 0)
	billboard.AlwaysOnTop = true
	billboard.Parent = gate

	local label = Instance.new("TextLabel")
	label.Name = "Text"
	label.Size = UDim2.new(1, 0, 1, 0)
	label.BackgroundTransparency = 0.3
	label.BackgroundColor3 = Color3.fromRGB(30, 30, 50)
	label.TextColor3 = Color3.fromRGB(255, 215, 0)
	label.Font = Enum.Font.GothamBold
	label.TextSize = 20
	label.Text = "Level Complete!"
	label.TextScaled = true
	label.Parent = billboard

	local cornerRadius = Instance.new("UICorner")
	cornerRadius.CornerRadius = UDim.new(0, 8)
	cornerRadius.Parent = label
end

--[[
	Creates a coin pickup Part.

	@param position Vector3
	@param index number
	@param parent Instance
]]
local function createCoin(position: Vector3, index: number, parent: Instance)
	local coin = Instance.new("Part")
	coin.Name = "Coin_" .. tostring(index)
	coin.Shape = Enum.PartType.Cylinder
	coin.Size = Vector3.new(0.4, 2, 2)
	coin.Position = position
	coin.Anchored = true
	coin.CanCollide = false
	coin.Material = Enum.Material.Neon
	coin.Color = Color3.fromRGB(255, 215, 0)
	coin.Orientation = Vector3.new(0, 0, 90)
	coin:SetAttribute("Coin", true)
	coin:SetAttribute("CoinValue", 1)
	coin.Parent = parent

	-- Gentle bobbing animation
	local bobTween = TweenService:Create(coin, TweenInfo.new(
		1.5 + math.random() * 0.5,
		Enum.EasingStyle.Sine,
		Enum.EasingDirection.InOut,
		-1,
		true
	), { Position = position + Vector3.new(0, 1.5, 0) })
	bobTween:Play()
end

--[[
	Creates a checkpoint Part.

	@param position Vector3
	@param index number
	@param parent Instance
]]
local function createCheckpoint(position: Vector3, index: number, parent: Instance)
	local checkpoint = Instance.new("Part")
	checkpoint.Name = "Checkpoint_" .. tostring(index)
	checkpoint.Size = Vector3.new(4, 8, 4)
	checkpoint.Position = position + Vector3.new(0, 4, 0)
	checkpoint.Anchored = true
	checkpoint.Material = Enum.Material.Neon
	checkpoint.Color = Color3.fromRGB(100, 200, 255)
	checkpoint.Transparency = 0.5
	checkpoint.CanCollide = false
	checkpoint:SetAttribute("Checkpoint", true)
	checkpoint:SetAttribute("CheckpointIndex", index)
	checkpoint.Parent = parent

	local billboard = Instance.new("BillboardGui")
	billboard.Name = "CheckpointLabel"
	billboard.Size = UDim2.new(0, 150, 0, 40)
	billboard.StudsOffset = Vector3.new(0, 5, 0)
	billboard.AlwaysOnTop = true
	billboard.Parent = checkpoint

	local label = Instance.new("TextLabel")
	label.Name = "Text"
	label.Size = UDim2.new(1, 0, 1, 0)
	label.BackgroundTransparency = 0.3
	label.BackgroundColor3 = Color3.fromRGB(30, 30, 50)
	label.TextColor3 = Color3.fromRGB(100, 200, 255)
	label.Font = Enum.Font.GothamBold
	label.TextSize = 16
	label.Text = "Checkpoint " .. tostring(index)
	label.TextScaled = true
	label.Parent = billboard

	local cornerRadius = Instance.new("UICorner")
	cornerRadius.CornerRadius = UDim.new(0, 8)
	cornerRadius.Parent = label
end

--[[
	Creates the spawn point marker.

	@param parent Instance
]]
local function createSpawn(parent: Instance)
	local spawn = Instance.new("SpawnLocation")
	spawn.Name = "Level4Spawn"
	spawn.Size = Vector3.new(8, 1, 8)
	spawn.Position = SPAWN_POSITION
	spawn.Anchored = true
	spawn.Material = Enum.Material.Neon
	spawn.Color = Color3.fromRGB(100, 200, 255)
	spawn.Transparency = 0.5
	spawn.CanCollide = true
	spawn:SetAttribute("LevelSpawn", 4)
	spawn.Parent = parent
end

--[[
	Generates the complete Level 4: Cloud World.

	@return Model
]]
function Level4Generator.generate(): Model
	local model = Instance.new("Model")
	model.Name = "Level4"

	-- Configure lighting attributes
	configureLighting(model)

	-- Kill zone below
	createKillZone(model)

	-- Starting cloud platform
	createCloudPlatform("StartPlatform", Vector3.new(0, START_PLATFORM_Y, 0), START_PLATFORM_SIZE, model)

	-- Spawn point
	createSpawn(model)

	-- Static cloud platforms
	for i, config in ipairs(CLOUD_PLATFORMS) do
		createCloudPlatform("CloudPlatform_" .. tostring(i), config.pos, config.size, model)
	end

	-- Moving cloud platforms
	for i, config in ipairs(MOVING_PLATFORMS) do
		createMovingPlatform(i, config, model)
	end

	-- Cloud bridges
	for i, config in ipairs(CLOUD_BRIDGES) do
		createCloudBridge(i, config, model)
	end

	-- Wind gust zones
	for i, config in ipairs(WIND_GUSTS) do
		createWindGust(i, config, model)
	end

	-- Co-op pressure plate puzzle
	createCoopPuzzle(model)

	-- Rainbow bridge and exit
	local exitPlatform = createRainbowBridge(model)
	createExitGate(exitPlatform.Position, model)

	-- Coins
	for i, pos in ipairs(COIN_POSITIONS) do
		createCoin(pos, i, model)
	end

	-- Checkpoints
	for i, pos in ipairs(CHECKPOINT_POSITIONS) do
		createCheckpoint(pos, i, model)
	end

	return model
end

return Level4Generator
