--[[
	Level5Generator (ModuleScript)
	Arthur and the Magical World

	Level 5: Balloon Palace
	Grand palace with balloon decorations leading to the boss fight.
	Features decorative balloon clusters, a grand staircase, chandelier,
	a puzzle gauntlet (color match, timed platforming, memory tiles),
	and the boss arena.
]]

local TweenService = game:GetService("TweenService")

local Level5Generator = {}

-- Layout constants
local SPAWN_POSITION = Vector3.new(0, 5, 0)
local FLOOR_SIZE = Vector3.new(300, 2, 300)
local FLOOR_COLOR = Color3.fromRGB(255, 182, 193) -- Pink marble
local WALL_HEIGHT = 60
local WALL_COLOR = Color3.fromRGB(255, 200, 210) -- Light pink

-- Balloon cluster palette
local BALLOON_COLORS = {
	Color3.fromRGB(255, 80, 80),   -- Red
	Color3.fromRGB(80, 180, 255),  -- Blue
	Color3.fromRGB(255, 220, 50),  -- Yellow
	Color3.fromRGB(180, 100, 255), -- Purple
	Color3.fromRGB(100, 255, 150), -- Green
	Color3.fromRGB(255, 150, 200), -- Pink
	Color3.fromRGB(255, 165, 0),   -- Orange
}

-- Balloon cluster positions (20 groups)
local BALLOON_CLUSTER_POSITIONS = {
	Vector3.new(-80, 50, -80), Vector3.new(-40, 52, -90), Vector3.new(0, 48, -85),
	Vector3.new(40, 51, -75), Vector3.new(80, 49, -80), Vector3.new(-90, 53, -30),
	Vector3.new(90, 50, -40), Vector3.new(-70, 48, 20), Vector3.new(75, 52, 30),
	Vector3.new(-50, 50, 60), Vector3.new(55, 49, 70), Vector3.new(-30, 51, 90),
	Vector3.new(20, 53, 85), Vector3.new(-85, 48, 70), Vector3.new(85, 50, 60),
	Vector3.new(0, 52, -40), Vector3.new(-60, 49, -50), Vector3.new(60, 51, -60),
	Vector3.new(30, 50, 40), Vector3.new(-20, 48, 50),
}

-- Coin positions (40 coins)
local COIN_POSITIONS = {
	-- Entrance hall
	Vector3.new(-10, 4, -100), Vector3.new(10, 4, -100), Vector3.new(0, 4, -90),
	Vector3.new(-20, 4, -80), Vector3.new(20, 4, -80),
	-- Along walls
	Vector3.new(-130, 4, -50), Vector3.new(-130, 4, 0), Vector3.new(-130, 4, 50),
	Vector3.new(130, 4, -50), Vector3.new(130, 4, 0), Vector3.new(130, 4, 50),
	-- Staircase area
	Vector3.new(0, 8, -30), Vector3.new(0, 12, -20), Vector3.new(0, 16, -10),
	Vector3.new(0, 20, 0), Vector3.new(0, 24, 10), Vector3.new(0, 28, 20),
	-- Upper area
	Vector3.new(-30, 32, 40), Vector3.new(30, 32, 40), Vector3.new(0, 32, 50),
	-- Puzzle gauntlet
	Vector3.new(-80, 32, 60), Vector3.new(-60, 32, 70), Vector3.new(-40, 32, 60),
	Vector3.new(-80, 32, 80), Vector3.new(-60, 32, 90), Vector3.new(-40, 32, 80),
	-- Near throne
	Vector3.new(70, 32, 80), Vector3.new(80, 32, 90), Vector3.new(90, 32, 80),
	Vector3.new(75, 32, 100), Vector3.new(85, 32, 100),
	-- Scattered around palace
	Vector3.new(-100, 4, -100), Vector3.new(100, 4, -100),
	Vector3.new(-100, 4, 100), Vector3.new(100, 4, 100),
	Vector3.new(-50, 4, 0), Vector3.new(50, 4, 0),
	Vector3.new(0, 4, -50), Vector3.new(0, 4, 50),
	Vector3.new(-70, 4, -30), Vector3.new(70, 4, 30),
}

-- Checkpoint positions (3 checkpoints)
local CHECKPOINT_POSITIONS = {
	Vector3.new(0, 5, -60),   -- Near entrance
	Vector3.new(0, 30, 30),   -- Top of staircase
	Vector3.new(80, 34, 70),  -- Before boss arena
}

