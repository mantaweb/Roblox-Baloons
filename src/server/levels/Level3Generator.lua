--[[
    Level 3: Jelly Cave
    Dark underground cave with glowing jelly elements, maze, and puzzles.
    Part of "Arthur and the Magical World"
]]

local TweenService = game:GetService("TweenService")

local Level3Generator = {}

-- Helper: create a basic Part
local function createPart(parent, props)
    local part = Instance.new("Part")
    part.Anchored = true
    part.TopSurface = Enum.SurfaceType.Smooth
    part.BottomSurface = Enum.SurfaceType.Smooth
    for key, value in pairs(props) do
        part[key] = value
    end
    part.Parent = parent
    return part
end

-- Helper: add a PointLight
local function addPointLight(parent, brightness, range, color)
    local light = Instance.new("PointLight")
    light.Brightness = brightness or 1
    light.Range = range or 12
    light.Color = color or Color3.new(1, 1, 1)
    light.Parent = parent
end

-- Helper: add BillboardGui with text to a part
local function addBillboardText(parent, text)
    local bbg = Instance.new("BillboardGui")
    bbg.Size = UDim2.new(6, 0, 2, 0)
    bbg.StudsOffset = Vector3.new(0, 3, 0)
    bbg.AlwaysOnTop = false
    bbg.MaxDistance = 30
    bbg.Parent = parent

    local label = Instance.new("TextLabel")
    label.Size = UDim2.new(1, 0, 1, 0)
    label.BackgroundTransparency = 1
    label.TextColor3 = Color3.fromRGB(200, 255, 200)
    label.TextScaled = true
    label.Font = Enum.Font.Fantasy
    label.Text = text
    label.Parent = bbg
end

