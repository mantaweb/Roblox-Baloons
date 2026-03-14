# Arthur and the Magical World — Implementation Plan

> **For agentic workers:** REQUIRED: Use superpowers:subagent-driven-development (if subagents available) or superpowers:executing-plans to implement this plan. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Build and publish a complete 5-level Roblox adventure/puzzle game with co-op multiplayer, pet system, spell system, shop, and daily rewards.

**Architecture:** Single Roblox Place with levels stored in ServerStorage and loaded into Workspace on entry. Rojo syncs external Luau files to Roblox Studio. All world geometry generated programmatically via Lua scripts. Client-server split: server authoritative for game state, client handles VFX/UI/input.

**Tech Stack:** Roblox Studio, Luau (typed Lua), Rojo (filesystem sync), DataStoreService, MarketplaceService, OrderedDataStore.

**Spec:** `docs/superpowers/specs/2026-03-15-arthur-magical-world-design.md`

---

## Chunk 1: Environment Setup & Core Infrastructure

### Task 1: Install Roblox Studio

**Files:** None (external tool installation)

- [ ] **Step 1: Download Roblox Studio**

Navigate to https://create.roblox.com and sign in with the kids' Roblox account. Click "Start Creating" to download Roblox Studio.

- [ ] **Step 2: Create new project**

Open Roblox Studio → New → Baseplate template. Save as "Arthur and the Magical World."

- [ ] **Step 3: Configure game settings**

In Studio: Game Settings → Basic Info:
- Name: "Arthur and the Magical World"
- Description: "Join Arthur the wizard on a magical candy adventure! Solve puzzles, collect pets, and save the balloon party!"
- Genre: Adventure
- Max Players: 8
- Devices: Phone, Tablet, Computer

Game Settings → Security:
- Enable Studio Access to API Services: ON (needed for DataStore testing)

- [ ] **Step 4: Verify**

Press F5 (Play). Character should spawn on the baseplate and be controllable. Press F5 again to stop.

---

### Task 2: Set Up Rojo and Project Structure

**Files:**
- Create: `default.project.json`
- Create: `src/` directory tree

- [ ] **Step 1: Install Rojo**

```bash
# Install Aftman (Roblox toolchain manager)
# Download from https://github.com/LPGhatguy/aftman/releases
# Then:
cd "C:/Users/user/Claude-Proj/Roblox-Baloons"
```

Create `aftman.toml`:
```toml
[tools]
rojo = "rojo-rbx/rojo@7.4.4"
```

Then run:
```bash
aftman install
```

If Aftman is not available, download Rojo directly from https://github.com/rojo-rbx/rojo/releases and place the binary in your PATH.

- [ ] **Step 2: Install Rojo plugin in Roblox Studio**

In Studio: Plugins → Manage Plugins → Search "Rojo" → Install the Rojo plugin.

- [ ] **Step 3: Create default.project.json**

```json
{
  "name": "ArthurMagicalWorld",
  "tree": {
    "$className": "DataModel",
    "ServerScriptService": {
      "$className": "ServerScriptService",
      "$path": "src/server"
    },
    "ReplicatedStorage": {
      "$className": "ReplicatedStorage",
      "Modules": {
        "$path": "src/shared/Modules"
      },
      "Events": {
        "$className": "Folder"
      }
    },
    "StarterPlayer": {
      "$className": "StarterPlayer",
      "StarterPlayerScripts": {
        "$className": "StarterPlayerScripts",
        "$path": "src/client"
      }
    },
    "ServerStorage": {
      "$className": "ServerStorage",
      "Levels": {
        "$className": "Folder"
      }
    }
  }
}
```

- [ ] **Step 4: Create directory structure**

```bash
mkdir -p src/server/levels
mkdir -p src/shared/Modules
mkdir -p src/client
```

- [ ] **Step 5: Create stub files**

Create empty stub files so Rojo has something to sync:

`src/server/GameManager.server.lua`:
```lua
-- GameManager: Main game orchestrator
print("GameManager loaded")
```

`src/shared/Modules/LevelModule.lua`:
```lua
-- LevelModule: Level configuration data
local LevelModule = {}
return LevelModule
```

`src/client/UIController.client.lua`:
```lua
-- UIController: HUD and menus
print("UIController loaded")
```

- [ ] **Step 6: Test Rojo sync**

```bash
rojo serve
```

In Studio: Plugins → Rojo → Connect. Verify the sync indicator turns green and you see GameManager under ServerScriptService in the Explorer.

- [ ] **Step 7: Commit**

```bash
git init
echo ".superpowers/" > .gitignore
echo "*.rbxl" >> .gitignore
echo "*.rbxlx" >> .gitignore
git add -A
git commit -m "feat: initial project setup with Rojo"
```

---

### Task 3: RemoteEvent Setup

**Files:**
- Create: `src/shared/Modules/EventSetup.lua`
- Modify: `src/server/GameManager.server.lua`

- [ ] **Step 1: Create EventSetup module**

`src/shared/Modules/EventSetup.lua`:
```lua
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local EventSetup = {}

-- All events defined in spec
local REMOTE_EVENTS = {
    -- Client → Server
    "CollectCoin",
    "CastSpell",
    "InteractEnemy",
    "ActivateSwitch",
    "SubmitPuzzle",
    "PurchaseItem",
    "EquipPet",
    "EquipCosmetic",
    "ClaimDailyReward",
    "PlaceCheckpoint",
    -- Server → Client
    "UpdateCoins",
    "SpellUnlocked",
    "EnemyDefeated",
    "PuzzleResult",
    "LevelComplete",
    "ShowDailyReward",
    "CoopSwitchUpdate",
}

local REMOTE_FUNCTIONS = {
    "GetPlayerData",
    "GetLeaderboard",
}

function EventSetup.createEvents()
    local eventsFolder = ReplicatedStorage:FindFirstChild("Events")
    if not eventsFolder then
        eventsFolder = Instance.new("Folder")
        eventsFolder.Name = "Events"
        eventsFolder.Parent = ReplicatedStorage
    end

    for _, name in ipairs(REMOTE_EVENTS) do
        if not eventsFolder:FindFirstChild(name) then
            local event = Instance.new("RemoteEvent")
            event.Name = name
            event.Parent = eventsFolder
        end
    end

    for _, name in ipairs(REMOTE_FUNCTIONS) do
        if not eventsFolder:FindFirstChild(name) then
            local func = Instance.new("RemoteFunction")
            func.Name = name
            func.Parent = eventsFolder
        end
    end

    return eventsFolder
end

function EventSetup.getEvent(name: string): RemoteEvent
    local events = ReplicatedStorage:WaitForChild("Events")
    return events:WaitForChild(name)
end

function EventSetup.getFunction(name: string): RemoteFunction
    local events = ReplicatedStorage:WaitForChild("Events")
    return events:WaitForChild(name)
end

return EventSetup
```

- [ ] **Step 2: Wire up in GameManager**

`src/server/GameManager.server.lua`:
```lua
local EventSetup = require(game.ReplicatedStorage.Modules.EventSetup)

-- Initialize all RemoteEvents
local eventsFolder = EventSetup.createEvents()
print("Events created:", #eventsFolder:GetChildren(), "events")
```

- [ ] **Step 3: Verify**

Play in Studio (F5). Check Output window for: `Events created: 19 events`. Check Explorer → ReplicatedStorage → Events — should contain all RemoteEvents and RemoteFunctions.

- [ ] **Step 4: Commit**

```bash
git add src/shared/Modules/EventSetup.lua src/server/GameManager.server.lua
git commit -m "feat: add RemoteEvent/Function setup"
```

---

### Task 4: DataStore Manager

**Files:**
- Create: `src/server/DataManager.server.lua`
- Modify: `src/server/GameManager.server.lua`

- [ ] **Step 1: Implement DataManager**

`src/server/DataManager.server.lua`:
```lua
local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local EventSetup = require(game.ReplicatedStorage.Modules.EventSetup)

local DataManager = {}

local DATA_STORE_NAME = "PlayerData_v1"
local SAVE_INTERVAL = 60 -- seconds
local MAX_RETRIES = 3

local dataStore = DataStoreService:GetDataStore(DATA_STORE_NAME)
local playerDataCache = {} -- player UserId → data table

local DEFAULT_DATA = {
    coinsBalance = 0,
    unlockedLevel = 1,
    completedLevels = {},
    collectedPets = {},
    equippedPet = "",
    purchasedItems = {},
    equippedCosmetics = {
        robe = "default",
        hat = "default",
        wand = "default",
    },
    dailyReward = {
        lastClaimDate = "",
        currentStreak = 0,
    },
    goldenBalloonKeys = 0,
    spellsUnlocked = { "magic_shield" },
    totalPlayTime = 0,
}

local function deepCopy(t)
    if type(t) ~= "table" then return t end
    local copy = {}
    for k, v in pairs(t) do
        copy[k] = deepCopy(v)
    end
    return copy
end

local function reconcileData(saved, defaults)
    local data = deepCopy(defaults)
    if saved then
        for key, value in pairs(saved) do
            if type(value) == "table" and type(data[key]) == "table" then
                for k, v in pairs(value) do
                    data[key][k] = v
                end
            else
                data[key] = value
            end
        end
    end
    return data
end

function DataManager.loadPlayerData(player: Player)
    local userId = player.UserId
    local data = nil

    for attempt = 1, MAX_RETRIES do
        local success, result = pcall(function()
            return dataStore:GetAsync("Player_" .. userId)
        end)

        if success then
            data = reconcileData(result, DEFAULT_DATA)
            break
        else
            warn("DataStore load failed (attempt " .. attempt .. "):", result)
            if attempt < MAX_RETRIES then
                task.wait(math.pow(2, attempt - 1)) -- 1s, 2s, 4s
            end
        end
    end

    if not data then
        warn("All retries failed for player " .. userId .. ", using defaults")
        data = deepCopy(DEFAULT_DATA)
    end

    playerDataCache[userId] = data
    print("Loaded data for", player.Name, "- Coins:", data.coinsBalance, "Level:", data.unlockedLevel)
    return data
end

function DataManager.savePlayerData(player: Player)
    local userId = player.UserId
    local data = playerDataCache[userId]
    if not data then return false end

    for attempt = 1, MAX_RETRIES do
        local success, err = pcall(function()
            dataStore:SetAsync("Player_" .. userId, data)
        end)

        if success then
            return true
        else
            warn("DataStore save failed (attempt " .. attempt .. "):", err)
            if attempt < MAX_RETRIES then
                task.wait(math.pow(2, attempt - 1))
            end
        end
    end

    warn("All save retries failed for player " .. userId)
    return false
end

function DataManager.getData(player: Player)
    return playerDataCache[player.UserId]
end

function DataManager.updateData(player: Player, key: string, value: any)
    local data = playerDataCache[player.UserId]
    if data then
        data[key] = value
    end
end

-- Auto-save loop
task.spawn(function()
    while true do
        task.wait(SAVE_INTERVAL)
        for _, player in ipairs(Players:GetPlayers()) do
            DataManager.savePlayerData(player)
        end
    end
end)

-- Save on player leaving
Players.PlayerRemoving:Connect(function(player)
    DataManager.savePlayerData(player)
    playerDataCache[player.UserId] = nil
end)

-- Save all on server shutdown
game:BindToClose(function()
    for _, player in ipairs(Players:GetPlayers()) do
        DataManager.savePlayerData(player)
    end
end)

-- GetPlayerData RemoteFunction handler
local getPlayerData = EventSetup.getFunction("GetPlayerData")
getPlayerData.OnServerInvoke = function(player)
    return DataManager.getData(player)
end

return DataManager
```

