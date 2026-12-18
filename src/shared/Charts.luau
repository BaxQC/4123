--!strict

local GameConfig = require(script.Parent.Config.GameConfig)
local Maps = require(script.Parent.Config.Maps)

export type Note = {
	Time: number,
	StartX: number,
	StartY: number,
	X: number,
	Y: number,
	Index: number,
}

export type Chart = {
	MapId: string,
	Difficulty: string,
	Stars: number,
	Duration: number,
	ApproachTime: number,
	Notes: { Note },
}

export type Stats = {
	Stars: number,
	NoteCount: number,
	Duration: number,
	LastNoteTime: number,
}

local Charts = {}

local difficultyMultipliers: { [string]: number } = {
	Easy = 0.72,
	Medium = 1,
	Hard = 1.35,
}

function Charts.DifficultyStars(baseStars: number, difficulty: string): number
	local multiplier = difficultyMultipliers[difficulty] or 1
	return math.floor(baseStars * multiplier * 100 + 0.5) / 100
end

function Charts.IsValidDifficulty(difficulty: string): boolean
	return difficultyMultipliers[difficulty] ~= nil
end

function Charts.NotePosition(note: Note, time: number, approachTime: number): (number, number, number, number)
	local progress = math.clamp((time - (note.Time - approachTime)) / approachTime, 0, 1)
	local x = note.StartX + (note.X - note.StartX) * progress
	local y = note.StartY + (note.Y - note.StartY) * progress
	return x, y, 0.2 + 0.8 * progress, progress
end

local function nextRandom(state: number): (number, number)
	state = (state * 1664525 + 1013904223) % 4294967296
	return state / 4294967296, state
end

function Charts.Build(map: Maps.MapInfo, difficulty: string): Chart
	local stars = Charts.DifficultyStars(map.Stars, difficulty)
	local bpm = math.clamp(map.Bpm, 80, 220)
	local beat = 60 / bpm
	local leadIn = GameConfig.LeadIn
	local endTime = math.max(leadIn + 8, map.Duration - 2.2)

	local state = (map.Seed * 7919 + math.floor(stars * 1000) * 31 + 17) % 4294967296
	local notes: { Note } = {}
	local time = leadIn
	local noteIndex = 0
	local previousX = 0.5
	local previousY = 0.5

	while time < endTime do
		local rhythmRoll: number
		rhythmRoll, state = nextRandom(state)
		local gapInBeats = 0.5
		if difficulty == "Easy" then
			gapInBeats = if rhythmRoll < 0.38 then 0.5 else 1
		elseif difficulty == "Medium" then
			gapInBeats = if rhythmRoll < 0.8 then 0.5 else 1
		elseif rhythmRoll < 0.45 then
			gapInBeats = 0.25
		elseif rhythmRoll < 0.9 then
			gapInBeats = 0.5
		else
			gapInBeats = 1
		end

		local restRoll: number
		restRoll, state = nextRandom(state)
		local restChance = if difficulty == "Easy" then 0.12 elseif difficulty == "Medium" then 0.06 else 0.035
		if restRoll < restChance then
			time += gapInBeats * beat
			continue
		end

		local x: number
		local y: number
		local distanceFromPrevious = 0
		local attempts = 0
		repeat
			local xRoll: number
			local yRoll: number
			xRoll, state = nextRandom(state)
			yRoll, state = nextRandom(state)
			x = 0.26 + xRoll * 0.48
			y = 0.4 + yRoll * 0.2
			distanceFromPrevious = (x - previousX) ^ 2 + (y - previousY) ^ 2
			attempts += 1
		until distanceFromPrevious >= 0.05 or attempts >= 8
		noteIndex += 1
		table.insert(notes, {
			Time = time,
			StartX = previousX,
			StartY = previousY,
			X = x,
			Y = y,
			Index = noteIndex,
		})
		previousX = x
		previousY = y
		time += gapInBeats * beat
	end

	return {
		MapId = map.Id,
		Difficulty = difficulty,
		Stars = stars,
		Duration = map.Duration,
		ApproachTime = GameConfig.ApproachTime,
		Notes = notes,
	}
end

local statsCache: { [string]: Stats } = {}

function Charts.Stats(map: Maps.MapInfo, difficulty: string): Stats
	local key = map.Id .. ":" .. difficulty
	local cached = statsCache[key]
	if cached then
		return cached
	end
	local chart = Charts.Build(map, difficulty)
	local lastNote = chart.Notes[#chart.Notes]
	local stats: Stats = {
		Stars = chart.Stars,
		NoteCount = #chart.Notes,
		Duration = map.Duration,
		LastNoteTime = if lastNote then lastNote.Time else 0,
	}
	statsCache[key] = stats
	return stats
end

return Charts