-- Color match puzzle colors
local PUZZLE_COLORS = {
	{ name = "Red", color = Color3.fromRGB(220, 50, 50) },
	{ name = "Blue", color = Color3.fromRGB(50, 100, 220) },
	{ name = "Green", color = Color3.fromRGB(50, 180, 80) },
}

--[[
	Creates the palace floor.

	@param parent Instance
]]
local function createFloor(parent: Instance)
	local floor = Instance.new("Part")
	floor.Name = "PalaceFloor"
	floor.Size = FLOOR_SIZE
	floor.Position = Vector3.new(0, 0, 0)
	floor.Anchored = true
	floor.Material = Enum.Material.SmoothPlastic
	floor.Color = FLOOR_COLOR
	floor.Parent = parent
end

--[[
	Creates the 4 palace walls with archway openings.

	@param parent Instance
]]
local function createWalls(parent: Instance)
	local wallConfigs = {
		{ name = "WallNorth", pos = Vector3.new(0, WALL_HEIGHT / 2, -150), size = Vector3.new(300, WALL_HEIGHT, 3) },
		{ name = "WallSouth", pos = Vector3.new(0, WALL_HEIGHT / 2, 150), size = Vector3.new(300, WALL_HEIGHT, 3) },
		{ name = "WallWest", pos = Vector3.new(-150, WALL_HEIGHT / 2, 0), size = Vector3.new(3, WALL_HEIGHT, 300) },
		{ name = "WallEast", pos = Vector3.new(150, WALL_HEIGHT / 2, 0), size = Vector3.new(3, WALL_HEIGHT, 300) },
	}

	for _, config in ipairs(wallConfigs) do
		-- Left section of wall (with archway gap in center)
		local leftWall = Instance.new("Part")
		leftWall.Name = config.name .. "_Left"
		leftWall.Anchored = true
		leftWall.Material = Enum.Material.SmoothPlastic
		leftWall.Color = WALL_COLOR

		local rightWall = Instance.new("Part")
		rightWall.Name = config.name .. "_Right"
		rightWall.Anchored = true
		rightWall.Material = Enum.Material.SmoothPlastic
		rightWall.Color = WALL_COLOR

		-- Archway top piece
		local archTop = Instance.new("Part")
		archTop.Name = config.name .. "_Arch"
		archTop.Anchored = true
		archTop.Material = Enum.Material.SmoothPlastic
		archTop.Color = Color3.fromRGB(255, 170, 190)

		local archWidth = 20
		local archHeight = 20

		if config.size.X > config.size.Z then
			-- North/South walls (extend along X)
			local halfLength = config.size.X / 2
			local sectionLength = (halfLength - archWidth / 2)

			leftWall.Size = Vector3.new(sectionLength, config.size.Y, config.size.Z)
			leftWall.Position = config.pos + Vector3.new(-(archWidth / 2 + sectionLength / 2), 0, 0)

			rightWall.Size = Vector3.new(sectionLength, config.size.Y, config.size.Z)
			rightWall.Position = config.pos + Vector3.new(archWidth / 2 + sectionLength / 2, 0, 0)

			archTop.Size = Vector3.new(archWidth, config.size.Y - archHeight, config.size.Z)
			archTop.Position = config.pos + Vector3.new(0, archHeight / 2, 0)
		else
			-- East/West walls (extend along Z)
			local halfLength = config.size.Z / 2
			local sectionLength = (halfLength - archWidth / 2)

			leftWall.Size = Vector3.new(config.size.X, config.size.Y, sectionLength)
			leftWall.Position = config.pos + Vector3.new(0, 0, -(archWidth / 2 + sectionLength / 2))

			rightWall.Size = Vector3.new(config.size.X, config.size.Y, sectionLength)
			rightWall.Position = config.pos + Vector3.new(0, 0, archWidth / 2 + sectionLength / 2)

			archTop.Size = Vector3.new(config.size.X, config.size.Y - archHeight, archWidth)
			archTop.Position = config.pos + Vector3.new(0, archHeight / 2, 0)
		end

		leftWall.Parent = parent
		rightWall.Parent = parent
		archTop.Parent = parent
	end
end