- [ ] **Step 2: Integrate with GameManager**

Update `src/server/GameManager.server.lua`:
```lua
local Players = game:GetService("Players")
local EventSetup = require(game.ReplicatedStorage.Modules.EventSetup)
local DataManager = require(script.Parent.DataManager)

-- Initialize events
local eventsFolder = EventSetup.createEvents()
print("Events created:", #eventsFolder:GetChildren())

-- Player lifecycle
Players.PlayerAdded:Connect(function(player)
    local data = DataManager.loadPlayerData(player)
    print(player.Name, "joined with", data.coinsBalance, "coins")
end)

print("GameManager initialized")
```

- [ ] **Step 3: Verify**

Play in Studio (F5). Check Output:
- "Events created: 19"
- "Loaded data for [YourName] - Coins: 0 Level: 1"
- Stop and play again — data should persist (Studio DataStore access must be enabled).

- [ ] **Step 4: Commit**

```bash
git add src/server/DataManager.server.lua src/server/GameManager.server.lua
git commit -m "feat: add DataStore manager with save/load/auto-save"
```

---

### Task 5: Spell System Foundation

**Files:**
- Create: `src/shared/Modules/SpellModule.lua`
- Create: `src/client/SpellController.client.lua`

- [ ] **Step 1: Create SpellModule**

`src/shared/Modules/SpellModule.lua`:
```lua
local SpellModule = {}

SpellModule.Spells = {
    magic_shield = {
        id = "magic_shield",
        name = "Magic Shield",
        nameHe = "מגן קסום",
        type = "Defense",
        cooldown = 8,
        duration = 3,
        description = "3-second bubble shield",
        slot = 1,
        color = Color3.fromRGB(100, 200, 255),
    },
    colorful_burst = {
        id = "colorful_burst",
        name = "Colorful Burst",
        nameHe = "פיצוץ צבעוני",
        type = "Offense",
        cooldown = 5,
        duration = 0.5,
        description = "Light wave that pushes ghosts",
        slot = 2,
        color = Color3.fromRGB(255, 100, 200),
    },
    invisibility = {
        id = "invisibility",
        name = "Invisibility",
        nameHe = "היעלמות",
        type = "Stealth",
        cooldown = 12,
        duration = 4,
        description = "Brief invisibility",
        slot = 3,
        color = Color3.fromRGB(200, 200, 255),
    },
    candy_light = {
        id = "candy_light",
        name = "Candy Light",
        nameHe = "אור הממתקים",
        type = "Utility",
        cooldown = 3,
        duration = 0, -- toggle
        description = "Light aura for dark areas",
        slot = 4,
        color = Color3.fromRGB(255, 255, 100),
    },
    cloud_wings = {
        id = "cloud_wings",
        name = "Cloud Wings",
        nameHe = "כנפי ענן",
        type = "Movement",
        cooldown = 15,
        duration = 5,
        description = "Temporary hover/glide",
        slot = 5,
        color = Color3.fromRGB(200, 230, 255),
    },
    party_explosion = {
        id = "party_explosion",
        name = "Party Explosion",
        nameHe = "פיצוץ המסיבה",
        type = "Ultimate",
        cooldown = 30,
        duration = 2,
        description = "Massive AOE light + push",
        slot = 6,
        color = Color3.fromRGB(255, 200, 50),
    },
}

function SpellModule.getSpellBySlot(slot: number)
    for _, spell in pairs(SpellModule.Spells) do
        if spell.slot == slot then
            return spell
        end
    end
    return nil
end

function SpellModule.isSpellUnlocked(spellId: string, unlockedSpells: { string }): boolean
    for _, id in ipairs(unlockedSpells) do
        if id == spellId then
            return true
        end
    end
    return false
end

return SpellModule
```

- [ ] **Step 2: Create SpellController (client)**

`src/client/SpellController.client.lua`:
```lua
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local Players = game:GetService("Players")

local SpellModule = require(ReplicatedStorage.Modules.SpellModule)

local player = Players.LocalPlayer
local events = ReplicatedStorage:WaitForChild("Events")
local castSpellEvent = events:WaitForChild("CastSpell")

local selectedSlot = 1
local cooldowns = {} -- spellId → tick when available

-- Key bindings: 1-6 to select, click to cast
UserInputService.InputBegan:Connect(function(input, processed)
    if processed then return end

    -- Number keys 1-6 to select spell slot
    local keyMap = {
        [Enum.KeyCode.One] = 1,
        [Enum.KeyCode.Two] = 2,
        [Enum.KeyCode.Three] = 3,
        [Enum.KeyCode.Four] = 4,
        [Enum.KeyCode.Five] = 5,
        [Enum.KeyCode.Six] = 6,
    }

    if keyMap[input.KeyCode] then
        selectedSlot = keyMap[input.KeyCode]
        print("Selected spell slot:", selectedSlot)
        return
    end

    -- Left click to cast
    if input.UserInputType == Enum.UserInputType.MouseButton1 then
        local spell = SpellModule.getSpellBySlot(selectedSlot)
        if not spell then return end

        -- Check cooldown
        if cooldowns[spell.id] and tick() < cooldowns[spell.id] then
            print("Spell on cooldown!")
            return
        end

        -- Get target position from mouse
        local mouse = player:GetMouse()
        local targetPos = mouse.Hit and mouse.Hit.Position or Vector3.new(0, 0, 0)

        -- Fire to server
        castSpellEvent:FireServer({
            spellId = spell.id,
            targetPos = targetPos,
        })

        -- Start local cooldown
        cooldowns[spell.id] = tick() + spell.cooldown
        print("Cast:", spell.name, "at", targetPos)

        -- VFX placeholder — will add particles later
        local character = player.Character
        if character then
            local rootPart = character:FindFirstChild("HumanoidRootPart")
            if rootPart then
                -- Simple flash effect
                local flash = Instance.new("PointLight")
                flash.Color = spell.color
                flash.Brightness = 3
                flash.Range = 20
                flash.Parent = rootPart
                task.delay(0.3, function()
                    flash:Destroy()
                end)
            end
        end
    end
end)

print("SpellController loaded")
```

- [ ] **Step 3: Add server-side spell handler in GameManager**

Add to `src/server/GameManager.server.lua`:
```lua
local SpellModule = require(game.ReplicatedStorage.Modules.SpellModule)

-- Spell casting handler
local castSpellEvent = EventSetup.getEvent("CastSpell")
castSpellEvent.OnServerEvent:Connect(function(player, data)
    local playerData = DataManager.getData(player)
    if not playerData then return end

    local spell = SpellModule.Spells[data.spellId]
    if not spell then return end

    -- Validate spell is unlocked
    if not SpellModule.isSpellUnlocked(data.spellId, playerData.spellsUnlocked) then
        return
    end

    print(player.Name, "cast", spell.name)

    -- Apply spell effects (server-side)
    local character = player.Character
    if not character then return end
    local rootPart = character:FindFirstChild("HumanoidRootPart")
    if not rootPart then return end

    if data.spellId == "magic_shield" then
        -- Create visible shield sphere
        local shield = Instance.new("Part")
        shield.Shape = Enum.PartType.Ball
        shield.Size = Vector3.new(10, 10, 10)
        shield.Position = rootPart.Position
        shield.Anchored = false
        shield.CanCollide = false
        shield.Transparency = 0.7
        shield.Color = spell.color
        shield.Material = Enum.Material.ForceField
        local weld = Instance.new("WeldConstraint")
        weld.Part0 = rootPart
        weld.Part1 = shield
        weld.Parent = shield
        shield.Parent = workspace

        task.delay(spell.duration, function()
            shield:Destroy()
        end)

    elseif data.spellId == "colorful_burst" then
        -- Create expanding ring
        local ring = Instance.new("Part")
        ring.Shape = Enum.PartType.Cylinder
        ring.Size = Vector3.new(1, 4, 4)
        ring.CFrame = rootPart.CFrame
        ring.Anchored = true
        ring.CanCollide = false
        ring.Transparency = 0.5
        ring.Color = spell.color
        ring.Material = Enum.Material.Neon
        ring.Parent = workspace

        -- Expand outward
        local TweenService = game:GetService("TweenService")
        local tween = TweenService:Create(ring, TweenInfo.new(0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
            Size = Vector3.new(1, 40, 40),
            Transparency = 1,
        })
        tween:Play()
        tween.Completed:Connect(function()
            ring:Destroy()
        end)
    end
end)
```

