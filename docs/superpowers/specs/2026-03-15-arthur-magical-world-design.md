# Arthur and the Magical World - Game Design Specification
# ארתור והעולם הקסום - מסמך אפיון משחק

## Context

A parent with two children (Romi, 12, and Arbel, 7) — both experienced Roblox players — wants to develop and publish a Roblox game. The family brainstormed together and created a concept for a magical candy-themed adventure game. The parent has no Roblox development experience and needs end-to-end support: design, development, and publishing.

## Game Overview

| Field | Value |
|-------|-------|
| **Name** | ארתור והעולם הקסום (Arthur and the Magical World) |
| **Platform** | Roblox |
| **Genre** | Adventure + Obby + Puzzle |
| **Players** | Solo or Co-op (max 8 players per server) |
| **Difficulty** | 3/5 |
| **Visual Style** | Magical, sparkly, colorful candy world |
| **Music** | Magical and calm |
| **Target Audience** | Ages 7-13 |
| **Progression** | Linear (level-by-level) |
| **Development Approach** | Fully programmatic (Lua/Luau scripts generate all world geometry and game systems) |

## Architecture

### High-Level Structure

```
🏠 Lobby (Hub Area)
 ├── 🧙 Character Customization
 ├── 🐾 Pet Display Area
 ├── 🏪 Shop (Robux + in-game currency)
 ├── 📊 Leaderboard
 └── 🚪 Level Portals (unlock sequentially)

📖 Levels (5, Linear Progression)
 ├── Level 1: Candy Forest
 ├── Level 2: Chocolate River
 ├── Level 3: Jelly Cave
 ├── Level 4: Cloud World
 └── Level 5: Balloon Palace (Final Boss)

⚙️ Global Systems
 ├── CoinSystem (collection + economy)
 ├── PetSystem (collection + rarity tiers)
 ├── DailyRewards
 ├── DataStore (save/load progress)
 ├── SpellSystem (abilities + upgrades)
 └── MultiplayerSystem (co-op support)
```

### Technical Architecture

**Roblox Studio Project Structure:**
```
game/
├── ServerScriptService/
│   ├── GameManager.lua          -- Main game orchestration
│   ├── DataManager.lua          -- DataStore save/load
│   ├── CoinManager.lua          -- Coin collection & economy
│   ├── PetManager.lua           -- Pet system logic
│   ├── DailyRewardsManager.lua  -- Daily login rewards
│   ├── ShopManager.lua          -- Robux & coin shop
│   └── LeaderboardManager.lua   -- Global leaderboard
├── ReplicatedStorage/
│   ├── Modules/
│   │   ├── SpellModule.lua      -- Spell definitions & logic
│   │   ├── EnemyModule.lua      -- Enemy behaviors
│   │   ├── PuzzleModule.lua     -- Puzzle mechanics
│   │   └── LevelModule.lua      -- Level configuration data
│   └── Events/                  -- RemoteEvents & RemoteFunctions
├── StarterPlayer/
│   └── StarterPlayerScripts/
│       ├── SpellController.lua  -- Client-side spell casting
│       ├── UIController.lua     -- HUD, menus, dialogs
│       └── CameraController.lua -- Camera behavior
├── StarterGui/
│   ├── HUD.lua                  -- Health, coins, spells bar
│   ├── ShopUI.lua               -- Shop interface
│   ├── PetUI.lua                -- Pet inventory
│   └── DailyRewardUI.lua        -- Daily reward popup
└── Workspace/
    ├── Lobby/                   -- Generated lobby area
    ├── Level1/                  -- Generated candy forest
    ├── Level2/                  -- Generated chocolate river
    ├── Level3/                  -- Generated jelly cave
    ├── Level4/                  -- Generated cloud world
    └── Level5/                  -- Generated balloon palace
```

**Place Structure:** Single Place — all levels exist under `Workspace/` but only the active level is visible (others are stored in `ServerStorage` and moved to `Workspace` on entry). This avoids teleport complexity while keeping memory manageable.

**Client-Server Model:**
- Server handles: data persistence, coin/pet validation, level completion, shop purchases, enemy state, puzzle validation
- Client handles: spell VFX, UI, camera, input, local animations
- Communication via RemoteEvents/RemoteFunctions

