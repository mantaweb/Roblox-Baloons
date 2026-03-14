--[[
	SpellModule
	Arthur and the Magical World

	Defines all spell configurations and provides utility functions
	for spell lookup and unlock checking.
]]

local SpellModule = {}

-- Type definition for a spell configuration
export type SpellConfig = {
	id: string,
	name: string,
	type: string,
	cooldown: number,
	duration: number | string,
	description: string,
	slot: number,
	color: Color3,
	unlockLevel: string,
}

-- All spell definitions
local SPELLS: { [string]: SpellConfig } = {
	magic_shield = {
		id = "magic_shield",
		name = "Magic Shield",
		type = "Defense",
		cooldown = 8,
		duration = 3,
		description = "Creates a protective bubble around you that blocks enemy attacks and pushes them away.",
		slot = 1,
		color = Color3.fromRGB(70, 130, 230),  -- Blue
		unlockLevel = "Default",
	},

	colorful_burst = {
		id = "colorful_burst",
		name = "Colorful Burst",
		type = "Offense/Light",
		cooldown = 5,
		duration = 0.5,
		description = "Fires a burst of colorful energy that damages enemies and lights up dark areas.",
		slot = 2,
		color = Color3.fromRGB(255, 105, 180),  -- Pink
		unlockLevel = "Level 1",
	},

	invisibility = {
		id = "invisibility",
		name = "Invisibility",
		type = "Stealth",
		cooldown = 12,
		duration = 4,
		description = "Turns you invisible for a short time, letting you sneak past enemies undetected.",
		slot = 3,
		color = Color3.fromRGB(135, 206, 250),  -- Light blue
		unlockLevel = "Level 2",
	},

	candy_light = {
		id = "candy_light",
		name = "Candy Light",
		type = "Utility",
		cooldown = 3,
		duration = "toggle",
		description = "Toggles a glowing candy lantern that illuminates dark caves and reveals hidden paths.",
		slot = 4,
		color = Color3.fromRGB(255, 215, 0),  -- Yellow
		unlockLevel = "Level 3",
	},

	cloud_wings = {
		id = "cloud_wings",
		name = "Cloud Wings",
		type = "Movement",
		cooldown = 15,
		duration = 5,
		description = "Sprouts fluffy cloud wings that let you glide through the air and reach high places.",
		slot = 5,
		color = Color3.fromRGB(135, 206, 235),  -- Sky blue
		unlockLevel = "Level 4",
	},

	party_explosion = {
		id = "party_explosion",
		name = "Party Explosion",
		type = "Ultimate",
		cooldown = 30,
		duration = 2,
		description = "Unleashes a massive explosion of confetti and magic that defeats all nearby enemies.",
		slot = 6,
		color = Color3.fromRGB(255, 215, 0),  -- Gold
		unlockLevel = "Level 5",
	},
}

-- Lookup table: slot number -> spell id (for quick access)
local SLOT_TO_SPELL: { [number]: string } = {}
for spellId, config in pairs(SPELLS) do
	SLOT_TO_SPELL[config.slot] = spellId
end

--[[
	Returns the spell configuration for a given slot number (1-6).

	@param slot number -- The slot number to look up
	@return SpellConfig? -- The spell config, or nil if no spell in that slot
]]
function SpellModule.getSpellBySlot(slot: number): SpellConfig?
	local spellId = SLOT_TO_SPELL[slot]
	if spellId then
		return SPELLS[spellId]
	end
	return nil
end

--[[
	Returns the spell configuration for a given spell ID.

	@param spellId string -- The spell ID to look up
	@return SpellConfig? -- The spell config, or nil if not found
]]
function SpellModule.getSpell(spellId: string): SpellConfig?
	return SPELLS[spellId]
end

--[[
	Checks whether a spell is unlocked for the player.
	The magic_shield (default spell) is always unlocked.

	@param spellId string -- The spell ID to check
	@param unlockedSpells {string} -- Table of unlocked spell IDs
	@return boolean -- Whether the spell is unlocked
]]
function SpellModule.isSpellUnlocked(spellId: string, unlockedSpells: { string }): boolean
	-- Default spell is always unlocked
	if spellId == "magic_shield" then
		return true
	end

	-- Check if spell exists
	if not SPELLS[spellId] then
		return false
	end

	-- Search unlocked spells list
	for _, unlockedId in ipairs(unlockedSpells) do
		if unlockedId == spellId then
			return true
		end
	end

	return false
end

--[[
	Returns a shallow copy of all spell configurations.

	@return { [string]: SpellConfig }
]]
function SpellModule.getAllSpells(): { [string]: SpellConfig }
	local copy = {}
	for id, config in pairs(SPELLS) do
		copy[id] = config
	end
	return copy
end

--[[
	Returns the total number of spells.

	@return number
]]
function SpellModule.getSpellCount(): number
	local count = 0
	for _ in pairs(SPELLS) do
		count += 1
	end
	return count
end

return SpellModule