-- Random jelly color
local function randomJellyColor()
    local colors = {
        Color3.fromRGB(180, 50, 220),  -- purple
        Color3.fromRGB(255, 80, 180),  -- pink
        Color3.fromRGB(50, 220, 100),  -- green
        Color3.fromRGB(100, 200, 255), -- light blue
        Color3.fromRGB(220, 50, 255),  -- magenta
    }
    return colors[math.random(1, #colors)]
end

function Level3Generator.generate()
    local model = Instance.new("Model")
    model.Name = "Level3"

    ---------------------------------------------------------------------------
    -- Lighting Configuration
    ---------------------------------------------------------------------------
    local lightingConfig = Instance.new("Folder")
    lightingConfig.Name = "LightingConfig"
    lightingConfig.Parent = model
    lightingConfig:SetAttribute("Ambient", Color3.fromRGB(15, 10, 20))
    lightingConfig:SetAttribute("Brightness", 0.2)
    lightingConfig:SetAttribute("OutdoorAmbient", Color3.fromRGB(10, 10, 15))

    ---------------------------------------------------------------------------
    -- Cave Structure (hollow box)
    ---------------------------------------------------------------------------
    local caveFolder = Instance.new("Folder")
    caveFolder.Name = "CaveStructure"
    caveFolder.Parent = model

    local caveColor = Color3.fromRGB(60, 60, 70)
    local caveMaterial = Enum.Material.Slate

    -- Floor
    createPart(caveFolder, {
        Name = "CaveFloor",
        Size = Vector3.new(300, 4, 300),
        Position = Vector3.new(0, -2, 0),
        Color = caveColor,
        Material = caveMaterial,
    })

    -- Ceiling
    createPart(caveFolder, {
        Name = "CaveCeiling",
        Size = Vector3.new(300, 4, 300),
        Position = Vector3.new(0, 50, 0),
        Color = caveColor,
        Material = caveMaterial,
    })

    -- Wall North
    createPart(caveFolder, {
        Name = "CaveWallNorth",
        Size = Vector3.new(300, 54, 4),
        Position = Vector3.new(0, 25, -152),
        Color = caveColor,
        Material = caveMaterial,
    })

    -- Wall South
    createPart(caveFolder, {
        Name = "CaveWallSouth",
        Size = Vector3.new(300, 54, 4),
        Position = Vector3.new(0, 25, 152),
        Color = caveColor,
        Material = caveMaterial,
    })

    -- Wall East
    createPart(caveFolder, {
        Name = "CaveWallEast",
        Size = Vector3.new(4, 54, 300),
        Position = Vector3.new(152, 25, 0),
        Color = caveColor,
        Material = caveMaterial,
    })

    -- Wall West
    createPart(caveFolder, {
        Name = "CaveWallWest",
        Size = Vector3.new(4, 54, 300),
        Position = Vector3.new(-152, 25, 0),
        Color = caveColor,
        Material = caveMaterial,
    })

    ---------------------------------------------------------------------------
    -- Kill Zone (below cave)
    ---------------------------------------------------------------------------
    local killZone = createPart(model, {
        Name = "KillZone",
        Size = Vector3.new(400, 2, 400),
        Position = Vector3.new(0, -50, 0),
        Transparency = 1,
        CanCollide = false,
    })
    killZone:SetAttribute("IsKillZone", true)

    ---------------------------------------------------------------------------
    -- Glowing Jelly Stalactites (hanging from ceiling)
    ---------------------------------------------------------------------------
    local stalactiteFolder = Instance.new("Folder")
    stalactiteFolder.Name = "JellyStalactites"
    stalactiteFolder.Parent = model

    local stalactitePositions = {
        Vector3.new(-60, 42, -80),
        Vector3.new(40, 38, -100),
        Vector3.new(-100, 40, -20),
        Vector3.new(80, 36, 30),
        Vector3.new(-30, 44, 60),
        Vector3.new(100, 39, -60),
        Vector3.new(-80, 41, 100),
        Vector3.new(20, 37, 90),
        Vector3.new(60, 43, -40),
        Vector3.new(-110, 38, -110),
        Vector3.new(110, 40, 110),
        Vector3.new(-50, 35, 40),
    }

    for i, pos in ipairs(stalactitePositions) do
        local jellyColor = randomJellyColor()
        local stalactite = createPart(stalactiteFolder, {
            Name = "Stalactite_" .. i,
            Shape = Enum.PartType.Ball,
            Size = Vector3.new(4, 8, 4),
            Position = pos,
            Color = jellyColor,
            Material = Enum.Material.Neon,
        })
        addPointLight(stalactite, 0.8, 20, jellyColor)
    end

    ---------------------------------------------------------------------------
    -- Dark Maze Section (10 corridors)
    ---------------------------------------------------------------------------
    local mazeFolder = Instance.new("Folder")
    mazeFolder.Name = "DarkMaze"
    mazeFolder.Parent = model

    local mazeColor = Color3.fromRGB(45, 45, 55)
    local wallHeight = 16
    local wallThickness = 4

    -- Maze occupies the area roughly from X=-120 to X=0, Z=-120 to Z=0
    -- 10 wall segments forming corridors
    local mazeWalls = {
        -- Outer boundary adjustments (partial walls to form entrances)
        {pos = Vector3.new(-60, wallHeight / 2, -120), size = Vector3.new(120, wallHeight, wallThickness)}, -- north wall
        {pos = Vector3.new(-60, wallHeight / 2, 0),    size = Vector3.new(80, wallHeight, wallThickness)},  -- south wall (gap for exit)
        {pos = Vector3.new(-120, wallHeight / 2, -60),  size = Vector3.new(wallThickness, wallHeight, 120)}, -- west wall
        {pos = Vector3.new(0, wallHeight / 2, -60),     size = Vector3.new(wallThickness, wallHeight, 80)},  -- east wall (gap for entrance)

        -- Internal maze walls (corridors)
        {pos = Vector3.new(-90, wallHeight / 2, -90),  size = Vector3.new(wallThickness, wallHeight, 60)},
        {pos = Vector3.new(-60, wallHeight / 2, -80),  size = Vector3.new(60, wallHeight, wallThickness)},
        {pos = Vector3.new(-60, wallHeight / 2, -50),  size = Vector3.new(wallThickness, wallHeight, 40)},
        {pos = Vector3.new(-30, wallHeight / 2, -60),  size = Vector3.new(40, wallHeight, wallThickness)},
        {pos = Vector3.new(-30, wallHeight / 2, -30),  size = Vector3.new(wallThickness, wallHeight, 60)},
        {pos = Vector3.new(-80, wallHeight / 2, -30),  size = Vector3.new(60, wallHeight, wallThickness)},
    }

    for i, wall in ipairs(mazeWalls) do
        createPart(mazeFolder, {
            Name = "MazeWall_" .. i,
            Size = wall.size,
            Position = wall.pos,
            Color = mazeColor,
            Material = Enum.Material.Slate,
        })
    end

    ---------------------------------------------------------------------------
    -- Wall Clues (BillboardGui on maze walls)
    ---------------------------------------------------------------------------
    local clues = {
        {pos = Vector3.new(-105, 6, -100), text = "Turn left at the glow"},
        {pos = Vector3.new(-75, 6, -75),   text = "Follow the purple light"},
        {pos = Vector3.new(-45, 6, -55),   text = "The exit shimmers green"},
        {pos = Vector3.new(-90, 6, -35),   text = "Almost there... keep going"},
        {pos = Vector3.new(-15, 6, -45),   text = "Look up for guidance"},
    }

    local cluesFolder = Instance.new("Folder")
    cluesFolder.Name = "MazeClues"
    cluesFolder.Parent = model

    for i, clue in ipairs(clues) do
        local cluePart = createPart(cluesFolder, {
            Name = "Clue_" .. i,
            Size = Vector3.new(0.5, 0.5, 0.5),
            Position = clue.pos,
            Transparency = 1,
            CanCollide = false,
        })
        addBillboardText(cluePart, clue.text)
    end

    ---------------------------------------------------------------------------
    -- Simon-Says Puzzle
    ---------------------------------------------------------------------------
    local simonFolder = Instance.new("Folder")
    simonFolder.Name = "SimonSaysPuzzle"
    simonFolder.Parent = model

    -- Simon platform
    createPart(simonFolder, {
        Name = "SimonPlatform",
        Size = Vector3.new(30, 1, 30),
        Position = Vector3.new(80, 0.5, -80),
        Color = Color3.fromRGB(50, 50, 60),
        Material = Enum.Material.Slate,
    })

    local simonColors = {
        {name = "Red",    color = Color3.fromRGB(220, 40, 40),  pos = Vector3.new(73, 1.5, -87)},
        {name = "Blue",   color = Color3.fromRGB(40, 100, 220), pos = Vector3.new(87, 1.5, -87)},
        {name = "Green",  color = Color3.fromRGB(40, 200, 60),  pos = Vector3.new(73, 1.5, -73)},
        {name = "Yellow", color = Color3.fromRGB(240, 220, 40), pos = Vector3.new(87, 1.5, -73)},
    }

    -- Store the correct sequence as an attribute on the folder
    -- Example sequence: 3, 1, 4, 2 (Green, Red, Yellow, Blue)
    simonFolder:SetAttribute("Sequence", "3,1,4,2")
    simonFolder:SetAttribute("CurrentStep", 0)
    simonFolder:SetAttribute("IsSolved", false)

    for idx, padData in ipairs(simonColors) do
        local pad = createPart(simonFolder, {
            Name = "SimonPad_" .. padData.name,
            Size = Vector3.new(6, 1, 6),
            Position = padData.pos,
            Color = padData.color,
            Material = Enum.Material.SmoothPlastic,
        })
        pad:SetAttribute("PuzzleId", "SimonSays")
        pad:SetAttribute("PadIndex", idx)

        -- Light up effect when stepped on
        pad.Touched:Connect(function(hit)
            local humanoid = hit.Parent and hit.Parent:FindFirstChild("Humanoid")
            if humanoid then
                -- Flash to neon briefly
                local originalMaterial = pad.Material
                pad.Material = Enum.Material.Neon
                task.delay(0.5, function()
                    pad.Material = originalMaterial
                end)
            end
        end)
    end

    ---------------------------------------------------------------------------
    -- Jelly Bouncing Pads (6)
    ---------------------------------------------------------------------------
    local bouncePadsFolder = Instance.new("Folder")
    bouncePadsFolder.Name = "JellyBouncePads"
    bouncePadsFolder.Parent = model

    local bouncePadPositions = {
        Vector3.new(40, 0.5, 40),
        Vector3.new(60, 0.5, 80),
        Vector3.new(-40, 0.5, 60),
        Vector3.new(100, 0.5, 20),
        Vector3.new(-80, 0.5, 80),
        Vector3.new(20, 0.5, 120),
    }

    for i, pos in ipairs(bouncePadPositions) do
        local pad = createPart(bouncePadsFolder, {
            Name = "BouncePad_" .. i,
            Size = Vector3.new(8, 1.5, 8),
            Position = pos,
            Color = Color3.fromRGB(50, 255, 100),
            Material = Enum.Material.Neon,
        })
        pad:SetAttribute("IsBouncePad", true)
        pad:SetAttribute("BounceForce", 80)

        pad.Touched:Connect(function(hit)
            local humanoid = hit.Parent and hit.Parent:FindFirstChild("Humanoid")
            if humanoid then
                local hrp = hit.Parent:FindFirstChild("HumanoidRootPart")
                if hrp then
                    -- Apply upward bounce
                    local bodyVelocity = Instance.new("BodyVelocity")
                    bodyVelocity.Velocity = Vector3.new(0, 80, 0)
                    bodyVelocity.MaxForce = Vector3.new(0, 50000, 0)
                    bodyVelocity.P = 10000
                    bodyVelocity.Parent = hrp

                    -- Jelly squish animation on the pad
                    local squish = TweenService:Create(
                        pad,
                        TweenInfo.new(0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, 0, true),
                        {Size = Vector3.new(9, 0.5, 9)}
                    )
                    squish:Play()

                    task.delay(0.3, function()
                        if bodyVelocity and bodyVelocity.Parent then
                            bodyVelocity:Destroy()
                        end
                    end)
                end
            end
        end)
    end

    ---------------------------------------------------------------------------
    -- Glowing Mushrooms (15 for ambient light)
    ---------------------------------------------------------------------------
    local mushroomFolder = Instance.new("Folder")
    mushroomFolder.Name = "GlowingMushrooms"
    mushroomFolder.Parent = model

    for i = 1, 15 do
        local mx = math.random(-130, 130)
        local mz = math.random(-130, 130)
        local mushroomColor = randomJellyColor()

        -- Stem
        createPart(mushroomFolder, {
            Name = "MushroomStem_" .. i,
            Shape = Enum.PartType.Cylinder,
            Size = Vector3.new(3, 1.5, 1.5),
            Position = Vector3.new(mx, 1.5, mz),
            Orientation = Vector3.new(0, 0, 90),
            Color = Color3.fromRGB(200, 200, 210),
            Material = Enum.Material.SmoothPlastic,
        })

        -- Cap (glowing)
        local cap = createPart(mushroomFolder, {
            Name = "MushroomCap_" .. i,
            Shape = Enum.PartType.Ball,
            Size = Vector3.new(4, 3, 4),
            Position = Vector3.new(mx, 3.5, mz),
            Color = mushroomColor,
            Material = Enum.Material.Neon,
        })
        addPointLight(cap, 0.6, 16, mushroomColor)
    end

    ---------------------------------------------------------------------------
    -- Coins (25 in dark corners)
    ---------------------------------------------------------------------------
    local coinsFolder = Instance.new("Folder")
    coinsFolder.Name = "Coins"
    coinsFolder.Parent = model

    for i = 1, 25 do
        local cx = math.random(-130, 130)
        local cz = math.random(-130, 130)
        local coin = createPart(coinsFolder, {
            Name = "Coin_" .. i,
            Shape = Enum.PartType.Cylinder,
            Size = Vector3.new(1, 2, 2),
            Position = Vector3.new(cx, 2, cz),
            Orientation = Vector3.new(0, 0, 90),
            Color = Color3.fromRGB(255, 215, 0),
            Material = Enum.Material.Neon,
        })
        coin:SetAttribute("IsCoin", true)
        coin:SetAttribute("CoinValue", 1)
    end

    ---------------------------------------------------------------------------
    -- Checkpoints (3)
    ---------------------------------------------------------------------------
    local checkpointPositions = {
        Vector3.new(0, 1, -60),
        Vector3.new(80, 1, -40),
        Vector3.new(0, 1, 100),
    }

    for i, pos in ipairs(checkpointPositions) do
        local cp = createPart(model, {
            Name = "Checkpoint_" .. i,
            Size = Vector3.new(10, 1, 10),
            Position = pos,
            Color = Color3.fromRGB(150, 80, 200),
            Material = Enum.Material.SmoothPlastic,
        })
        cp:SetAttribute("Checkpoint", true)
        cp:SetAttribute("CheckpointIndex", i)
    end

    ---------------------------------------------------------------------------
    -- Spawn Point (cave entrance)
    ---------------------------------------------------------------------------
    local spawn = Instance.new("SpawnLocation")
    spawn.Name = "SpawnPoint"
    spawn.Anchored = true
    spawn.Size = Vector3.new(8, 1, 8)
    spawn.Position = Vector3.new(0, 5, 0)
    spawn.Color = Color3.fromRGB(100, 200, 255)
    spawn.Material = Enum.Material.SmoothPlastic
    spawn.TopSurface = Enum.SurfaceType.Smooth
    spawn.BottomSurface = Enum.SurfaceType.Smooth
    spawn.Parent = model

    ---------------------------------------------------------------------------
    -- Exit Gate
    ---------------------------------------------------------------------------
    local gateFolder = Instance.new("Folder")
    gateFolder.Name = "ExitGate"
    gateFolder.Parent = model

    createPart(gateFolder, {
        Name = "GatePillarLeft",
        Size = Vector3.new(4, 20, 4),
        Position = Vector3.new(-10, 10, 145),
        Color = Color3.fromRGB(80, 80, 90),
        Material = Enum.Material.Slate,
    })

    createPart(gateFolder, {
        Name = "GatePillarRight",
        Size = Vector3.new(4, 20, 4),
        Position = Vector3.new(10, 10, 145),
        Color = Color3.fromRGB(80, 80, 90),
        Material = Enum.Material.Slate,
    })

    createPart(gateFolder, {
        Name = "GateArch",
        Size = Vector3.new(24, 4, 4),
        Position = Vector3.new(0, 20, 145),
        Color = Color3.fromRGB(80, 80, 90),
        Material = Enum.Material.Slate,
    })

    local gateDoor = createPart(gateFolder, {
        Name = "GateDoor",
        Size = Vector3.new(16, 16, 2),
        Position = Vector3.new(0, 8, 145),
        Color = Color3.fromRGB(60, 50, 70),
        Material = Enum.Material.Slate,
    })

    local isOpenValue = Instance.new("BoolValue")
    isOpenValue.Name = "IsOpen"
    isOpenValue.Value = false
    isOpenValue.Parent = gateDoor

    -- Gate glow (to help players find it in the dark)
    addPointLight(gateDoor, 0.5, 24, Color3.fromRGB(100, 255, 150))

    return model
end

return Level3Generator