- [ ] **Step 4: Verify**

Play in Studio. Press 1 (shield selected), click — see blue bubble around character for 3 seconds. Press 2 (burst selected), click — see expanding pink ring. Check Output for cast messages.

- [ ] **Step 5: Commit**

```bash
git add src/shared/Modules/SpellModule.lua src/client/SpellController.client.lua src/server/GameManager.server.lua
git commit -m "feat: add spell system with Magic Shield and Colorful Burst"
```

---

## Chunk 2: Lobby, Coins, HUD, and Level 1

### Task 6: Lobby World Generation

**Files:**
- Create: `src/server/LobbyGenerator.lua`
- Modify: `src/shared/Modules/LevelModule.lua`
- Modify: `src/server/GameManager.server.lua`

- [ ] **Step 1: Define level configs in LevelModule**

`src/shared/Modules/LevelModule.lua`:
```lua
local LevelModule = {}

LevelModule.Levels = {
    {
        id = 1,
        name = "Candy Forest",
        nameHe = "יער הסוכריות",
        unlockLevel = 1,
        spawnPos = Vector3.new(0, 5, 0),
        portalColor = Color3.fromRGB(34, 197, 94),
        rewardSpell = "colorful_burst",
        rewardPet = "candy_puppy",
        rewardCoins = 50,
    },
    {
        id = 2,
        name = "Chocolate River",
        nameHe = "נהר השוקולד",
        unlockLevel = 2,
        spawnPos = Vector3.new(0, 5, 0),
        portalColor = Color3.fromRGB(180, 83, 9),
        rewardSpell = "invisibility",
        rewardPet = "chocolate_fish",
        rewardCoins = 75,
    },
    {
        id = 3,
        name = "Jelly Cave",
        nameHe = "מערת הג'לי",
        unlockLevel = 3,
        spawnPos = Vector3.new(0, 5, 0),
        portalColor = Color3.fromRGB(139, 92, 246),
        rewardSpell = "candy_light",
        rewardPet = "jelly_bat",
        rewardCoins = 100,
    },
    {
        id = 4,
        name = "Cloud World",
        nameHe = "עולם העננים",
        unlockLevel = 4,
        spawnPos = Vector3.new(0, 5, 0),
        portalColor = Color3.fromRGB(56, 189, 248),
        rewardSpell = "cloud_wings",
        rewardPet = "sugar_phoenix",
        rewardCoins = 150,
    },
    {
        id = 5,
        name = "Balloon Palace",
        nameHe = "ארמון הבלונים",
        unlockLevel = 5,
        spawnPos = Vector3.new(0, 5, 0),
        portalColor = Color3.fromRGB(236, 72, 153),
        rewardSpell = "party_explosion",
        rewardPet = "candy_dragon",
        rewardCoins = 300,
    },
}

return LevelModule
```

- [ ] **Step 2: Create LobbyGenerator**

`src/server/LobbyGenerator.lua`:
```lua
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local LevelModule = require(ReplicatedStorage.Modules.LevelModule)

local LobbyGenerator = {}

function LobbyGenerator.generate()
    local lobby = Instance.new("Model")
    lobby.Name = "Lobby"

    -- Ground platform (200x200 studs)
    local ground = Instance.new("Part")
    ground.Name = "Ground"
    ground.Size = Vector3.new(200, 2, 200)
    ground.Position = Vector3.new(0, -1, 0)
    ground.Anchored = true
    ground.Color = Color3.fromRGB(250, 245, 240) -- off-white candy floor
    ground.Material = Enum.Material.SmoothPlastic
    ground.Parent = lobby

    -- Spawn platform (elevated, center)
    local spawn = Instance.new("SpawnLocation")
    spawn.Size = Vector3.new(20, 1, 20)
    spawn.Position = Vector3.new(0, 1, 0)
    spawn.Anchored = true
    spawn.Color = Color3.fromRGB(196, 181, 253) -- purple
    spawn.Material = Enum.Material.SmoothPlastic
    spawn.CanCollide = true
    spawn.Parent = lobby

    -- Level portals (semicircle in front of spawn)
    for i, level in ipairs(LevelModule.Levels) do
        local angle = math.rad(-60 + (i - 1) * 30)
        local dist = 40
        local x = math.sin(angle) * dist
        local z = -math.cos(angle) * dist

        -- Portal arch
        local portal = Instance.new("Model")
        portal.Name = "Portal_" .. level.id

        -- Left pillar
        local leftPillar = Instance.new("Part")
        leftPillar.Size = Vector3.new(3, 16, 3)
        leftPillar.Position = Vector3.new(x - 5, 8, z)
        leftPillar.Anchored = true
        leftPillar.Color = level.portalColor
        leftPillar.Material = Enum.Material.SmoothPlastic
        leftPillar.Parent = portal

        -- Right pillar
        local rightPillar = Instance.new("Part")
        rightPillar.Size = Vector3.new(3, 16, 3)
        rightPillar.Position = Vector3.new(x + 5, 8, z)
        rightPillar.Anchored = true
        rightPillar.Color = level.portalColor
        rightPillar.Material = Enum.Material.SmoothPlastic
        rightPillar.Parent = portal

        -- Top arch
        local arch = Instance.new("Part")
        arch.Size = Vector3.new(13, 3, 3)
        arch.Position = Vector3.new(x, 17, z)
        arch.Anchored = true
        arch.Color = level.portalColor
        arch.Material = Enum.Material.Neon
        arch.Parent = portal

        -- Portal label
        local label = Instance.new("BillboardGui")
        label.Size = UDim2.new(6, 0, 2, 0)
        label.StudsOffset = Vector3.new(0, 4, 0)
        label.Adornee = arch
        label.Parent = arch

        local text = Instance.new("TextLabel")
        text.Size = UDim2.new(1, 0, 1, 0)
        text.BackgroundTransparency = 1
        text.Text = level.nameHe .. "\n" .. level.name
        text.TextColor3 = Color3.new(1, 1, 1)
        text.TextScaled = true
        text.Font = Enum.Font.GothamBold
        text.Parent = label

        -- Touch zone (teleport trigger)
        local touchZone = Instance.new("Part")
        touchZone.Name = "TouchZone"
        touchZone.Size = Vector3.new(10, 16, 4)
        touchZone.Position = Vector3.new(x, 8, z)
        touchZone.Anchored = true
        touchZone.CanCollide = false
        touchZone.Transparency = 1
        touchZone.Parent = portal

        -- Store level ID as attribute
        touchZone:SetAttribute("LevelId", level.id)

        portal.Parent = lobby
    end

    -- Decorative candy trees around the lobby
    for i = 1, 12 do
        local angle = math.rad(i * 30)
        local dist = 70 + math.random(-10, 10)
        local x = math.sin(angle) * dist
        local z = math.cos(angle) * dist

        -- Tree trunk
        local trunk = Instance.new("Part")
        trunk.Shape = Enum.PartType.Cylinder
        trunk.Size = Vector3.new(12, 2, 2)
        trunk.CFrame = CFrame.new(x, 6, z) * CFrame.Angles(0, 0, math.rad(90))
        trunk.Anchored = true
        trunk.Color = Color3.fromRGB(255, 150, 150)
        trunk.Material = Enum.Material.SmoothPlastic
        trunk.Parent = lobby

        -- Tree top
        local top = Instance.new("Part")
        top.Shape = Enum.PartType.Ball
        top.Size = Vector3.new(10, 10, 10)
        top.Position = Vector3.new(x, 14, z)
        top.Anchored = true
        top.Color = Color3.fromHSV(math.random() * 0.3, 0.6, 0.9)
        top.Material = Enum.Material.SmoothPlastic
        top.Parent = lobby
    end

    -- Lighting
    local lighting = game:GetService("Lighting")
    lighting.Ambient = Color3.fromRGB(140, 130, 160)
    lighting.OutdoorAmbient = Color3.fromRGB(180, 170, 200)
    lighting.ClockTime = 14

    local bloom = Instance.new("BloomEffect")
    bloom.Intensity = 0.3
    bloom.Size = 30
    bloom.Threshold = 1.5
    bloom.Parent = lighting

    local colorCorrection = Instance.new("ColorCorrectionEffect")
    colorCorrection.Saturation = 0.2
    colorCorrection.TintColor = Color3.fromRGB(255, 240, 250)
    colorCorrection.Parent = lighting

    lobby.Parent = workspace
    return lobby
end

return LobbyGenerator
```

- [ ] **Step 3: Wire lobby generation in GameManager**

Add to `src/server/GameManager.server.lua` after event setup:
```lua
local LobbyGenerator = require(script.Parent.LobbyGenerator)

-- Generate lobby
local lobby = LobbyGenerator.generate()
print("Lobby generated")
```

- [ ] **Step 4: Verify**

Play in Studio. See candy-themed lobby with 5 portal arches, candy trees, purple spawn platform, and magical lighting.

- [ ] **Step 5: Commit**

```bash
git add src/server/LobbyGenerator.lua src/shared/Modules/LevelModule.lua src/server/GameManager.server.lua
git commit -m "feat: add lobby with portals, candy trees, and magical lighting"
```

---

### Task 7: HUD (Coins + Spell Bar)

**Files:**
- Modify: `src/client/UIController.client.lua`

- [ ] **Step 1: Implement HUD**

