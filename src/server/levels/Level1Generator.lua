--[[
    Level 1: Candy Forest
    A green forest with candy-colored trees, winding path, and puzzles.
    Part of "Arthur and the Magical World"
]]

local TweenService = game:GetService("TweenService")

local Level1Generator = {}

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

-- Helper: create a PointLight inside a part
local function addPointLight(parent, brightness, range, color)
    local light = Instance.new("PointLight")
    light.Brightness = brightness or 1
    light.Range = range or 12
    light.Color = color or Color3.new(1, 1, 1)
    light.Parent = parent
end

-- Helper: random warm hue for candy tree tops
local function randomWarmColor()
    local colors = {
        Color3.fromRGB(255, 105, 180), -- hot pink
        Color3.fromRGB(255, 165, 0),   -- orange
        Color3.fromRGB(255, 69, 0),    -- red-orange
        Color3.fromRGB(255, 200, 50),  -- golden yellow
        Color3.fromRGB(255, 80, 80),   -- soft red
        Color3.fromRGB(255, 140, 200), -- light pink
        Color3.fromRGB(240, 128, 128), -- light coral
        Color3.fromRGB(255, 218, 185), -- peach
    }
    return colors[math.random(1, #colors)]
end

function Level1Generator.generate()
    local model = Instance.new("Model")
    model.Name = "Level1"

    ---------------------------------------------------------------------------
    -- Ground
    ---------------------------------------------------------------------------
    createPart(model, {
        Name = "Ground",
        Size = Vector3.new(400, 4, 400),
        Position = Vector3.new(0, -2, 0),
        Color = Color3.fromRGB(76, 153, 0),
        Material = Enum.Material.Grass,
    })

    ---------------------------------------------------------------------------
    -- Kill Zone
    ---------------------------------------------------------------------------
    local killZone = createPart(model, {
        Name = "KillZone",
        Size = Vector3.new(500, 2, 500),
        Position = Vector3.new(0, -50, 0),
        Transparency = 1,
        CanCollide = false,
    })
    killZone:SetAttribute("IsKillZone", true)

    ---------------------------------------------------------------------------
    -- Winding Path
    ---------------------------------------------------------------------------
    local pathFolder = Instance.new("Folder")
    pathFolder.Name = "CandyPath"
    pathFolder.Parent = model

    local pathColors = {
        Color3.fromRGB(255, 182, 193), -- light pink
        Color3.fromRGB(173, 216, 230), -- light blue
        Color3.fromRGB(255, 255, 180), -- light yellow
        Color3.fromRGB(200, 255, 200), -- light green
    }

    -- Path segments winding from spawn (Z=-320) toward exit (Z=180)
    local pathPoints = {
        {x = 0,   z = -320, angle = 0},
        {x = 30,  z = -260, angle = 15},
        {x = -20, z = -200, angle = -10},
        {x = 40,  z = -140, angle = 20},
        {x = -30, z = -80,  angle = -15},
        {x = 10,  z = -20,  angle = 5},
        {x = -25, z = 40,   angle = -20},
        {x = 35,  z = 100,  angle = 10},
        {x = 0,   z = 160,  angle = 0},
    }

    for i, pt in ipairs(pathPoints) do
        createPart(pathFolder, {
            Name = "PathSegment_" .. i,
            Size = Vector3.new(18, 1, 70),
            Position = Vector3.new(pt.x, 0.5, pt.z),
            Orientation = Vector3.new(0, pt.angle, 0),
            Color = pathColors[(i - 1) % #pathColors + 1],
            Material = Enum.Material.SmoothPlastic,
        })
    end

    ---------------------------------------------------------------------------
    -- Candy Trees (30)
    ---------------------------------------------------------------------------
    local treesFolder = Instance.new("Folder")
    treesFolder.Name = "CandyTrees"
    treesFolder.Parent = model

    local trunkColors = {
        Color3.fromRGB(255, 150, 180), -- pink
        Color3.fromRGB(250, 128, 114), -- salmon
    }

    for i = 1, 30 do
        local tx = math.random(-180, 180)
        local tz = math.random(-180, 180)
        local trunkHeight = math.random(12, 20)

        -- Trunk (cylinder)
        local trunk = createPart(treesFolder, {
            Name = "TreeTrunk_" .. i,
            Shape = Enum.PartType.Cylinder,
            Size = Vector3.new(trunkHeight, 3, 3),
            Position = Vector3.new(tx, trunkHeight / 2, tz),
            Orientation = Vector3.new(0, 0, 90),
            Color = trunkColors[math.random(1, #trunkColors)],
            Material = Enum.Material.SmoothPlastic,
        })

        -- Tree top (ball)
        createPart(treesFolder, {
            Name = "TreeTop_" .. i,
            Shape = Enum.PartType.Ball,
            Size = Vector3.new(10, 10, 10),
            Position = Vector3.new(tx, trunkHeight + 5, tz),
            Color = randomWarmColor(),
            Material = Enum.Material.SmoothPlastic,
        })
    end

    ---------------------------------------------------------------------------
    -- Glowing Marshmallow Mushrooms (15)
    ---------------------------------------------------------------------------
    local mushroomFolder = Instance.new("Folder")
    mushroomFolder.Name = "MarshmallowMushrooms"
    mushroomFolder.Parent = model

    for i = 1, 15 do
        local mx = math.random(-170, 170)
        local mz = math.random(-170, 170)

        local mushroom = createPart(mushroomFolder, {
            Name = "Mushroom_" .. i,
            Shape = Enum.PartType.Ball,
            Size = Vector3.new(4, 4, 4),
            Position = Vector3.new(mx, 2.5, mz),
            Color = Color3.fromRGB(255, 250, 250),
            Material = Enum.Material.SmoothPlastic,
        })
        addPointLight(mushroom, 1.2, 14, Color3.fromRGB(255, 240, 220))
    end

    ---------------------------------------------------------------------------
    -- Spawn Point
    ---------------------------------------------------------------------------
    local spawn = Instance.new("SpawnLocation")
    spawn.Name = "SpawnPoint"
    spawn.Anchored = true
    spawn.Size = Vector3.new(8, 1, 8)
    spawn.Position = Vector3.new(0, 5, -320)
    spawn.Color = Color3.fromRGB(100, 200, 255)
    spawn.Material = Enum.Material.SmoothPlastic
    spawn.TopSurface = Enum.SurfaceType.Smooth
    spawn.BottomSurface = Enum.SurfaceType.Smooth
    spawn.Parent = model

    ---------------------------------------------------------------------------
    -- Puzzle Area 1: Color Sequence Puzzle
    ---------------------------------------------------------------------------
    local puzzleFolder = Instance.new("Folder")
    puzzleFolder.Name = "ColorSequencePuzzle"
    puzzleFolder.Parent = model

    local puzzleColors = {
        {name = "Red",    color = Color3.fromRGB(220, 40, 40)},
        {name = "Blue",   color = Color3.fromRGB(40, 100, 220)},
        {name = "Green",  color = Color3.fromRGB(40, 180, 60)},
        {name = "Yellow", color = Color3.fromRGB(240, 220, 40)},
    }

    local puzzleBaseX = -60
    local puzzleBaseZ = -100

    for idx, pData in ipairs(puzzleColors) do
        local button = createPart(puzzleFolder, {
            Name = "PuzzleButton_" .. pData.name,
            Size = Vector3.new(6, 2, 6),
            Position = Vector3.new(puzzleBaseX + (idx - 1) * 10, 1.5, puzzleBaseZ),
            Color = pData.color,
            Material = Enum.Material.SmoothPlastic,
        })
        button:SetAttribute("PuzzleId", "ColorSequence")
        button:SetAttribute("ColorIndex", idx)

        local prompt = Instance.new("ProximityPrompt")
        prompt.ActionText = "Press " .. pData.name
        prompt.ObjectText = pData.name .. " Button"
        prompt.HoldDuration = 0.3
        prompt.MaxActivationDistance = 8
        prompt.Parent = button
    end

    -- Platform under puzzle buttons
    createPart(puzzleFolder, {
        Name = "PuzzlePlatform",
        Size = Vector3.new(50, 1, 14),
        Position = Vector3.new(puzzleBaseX + 15, 0.5, puzzleBaseZ),
        Color = Color3.fromRGB(180, 160, 220),
        Material = Enum.Material.SmoothPlastic,
    })

    ---------------------------------------------------------------------------
    -- Puzzle Area 2: Scatter Keys (3 golden key parts)
    ---------------------------------------------------------------------------
    local keysFolder = Instance.new("Folder")
    keysFolder.Name = "ScatterKeys"
    keysFolder.Parent = model

    local keyPositions = {
        Vector3.new(80, 3, -150),
        Vector3.new(-100, 3, 50),
        Vector3.new(50, 3, 120),
    }

    for i, pos in ipairs(keyPositions) do
        local key = createPart(keysFolder, {
            Name = "KeyPart_" .. i,
            Size = Vector3.new(2, 4, 1),
            Position = pos,
            Color = Color3.fromRGB(255, 215, 0),
            Material = Enum.Material.Neon,
        })
        key:SetAttribute("IsKeyPart", true)
        key:SetAttribute("KeyIndex", i)
        addPointLight(key, 1.5, 16, Color3.fromRGB(255, 215, 0))
    end

    ---------------------------------------------------------------------------
    -- Wobbly Bridges (5)
    ---------------------------------------------------------------------------
    local bridgesFolder = Instance.new("Folder")
    bridgesFolder.Name = "WobblyBridges"
    bridgesFolder.Parent = model

    local bridgePositions = {
        Vector3.new(0, 1, -230),
        Vector3.new(20, 1, -170),
        Vector3.new(-15, 1, -50),
        Vector3.new(30, 1, 30),
        Vector3.new(-10, 1, 130),
    }

    for i, pos in ipairs(bridgePositions) do
        local bridge = createPart(bridgesFolder, {
            Name = "WobblyBridge_" .. i,
            Size = Vector3.new(14, 1, 6),
            Position = pos,
            Color = Color3.fromRGB(180, 130, 70),
            Material = Enum.Material.Wood,
        })
        bridge:SetAttribute("IsWobblyBridge", true)

        -- Wobble tween on touch
        local originalY = pos.Y
        local tweenDown = TweenService:Create(
            bridge,
            TweenInfo.new(0.4, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, 0, true, 0),
            {Position = Vector3.new(pos.X, originalY - 2, pos.Z)}
        )

        bridge.Touched:Connect(function(hit)
            local humanoid = hit.Parent and hit.Parent:FindFirstChild("Humanoid")
            if humanoid then
                tweenDown:Play()
            end
        end)
    end

    ---------------------------------------------------------------------------
    -- Checkpoints (3)
    ---------------------------------------------------------------------------
    local checkpointPositions = {
        Vector3.new(0, 1, -200),
        Vector3.new(-20, 1, -40),
        Vector3.new(25, 1, 100),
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
    -- Exit Gate
    ---------------------------------------------------------------------------
    local gateFolder = Instance.new("Folder")
    gateFolder.Name = "ExitGate"
    gateFolder.Parent = model

    -- Left pillar
    createPart(gateFolder, {
        Name = "GatePillarLeft",
        Size = Vector3.new(4, 20, 4),
        Position = Vector3.new(-10, 10, 180),
        Color = Color3.fromRGB(200, 170, 100),
        Material = Enum.Material.SmoothPlastic,
    })

    -- Right pillar
    createPart(gateFolder, {
        Name = "GatePillarRight",
        Size = Vector3.new(4, 20, 4),
        Position = Vector3.new(10, 10, 180),
        Color = Color3.fromRGB(200, 170, 100),
        Material = Enum.Material.SmoothPlastic,
    })

    -- Arch top
    createPart(gateFolder, {
        Name = "GateArch",
        Size = Vector3.new(24, 4, 4),
        Position = Vector3.new(0, 20, 180),
        Color = Color3.fromRGB(200, 170, 100),
        Material = Enum.Material.SmoothPlastic,
    })

    -- Gate door (locked)
    local gateDoor = createPart(gateFolder, {
        Name = "GateDoor",
        Size = Vector3.new(16, 16, 2),
        Position = Vector3.new(0, 8, 180),
        Color = Color3.fromRGB(139, 90, 43),
        Material = Enum.Material.Wood,
    })

    local isOpenValue = Instance.new("BoolValue")
    isOpenValue.Name = "IsOpen"
    isOpenValue.Value = false
    isOpenValue.Parent = gateDoor

    ---------------------------------------------------------------------------
    -- Coins (20)
    ---------------------------------------------------------------------------
    local coinsFolder = Instance.new("Folder")
    coinsFolder.Name = "Coins"
    coinsFolder.Parent = model

    for i = 1, 20 do
        local cx = math.random(-150, 150)
        local cz = math.random(-300, 170)
        local coin = createPart(coinsFolder, {
            Name = "Coin_" .. i,
            Shape = Enum.PartType.Cylinder,
            Size = Vector3.new(1, 2, 2),
            Position = Vector3.new(cx, 3, cz),
            Orientation = Vector3.new(0, 0, 90),
            Color = Color3.fromRGB(255, 215, 0),
            Material = Enum.Material.Neon,
        })
        coin:SetAttribute("IsCoin", true)
        coin:SetAttribute("CoinValue", 1)
    end

    return model
end

return Level1Generator
