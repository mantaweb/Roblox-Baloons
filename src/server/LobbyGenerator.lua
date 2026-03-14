--[[
	LobbyGenerator (ModuleScript)
	Arthur and the Magical World

	Generates the game lobby with spawn point, level portals,
	decorative candy trees, and magical lighting effects.
]]

local Lighting = game:GetService("Lighting")

local LobbyGenerator = {}

-- Level portal definitions with names and theme colors
local LEVEL_PORTALS = {
	{
		id = "level_1",
		name = "Candy Meadows",
		color = Color3.fromRGB(255, 105, 180), -- Pink
	},
	{
		id = "level_2",
		name = "Chocolate Caves",
		color = Color3.fromRGB(139, 69, 19), -- Brown
	},
	{
		id = "level_3",
		name = "Jellybean Jungle",
		color = Color3.fromRGB(50, 205, 50), -- Green
	},
	{
		id = "level_4",
		name = "Lollipop Skylands",
		color = Color3.fromRGB(135, 206, 250), -- Sky blue
	},
	{
		id = "level_5",
		name = "Sugar Crystal Palace",
		color = Color3.fromRGB(180, 130, 255), -- Purple
	},
}

-- Candy tree color palette
local CANDY_COLORS = {
	Color3.fromRGB(255, 105, 180), -- Pink
	Color3.fromRGB(50, 205, 50),   -- Green
	Color3.fromRGB(135, 206, 250), -- Light blue
	Color3.fromRGB(255, 165, 0),   -- Orange
	Color3.fromRGB(180, 130, 255), -- Purple
	Color3.fromRGB(255, 255, 100), -- Yellow
}

-- Layout constants
local GROUND_SIZE = Vector3.new(200, 2, 200)
local GROUND_COLOR = Color3.fromRGB(245, 240, 235) -- Off-white
local SPAWN_SIZE = Vector3.new(20, 1, 20)
local SPAWN_COLOR = Color3.fromRGB(150, 100, 220) -- Purple
local PORTAL_RADIUS = 40 -- Distance from spawn to portal semicircle
local PILLAR_HEIGHT = 16
local PILLAR_WIDTH = 2
local ARCH_HEIGHT = 2
local PORTAL_GAP = 8 -- Gap between pillars

--[[
	Creates the ground platform for the lobby.

	@param parent Instance
	@return Part
]]
local function createGround(parent: Instance): Part
	local ground = Instance.new("Part")
	ground.Name = "LobbyGround"
	ground.Size = GROUND_SIZE
	ground.Position = Vector3.new(0, -1, 0)
	ground.Anchored = true
	ground.Material = Enum.Material.SmoothPlastic
	ground.Color = GROUND_COLOR
	ground.Parent = parent
	return ground
end

--[[
	Creates the SpawnLocation at the center of the lobby.

	@param parent Instance
	@return SpawnLocation
]]
local function createSpawnLocation(parent: Instance): SpawnLocation
	local spawn = Instance.new("SpawnLocation")
	spawn.Name = "LobbySpawn"
	spawn.Size = SPAWN_SIZE
	spawn.Position = Vector3.new(0, 0.5, 0)
	spawn.Anchored = true
	spawn.Material = Enum.Material.SmoothPlastic
	spawn.Color = SPAWN_COLOR
	spawn.CanCollide = true
	spawn.Parent = parent
	return spawn
end