`src/client/UIController.client.lua`:
```lua
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

local SpellModule = require(ReplicatedStorage.Modules.SpellModule)
local events = ReplicatedStorage:WaitForChild("Events")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

-- Create main ScreenGui
local screenGui = Instance.new("ScreenGui")
screenGui.Name = "GameHUD"
screenGui.ResetOnSpawn = false
screenGui.Parent = playerGui

-- === COIN COUNTER (top right) ===
local coinFrame = Instance.new("Frame")
coinFrame.Size = UDim2.new(0, 160, 0, 48)
coinFrame.Position = UDim2.new(1, -176, 0, 16)
coinFrame.BackgroundColor3 = Color3.fromRGB(30, 41, 59)
coinFrame.BackgroundTransparency = 0.2

local coinCorner = Instance.new("UICorner")
coinCorner.CornerRadius = UDim.new(0, 12)
coinCorner.Parent = coinFrame

local coinIcon = Instance.new("TextLabel")
coinIcon.Size = UDim2.new(0, 40, 0, 40)
coinIcon.Position = UDim2.new(0, 4, 0, 4)
coinIcon.BackgroundTransparency = 1
coinIcon.Text = "🪙"
coinIcon.TextSize = 28
coinIcon.Parent = coinFrame

local coinText = Instance.new("TextLabel")
coinText.Name = "CoinCount"
coinText.Size = UDim2.new(0, 100, 0, 40)
coinText.Position = UDim2.new(0, 48, 0, 4)
coinText.BackgroundTransparency = 1
coinText.Text = "0"
coinText.TextColor3 = Color3.fromRGB(253, 224, 71)
coinText.TextSize = 24
coinText.Font = Enum.Font.GothamBold
coinText.TextXAlignment = Enum.TextXAlignment.Left
coinText.Parent = coinFrame

coinFrame.Parent = screenGui

-- === SPELL BAR (bottom center) ===
local spellBar = Instance.new("Frame")
spellBar.Size = UDim2.new(0, 320, 0, 60)
spellBar.Position = UDim2.new(0.5, -160, 1, -76)
spellBar.BackgroundColor3 = Color3.fromRGB(30, 41, 59)
spellBar.BackgroundTransparency = 0.3
spellBar.Parent = screenGui

local spellBarCorner = Instance.new("UICorner")
spellBarCorner.CornerRadius = UDim.new(0, 12)
spellBarCorner.Parent = spellBar

local spellBarLayout = Instance.new("UIListLayout")
spellBarLayout.FillDirection = Enum.FillDirection.Horizontal
spellBarLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
spellBarLayout.VerticalAlignment = Enum.VerticalAlignment.Center
spellBarLayout.Padding = UDim.new(0, 4)
spellBarLayout.Parent = spellBar

-- Create 6 spell slots
for i = 1, 6 do
    local spell = SpellModule.getSpellBySlot(i)
    local slot = Instance.new("TextButton")
    slot.Name = "Slot_" .. i
    slot.Size = UDim2.new(0, 48, 0, 48)
    slot.BackgroundColor3 = spell and spell.color or Color3.fromRGB(71, 85, 105)
    slot.BackgroundTransparency = spell and 0.3 or 0.7
    slot.Text = tostring(i)
    slot.TextColor3 = Color3.new(1, 1, 1)
    slot.TextSize = 16
    slot.Font = Enum.Font.GothamBold
    slot.Parent = spellBar

    local slotCorner = Instance.new("UICorner")
    slotCorner.CornerRadius = UDim.new(0, 8)
    slotCorner.Parent = slot

    -- Touch support: tap to select and cast
    slot.MouseButton1Click:Connect(function()
        -- Fire spell select + cast on mobile
        local SpellController = {} -- will connect later
    end)
end

-- === EVENT LISTENERS ===

-- Update coins display
events:WaitForChild("UpdateCoins").OnClientEvent:Connect(function(data)
    local coinCount = coinFrame:FindFirstChild("CoinCount")
    if coinCount then
        coinCount.Text = tostring(data.total)
        -- Flash animation
        local tween = TweenService:Create(coinCount, TweenInfo.new(0.2), {
            TextSize = 32,
        })
        tween:Play()
        tween.Completed:Connect(function()
            TweenService:Create(coinCount, TweenInfo.new(0.2), {
                TextSize = 24,
            }):Play()
        end)
    end
end)

-- Load initial coin count
task.spawn(function()
    local getPlayerData = events:WaitForChild("GetPlayerData")
    local data = getPlayerData:InvokeServer()
    if data then
        local coinCount = coinFrame:FindFirstChild("CoinCount")
        if coinCount then
            coinCount.Text = tostring(data.coinsBalance)
        end
    end
end)

print("UIController loaded - HUD created")
```

- [ ] **Step 2: Verify**

Play in Studio. See coin counter (top-right, golden "0"), spell bar (bottom-center, 6 slots with colors). Coin counter loads from saved data.

- [ ] **Step 3: Commit**

```bash
git add src/client/UIController.client.lua
git commit -m "feat: add HUD with coin counter and spell bar"
```

---

### Task 8: Coin System

**Files:**
- Create: `src/server/CoinManager.server.lua`
- Modify: `src/server/GameManager.server.lua`

- [ ] **Step 1: Implement CoinManager**

`src/server/CoinManager.server.lua`:
```lua
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local EventSetup = require(ReplicatedStorage.Modules.EventSetup)

local CoinManager = {}

local collectedCoins = {} -- player UserId → { coinId = true }

function CoinManager.init(dataManager)
    local collectCoinEvent = EventSetup.getEvent("CollectCoin")
    local updateCoinsEvent = EventSetup.getEvent("UpdateCoins")

    collectCoinEvent.OnServerEvent:Connect(function(player, data)
        local userId = player.UserId
        if not collectedCoins[userId] then
            collectedCoins[userId] = {}
        end

        -- Prevent double collect
        if collectedCoins[userId][data.coinId] then
            return
        end
        collectedCoins[userId][data.coinId] = true

        -- Award coins
        local playerData = dataManager.getData(player)
        if not playerData then return end

        local value = data.value or 1
        playerData.coinsBalance = playerData.coinsBalance + value

        -- Notify client
        updateCoinsEvent:FireClient(player, { total = playerData.coinsBalance })

        -- Remove coin from workspace
        local coin = workspace:FindFirstChild(data.coinId, true)
        if coin then
            coin:Destroy()
        end
    end)
end

function CoinManager.createCoin(position: Vector3, value: number, parent: Instance): Part
    local coinId = "Coin_" .. math.random(100000, 999999) .. "_" .. tick()

    local coin = Instance.new("Part")
    coin.Name = coinId
    coin.Shape = Enum.PartType.Cylinder
    coin.Size = Vector3.new(0.5, 2, 2)
    coin.CFrame = CFrame.new(position) * CFrame.Angles(0, 0, math.rad(90))
    coin.Anchored = true
    coin.CanCollide = false
    coin.Color = Color3.fromRGB(253, 224, 71)
    coin.Material = Enum.Material.Neon
    coin:SetAttribute("Value", value)

    -- Glow
    local light = Instance.new("PointLight")
    light.Color = Color3.fromRGB(253, 224, 71)
    light.Brightness = 1
    light.Range = 8
    light.Parent = coin

    -- Spin animation
    local TweenService = game:GetService("TweenService")
    local spinTween = TweenService:Create(coin, TweenInfo.new(2, Enum.EasingStyle.Linear, Enum.EasingDirection.InOut, -1), {
        CFrame = coin.CFrame * CFrame.Angles(0, math.rad(360), 0),
    })
    spinTween:Play()

    -- Touch detection (fires client to send CollectCoin event)
    coin.Touched:Connect(function(hit)
        local character = hit.Parent
        local player = game.Players:GetPlayerFromCharacter(character)
        if player then
            local collectEvent = EventSetup.getEvent("CollectCoin")
            -- Server-side: directly process
            local userId = player.UserId
            if not collectedCoins[userId] then
                collectedCoins[userId] = {}
            end
            if collectedCoins[userId][coinId] then return end
            collectedCoins[userId][coinId] = true

            local DataManager = require(script.Parent.DataManager)
            local playerData = DataManager.getData(player)
            if playerData then
                playerData.coinsBalance = playerData.coinsBalance + (value or 1)
                EventSetup.getEvent("UpdateCoins"):FireClient(player, { total = playerData.coinsBalance })
            end
            coin:Destroy()
        end
    end)

    coin.Parent = parent
    return coin
end

function CoinManager.resetForPlayer(player)
    collectedCoins[player.UserId] = {}
end

return CoinManager
```

- [ ] **Step 2: Integrate with GameManager**

Add to `src/server/GameManager.server.lua`:
```lua
local CoinManager = require(script.Parent.CoinManager)
CoinManager.init(DataManager)

-- Place test coins in lobby for verification
for i = 1, 10 do
    local x = math.random(-30, 30)
    local z = math.random(-30, 30)
    CoinManager.createCoin(Vector3.new(x, 3, z), 1, workspace.Lobby)
end
print("Test coins placed in lobby")
```

- [ ] **Step 3: Verify**

Play in Studio. Walk into spinning gold coins in lobby. Coin counter in HUD increases. Coins disappear on collection.

- [ ] **Step 4: Commit**

```bash
git add src/server/CoinManager.server.lua src/server/GameManager.server.lua
git commit -m "feat: add coin collection system with HUD integration"
```

---

### Task 9: Level 1 — Candy Forest World Generation

**Files:**
- Create: `src/server/levels/Level1Generator.lua`
- Modify: `src/server/GameManager.server.lua`

- [ ] **Step 1: Create Level1Generator**