**RemoteEvents (Client→Server):**
| Event Name | Payload | Purpose |
|------------|---------|---------|
| `CollectCoin` | `{coinId: string}` | Player touched a coin |
| `CastSpell` | `{spellId: string, targetPos: Vector3}` | Player casts a spell |
| `InteractEnemy` | `{enemyId: string, action: string}` | Offer candy / dance / throw |
| `ActivateSwitch` | `{switchId: string}` | Press a puzzle switch |
| `SubmitPuzzle` | `{puzzleId: string, answer: table}` | Submit puzzle answer |
| `PurchaseItem` | `{itemId: string, currency: "coins"\|"robux"}` | Buy from shop |
| `EquipPet` | `{petId: string}` | Equip a pet |
| `EquipCosmetic` | `{slot: string, itemId: string}` | Change cosmetic |
| `ClaimDailyReward` | `{}` | Claim today's reward |
| `PlaceCheckpoint` | `{position: Vector3}` | Place Memory Balloon |

**RemoteEvents (Server→Client):**
| Event Name | Payload | Purpose |
|------------|---------|---------|
| `UpdateCoins` | `{total: number}` | Sync coin balance |
| `SpellUnlocked` | `{spellId: string}` | New spell available |
| `EnemyDefeated` | `{enemyId: string}` | Enemy removed |
| `PuzzleResult` | `{puzzleId: string, correct: boolean}` | Puzzle feedback |
| `LevelComplete` | `{levelId: number, rewards: table}` | Level finished |
| `ShowDailyReward` | `{day: number, reward: table}` | Daily reward popup |
| `CoopSwitchUpdate` | `{switchId: string, playerId: number}` | Switch pressed by partner |

**RemoteFunctions (Client→Server):**
| Function Name | Returns | Purpose |
|---------------|---------|---------|
| `GetPlayerData` | `PlayerData` | Load full save state |
| `GetLeaderboard` | `{entries: table}` | Leaderboard data |

### DataStore Schema

```lua
PlayerData = {
    coinsBalance = 0,              -- number
    unlockedLevel = 1,             -- 1-5
    completedLevels = {},          -- { [levelId] = { completionTime = number, goldBalloon = boolean } }
    collectedPets = {},            -- { [petId] = true }
    equippedPet = nil,             -- string | nil
    purchasedItems = {},           -- { [itemId] = true }
    equippedCosmetics = {          -- { robe = "default", hat = "default", wand = "default" }
        robe = "default",
        hat = "default",
        wand = "default"
    },
    dailyReward = {
        lastClaimDate = "",        -- "YYYY-MM-DD"
        currentStreak = 0          -- 0-7
    },
    goldenBalloonKeys = 0,         -- 0-3 (hidden collectible keys)
    spellsUnlocked = { "magic_shield" }, -- list of spell IDs
    totalPlayTime = 0              -- seconds
}
```

**DataStore Error Handling:** All DataStore calls wrapped in `pcall`. On failure: retry up to 3 times with exponential backoff (1s, 2s, 4s). If all retries fail: warn player "Save failed, will retry" and queue for next save cycle (every 60 seconds). Auto-save triggers: level complete, purchase, disconnect.

## Character: Arthur

- **Name:** Arthur (ארתור)
- **Age:** 127 years old (ancient wizard)
- **Appearance:** Purple sparkly robe, candy-shaped magic wand
- **Customization:** Full customization (robe color, hat style, wand type, accessories)

### Spell System

Spells are unlocked progressively. Tutorial in Level 1 teaches Magic Shield and Colorful Burst.

| Spell | Unlocked | Type | Cooldown | Description |
|-------|----------|------|----------|-------------|
| Magic Shield (מגן קסום) | Default (tutorial in L1) | Defense | 8s | 3-second bubble shield, blocks enemy effects |
| Colorful Burst (פיצוץ צבעוני) | Level 1 reward | Offense/Light | 5s | Colorful light wave, pushes ghosts, opens doors, **also functions as a light source** |
| Invisibility (היעלמות) | Level 2 reward | Stealth | 12s | 4-second invisibility, enemies lose track |
| Candy Light (אור הממתקים) | Level 3 reward | Utility | 3s | Persistent light aura for dark areas (toggle on/off) |
| Cloud Wings (כנפי ענן) | Level 4 reward | Movement | 15s | 5-second hover/glide ability |
| Party Explosion (פיצוץ המסיבה) | Level 5 (boss fight) | Ultimate | 30s | Massive AOE light + push, used in final boss |