--[[
	Creates a single level portal with two pillars, an arch,
	a label, and an invisible touch zone.

	@param portalData table -- { id, name, color }
	@param position Vector3 -- Center position of the portal
	@param parent Instance
	@return Model
]]
local function createPortal(portalData, position: Vector3, parent: Instance): Model
	local portalModel = Instance.new("Model")
	portalModel.Name = "Portal_" .. portalData.id

	-- Left pillar
	local leftPillar = Instance.new("Part")
	leftPillar.Name = "LeftPillar"
	leftPillar.Size = Vector3.new(PILLAR_WIDTH, PILLAR_HEIGHT, PILLAR_WIDTH)
	leftPillar.Position = position + Vector3.new(-PORTAL_GAP / 2, PILLAR_HEIGHT / 2, 0)
	leftPillar.Anchored = true
	leftPillar.Material = Enum.Material.SmoothPlastic
	leftPillar.Color = portalData.color
	leftPillar.Parent = portalModel

	-- Right pillar
	local rightPillar = Instance.new("Part")
	rightPillar.Name = "RightPillar"
	rightPillar.Size = Vector3.new(PILLAR_WIDTH, PILLAR_HEIGHT, PILLAR_WIDTH)
	rightPillar.Position = position + Vector3.new(PORTAL_GAP / 2, PILLAR_HEIGHT / 2, 0)
	rightPillar.Anchored = true
	rightPillar.Material = Enum.Material.SmoothPlastic
	rightPillar.Color = portalData.color
	rightPillar.Parent = portalModel

	-- Top arch connecting the pillars
	local arch = Instance.new("Part")
	arch.Name = "Arch"
	arch.Size = Vector3.new(PORTAL_GAP + PILLAR_WIDTH, ARCH_HEIGHT, PILLAR_WIDTH)
	arch.Position = position + Vector3.new(0, PILLAR_HEIGHT + ARCH_HEIGHT / 2, 0)
	arch.Anchored = true
	arch.Material = Enum.Material.Neon
	arch.Color = portalData.color
	arch.Parent = portalModel

	-- Glow on the arch
	local archLight = Instance.new("PointLight")
	archLight.Brightness = 1
	archLight.Range = 15
	archLight.Color = portalData.color
	archLight.Parent = arch

	-- BillboardGui label above the arch
	local billboard = Instance.new("BillboardGui")
	billboard.Name = "PortalLabel"
	billboard.Size = UDim2.new(0, 200, 0, 50)
	billboard.StudsOffset = Vector3.new(0, 4, 0)
	billboard.AlwaysOnTop = true
	billboard.Parent = arch

	local label = Instance.new("TextLabel")
	label.Name = "LevelName"
	label.Size = UDim2.new(1, 0, 1, 0)
	label.BackgroundTransparency = 1
	label.Text = portalData.name
	label.TextColor3 = Color3.fromRGB(255, 255, 255)
	label.TextScaled = true
	label.Font = Enum.Font.FredokaOne
	label.Parent = billboard

	-- Text stroke for readability
	local stroke = Instance.new("UIStroke")
	stroke.Color = Color3.fromRGB(30, 30, 30)
	stroke.Thickness = 2
	stroke.Parent = label

	-- Invisible touch zone for teleporting
	local touchZone = Instance.new("Part")
	touchZone.Name = "TouchZone"
	touchZone.Size = Vector3.new(PORTAL_GAP, PILLAR_HEIGHT, 4)
	touchZone.Position = position + Vector3.new(0, PILLAR_HEIGHT / 2, 0)
	touchZone.Anchored = true
	touchZone.CanCollide = false
	touchZone.Transparency = 1
	touchZone:SetAttribute("LevelId", portalData.id)
	touchZone.Parent = portalModel

	portalModel.Parent = parent
	return portalModel
end

--[[
	Creates a decorative candy tree at the given position.

	@param position Vector3
	@param color Color3
	@param parent Instance
	@return Model
]]
local function createCandyTree(position: Vector3, color: Color3, parent: Instance): Model
	local tree = Instance.new("Model")
	tree.Name = "CandyTree"

	-- Trunk (cylinder)
	local trunk = Instance.new("Part")
	trunk.Name = "Trunk"
	trunk.Shape = Enum.PartType.Cylinder
	trunk.Size = Vector3.new(8, 2, 2) -- Height 8, diameter 2
	trunk.CFrame = CFrame.new(position + Vector3.new(0, 4, 0)) * CFrame.Angles(0, 0, math.rad(90))
	trunk.Anchored = true
	trunk.Material = Enum.Material.SmoothPlastic
	trunk.Color = Color3.fromRGB(200, 150, 100) -- Light brown
	trunk.Parent = tree

	-- Canopy (ball on top)
	local canopy = Instance.new("Part")
	canopy.Name = "Canopy"
	canopy.Shape = Enum.PartType.Ball
	canopy.Size = Vector3.new(8, 8, 8)
	canopy.Position = position + Vector3.new(0, 10, 0)
	canopy.Anchored = true
	canopy.Material = Enum.Material.SmoothPlastic
	canopy.Color = color
	canopy.Parent = tree

	tree.Parent = parent
	return tree