`src/server/levels/Level1Generator.lua`:
```lua
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Level1Generator = {}

function Level1Generator.generate()
    local level = Instance.new("Model")
    level.Name = "Level1"

    -- Ground (forest floor, 400x400)
    local ground = Instance.new("Part")
    ground.Name = "Ground"
    ground.Size = Vector3.new(400, 2, 400)
    ground.Position = Vector3.new(0, -1, -500) -- offset from lobby
    ground.Anchored = true
    ground.Color = Color3.fromRGB(34, 197, 94) -- green
    ground.Material = Enum.Material.Grass
    ground.Parent = level

    -- Kill zone (below map)
    local killZone = Instance.new("Part")
    killZone.Name = "KillZone"
    killZone.Size = Vector3.new(600, 2, 600)
    killZone.Position = Vector3.new(0, -50, -500)
    killZone.Anchored = true
    killZone.Transparency = 1
    killZone.CanCollide = false
    killZone.Parent = level
    killZone:SetAttribute("IsKillZone", true)

    -- Path waypoints (winding through forest)
    local pathPoints = {
        Vector3.new(0, 1, -320),    -- start
        Vector3.new(40, 1, -380),
        Vector3.new(80, 1, -420),
        Vector3.new(60, 1, -480),   -- color puzzle area
        Vector3.new(20, 1, -540),
        Vector3.new(-30, 1, -580),  -- bridge section
        Vector3.new(-60, 1, -620),
        Vector3.new(-20, 1, -660),  -- key area 2
        Vector3.new(30, 1, -700),
        Vector3.new(0, 1, -750),    -- exit gate
    }

    -- Create path sections
    for i = 1, #pathPoints - 1 do
        local p1 = pathPoints[i]
        local p2 = pathPoints[i + 1]
        local mid = (p1 + p2) / 2
        local diff = p2 - p1
        local length = diff.Magnitude

        local path = Instance.new("Part")
        path.Size = Vector3.new(12, 1, length)
        path.CFrame = CFrame.lookAt(mid, p2) + Vector3.new(0, 0.5, 0)
        path.Anchored = true
        path.Color = Color3.fromRGB(255, 200, 150) -- candy path
        path.Material = Enum.Material.SmoothPlastic
        path.Parent = level
    end

    -- Candy trees (scattered around path)
    for i = 1, 30 do
        local x = math.random(-150, 150)
        local z = -320 + math.random(0, -430)

        local trunk = Instance.new("Part")
        trunk.Shape = Enum.PartType.Cylinder
        trunk.Size = Vector3.new(math.random(10, 18), 2, 2)
        trunk.CFrame = CFrame.new(x, trunk.Size.X / 2, z) * CFrame.Angles(0, 0, math.rad(90))
        trunk.Anchored = true
        trunk.Color = Color3.fromRGB(255, 150 + math.random(0, 50), 150)
        trunk.Material = Enum.Material.SmoothPlastic
        trunk.Parent = level

        local top = Instance.new("Part")
        top.Shape = Enum.PartType.Ball
        top.Size = Vector3.new(8 + math.random(0, 6), 8 + math.random(0, 6), 8 + math.random(0, 6))
        top.Position = Vector3.new(x, trunk.Size.X + 2, z)
        top.Anchored = true
        top.Color = Color3.fromHSV(math.random() * 0.15, 0.5, 0.95)
        top.Material = Enum.Material.SmoothPlastic
        top.Parent = level
    end

    -- Marshmallow mushrooms (glowing)
    for i = 1, 15 do
        local x = math.random(-100, 100)
        local z = -350 + math.random(0, -350)

        local stem = Instance.new("Part")
        stem.Shape = Enum.PartType.Cylinder
        stem.Size = Vector3.new(3, 1.5, 1.5)
        stem.CFrame = CFrame.new(x, 1.5, z) * CFrame.Angles(0, 0, math.rad(90))
        stem.Anchored = true
        stem.Color = Color3.fromRGB(255, 240, 230)
        stem.Material = Enum.Material.SmoothPlastic
        stem.Parent = level

        local cap = Instance.new("Part")
        cap.Shape = Enum.PartType.Ball
        cap.Size = Vector3.new(4, 3, 4)
        cap.Position = Vector3.new(x, 4, z)
        cap.Anchored = true
        cap.Color = Color3.fromHSV(math.random() * 0.1 + 0.8, 0.4, 1)
        cap.Material = Enum.Material.Neon
        cap.Parent = level

        local glow = Instance.new("PointLight")
        glow.Color = cap.Color
        glow.Brightness = 0.5
        glow.Range = 12
        glow.Parent = cap
    end

    -- Spawn point for this level
    local spawnPart = Instance.new("SpawnLocation")
    spawnPart.Name = "LevelSpawn"
    spawnPart.Size = Vector3.new(12, 1, 12)
    spawnPart.Position = Vector3.new(0, 1, -320)
    spawnPart.Anchored = true
    spawnPart.CanCollide = true
    spawnPart.Transparency = 1
    spawnPart.Parent = level

    -- Checkpoints (invisible)
    local checkpointPositions = {
        Vector3.new(60, 1, -480),
        Vector3.new(-30, 1, -580),
        Vector3.new(30, 1, -700),
    }
    for i, pos in ipairs(checkpointPositions) do
        local cp = Instance.new("Part")
        cp.Name = "Checkpoint_" .. i
        cp.Size = Vector3.new(14, 10, 4)
        cp.Position = pos + Vector3.new(0, 5, 0)
        cp.Anchored = true
        cp.CanCollide = false
        cp.Transparency = 1
        cp:SetAttribute("IsCheckpoint", true)
        cp:SetAttribute("CheckpointIndex", i)
        cp.Parent = level
    end

    -- Exit gate (locked until 3 keys collected)
    local exitGate = Instance.new("Model")
    exitGate.Name = "ExitGate"

    local gateDoor = Instance.new("Part")
    gateDoor.Name = "Door"
    gateDoor.Size = Vector3.new(12, 14, 2)
    gateDoor.Position = Vector3.new(0, 7, -750)
    gateDoor.Anchored = true
    gateDoor.Color = Color3.fromRGB(200, 150, 50)
    gateDoor.Material = Enum.Material.SmoothPlastic
    gateDoor.Transparency = 0.3
    gateDoor:SetAttribute("IsExitGate", true)
    gateDoor:SetAttribute("RequiredKeys", 3)
    gateDoor.Parent = exitGate

    local gateLabel = Instance.new("BillboardGui")
    gateLabel.Size = UDim2.new(4, 0, 2, 0)
    gateLabel.StudsOffset = Vector3.new(0, 4, 0)
    gateLabel.Adornee = gateDoor
    gateLabel.Parent = gateDoor

    local gateText = Instance.new("TextLabel")
    gateText.Name = "KeyCount"
    gateText.Size = UDim2.new(1, 0, 1, 0)
    gateText.BackgroundTransparency = 1
    gateText.Text = "🔑 0/3"
    gateText.TextColor3 = Color3.new(1, 1, 1)
    gateText.TextScaled = true
    gateText.Font = Enum.Font.GothamBold
    gateText.Parent = gateLabel

    exitGate.Parent = level

    -- Color puzzle: 5 candy buttons
    local puzzleColors = {
        { Color3.fromRGB(239, 68, 68), "Red" },     -- 1: red
        { Color3.fromRGB(249, 115, 22), "Orange" },  -- 2: orange
        { Color3.fromRGB(234, 179, 8), "Yellow" },    -- 3: yellow
        { Color3.fromRGB(34, 197, 94), "Green" },     -- 4: green
        { Color3.fromRGB(168, 85, 247), "Purple" },   -- 5: purple
    }

    local puzzleArea = Vector3.new(60, 0, -480)
    for i, colorData in ipairs(puzzleColors) do
        local button = Instance.new("Part")
        button.Name = "ColorButton_" .. i
        button.Shape = Enum.PartType.Cylinder
        button.Size = Vector3.new(2, 4, 4)
        button.CFrame = CFrame.new(puzzleArea.X + (i - 3) * 6, 2, puzzleArea.Z) * CFrame.Angles(0, 0, math.rad(90))
        button.Anchored = true
        button.Color = colorData[1]
        button.Material = Enum.Material.SmoothPlastic
        button:SetAttribute("PuzzleId", "color_puzzle")
        button:SetAttribute("ButtonIndex", i)
        button:SetAttribute("ColorName", colorData[2])

        local prompt = Instance.new("ProximityPrompt")
        prompt.ActionText = colorData[2]
        prompt.ObjectText = "Candy Button"
        prompt.MaxActivationDistance = 8
        prompt.Parent = button

        button.Parent = level
    end

    -- 3 Scatter Keys
    local keyPositions = {
        Vector3.new(80, 3, -430),   -- near color puzzle
        Vector3.new(-60, 3, -560),  -- near bridge
        Vector3.new(50, 3, -680),   -- near end
    }
    for i, pos in ipairs(keyPositions) do
        local key = Instance.new("Part")
        key.Name = "ScatterKey_" .. i
        key.Size = Vector3.new(2, 3, 1)
        key.Position = pos
        key.Anchored = true
        key.CanCollide = false
        key.Color = Color3.fromRGB(253, 224, 71)
        key.Material = Enum.Material.Neon
        key:SetAttribute("IsKey", true)
        key:SetAttribute("KeyIndex", i)

        local keyGlow = Instance.new("PointLight")
        keyGlow.Color = Color3.fromRGB(253, 224, 71)
        keyGlow.Brightness = 2
        keyGlow.Range = 15
        keyGlow.Parent = key

        local keyLabel = Instance.new("BillboardGui")
        keyLabel.Size = UDim2.new(3, 0, 1, 0)
        keyLabel.StudsOffset = Vector3.new(0, 3, 0)
        keyLabel.Adornee = key
        keyLabel.Parent = key

        local keyText = Instance.new("TextLabel")
        keyText.Size = UDim2.new(1, 0, 1, 0)
        keyText.BackgroundTransparency = 1
        keyText.Text = "🔑 Key " .. i
        keyText.TextColor3 = Color3.fromRGB(253, 224, 71)
        keyText.TextScaled = true
        keyText.Font = Enum.Font.GothamBold
        keyText.Parent = keyLabel

        key.Parent = level
    end

    -- Wobbly candy bridges (between path sections)
    local bridgeStart = Vector3.new(-30, 1, -580)
    for i = 1, 5 do
        local plank = Instance.new("Part")
        plank.Name = "BridgePlank_" .. i
        plank.Size = Vector3.new(8, 1, 3)
        plank.Position = bridgeStart + Vector3.new(0, 4, -(i * 4))
        plank.Anchored = true
        plank.Color = Color3.fromRGB(255, 180, 180)
        plank.Material = Enum.Material.SmoothPlastic
        plank:SetAttribute("IsBridgePlank", true)
        plank.Parent = level

        -- Wobble animation
        local wobble = TweenService:Create(plank, TweenInfo.new(
            1.5 + math.random() * 0.5,
            Enum.EasingStyle.Sine,
            Enum.EasingDirection.InOut,
            -1,  -- infinite
            true -- reverse
        ), {
            CFrame = plank.CFrame * CFrame.Angles(math.rad(5), 0, math.rad(3)),
        })
        wobble:Play()
    end

    -- Place coins along the path
    local CoinManager = require(game.ServerScriptService.CoinManager)
    for i = 1, #pathPoints - 1 do
        local p1 = pathPoints[i]
        local p2 = pathPoints[i + 1]
        for t = 0.2, 0.8, 0.3 do
            local pos = p1:Lerp(p2, t) + Vector3.new(math.random(-3, 3), 3, 0)
            CoinManager.createCoin(pos, 1, level)
        end
    end

    -- Level lighting adjustments
    level:SetAttribute("AmbientColor", Color3.fromRGB(100, 150, 100))
    level:SetAttribute("FogEnd", 300)

    return level
end

return Level1Generator
```