**Spell Casting Input:**
- **PC:** Keys 1-6 to select spell, left-click to cast at cursor position
- **Mobile:** Spell bar at bottom of screen with touch buttons, tap button then tap target
- **Gamepad:** RB to cycle spells, RT to cast
- **No mana/energy system** — spells are unlimited but have cooldowns
- Casting shows a wand animation + colored particle effect matching the spell

## Levels

### Level 1: Candy Forest (יער הסוכריות המתגלגלות)
- **Theme:** Tutorial + core mechanics introduction
- **Environment:** Magical forest with giant candy trees, colorful paths, glowing marshmallow mushrooms, warm green lighting
- **Challenges:**
  - Color puzzle: Light 5 candies in order (red→orange→yellow→green→purple) to open magic gate
  - Wobbly candy bridges (platforming)
  - Collect 3 scatter keys (glowing key objects hidden around the forest — all 3 needed to unlock the exit gate)
- **Enemies:** Sugar Ghosts (white) — circle around and confuse. Defeated by offering their favorite candy
- **Rewards:** Golden Balloon #1, "Colorful Burst" spell, Candy Puppy pet (Common), 50 gold coins

### Level 2: Chocolate River (נהר השוקולד המבעבע)
- **Theme:** Platforming + pattern memory
- **Environment:** Bubbling chocolate river, broken bridges, floating marshmallow chunks, chocolate steam
- **Challenges:**
  - Jump on marshmallows (white=stable, pink=sinks!)
  - Mirror puzzle: Copy a candy pattern that flashes briefly
  - Collect 3 mini magic wands
- **Enemies:** Chocolate Ghosts (brown) — hide behind objects and jump-scare. Defeated by casting **Colorful Burst** (which emits light) at them while they're visible
- **Rewards:** Golden Balloon #2, Star Candy Wand (special item), Chocolate Fish pet (Uncommon), 75 gold coins

### Level 3: Jelly Cave (מערת הג'לי המנצנצת)
- **Theme:** Dark maze + clue reading
- **Environment:** Dark cave with glowing colorful jelly, bouncy floor, sparkling crystals, candy lanterns
- **Challenges:**
  - Jelly maze: Wrong step = fall!
  - Read wall clues (candy drawings) to find correct path
  - Puzzle room: Arrange magic stones in correct order
- **Enemies:** Jelly Ghosts (colorful) — bounce and block paths. Defeated by **Simon-Says sequence**: ghost shows 3-4 colored jumps, player repeats by stepping on matching colored tiles nearby
- **Rewards:** Golden Balloon #3, "Candy Light" spell, Jelly Bat pet (Rare), 100 gold coins

### Level 4: Cloud World (עולם העננים הקסומים)
- **Theme:** High platforms + co-op + mini-games
- **Environment:** Pink-orange skies, giant soft clouds, rainbows, sugar stars, floating cloud palaces
- **Challenges:**
  - Jump between moving clouds
  - Mini-game: Rainbow race
  - Co-op puzzle: 2 players press switches simultaneously
- **Enemies:** Wind Ghosts (transparent) — push players off clouds. Defeated by element control + befriending
- **Rewards:** Golden Balloon #4, "Cloud Wings" spell, Sugar Phoenix pet (Epic), 150 gold coins

### Level 5: Balloon Palace (ארמון הבלונים - הקרב הסופי)
- **Theme:** Final boss + all mechanics combined
- **Environment:** Giant balloon-and-candy palace, mysterious rooms, colorful towers, enchanted garden with chocolate fountain
- **Challenges:**
  - Complex puzzle rooms (combining all puzzle types from previous levels)
  - Final boss: "Ghost King" (מלך רוחות הרפאים)
  - Use all learned spells
  - Light the magical party torch!
- **Boss Fight (3 phases):**
  1. **Puzzle phase:** Ghost King asks 3 riddles (multiple choice) — correct answers weaken his shield
  2. **Simon-Says phase:** Ghost King performs a sequence of 5 colored spell bursts, player must repeat the color sequence by casting Colorful Burst at matching colored crystals around the arena
  3. **Friendship phase:** Ghost King is sad and lonely — player offers the correct candy from a set of 3 choices (clue given in riddle phase) → he joins the party!
- **Rewards:** Golden Balloon #5, "Party Explosion" ultimate spell, Candy Dragon pet (Legendary!), 300 gold coins, "Party Savior" title

## Game Systems

### 1. Coin System
- **Gold coins** scattered throughout levels (collectible orbs)
- Enemies drop coins when defeated
- Used in shop to buy cosmetics and consumables
- Saved per player via DataStore

