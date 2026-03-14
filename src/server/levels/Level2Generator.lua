--[[
    Level 2: Chocolate River
    Brown/chocolate themed with river crossings, sinking platforms, and mirror puzzle.
    Part of "Arthur and the Magical World"
]]

local TweenService = game:GetService("TweenService")

local Level2Generator = {}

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

-- Helper: random chocolate tree color
local function randomChocolateTopColor()
    local colors = {
        Color3.fromRGB(139, 90, 43),   -- milk chocolate
        Color3.fromRGB(101, 67, 33),   -- dark chocolate
        Color3.fromRGB(160, 110, 60),  -- caramel
        Color3.fromRGB(210, 150, 90),  -- butterscotch
        Color3.fromRGB(120, 80, 40),   -- cocoa
        Color3.fromRGB(180, 120, 60),  -- toffee
    }
    return colors[math.random(1, #colors)]
end

function Level2Generator.generate()
    local model = Instance.new("Model")
    model.Name = "Level2"

    ---------------------------------------------------------------------------
    -- Ground
    ---------------------------------------------------------------------------
    createPart(model, {
        Name = "Ground",
        Size = Vector3.new(400, 4, 400),
        Position = Vector3.new(0, -2, 0),
        Color = Color3.fromRGB(101, 67, 33),
        Material = Enum.Material.SmoothPlastic,
    })

    ---------------------------------------------------------------------------
    -- Kill Zone (below map)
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
    -- Chocolate River (running through center)
    ---------------------------------------------------------------------------
    local riverFolder = Instance.new("Folder")
    riverFolder.Name = "ChocolateRiver"
    riverFolder.Parent = model

    -- Main river channel
    local river = createPart(riverFolder, {
        Name = "RiverBody",
        Size = Vector3.new(40, 3, 380),
        Position = Vector3.new(0, -0.5, 0),
        Color = Color3.fromRGB(78, 42, 10),
        Material = Enum.Material.SmoothPlastic,
        CanCollide = true,
    })
    river:SetAttribute("IsKillZone", true)

    -- River bank left
    createPart(riverFolder, {
        Name = "RiverBankLeft",
        Size = Vector3.new(2, 5, 380),
        Position = Vector3.new(-21, 0.5, 0),
        Color = Color3.fromRGB(90, 60, 25),
        Material = Enum.Material.SmoothPlastic,
    })

    -- River bank right
    createPart(riverFolder, {
        Name = "RiverBankRight",
        Size = Vector3.new(2, 5, 380),
        Position = Vector3.new(21, 0.5, 0),
        Color = Color3.fromRGB(90, 60, 25),
        Material = Enum.Material.SmoothPlastic,
    })

    ---------------------------------------------------------------------------
    -- Sinking Platforms (8) over the river
    ---------------------------------------------------------------------------
    local sinkingFolder = Instance.new("Folder")
    sinkingFolder.Name = "SinkingPlatforms"
    sinkingFolder.Parent = model

    local sinkingPositions = {
        Vector3.new(-8, 1.5, -160),
        Vector3.new(8, 1.5, -120),
        Vector3.new(-5, 1.5, -80),
        Vector3.new(10, 1.5, -40),
        Vector3.new(-10, 1.5, 0),
        Vector3.new(5, 1.5, 40),
        Vector3.new(-8, 1.5, 80),
        Vector3.new(7, 1.5, 120),
    }

    for i, pos in ipairs(sinkingPositions) do
        local platform = createPart(sinkingFolder, {
            Name = "SinkingPlatform_" .. i,
            Size = Vector3.new(8, 2, 8),
            Position = pos,
            Color = Color3.fromRGB(139, 90, 43),
            Material = Enum.Material.SmoothPlastic,
        })
        platform:SetAttribute("IsSinkingPlatform", true)

        local originalPos = pos
        local sinking = false

        platform.Touched:Connect(function(hit)
            local humanoid = hit.Parent and hit.Parent:FindFirstChild("Humanoid")
            if humanoid and not sinking then
                sinking = true

                -- Sink down after 3 seconds
                task.delay(3, function()
                    local tweenDown = TweenService:Create(
                        platform,
                        TweenInfo.new(1, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
                        {Position = Vector3.new(originalPos.X, originalPos.Y - 8, originalPos.Z)}
                    )
                    tweenDown:Play()
                    tweenDown.Completed:Wait()

                    -- Reset after 5 seconds
                    task.delay(5, function()
                        local tweenUp = TweenService:Create(
                            platform,
                            TweenInfo.new(0.8, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
                            {Position = originalPos}
                        )
                        tweenUp:Play()
                        tweenUp.Completed:Wait()
                        sinking = false
                    end)
                end)
            end
        end)
    end

    ---------------------------------------------------------------------------
    -- Stepping Stones (across river sections)
    ---------------------------------------------------------------------------
    local stonesFolder = Instance.new("Folder")
    stonesFolder.Name = "SteppingStones"
    stonesFolder.Parent = model

    local stoneGroups = {
        -- Group 1: crossing at Z = -200
        {z = -200, offsets = {-12, -4, 4, 12}},
        -- Group 2: crossing at Z = 60
        {z = 60, offsets = {-10, -2, 6, 14}},
        -- Group 3: crossing at Z = 150
        {z = 150, offsets = {-14, -6, 2, 10}},
    }

    local stoneIdx = 0
    for _, group in ipairs(stoneGroups) do
        for _, xOff in ipairs(group.offsets) do
            stoneIdx = stoneIdx + 1
            createPart(stonesFolder, {
                Name = "SteppingStone_" .. stoneIdx,
                Shape = Enum.PartType.Cylinder,
                Size = Vector3.new(2, 5, 5),
                Position = Vector3.new(xOff, 2, group.z),
                Orientation = Vector3.new(0, 0, 0),
                Color = Color3.fromRGB(160, 110, 60),
                Material = Enum.Material.SmoothPlastic,
            })
        end
    end

    ---------------------------------------------------------------------------
    -- Mirror Puzzle
    ---------------------------------------------------------------------------
    local mirrorFolder = Instance.new("Folder")
    mirrorFolder.Name = "MirrorPuzzle"
    mirrorFolder.Parent = model

    -- Mirror platform
    createPart(mirrorFolder, {
        Name = "MirrorPlatform",
        Size = Vector3.new(30, 1, 30),
        Position = Vector3.new(80, 0.5, -50),
        Color = Color3.fromRGB(120, 80, 40),
        Material = Enum.Material.SmoothPlastic,
    })

    -- Mirror 1
    local mirror1 = createPart(mirrorFolder, {
        Name = "Mirror_1",
        Size = Vector3.new(8, 10, 1),
        Position = Vector3.new(72, 6, -55),
        Color = Color3.fromRGB(200, 220, 240),
        Material = Enum.Material.Glass,
        Reflectance = 0.8,
    })
    mirror1:SetAttribute("PuzzleId", "MirrorPuzzle")
    mirror1:SetAttribute("MirrorIndex", 1)
    mirror1:SetAttribute("RotationAngle", 0)

    local prompt1 = Instance.new("ProximityPrompt")
    prompt1.ActionText = "Rotate Mirror"
    prompt1.ObjectText = "Crystal Mirror A"
    prompt1.HoldDuration = 0.5
    prompt1.MaxActivationDistance = 8
    prompt1.Parent = mirror1

    prompt1.Triggered:Connect(function()
        local currentAngle = mirror1:GetAttribute("RotationAngle") or 0
        local newAngle = (currentAngle + 45) % 360
        mirror1:SetAttribute("RotationAngle", newAngle)

        local tween = TweenService:Create(
            mirror1,
            TweenInfo.new(0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
            {Orientation = Vector3.new(0, newAngle, 0)}
        )
        tween:Play()
    end)

    -- Mirror 2
    local mirror2 = createPart(mirrorFolder, {
        Name = "Mirror_2",
        Size = Vector3.new(8, 10, 1),
        Position = Vector3.new(88, 6, -45),
        Color = Color3.fromRGB(200, 220, 240),
        Material = Enum.Material.Glass,
        Reflectance = 0.8,
    })
    mirror2:SetAttribute("PuzzleId", "MirrorPuzzle")
    mirror2:SetAttribute("MirrorIndex", 2)
    mirror2:SetAttribute("RotationAngle", 0)

    local prompt2 = Instance.new("ProximityPrompt")
    prompt2.ActionText = "Rotate Mirror"
    prompt2.ObjectText = "Crystal Mirror B"
    prompt2.HoldDuration = 0.5
    prompt2.MaxActivationDistance = 8
    prompt2.Parent = mirror2

    prompt2.Triggered:Connect(function()
        local currentAngle = mirror2:GetAttribute("RotationAngle") or 0
        local newAngle = (currentAngle + 45) % 360
        mirror2:SetAttribute("RotationAngle", newAngle)

        local tween = TweenService:Create(
            mirror2,
            TweenInfo.new(0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
            {Orientation = Vector3.new(0, newAngle, 0)}
        )
        tween:Play()
    end)

    -- Light target (changes color when solved)
    local lightTarget = createPart(mirrorFolder, {
        Name = "LightTarget",
        Size = Vector3.new(4, 4, 4),
        Position = Vector3.new(80, 6, -40),
        Color = Color3.fromRGB(100, 100, 100),
        Material = Enum.Material.Neon,
    })
    lightTarget:SetAttribute("PuzzleId", "MirrorPuzzle")
    lightTarget:SetAttribute("IsSolved", false)

    ---------------------------------------------------------------------------
    -- Chocolate Waterfall
    ---------------------------------------------------------------------------
    local waterfallFolder = Instance.new("Folder")
    waterfallFolder.Name = "ChocolateWaterfall"
    waterfallFolder.Parent = model

    local waterfallWall = createPart(waterfallFolder, {
        Name = "WaterfallBody",
        Size = Vector3.new(20, 40, 4),
        Position = Vector3.new(-80, 20, 100),
        Color = Color3.fromRGB(78, 42, 10),
        Material = Enum.Material.SmoothPlastic,
    })

    -- Particle emitter for falling chocolate effect
    local emitter = Instance.new("ParticleEmitter")
    emitter.Name = "ChocolateParticles"
    emitter.Color = ColorSequence.new(Color3.fromRGB(101, 67, 33))
    emitter.Size = NumberSequence.new({
        NumberSequenceKeypoint.new(0, 1.5),
        NumberSequenceKeypoint.new(1, 0.5),
    })
    emitter.Lifetime = NumberRange.new(2, 4)
    emitter.Rate = 40
    emitter.Speed = NumberRange.new(4, 8)
    emitter.SpreadAngle = Vector2.new(10, 10)
    emitter.EmissionDirection = Enum.NormalId.Bottom
    emitter.Transparency = NumberSequence.new({
        NumberSequenceKeypoint.new(0, 0.2),
        NumberSequenceKeypoint.new(1, 0.8),
    })
    emitter.Parent = waterfallWall

    -- Waterfall base pool
    createPart(waterfallFolder, {
        Name = "WaterfallPool",
        Size = Vector3.new(24, 2, 12),
        Position = Vector3.new(-80, 0.5, 102),
        Color = Color3.fromRGB(78, 42, 10),
        Material = Enum.Material.SmoothPlastic,
    })

    ---------------------------------------------------------------------------
    -- Candy Trees (25, chocolate theme)
    ---------------------------------------------------------------------------
    local treesFolder = Instance.new("Folder")
    treesFolder.Name = "ChocolateTrees"
    treesFolder.Parent = model

    local trunkColors = {
        Color3.fromRGB(101, 67, 33),
        Color3.fromRGB(80, 50, 20),
    }

    for i = 1, 25 do
        -- Keep trees away from the river center
        local tx
        if math.random() > 0.5 then
            tx = math.random(30, 180)
        else
            tx = math.random(-180, -30)
        end
        local tz = math.random(-180, 180)
        local trunkHeight = math.random(12, 20)

        createPart(treesFolder, {
            Name = "TreeTrunk_" .. i,
            Shape = Enum.PartType.Cylinder,
            Size = Vector3.new(trunkHeight, 3, 3),
            Position = Vector3.new(tx, trunkHeight / 2, tz),
            Orientation = Vector3.new(0, 0, 90),
            Color = trunkColors[math.random(1, #trunkColors)],
            Material = Enum.Material.SmoothPlastic,
        })

        createPart(treesFolder, {
            Name = "TreeTop_" .. i,
            Shape = Enum.PartType.Ball,
            Size = Vector3.new(10, 10, 10),
            Position = Vector3.new(tx, trunkHeight + 5, tz),
            Color = randomChocolateTopColor(),
            Material = Enum.Material.SmoothPlastic,
        })
    end

    ---------------------------------------------------------------------------
    -- Coins (20)
    ---------------------------------------------------------------------------
    local coinsFolder = Instance.new("Folder")
    coinsFolder.Name = "Coins"
    coinsFolder.Parent = model

    for i = 1, 20 do
        local cx = math.random(-150, 150)
        local cz = math.random(-180, 170)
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

    ---------------------------------------------------------------------------
    -- Checkpoints (3)
    ---------------------------------------------------------------------------
    local checkpointPositions = {
        Vector3.new(-40, 1, -150),
        Vector3.new(50, 1, 0),
        Vector3.new(-50, 1, 130),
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
    -- Exit Gate
    ---------------------------------------------------------------------------
    local gateFolder = Instance.new("Folder")
    gateFolder.Name = "ExitGate"
    gateFolder.Parent = model

    createPart(gateFolder, {
        Name = "GatePillarLeft",
        Size = Vector3.new(4, 20, 4),
        Position = Vector3.new(-10, 10, 190),
        Color = Color3.fromRGB(139, 90, 43),
        Material = Enum.Material.SmoothPlastic,
    })

    createPart(gateFolder, {
        Name = "GatePillarRight",
        Size = Vector3.new(4, 20, 4),
        Position = Vector3.new(10, 10, 190),
        Color = Color3.fromRGB(139, 90, 43),
        Material = Enum.Material.SmoothPlastic,
    })

    createPart(gateFolder, {
        Name = "GateArch",
        Size = Vector3.new(24, 4, 4),
        Position = Vector3.new(0, 20, 190),
        Color = Color3.fromRGB(139, 90, 43),
        Material = Enum.Material.SmoothPlastic,
    })

    local gateDoor = createPart(gateFolder, {
        Name = "GateDoor",
        Size = Vector3.new(16, 16, 2),
        Position = Vector3.new(0, 8, 190),
        Color = Color3.fromRGB(101, 67, 33),
        Material = Enum.Material.Wood,
    })

    local isOpenValue = Instance.new("BoolValue")
    isOpenValue.Name = "IsOpen"
    isOpenValue.Value = false
    isOpenValue.Parent = gateDoor

    return model
end

return Level2Generator