- [ ] **Step 2: Add level loading to GameManager**

Add level portal touch handling and level loading to `src/server/GameManager.server.lua`:
```lua
local Level1Generator = require(script.Parent.levels.Level1Generator)
local LevelModule = require(ReplicatedStorage.Modules.LevelModule)

-- Store generated levels
local generatedLevels = {}
local playerCurrentLevel = {} -- userId → levelId or "lobby"

-- Generate Level 1 and store in ServerStorage
local level1 = Level1Generator.generate()
level1.Parent = game.ServerStorage.Levels
generatedLevels[1] = level1
print("Level 1 generated and stored")

-- Portal touch handling
local function setupPortals()
    for _, portal in ipairs(workspace.Lobby:GetDescendants()) do
        if portal.Name == "TouchZone" then
            portal.Touched:Connect(function(hit)
                local character = hit.Parent
                local humanoid = character and character:FindFirstChild("Humanoid")
                if not humanoid then return end

                local player = game.Players:GetPlayerFromCharacter(character)
                if not player then return end

                local levelId = portal:GetAttribute("LevelId")
                local playerData = DataManager.getData(player)
                if not playerData then return end

                -- Check if level is unlocked
                if playerData.unlockedLevel < levelId then
                    return -- locked
                end

                -- Prevent double-loading
                if playerCurrentLevel[player.UserId] == levelId then return end
                playerCurrentLevel[player.UserId] = levelId

                -- Load level into workspace
                local levelModel = generatedLevels[levelId]
                if levelModel then
                    local clone = levelModel:Clone()
                    clone.Parent = workspace

                    -- Teleport player to level spawn
                    local spawn = clone:FindFirstChild("LevelSpawn")
                    if spawn then
                        character:SetPrimaryPartCFrame(CFrame.new(spawn.Position + Vector3.new(0, 5, 0)))
                    end

                    print(player.Name, "entered Level", levelId)
                end
            end)
        end
    end
end

setupPortals()
```

- [ ] **Step 3: Verify**

Play in Studio. Walk into Level 1 portal (green, leftmost). Get teleported to a candy forest with green ground, candy trees, glowing mushrooms, wobbly bridges, color puzzle buttons, 3 glowing keys, exit gate, and coins along the path.

- [ ] **Step 4: Commit**

```bash
git add src/server/levels/Level1Generator.lua src/server/GameManager.server.lua
git commit -m "feat: add Level 1 Candy Forest world generation"
```

---

### Task 10: Level 1 — Puzzles and Keys Logic

**Files:**
- Create: `src/shared/Modules/PuzzleModule.lua`
- Modify: `src/server/GameManager.server.lua`

- [ ] **Step 1: Create PuzzleModule**

`src/shared/Modules/PuzzleModule.lua`:
```lua
local PuzzleModule = {}

-- Puzzle state per player
local playerPuzzleState = {} -- userId → { puzzleId → state }

function PuzzleModule.initPlayer(userId: number)
    playerPuzzleState[userId] = {}
end

function PuzzleModule.getState(userId: number, puzzleId: string)
    if not playerPuzzleState[userId] then
        playerPuzzleState[userId] = {}
    end
    return playerPuzzleState[userId][puzzleId]
end

function PuzzleModule.setState(userId: number, puzzleId: string, state: any)
    if not playerPuzzleState[userId] then
        playerPuzzleState[userId] = {}
    end
    playerPuzzleState[userId][puzzleId] = state
end

-- Color puzzle: validate sequence
function PuzzleModule.validateColorSequence(currentSequence: { number }, buttonIndex: number): (boolean, boolean)
    -- Expected: 1, 2, 3, 4, 5 (red, orange, yellow, green, purple)
    local nextExpected = #currentSequence + 1

    if buttonIndex == nextExpected then
        table.insert(currentSequence, buttonIndex)
        if #currentSequence == 5 then
            return true, true -- correct step, puzzle complete
        end
        return true, false -- correct step, not complete
    else
        -- Wrong! Reset
        return false, false
    end
end

return PuzzleModule
```

- [ ] **Step 2: Add puzzle and key handlers to GameManager**