### 2. Pet System
- **5 rarity tiers:** Common → Uncommon → Rare → Epic → Legendary
- One pet per level as a reward
- Pets follow the player and provide passive bonuses:
  - Common (Candy Puppy): +5% coin collection radius
  - Uncommon (Chocolate Fish): +10% movement speed in water areas
  - Rare (Jelly Bat): See clues more easily in dark areas
  - Epic (Sugar Phoenix): Slow fall from heights
  - Legendary (Candy Dragon): +15% all stats
- Pet display area in lobby
- Equip one active pet at a time

### 3. Daily Rewards
- Login streak system (7-day cycle, repeating)
- Day 1: 25 coins, Day 2: 50 coins, Day 3: Consumable item, Day 4: 100 coins, Day 5: Random pet egg, Day 6: 200 coins, Day 7: Exclusive cosmetic
- Streak resets if player misses a day

### 4. Shop (Robux + Coins)
**Robux items (real money via MarketplaceService):**
- Game Passes (one-time purchase, validated server-side via `MarketplaceService:UserOwnsGamePassAsync`):
  - Speed Boost (49 Robux) — permanent +15% walk speed
  - Double Coins (99 Robux) — permanent 2x coin collection
- Developer Products (repeatable purchase, server-side receipt validation via `MarketplaceService.ProcessReceipt`):
  - Coin Pack 500 (49 Robux)
  - Coin Pack 1500 (99 Robux)
- Exclusive character skins (wizard robes, hats) — Game Passes at 25-75 Robux each
- Pet accessories — Developer Products at 25-50 Robux each

**Coin items (in-game currency):**
- Consumables (Speed candy, Shield candy)
- Basic cosmetics
- Respawn checkpoints (Balloon of Memory)

### 5. Leaderboard
- Global leaderboard showing:
  - Fastest level completion times
  - Total coins collected
  - Total golden balloons found
- Displayed in lobby on a physical board
- **Implementation:** Uses `OrderedDataStore` (separate from player save DataStore) for sorted ranking

### 6. Save System (DataStore)
Saved per player:
- Current level unlocked
- Coins balance
- Collected pets
- Purchased items
- Completed levels + completion times
- Daily reward streak
- Equipped cosmetics

