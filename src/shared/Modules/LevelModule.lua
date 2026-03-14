--[[
	LevelModule
	Arthur and the Magical World

	Defines all level configurations including spawn positions,
	portal colors, and rewards for each world.
]]

local LevelModule = {}

-- Type definition for a level configuration
export type LevelConfig = {
	id: number,
	name: string,
	unlockLevel: number,
	spawnPos: Vector3,
	portalColor: Color3,
	rewardSpell: string,
	rewardPet: string,
	rewardCoins: number,
	description: string,
}

-- All level definitions in order
local LEVELS: { LevelConfig } = {
	{
		id = 1,
		name = "Candy Forest",
		unlockLevel = 1,
		spawnPos = Vector3.new(0, 5, 0),
		portalColor = Color3.fromRGB(34, 197, 94),  -- Green
		rewardSpell = "colorful_burst",
		rewardPet = "candy_puppy",
		rewardCoins = 50,
		description = "A magical forest made entirely of candy and sweets. Watch out for sugar ghosts hiding behind the lollipop trees!",
	},
	{
		id = 2,
		name = "Chocolate River",
		unlockLevel = 2,
		spawnPos = Vector3.new(200, 5, 0),
		portalColor = Color3.fromRGB(139, 90, 43),  -- Brown
		rewardSpell = "invisibility",
		rewardPet = "chocolate_fish",
		rewardCoins = 75,
		description = "Navigate rivers of flowing chocolate and cross bridges made of wafer cookies. Beware of chocolate ghosts lurking beneath the surface!",
	},
	{
		id = 3,
		name = "Jelly Cave",
		unlockLevel = 3,
		spawnPos = Vector3.new(400, 5, 0),
		portalColor = Color3.fromRGB(168, 85, 247),  -- Purple
		rewardSpell = "candy_light",
		rewardPet = "jelly_bat",
		rewardCoins = 100,
		description = "Explore deep caves with walls of bouncing jelly. Use your Candy Light to find hidden paths in the darkness!",
	},
	{
		id = 4,
		name = "Cloud World",
		unlockLevel = 4,
		spawnPos = Vector3.new(600, 100, 0),
		portalColor = Color3.fromRGB(59, 130, 246),  -- Blue
		rewardSpell = "cloud_wings",
		rewardPet = "sugar_phoenix",
		rewardCoins = 150,
		description = "Soar through a world of fluffy clouds and cotton candy platforms. Master your Cloud Wings to reach the highest peaks!",
	},
	{
		id = 5,
		name = "Balloon Palace",
		unlockLevel = 5,
		spawnPos = Vector3.new(800, 50, 0),
		portalColor = Color3.fromRGB(236, 72, 153),  -- Pink
		rewardSpell = "party_explosion",
		rewardPet = "candy_dragon",
		rewardCoins = 300,
		description = "The grand finale! A magnificent palace held aloft by giant balloons. Defeat the Ghost King to save the Magical World!",
	},
}

-- Lookup table: level id -> index in LEVELS array
local LEVEL_INDEX: { [number]: number } = {}
for i, level in ipairs(LEVELS) do
	LEVEL_INDEX[level.id] = i
end

--[[
	Returns the level configuration for a given level ID.

	@param levelId number -- The level ID (1-5)
	@return LevelConfig? -- The level config, or nil if not found
]]
function LevelModule.getLevel(levelId: number): LevelConfig?
	local index = LEVEL_INDEX[levelId]
	if index then
		return LEVELS[index]
	end
	return nil
end

--[[
	Returns all level configurations as an ordered array.

	@return { LevelConfig }
]]
function LevelModule.getAllLevels(): { LevelConfig }
	return LEVELS
end

--[[
	Returns the total number of levels.

	@return number
]]
function LevelModule.getLevelCount(): number
	return #LEVELS
end

--[[
	Checks whether a player has reached the required level
	to unlock a specific world.

	@param levelId number -- The level ID to check
	@param playerLevel number -- The player's current level
	@return boolean -- Whether the level is unlocked
]]
function LevelModule.isLevelUnlocked(levelId: number, playerLevel: number): boolean
	local level = LevelModule.getLevel(levelId)
	if not level then
		return false
	end
	return playerLevel >= level.unlockLevel
end

--[[
	Returns the next level after the given level ID.

	@param currentLevelId number -- The current level ID
	@return LevelConfig? -- The next level config, or nil if at the last level
]]
function LevelModule.getNextLevel(currentLevelId: number): LevelConfig?
	local index = LEVEL_INDEX[currentLevelId]
	if index and index < #LEVELS then
		return LEVELS[index + 1]
	end
	return nil
end

return LevelModule