Add to `src/server/GameManager.server.lua`:
```lua
local PuzzleModule = require(ReplicatedStorage.Modules.PuzzleModule)

local playerKeys = {} -- userId → { keyIndex = true }

-- Handle color puzzle button activation
local activateSwitchEvent = EventSetup.getEvent("ActivateSwitch")
local puzzleResultEvent = EventSetup.getEvent("PuzzleResult")

-- Set up ProximityPrompt handlers for Level 1
local function setupLevel1Puzzles(levelModel)
    -- Color puzzle buttons
    for _, part in ipairs(levelModel:GetDescendants()) do
        if part:GetAttribute("PuzzleId") == "color_puzzle" then
            local prompt = part:FindFirstChildOfClass("ProximityPrompt")
            if prompt then
                prompt.Triggered:Connect(function(player)
                    local userId = player.UserId
                    local state = PuzzleModule.getState(userId, "color_puzzle") or {}

                    local buttonIndex = part:GetAttribute("ButtonIndex")
                    local correct, complete = PuzzleModule.validateColorSequence(state, buttonIndex)

                    if correct then
                        -- Flash the button brighter
                        part.Material = Enum.Material.Neon
                        task.delay(0.5, function()
                            part.Material = Enum.Material.SmoothPlastic
                        end)

                        PuzzleModule.setState(userId, "color_puzzle", state)

                        if complete then
                            puzzleResultEvent:FireClient(player, {
                                puzzleId = "color_puzzle",
                                correct = true,
                            })
                            print(player.Name, "solved color puzzle!")
                            -- Open the puzzle gate (if there's one)
                        end
                    else
                        -- Reset
                        PuzzleModule.setState(userId, "color_puzzle", {})
                        puzzleResultEvent:FireClient(player, {
                            puzzleId = "color_puzzle",
                            correct = false,
                        })
                        -- Flash all buttons red briefly
                        for _, btn in ipairs(levelModel:GetDescendants()) do
                            if btn:GetAttribute("PuzzleId") == "color_puzzle" then
                                local origColor = btn.Color
                                btn.Color = Color3.fromRGB(255, 50, 50)
                                task.delay(0.5, function()
                                    btn.Color = origColor
                                end)
                            end
                        end
                    end
                end)
            end
        end

        -- Scatter keys
        if part:GetAttribute("IsKey") then
            part.Touched:Connect(function(hit)
                local character = hit.Parent
                local player = game.Players:GetPlayerFromCharacter(character)
                if not player then return end

                local userId = player.UserId
                if not playerKeys[userId] then
                    playerKeys[userId] = {}
                end

                local keyIndex = part:GetAttribute("KeyIndex")
                if playerKeys[userId][keyIndex] then return end

                playerKeys[userId][keyIndex] = true
                part:Destroy()

                -- Count keys
                local keyCount = 0
                for _ in pairs(playerKeys[userId]) do
                    keyCount = keyCount + 1
                end

                print(player.Name, "collected key", keyIndex, "(" .. keyCount .. "/3)")

                -- Update gate label
                local exitGate = levelModel:FindFirstChild("ExitGate", true)
                if exitGate then
                    local door = exitGate:FindFirstChild("Door")
                    if door then
                        local label = door:FindFirstChild("BillboardGui")
                        if label then
                            local keyText = label:FindFirstChild("KeyCount")
                            if keyText then
                                keyText.Text = "🔑 " .. keyCount .. "/3"
                            end
                        end

                        -- Unlock gate if all 3 keys collected
                        if keyCount >= 3 then
                            door.Transparency = 0.9
                            door.CanCollide = false
                            door.Color = Color3.fromRGB(50, 255, 50)
                            local keyText = label and label:FindFirstChild("KeyCount")
                            if keyText then
                                keyText.Text = "✅ OPEN!"
                            end
                            print("Gate unlocked for", player.Name)
                        end
                    end
                end
            end)
        end

        -- Checkpoint handling
        if part:GetAttribute("IsCheckpoint") then
            part.Touched:Connect(function(hit)
                local character = hit.Parent
                local player = game.Players:GetPlayerFromCharacter(character)
                if not player then return end

                local checkpointIndex = part:GetAttribute("CheckpointIndex")
                -- Store as respawn point
                player.RespawnLocation = nil -- clear default
                player:SetAttribute("LastCheckpoint", part.Position.X .. "," .. part.Position.Y .. "," .. part.Position.Z)
                print(player.Name, "reached checkpoint", checkpointIndex)
            end)
        end
    end

    -- Kill zone respawn
    for _, part in ipairs(levelModel:GetDescendants()) do
        if part:GetAttribute("IsKillZone") then
            part.Touched:Connect(function(hit)
                local character = hit.Parent
                local humanoid = character and character:FindFirstChild("Humanoid")
                local player = game.Players:GetPlayerFromCharacter(character)
                if not player or not humanoid then return end

                -- Respawn at last checkpoint
                local cpStr = player:GetAttribute("LastCheckpoint")
                if cpStr then
                    local coords = string.split(cpStr, ",")
                    local pos = Vector3.new(tonumber(coords[1]), tonumber(coords[2]) + 5, tonumber(coords[3]))
                    character:SetPrimaryPartCFrame(CFrame.new(pos))
                else
                    -- Respawn at level spawn
                    local spawnPart = levelModel:FindFirstChild("LevelSpawn")
                    if spawnPart then
                        character:SetPrimaryPartCFrame(CFrame.new(spawnPart.Position + Vector3.new(0, 5, 0)))
                    end
                end
            end)
        end
    end

    -- Exit gate touch → level complete
    for _, part in ipairs(levelModel:GetDescendants()) do
        if part:GetAttribute("IsExitGate") then
            part.Touched:Connect(function(hit)
                if part.CanCollide ~= false then return end -- gate still locked

                local character = hit.Parent
                local player = game.Players:GetPlayerFromCharacter(character)
                if not player then return end

                -- Level complete!
                local levelCompleteEvent = EventSetup.getEvent("LevelComplete")
                local playerData = DataManager.getData(player)
                if not playerData then return end

                -- Award rewards
                local levelConfig = LevelModule.Levels[1]
                playerData.coinsBalance = playerData.coinsBalance + levelConfig.rewardCoins

                -- Unlock next level
                if playerData.unlockedLevel < 2 then
                    playerData.unlockedLevel = 2
                end

                -- Add reward spell
                if levelConfig.rewardSpell then
                    local hasSpell = false
                    for _, s in ipairs(playerData.spellsUnlocked) do
                        if s == levelConfig.rewardSpell then hasSpell = true break end
                    end
                    if not hasSpell then
                        table.insert(playerData.spellsUnlocked, levelConfig.rewardSpell)
                    end
                end

                -- Add reward pet
                if levelConfig.rewardPet then
                    playerData.collectedPets[levelConfig.rewardPet] = true
                end

                -- Track completion
                playerData.completedLevels["1"] = {
                    completionTime = 0, -- TODO: track time
                    goldBalloon = true,
                }

                -- Save
                DataManager.savePlayerData(player)

                -- Notify client
                levelCompleteEvent:FireClient(player, {
                    levelId = 1,
                    rewards = {
                        coins = levelConfig.rewardCoins,
                        spell = levelConfig.rewardSpell,
                        pet = levelConfig.rewardPet,
                        balloon = true,
                    },
                })

                -- Teleport back to lobby
                task.delay(3, function()
                    playerCurrentLevel[player.UserId] = "lobby"
                    local character = player.Character
                    if character then
                        character:SetPrimaryPartCFrame(CFrame.new(0, 5, 0))
                    end
                    -- Remove level clone
                    local levelClone = workspace:FindFirstChild("Level1")
                    -- Don't destroy if other players are in it
                end)

                print(player.Name, "completed Level 1!")
            end)
        end
    end
end
```

- [ ] **Step 3: Call setup when level loads**

In the portal touch handler, after cloning the level, add:
```lua
setupLevel1Puzzles(clone)
```

- [ ] **Step 4: Verify**

Play in Studio. Enter Level 1. Press color buttons in order (red→orange→yellow→green→purple) — see them flash. Collect 3 keys — see gate counter update. Gate opens. Walk through — see level complete message, return to lobby.

- [ ] **Step 5: Commit**

```bash
git add src/shared/Modules/PuzzleModule.lua src/server/GameManager.server.lua
git commit -m "feat: add Level 1 puzzles, keys, checkpoints, and completion flow"
```

---

## Chunk 3: Enemies, Levels 2-5, Pets, Shop, Daily Rewards, and Publishing

### Task 11: Enemy System + Level 1 Sugar Ghosts

**Files:**
- Create: `src/shared/Modules/EnemyModule.lua`

- [ ] **Step 1: Create EnemyModule**

`src/shared/Modules/EnemyModule.lua`:
```lua
local TweenService = game:GetService("TweenService")

local EnemyModule = {}

EnemyModule.EnemyTypes = {
    sugar_ghost = {
        id = "sugar_ghost",
        name = "Sugar Ghost",
        nameHe = "רוח הסוכר",
        color = Color3.fromRGB(240, 240, 255),
        size = Vector3.new(4, 5, 4),
        patrolRadius = 15,
        patrolSpeed = 8,
        detectionRange = 20,
        pushForce = 50,
        pushBack = 10,
        defeatMethod = "offer_candy",
        coinDrop = { min = 5, max = 10 },
        respawnTime = 30,
    },
    chocolate_ghost = {
        id = "chocolate_ghost",
        name = "Chocolate Ghost",
        nameHe = "רוח השוקולד",
        color = Color3.fromRGB(120, 70, 30),
        size = Vector3.new(4, 5, 4),
        patrolRadius = 0, -- stationary
        patrolSpeed = 0,
        detectionRange = 15,
        stunDuration = 2,
        defeatMethod = "colorful_burst",
        visibleWindow = 3,
        coinDrop = { min = 10, max = 15 },
        respawnTime = 30,
    },
    jelly_ghost = {
        id = "jelly_ghost",
        name = "Jelly Ghost",
        nameHe = "רוח הג'לי",
        color = Color3.fromRGB(200, 100, 255),
        size = Vector3.new(4, 5, 4),
        bounceHeight = 8,
        defeatMethod = "simon_says",
        simonSteps = 4,
        coinDrop = { min = 15, max = 20 },
        respawnTime = 30,
    },
    wind_ghost = {
        id = "wind_ghost",
        name = "Wind Ghost",
        nameHe = "רוח הרוח",
        color = Color3.fromRGB(200, 220, 255),
        size = Vector3.new(5, 6, 5),
        detectionRange = 25,
        pushForce = 80,
        defeatMethod = "triple_spell_or_invisible",
        hitsRequired = 3,
        coinDrop = { min = 20, max = 25 },
        respawnTime = 30,
    },
}

function EnemyModule.createEnemy(enemyType: string, position: Vector3, parent: Instance)
    local config = EnemyModule.EnemyTypes[enemyType]
    if not config then return nil end

    local enemy = Instance.new("Model")
    enemy.Name = config.id .. "_" .. math.random(10000, 99999)

    -- Body (ghost shape - sphere with taper)
    local body = Instance.new("Part")
    body.Name = "Body"
    body.Shape = Enum.PartType.Ball
    body.Size = config.size
    body.Position = position
    body.Anchored = true
    body.CanCollide = false
    body.Color = config.color
    body.Material = Enum.Material.Neon
    body.Transparency = 0.3
    body.Parent = enemy

    -- Face (simple eyes using BillboardGui)
    local face = Instance.new("BillboardGui")
    face.Size = UDim2.new(3, 0, 2, 0)
    face.Adornee = body
    face.Parent = body

    local eyes = Instance.new("TextLabel")
    eyes.Size = UDim2.new(1, 0, 1, 0)
    eyes.BackgroundTransparency = 1
    eyes.Text = "👻"
    eyes.TextScaled = true
    eyes.Parent = face

    -- Name label
    local nameLabel = Instance.new("BillboardGui")
    nameLabel.Size = UDim2.new(4, 0, 1, 0)
    nameLabel.StudsOffset = Vector3.new(0, 4, 0)
    nameLabel.Adornee = body
    nameLabel.Parent = body

    local nameText = Instance.new("TextLabel")
    nameText.Size = UDim2.new(1, 0, 1, 0)
    nameText.BackgroundTransparency = 1
    nameText.Text = config.nameHe
    nameText.TextColor3 = config.color
    nameText.TextScaled = true
    nameText.Font = Enum.Font.GothamBold
    nameText.Parent = nameLabel

    -- Floating animation
    local float = TweenService:Create(body, TweenInfo.new(
        2, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true
    ), {
        Position = position + Vector3.new(0, 2, 0),
    })
    float:Play()

    -- Circular patrol (for sugar ghost)
    if config.patrolRadius > 0 then
        task.spawn(function()
            local startPos = position
            local angle = 0
            while body and body.Parent do
                angle = angle + (config.patrolSpeed / config.patrolRadius) * 0.1
                local newX = startPos.X + math.cos(angle) * config.patrolRadius
                local newZ = startPos.Z + math.sin(angle) * config.patrolRadius
                body.Position = Vector3.new(newX, startPos.Y + math.sin(tick() * 2), newZ)
                task.wait(0.1)
            end
        end)
    end

    -- Touch detection (push player)
    body.Touched:Connect(function(hit)
        local character = hit.Parent
        local humanoid = character and character:FindFirstChild("Humanoid")
        local rootPart = character and character:FindFirstChild("HumanoidRootPart")
        if not humanoid or not rootPart then return end

        -- Push player away
        local direction = (rootPart.Position - body.Position).Unit
        local pushVelocity = Instance.new("BodyVelocity")
        pushVelocity.MaxForce = Vector3.new(50000, 20000, 50000)
        pushVelocity.Velocity = direction * (config.pushForce or 50) + Vector3.new(0, 20, 0)
        pushVelocity.Parent = rootPart

        task.delay(0.3, function()
            pushVelocity:Destroy()
        end)
    end)

    -- Store config as attributes for server-side interaction handling
    body:SetAttribute("EnemyType", enemyType)
    body:SetAttribute("EnemyId", enemy.Name)

    -- ProximityPrompt for interaction
    if config.defeatMethod == "offer_candy" then
        local prompt = Instance.new("ProximityPrompt")
        prompt.ActionText = "Offer Candy"
        prompt.ObjectText = config.nameHe
        prompt.MaxActivationDistance = 10
        prompt.Parent = body

        prompt.Triggered:Connect(function(player)
            -- Defeat: happy animation + despawn
            local sparkle = Instance.new("ParticleEmitter")
            sparkle.Color = ColorSequence.new(config.color)
            sparkle.Rate = 50
            sparkle.Lifetime = NumberRange.new(0.5, 1)
            sparkle.Speed = NumberRange.new(5, 10)
            sparkle.Parent = body

            TweenService:Create(body, TweenInfo.new(1), {
                Transparency = 1,
                Size = config.size * 0.1,
            }):Play()

            -- Drop coins
            local CoinManager = require(game.ServerScriptService.CoinManager)
            local coinCount = math.random(config.coinDrop.min, config.coinDrop.max)
            for i = 1, math.min(coinCount, 5) do
                local offset = Vector3.new(math.random(-3, 3), 2, math.random(-3, 3))
                CoinManager.createCoin(body.Position + offset, math.ceil(coinCount / 5), body.Parent.Parent or workspace)
            end

            task.delay(1, function()
                enemy:Destroy()
            end)

            -- Respawn after delay
            task.delay(config.respawnTime, function()
                EnemyModule.createEnemy(enemyType, position, parent)
            end)
        end)
    end

    enemy.Parent = parent
    return enemy
end

return EnemyModule
```

