--[[
	PuzzleModule
	Arthur and the Magical World

	Tracks puzzle state per player and provides validation
	functions for different puzzle types (color sequences,
	Simon Says, mirror patterns).
]]

local PuzzleModule = {}

-- Type definitions
export type PuzzleState = {
	completed: boolean,
	attempts: number,
	currentSequence: { number }?,
	startTime: number?,
}

-- Internal storage: userId -> { puzzleId -> PuzzleState }
local playerPuzzles: { [number]: { [string]: PuzzleState } } = {}

--[[
	Initializes puzzle tracking for a player.
	Should be called when a player joins the game.

	@param userId number -- The player's UserId
]]
function PuzzleModule.initPlayer(userId: number)
	if not playerPuzzles[userId] then
		playerPuzzles[userId] = {}
	end
end

--[[
	Cleans up puzzle data for a player.
	Should be called when a player leaves the game.

	@param userId number -- The player's UserId
]]
function PuzzleModule.cleanupPlayer(userId: number)
	playerPuzzles[userId] = nil
end

--[[
	Returns the state of a specific puzzle for a player.
	Creates a default state if none exists.

	@param userId number -- The player's UserId
	@param puzzleId string -- The puzzle identifier
	@return PuzzleState -- The current puzzle state
]]
function PuzzleModule.getState(userId: number, puzzleId: string): PuzzleState
	-- Ensure player is initialized
	if not playerPuzzles[userId] then
		PuzzleModule.initPlayer(userId)
	end

	-- Create default state if this puzzle hasn't been encountered
	if not playerPuzzles[userId][puzzleId] then
		playerPuzzles[userId][puzzleId] = {
			completed = false,
			attempts = 0,
			currentSequence = nil,
			startTime = nil,
		}
	end

	return playerPuzzles[userId][puzzleId]
end

--[[
	Sets the state of a specific puzzle for a player.

	@param userId number -- The player's UserId
	@param puzzleId string -- The puzzle identifier
	@param state PuzzleState -- The new puzzle state
]]
function PuzzleModule.setState(userId: number, puzzleId: string, state: PuzzleState)
	-- Ensure player is initialized
	if not playerPuzzles[userId] then
		PuzzleModule.initPlayer(userId)
	end

	playerPuzzles[userId][puzzleId] = state
end

--[[
	Validates a color sequence puzzle input.
	The expected correct sequence is {1, 2, 3, 4, 5}.

	The player builds up a sequence by pressing buttons one at a time.
	Each call appends the buttonIndex to the current sequence and checks
	whether it's still correct.

	@param currentSequence {number} -- The player's current sequence so far
	@param buttonIndex number -- The button the player just pressed
	@return boolean correct -- Whether the input so far is correct
	@return boolean complete -- Whether the full sequence is complete
]]
function PuzzleModule.validateColorSequence(
	currentSequence: { number },
	buttonIndex: number
): (boolean, boolean)
	-- The expected sequence is always 1, 2, 3, 4, 5
	local EXPECTED_SEQUENCE = { 1, 2, 3, 4, 5 }
	local SEQUENCE_LENGTH = #EXPECTED_SEQUENCE

	-- The next expected position is the length of current sequence + 1
	local nextPosition = #currentSequence + 1

	-- Check if we've already gone past the expected length
	if nextPosition > SEQUENCE_LENGTH then
		return false, false
	end

	-- Check if the button pressed matches the expected value at this position
	local correct = (buttonIndex == EXPECTED_SEQUENCE[nextPosition])

	if not correct then
		return false, false
	end

	-- Check if this completes the sequence
	local complete = (nextPosition == SEQUENCE_LENGTH)

	return true, complete
end

--[[
	Validates a Simon Says puzzle round.
	Compares the player's sequence against the expected sequence.

	@param expectedSequence {number} -- The sequence shown to the player
	@param playerSequence {number} -- The sequence the player entered
	@return boolean correct -- Whether the sequences match so far
	@return boolean complete -- Whether the full sequence is complete
]]
function PuzzleModule.validateSimonSays(
	expectedSequence: { number },
	playerSequence: { number }
): (boolean, boolean)
	-- Player can't have entered more than the expected length
	if #playerSequence > #expectedSequence then
		return false, false
	end

	-- Check each element the player has entered so far
	for i, playerInput in ipairs(playerSequence) do
		if playerInput ~= expectedSequence[i] then
			return false, false
		end
	end

	-- All entries match; check if the sequence is complete
	local complete = (#playerSequence == #expectedSequence)

	return true, complete
end

--[[
	Validates a mirror pattern puzzle.
	Checks whether the player's pattern matches the expected pattern exactly.

	A mirror pattern is a 2D grid (table of tables) where each cell has a value.
	The player must recreate the mirrored version of the pattern.

	@param expectedPattern {{number}} -- The expected mirrored pattern (2D grid)
	@param playerPattern {{number}} -- The player's submitted pattern (2D grid)
	@return boolean correct -- Whether the patterns match
]]
function PuzzleModule.validateMirrorPattern(
	expectedPattern: { { number } },
	playerPattern: { { number } }
): boolean
	-- Check row count matches
	if #expectedPattern ~= #playerPattern then
		return false
	end

	-- Check each row
	for row = 1, #expectedPattern do
		local expectedRow = expectedPattern[row]
		local playerRow = playerPattern[row]

		-- Check column count matches for this row
		if #expectedRow ~= #playerRow then
			return false
		end

		-- Check each cell
		for col = 1, #expectedRow do
			if expectedRow[col] ~= playerRow[col] then
				return false
			end
		end
	end

	return true
end

--[[
	Resets a specific puzzle for a player (allows re-attempt).

	@param userId number -- The player's UserId
	@param puzzleId string -- The puzzle identifier
]]
function PuzzleModule.resetPuzzle(userId: number, puzzleId: string)
	if playerPuzzles[userId] and playerPuzzles[userId][puzzleId] then
		playerPuzzles[userId][puzzleId] = {
			completed = false,
			attempts = playerPuzzles[userId][puzzleId].attempts,
			currentSequence = nil,
			startTime = nil,
		}
	end
end

return PuzzleModule