--[[
	Creates a balloon cluster of 3-5 colorful spheres with strings.

	@param position Vector3
	@param index number
	@param parent Instance
]]
local function createBalloonCluster(position: Vector3, index: number, parent: Instance)
	local clusterFolder = Instance.new("Folder")
	clusterFolder.Name = "BalloonCluster_" .. tostring(index)
	clusterFolder.Parent = parent

	local balloonCount = math.random(3, 5)

	for i = 1, balloonCount do
		local offsetX = math.random(-4, 4)
		local offsetY = math.random(-2, 3)
		local offsetZ = math.random(-4, 4)
		local balloonPos = position + Vector3.new(offsetX, offsetY, offsetZ)

		-- Balloon sphere
		local balloon = Instance.new("Part")
		balloon.Name = "Balloon_" .. tostring(i)
		balloon.Shape = Enum.PartType.Ball
		balloon.Size = Vector3.new(4, 4, 4)
		balloon.Position = balloonPos
		balloon.Anchored = true
		balloon.Material = Enum.Material.SmoothPlastic
		balloon.Color = BALLOON_COLORS[math.random(1, #BALLOON_COLORS)]
		balloon.CanCollide = false
		balloon.Parent = clusterFolder

		-- String (thin cylinder from balloon down)
		local stringLength = position.Y - 1
		local stringPart = Instance.new("Part")
		stringPart.Name = "String_" .. tostring(i)
		stringPart.Size = Vector3.new(0.2, stringLength, 0.2)
		stringPart.Position = Vector3.new(balloonPos.X, balloonPos.Y - stringLength / 2 - 2, balloonPos.Z)
		stringPart.Anchored = true
		stringPart.Material = Enum.Material.SmoothPlastic
		stringPart.Color = Color3.fromRGB(200, 200, 200)
		stringPart.CanCollide = false
		stringPart.Parent = clusterFolder
	end
end

--[[
	Creates the grand staircase ascending to the upper throne area.

	@param parent Instance
]]
local function createGrandStaircase(parent: Instance)
	local stairCount = 12
	local stepWidth = 20
	local stepDepth = 5
	local stepHeight = 2.5

	for i = 1, stairCount do
		local step = Instance.new("Part")
		step.Name = "Stair_" .. tostring(i)
		step.Size = Vector3.new(stepWidth, stepHeight, stepDepth)
		step.Position = Vector3.new(0, i * stepHeight, -40 + i * stepDepth)
		step.Anchored = true
		step.Material = Enum.Material.SmoothPlastic
		step.Color = Color3.fromRGB(255, 190, 205)
		step.Parent = parent
	end

	-- Upper platform at top of stairs
	local upperPlatform = Instance.new("Part")
	upperPlatform.Name = "UpperPlatform"
	upperPlatform.Size = Vector3.new(200, 2, 150)
	upperPlatform.Position = Vector3.new(0, stairCount * stepHeight + 1, 50)
	upperPlatform.Anchored = true
	upperPlatform.Material = Enum.Material.SmoothPlastic
	upperPlatform.Color = Color3.fromRGB(255, 175, 190)
	upperPlatform.Parent = parent
end

--[[
	Creates the central chandelier with neon parts and lights.

	@param parent Instance
]]
local function createChandelier(parent: Instance)
	local centerY = 50
	local chandelierFolder = Instance.new("Folder")
	chandelierFolder.Name = "Chandelier"
	chandelierFolder.Parent = parent

	-- Central hub
	local hub = Instance.new("Part")
	hub.Name = "ChandelierHub"
	hub.Shape = Enum.PartType.Ball
	hub.Size = Vector3.new(6, 6, 6)
	hub.Position = Vector3.new(0, centerY, -30)
	hub.Anchored = true
	hub.Material = Enum.Material.Neon
	hub.Color = Color3.fromRGB(255, 230, 150)
	hub.Parent = chandelierFolder

	local mainLight = Instance.new("PointLight")
	mainLight.Name = "MainLight"
	mainLight.Brightness = 2
	mainLight.Range = 60
	mainLight.Color = Color3.fromRGB(255, 240, 200)
	mainLight.Parent = hub

	-- Hanging arms with neon tips
	local armCount = 8
	for i = 1, armCount do
		local angle = (i - 1) * (math.pi * 2 / armCount)
		local radius = 10
		local tipX = math.cos(angle) * radius
		local tipZ = math.sin(angle) * radius - 30

		-- Arm beam
		local arm = Instance.new("Part")
		arm.Name = "Arm_" .. tostring(i)
		arm.Size = Vector3.new(0.6, 0.6, radius)
		arm.Anchored = true
		arm.Material = Enum.Material.Neon
		arm.Color = Color3.fromRGB(255, 215, 0)
		arm.CFrame = CFrame.lookAt(
			Vector3.new(0, centerY, -30),
			Vector3.new(tipX, centerY - 4, tipZ)
		) * CFrame.new(0, 0, -radius / 2)
		arm.Parent = chandelierFolder

		-- Tip light
		local tip = Instance.new("Part")
		tip.Name = "Tip_" .. tostring(i)
		tip.Shape = Enum.PartType.Ball
		tip.Size = Vector3.new(3, 3, 3)
		tip.Position = Vector3.new(tipX, centerY - 4, tipZ)
		tip.Anchored = true
		tip.Material = Enum.Material.Neon
		tip.Color = Color3.fromRGB(255, 200, 100)
		tip.Parent = chandelierFolder

		local tipLight = Instance.new("PointLight")
		tipLight.Brightness = 1
		tipLight.Range = 25
		tipLight.Color = Color3.fromRGB(255, 230, 180)
		tipLight.Parent = tip
	end

	-- Hanging chain from ceiling
	local chain = Instance.new("Part")
	chain.Name = "Chain"
	chain.Size = Vector3.new(0.5, 10, 0.5)
	chain.Position = Vector3.new(0, centerY + 5, -30)
	chain.Anchored = true
	chain.Material = Enum.Material.SmoothPlastic
	chain.Color = Color3.fromRGB(200, 180, 100)
	chain.Parent = chandelierFolder
end

--[[
	Creates the color match puzzle: 3 colored doors with matching pads.

	@param origin Vector3 -- Base position for the puzzle
	@param parent Instance
]]
local function createColorMatchPuzzle(origin: Vector3, parent: Instance)
	local puzzleFolder = Instance.new("Folder")
	puzzleFolder.Name = "ColorMatchPuzzle"
	puzzleFolder.Parent = parent

	for i, colorInfo in ipairs(PUZZLE_COLORS) do
		local xOffset = (i - 2) * 12

		-- Colored door (blocks path until matching pad is stepped on)
		local door = Instance.new("Part")
		door.Name = "Door_" .. colorInfo.name
		door.Size = Vector3.new(8, 10, 2)
		door.Position = origin + Vector3.new(xOffset, 5, 15)
		door.Anchored = true
		door.Material = Enum.Material.SmoothPlastic
		door.Color = colorInfo.color
		door.Transparency = 0.3
		door:SetAttribute("PuzzleDoor", colorInfo.name)
		door.Parent = puzzleFolder

		-- Matching color pad
		local pad = Instance.new("Part")
		pad.Name = "Pad_" .. colorInfo.name
		pad.Size = Vector3.new(6, 0.5, 6)
		pad.Position = origin + Vector3.new(xOffset, 0.25, 0)
		pad.Anchored = true
		pad.Material = Enum.Material.Neon
		pad.Color = colorInfo.color
		pad:SetAttribute("PuzzlePad", colorInfo.name)
		pad.Parent = puzzleFolder

		-- When player steps on pad, open matching door
		pad.Touched:Connect(function(hit)
			local character = hit.Parent
			local humanoid = character and character:FindFirstChildWhichIsA("Humanoid")
			if humanoid and door.Parent then
				local openTween = TweenService:Create(door, TweenInfo.new(0.5), {
					Transparency = 1,
				})
				openTween:Play()
				openTween.Completed:Connect(function()
					door.CanCollide = false
				end)
			end
		end)
	end
end

--[[
	Creates the timed platforming puzzle: 6 platforms that appear/disappear.

	@param origin Vector3
	@param parent Instance
]]
local function createTimedPlatformPuzzle(origin: Vector3, parent: Instance)
	local puzzleFolder = Instance.new("Folder")
	puzzleFolder.Name = "TimedPlatformPuzzle"
	puzzleFolder.Parent = parent

	local platformCount = 6

	for i = 1, platformCount do
		local platform = Instance.new("Part")
		platform.Name = "TimedPlatform_" .. tostring(i)
		platform.Size = Vector3.new(6, 2, 6)
		platform.Position = origin + Vector3.new((i - 1) * 8, 0, 0)
		platform.Anchored = true
		platform.Material = Enum.Material.Neon
		platform.Color = Color3.fromRGB(100, 200, 255)
		platform:SetAttribute("TimedPlatform", true)
		platform.Parent = puzzleFolder

		-- Stagger the appear/disappear timing
		local delay = (i - 1) * 0.8
		task.delay(delay, function()
			while platform and platform.Parent do
				-- Disappear
				local fadeOut = TweenService:Create(platform, TweenInfo.new(0.5), {
					Transparency = 1,
				})
				fadeOut:Play()
				fadeOut.Completed:Connect(function()
					if platform and platform.Parent then
						platform.CanCollide = false
					end
				end)

				task.wait(2.5)

				-- Appear
				if not platform or not platform.Parent then break end
				platform.CanCollide = true
				local fadeIn = TweenService:Create(platform, TweenInfo.new(0.5), {
					Transparency = 0,
				})
				fadeIn:Play()

				task.wait(2.5)
			end
		end)
	end
end

--[[
	Creates the memory tiles puzzle: 4x4 grid that briefly shows safe tiles.

	@param origin Vector3
	@param parent Instance
]]
local function createMemoryTilesPuzzle(origin: Vector3, parent: Instance)
	local puzzleFolder = Instance.new("Folder")
	puzzleFolder.Name = "MemoryTilesPuzzle"
	puzzleFolder.Parent = parent

	local gridSize = 4
	local tileSize = 5
	local tileGap = 1

	-- Determine safe tiles (randomize a path)
	local safeTiles = {}
	for row = 1, gridSize do
		local safeCol = math.random(1, gridSize)
		safeTiles[row .. "_" .. safeCol] = true
		-- Add one extra safe tile per row for some variety
		local extraCol = math.random(1, gridSize)
		safeTiles[row .. "_" .. extraCol] = true
	end

	local tiles = {}

	for row = 1, gridSize do
		for col = 1, gridSize do
			local key = row .. "_" .. col
			local isSafe = safeTiles[key] == true

			local tile = Instance.new("Part")
			tile.Name = "Tile_" .. key
			tile.Size = Vector3.new(tileSize, 1, tileSize)
			tile.Position = origin + Vector3.new(
				(col - 1) * (tileSize + tileGap),
				0,
				(row - 1) * (tileSize + tileGap)
			)
			tile.Anchored = true
			tile.Material = Enum.Material.SmoothPlastic
			tile.Color = Color3.fromRGB(180, 180, 190)
			tile:SetAttribute("MemoryTile", true)
			tile:SetAttribute("IsSafe", isSafe)
			tile.Parent = puzzleFolder

			table.insert(tiles, { part = tile, safe = isSafe })

			-- Unsafe tiles damage the player
			if not isSafe then
				tile.Touched:Connect(function(hit)
					local character = hit.Parent
					local humanoid = character and character:FindFirstChildWhichIsA("Humanoid")
					if humanoid and humanoid.Health > 0 then
						humanoid:TakeDamage(25)
						-- Flash red briefly
						tile.Color = Color3.fromRGB(220, 50, 50)
						task.delay(0.3, function()
							if tile and tile.Parent then
								tile.Color = Color3.fromRGB(180, 180, 190)
							end
						end)
					end
				end)
			end
		end
	end

	-- Briefly show safe tiles at the start
	task.spawn(function()
		-- Show safe tiles as green
		for _, tileData in ipairs(tiles) do
			if tileData.safe then
				tileData.part.Color = Color3.fromRGB(50, 200, 80)
			else
				tileData.part.Color = Color3.fromRGB(180, 180, 190)
			end
		end

		task.wait(3)

		-- Hide the hint, all tiles go neutral
		for _, tileData in ipairs(tiles) do
			tileData.part.Color = Color3.fromRGB(180, 180, 190)
		end
	end)
end

--[[
	Creates the boss arena: large circular platform with throne.

	@param parent Instance
]]
local function createBossArena(parent: Instance)
	local arenaCenter = Vector3.new(80, 32, 120)
	local arenaRadius = 40 -- 80 stud diameter

	-- Circular arena (approximated with a large cylinder)
	local arena = Instance.new("Part")
	arena.Name = "BossArena"
	arena.Shape = Enum.PartType.Cylinder
	arena.Size = Vector3.new(3, arenaRadius * 2, arenaRadius * 2)
	arena.CFrame = CFrame.new(arenaCenter) * CFrame.Angles(0, 0, math.rad(90))
	arena.Anchored = true
	arena.Material = Enum.Material.SmoothPlastic
	arena.Color = Color3.fromRGB(200, 150, 180)
	arena:SetAttribute("BossArena", true)
	arena.Parent = parent

	-- Throne at center
	-- Seat
	local throneSeat = Instance.new("Part")
	throneSeat.Name = "ThroneSeat"
	throneSeat.Size = Vector3.new(8, 4, 6)
	throneSeat.Position = arenaCenter + Vector3.new(0, 4, 0)
	throneSeat.Anchored = true
	throneSeat.Material = Enum.Material.SmoothPlastic
	throneSeat.Color = Color3.fromRGB(180, 130, 255)
	throneSeat.Parent = parent

	-- Throne back
	local throneBack = Instance.new("Part")
	throneBack.Name = "ThroneBack"
	throneBack.Size = Vector3.new(8, 12, 2)
	throneBack.Position = arenaCenter + Vector3.new(0, 10, -2)
	throneBack.Anchored = true
	throneBack.Material = Enum.Material.SmoothPlastic
	throneBack.Color = Color3.fromRGB(160, 100, 240)
	throneBack.Parent = parent

	-- Throne billboard
	local billboard = Instance.new("BillboardGui")
	billboard.Name = "ThroneLabel"
	billboard.Size = UDim2.new(0, 300, 0, 50)
	billboard.StudsOffset = Vector3.new(0, 10, 0)
	billboard.AlwaysOnTop = true
	billboard.Parent = throneBack

	local label = Instance.new("TextLabel")
	label.Name = "Text"
	label.Size = UDim2.new(1, 0, 1, 0)
	label.BackgroundTransparency = 0.3
	label.BackgroundColor3 = Color3.fromRGB(40, 20, 60)
	label.TextColor3 = Color3.fromRGB(255, 215, 0)
	label.Font = Enum.Font.GothamBold
	label.TextSize = 20
	label.Text = "The Balloon King awaits..."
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
	checkpoint.Color = Color3.fromRGB(255, 150, 200)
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
	label.BackgroundColor3 = Color3.fromRGB(40, 20, 60)
	label.TextColor3 = Color3.fromRGB(255, 150, 200)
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
	spawn.Name = "Level5Spawn"
	spawn.Size = Vector3.new(8, 1, 8)
	spawn.Position = SPAWN_POSITION
	spawn.Anchored = true
	spawn.Material = Enum.Material.Neon
	spawn.Color = Color3.fromRGB(255, 150, 200)
	spawn.Transparency = 0.5
	spawn.CanCollide = true
	spawn:SetAttribute("LevelSpawn", 5)
	spawn.Parent = parent
end

--[[
	Generates the complete Level 5: Balloon Palace.

	@return Model
]]
function Level5Generator.generate(): Model
	local model = Instance.new("Model")
	model.Name = "Level5"

	-- Palace structure
	createFloor(model)
	createWalls(model)
	createSpawn(model)

	-- Grand staircase
	createGrandStaircase(model)

	-- Chandelier
	createChandelier(model)

	-- Decorative balloon clusters (20 groups)
	for i, pos in ipairs(BALLOON_CLUSTER_POSITIONS) do
		createBalloonCluster(pos, i, model)
	end

	-- Puzzle gauntlet (upper platform area)
	-- Puzzle 1: Color match
	createColorMatchPuzzle(Vector3.new(-60, 32, 50), model)

	-- Puzzle 2: Timed platforming
	createTimedPlatformPuzzle(Vector3.new(-20, 35, 80), model)

	-- Puzzle 3: Memory tiles
	createMemoryTilesPuzzle(Vector3.new(30, 32, 60), model)

	-- Boss arena
	createBossArena(model)

	-- Coins (40)
	for i, pos in ipairs(COIN_POSITIONS) do
		createCoin(pos, i, model)
	end

	-- Checkpoints (3)
	for i, pos in ipairs(CHECKPOINT_POSITIONS) do
		createCheckpoint(pos, i, model)
	end

	return model
end

return Level5Generator