- [ ] **Step 2: Add enemies to Level 1 generator**

Add to `Level1Generator.generate()` before `return level`:
```lua
local EnemyModule = require(ReplicatedStorage.Modules.EnemyModule)

-- Sugar ghosts along the path
local ghostPositions = {
    Vector3.new(40, 4, -400),
    Vector3.new(0, 4, -520),
    Vector3.new(-40, 4, -640),
}
for _, pos in ipairs(ghostPositions) do
    EnemyModule.createEnemy("sugar_ghost", pos, level)
end
```

- [ ] **Step 3: Verify**

Play Level 1. See floating white ghosts patrolling in circles. Walk into one — get pushed back. Approach and press E — ghost vanishes with sparkles, coins drop.

- [ ] **Step 4: Commit**

```bash
git add src/shared/Modules/EnemyModule.lua src/server/levels/Level1Generator.lua
git commit -m "feat: add enemy system with Sugar Ghosts in Level 1"
```

---

### Task 12: Level 2 — Chocolate River

**Files:**
- Create: `src/server/levels/Level2Generator.lua`
- Modify: `src/server/GameManager.server.lua`

- [ ] **Step 1: Create Level2Generator**

Follow same pattern as Level1Generator but with:
- Brown chocolate river (flat brown Neon part with ParticleEmitter bubbles)
- White marshmallow platforms (stable, Part with CanCollide=true)
- Pink marshmallow platforms (sink after 1 second: tween Y down, then reset after 3 seconds)
- Mirror puzzle: 4 colored light panels flash a sequence, player presses same sequence via ProximityPrompts
- Chocolate Ghosts: stationary, hidden (Transparency=1 until player is near, then appear for 3 seconds)
- Bridge sections with broken gaps
- 3 mini magic wands (collectibles like keys)
- Exit gate requires all 3 wands

*(Full code follows same architecture as Level1Generator — ~200 lines)*

- [ ] **Step 2: Register in GameManager**

Add Level2Generator require and generation alongside Level1.

- [ ] **Step 3: Verify**

Complete Level 1, return to lobby, enter Level 2 portal. Walk through chocolate river environment, jump on marshmallows (pink ones sink!), solve mirror puzzle, collect wands, defeat chocolate ghosts with Colorful Burst.

- [ ] **Step 4: Commit**

```bash
git add src/server/levels/Level2Generator.lua src/server/GameManager.server.lua
git commit -m "feat: add Level 2 Chocolate River"
```

---

### Task 13: Level 3 — Jelly Cave

**Files:**
- Create: `src/server/levels/Level3Generator.lua`

- [ ] **Step 1: Create Level3Generator**

Key elements:
- Dark lighting (low ambient, no outdoor ambient)
- Glowing jelly floor tiles (Neon material, various colors)
- Correct path tiles vs trap tiles (trap tiles = CanCollide becomes false after 0.5s)
- Wall clues: SurfaceGui with candy symbols indicating safe path
- Simon-Says puzzle for Jelly Ghost defeat
- Puzzle room with sequence buttons
- Candy Light spell becomes useful here (PointLight on character)

- [ ] **Step 2-4: Same pattern — register, verify, commit**

---

### Task 14: Level 4 — Cloud World

**Files:**
- Create: `src/server/levels/Level4Generator.lua`

Key elements:
- High Y position (all platforms at Y=200+)
- Moving cloud platforms (TweenService back-and-forth)
- Rainbow arch (curved part arrangement)
- Co-op switch puzzle: 2 switches must be pressed within 3 seconds. Solo fallback: NPC presses after 10 seconds.
- Wind Ghosts with swooping movement and strong push
- Cloud Wings spell: modify character gravity temporarily

---

### Task 15: Level 5 — Balloon Palace + Boss

**Files:**
- Create: `src/server/levels/Level5Generator.lua`
- Create: `src/server/BossManager.server.lua`

Key elements:
- Grand palace rooms (large structured BasePart rooms)
- Boss arena with colored crystals around the edge
- 3-phase boss fight managed by BossManager:
  - Phase 1: Riddle UI (multiple choice questions)
  - Phase 2: Simon-Says with colored crystals (5 steps)
  - Phase 3: Candy offering choice (3 options)
- Celebration VFX on completion
- Final rewards: Legendary pet, ultimate spell, title

---

### Task 16: Pet System

**Files:**
- Create: `src/server/PetManager.server.lua`

- [ ] **Step 1: Implement PetManager**

```lua
-- Pet definitions with visual models and passive bonuses
-- Pet follow logic using AlignPosition constraint
-- EquipPet RemoteEvent handler
-- Apply passive bonuses server-side
-- Pet display area in lobby (pedestals)
```

- [ ] **Step 2-3: Verify pets follow player, bonuses apply. Commit.**

---

### Task 17: Shop System

**Files:**
- Create: `src/server/ShopManager.server.lua`
- Create: `src/client/ShopUI.client.lua`

Key elements:
- Coin shop: validate balance, deduct, grant item
- Robux: MarketplaceService:PromptGamePassPurchase, ProcessReceipt for Developer Products
- Server-side receipt validation (idempotent)
- Shop UI with tabs (Robux/Coins), item cards, confirmation dialog

---

### Task 18: Daily Rewards

**Files:**
- Create: `src/server/DailyRewardsManager.server.lua`

Key elements:
- Date comparison using os.date("%Y-%m-%d")
- 7-day cycle rewards table
- Streak tracking with server-side date validation
- Popup UI on client

---

### Task 19: Leaderboard

**Files:**
- Create: `src/server/LeaderboardManager.server.lua`

Key elements:
- OrderedDataStore for sorted rankings
- GetLeaderboard RemoteFunction
- Physical board in lobby (SurfaceGui with ranked list)
- Update every 60 seconds

---

### Task 20: Character Customization

**Files:**
- Modify: `src/server/GameManager.server.lua`
- Modify: `src/client/UIController.client.lua`

Key elements:
- Robe color, hat style, wand type options
- Apply cosmetics by modifying character Part colors/accessories
- Customization UI in lobby area
- EquipCosmetic RemoteEvent handler

---

### Task 21: Polish — VFX, Sound, Mobile

**Files:** Various updates across all files

Key elements:
- Per-level lighting profiles
- Particle effects for all interactions
- Sound effects (Roblox audio library)
- Background music per level
- Mobile touch target sizing verification (48px min)
- ProximityPrompt for all interactions

---

### Task 22: Publishing

**Files:** None (Studio/Dashboard operations)

- [ ] **Step 1: Create Game Passes and Developer Products in Creator Dashboard**

Go to create.roblox.com → your game → Monetization:
- Game Pass: "Speed Boost" (49 Robux)
- Game Pass: "Double Coins" (99 Robux)
- Developer Product: "500 Coins" (49 Robux)
- Developer Product: "1500 Coins" (99 Robux)

Copy the IDs and update ShopManager.server.lua.

- [ ] **Step 2: Upload icon and thumbnail**

- [ ] **Step 3: Set maturity rating to Minimal**

- [ ] **Step 4: Full QA playthrough**

Solo: Play through all 5 levels. Verify all puzzles, enemies, rewards.
Co-op: Test with 2 players using Studio Server test.
Mobile: Test using Device Emulator.
Persistence: Verify data saves and loads across sessions.

- [ ] **Step 5: Publish**

File → Publish to Roblox → Set to Public.

- [ ] **Step 6: Commit final state**

```bash
git add -A
git commit -m "feat: complete game ready for publishing"
```