### 7. Multiplayer (Co-op)
- Players can join the same server
- All levels playable solo or co-op
- Level 4 has a co-op specific puzzle (2 switches)
- Progress is saved individually (each player's save is independent)
- Coin collection is per-player (no stealing)

## Special Items

| Item | Location | Effect |
|------|----------|--------|
| Star Candy Wand (שרביט סוכריית הכוכב) | Level 2 | Cosmetic upgrade for wand — makes Colorful Burst spell visually bigger and sparkler. No gameplay stat change. |
| Golden Balloon Key (מפתח הבלון הזהב) | 3 hidden across levels (L1, L3, L5) | Opens secret bonus rooms with extra coins and exclusive cosmetics. **Distinct from Golden Balloons** — keys are hidden collectibles, balloons are level completion rewards. |
| Power Candy (ממתק הכוח) | Random spawn | 10-second super speed |
| Memory Balloon (בלון הזיכרון) | Shop (coins) | Checkpoint: respawn here instead of level start |

## Enemy Behavior Specification

| Enemy Type | Movement | Detection Range | On Player Contact | Defeat Mechanic | Drops |
|------------|----------|----------------|-------------------|-----------------|-------|
| Sugar Ghost (L1) | Circular patrol (radius 15 studs, speed 8) | 20 studs | Pushes player back 10 studs (no damage) | Player approaches with matching candy item equipped → ghost eats it and vanishes happily | 5-10 coins |
| Chocolate Ghost (L2) | Stationary, hidden behind objects | 15 studs (then jump out) | Stuns player 2 seconds (screen shake + slow) | Cast Colorful Burst while ghost is visible (3-second window after jump-scare) | 10-15 coins |
| Jelly Ghost (L3) | Bouncing between platforms (bounce height 8 studs) | Always active in zone | Blocks path, bounces player off platform | Complete Simon-Says color sequence (3-4 steps) on nearby color tiles | 15-20 coins |
| Wind Ghost (L4) | Swooping patterns between clouds | 25 studs | Strong push toward edge (can fall off cloud) | Cast spell at them 3 times OR approach slowly with Invisibility active to befriend | 20-25 coins |
| Ghost King (L5) | Boss arena, scripted phases | Arena-wide | Phase-dependent attacks | 3-phase boss fight (see Level 5 section) | 100 coins + Legendary pet |

**Enemy general rules:**
- Enemies respawn 30 seconds after defeat (except Ghost King)
- No HP/damage system — enemies are obstacle-based, not combat-based
- Enemies have floating name labels and expression animations (happy when defeated, not angry)
- Kid-friendly: enemies are "mischievous" not "evil"

## Checkpoint & Respawn System

- **Auto-checkpoints:** Each level has 2-3 invisible checkpoint zones. Passing through one saves your respawn point for that session.
- **Memory Balloon (purchasable):** Player can place a manual checkpoint anywhere. One active at a time. Persists until level is completed or player leaves.
- **On fall/fail:** Player respawns at last checkpoint with a gentle "poof" animation. No coin loss. No penalty.
- **Co-op respawn:** Dead player becomes a ghost spectator for 5 seconds, then auto-respawns at last checkpoint. Other player continues normally.
- **Level restart:** Player can choose to restart entire level from pause menu.

## Co-op Details

- **Levels 1-3:** Co-op is "shared world" — both players run through the same level independently. They can help each other informally but no mechanics require co-op.
- **Level 4:** Has one mandatory co-op puzzle (2 switches pressed within 3 seconds of each other). Solo fallback: an NPC helper presses the second switch after 10 seconds if playing alone.
- **Level 5:** Boss fight works identically solo or co-op. In co-op, both players participate in Simon-Says phase.
- **If a co-op partner disconnects:** Remaining player continues solo. No progress is lost.

## Platform & Mobile Support

- **Mobile players** (large portion of target audience 7-13) get touch-optimized UI:
  - Virtual joystick for movement
  - Jump button (right side)
  - Spell bar at bottom with large touch targets (min 48px)
  - Auto-camera (no manual camera needed)
- **PC:** WASD + mouse, keyboard shortcuts for spells
- **Console/Gamepad:** Standard Roblox gamepad controls + custom spell bindings
- All puzzle interactions work via proximity prompt (press E / tap button) — no precision clicking needed

## Roblox Publishing Settings

- **Maturity Rating:** Minimal (suitable for all ages)
- **Max Players:** 8 per server
- **Genre:** Adventure
- **Devices:** Phone, Tablet, Computer
- **Game Passes:** Speed Boost (49 Robux), Double Coins (99 Robux)
- **Developer Products:** Coin Pack 500 (49 Robux), Coin Pack 1500 (99 Robux)
- **Thumbnail/Icon:** Colorful candy world with Arthur character front and center

## World Building (Programmatic)

All world geometry is generated via Lua scripts at game startup (or when a level is loaded from ServerStorage to Workspace).

**Level Dimensions (approximate):**
- Lobby: 200x200 studs
- Each level: ~400x400 studs (linear path winding through the space, total path length ~800-1200 studs)
- Player character height: ~5 studs (standard Roblox R15)
- Platform gaps: 8-16 studs (comfortable jump range)

Each level has a generation script that creates:

1. **Terrain:** BaseParts with appropriate materials (Neon for candy glow, SmoothPlastic for candy surfaces, Foil for chocolate)
2. **Decorations:** Trees (cylinder trunk + sphere top), mushrooms, candy canes, crystals
3. **Interactive objects:** Buttons, switches, doors, collectibles
4. **Lighting:** Per-level atmosphere (ColorCorrection, Bloom, Fog)
5. **Particles:** Sparkle effects, candy rain, magical auras

**Color palette per level:**
- Level 1: Greens, warm yellows, candy reds
- Level 2: Browns, creams, warm pinks
- Level 3: Deep purples, neon blues/pinks/greens
- Level 4: Sky blues, soft pinks, cloud whites
- Level 5: Royal purples, golds, rainbow accents

## Verification Plan

1. **Install Roblox Studio** on the user's machine
2. **Create project** and import all scripts
3. **Test each level individually:**
   - Walk through, verify all puzzles work
   - Test enemy interactions
   - Verify coin collection
   - Test checkpoint/respawn
4. **Test global systems:**
   - DataStore save/load (rejoin test)
   - Daily rewards popup
   - Shop purchase flow
   - Leaderboard updates
5. **Test multiplayer:**
   - Two players in same server
   - Co-op puzzle in Level 4
   - Independent progress saving
6. **Publish to Roblox:**
   - Set game name, description, icon
   - Configure game settings (max players, genre)
   - Publish and verify it appears in search