end

--[[
	Sets up magical lighting effects for the lobby:
	Bloom, ColorCorrection with warm pink tint, and ambient light.
]]
local function setupLighting()
	-- Remove existing post-processing if any
	for _, child in ipairs(Lighting:GetChildren()) do
		if child:IsA("BloomEffect") or child:IsA("ColorCorrectionEffect") then
			child:Destroy()
		end
	end

	-- Bloom effect for magical glow
	local bloom = Instance.new("BloomEffect")
	bloom.Intensity = 0.5
	bloom.Size = 24
	bloom.Threshold = 0.8
	bloom.Parent = Lighting

	-- Color correction with warm pink tint
	local colorCorrection = Instance.new("ColorCorrectionEffect")
	colorCorrection.TintColor = Color3.fromRGB(255, 230, 240) -- Subtle pink tint
	colorCorrection.Brightness = 0.02
	colorCorrection.Contrast = 0.05
	colorCorrection.Saturation = 0.15
	colorCorrection.Parent = Lighting

	-- Warm ambient lighting
	Lighting.Ambient = Color3.fromRGB(140, 120, 130)
	Lighting.OutdoorAmbient = Color3.fromRGB(180, 160, 170)
	Lighting.ClockTime = 14 -- Early afternoon
	Lighting.Brightness = 2
end

--[[
	Generates the complete lobby with ground, spawn, portals,
	decorative trees, and lighting.

	@return Model -- The lobby model containing all lobby parts
]]
function LobbyGenerator.generate(): Model
	local lobbyModel = Instance.new("Model")
	lobbyModel.Name = "Lobby"

	-- Ground platform
	createGround(lobbyModel)

	-- Spawn point at center
	createSpawnLocation(lobbyModel)

	-- Level portals in a semicircle in front of spawn
	for i, portalData in ipairs(LEVEL_PORTALS) do
		-- Distribute portals evenly across a semicircle (0 to 180 degrees)
		local totalPortals = #LEVEL_PORTALS
		local angle = math.rad(180 * (i - 1) / (totalPortals - 1))

		local x = math.cos(angle) * PORTAL_RADIUS
		local z = -math.sin(angle) * PORTAL_RADIUS -- Negative Z = "in front of" spawn

		local portalPos = Vector3.new(x, 0, z)
		createPortal(portalData, portalPos, lobbyModel)
	end

	-- Decorative candy trees scattered around the lobby
	local treePositions = {}
	local rng = Random.new(42) -- Fixed seed for consistent generation

	for _ = 1, 12 do
		-- Generate random positions avoiding the center area
		local attempts = 0
		local pos

		repeat
			local x = rng:NextNumber(-80, 80)
			local z = rng:NextNumber(-80, 80)
			pos = Vector3.new(x, 0, z)
			attempts += 1
		until pos.Magnitude > 30 or attempts > 20 -- Keep trees away from spawn area

		table.insert(treePositions, pos)

		local colorIndex = rng:NextInteger(1, #CANDY_COLORS)
		createCandyTree(pos, CANDY_COLORS[colorIndex], lobbyModel)
	end

	-- Set up magical lighting
	setupLighting()

	-- Parent the lobby to Workspace
	lobbyModel.Parent = workspace

	print("[LobbyGenerator] Lobby generated with " .. #LEVEL_PORTALS .. " portals and 12 candy trees")
	return lobbyModel
end

return LobbyGenerator
