--!strict

local GameConfig = require(script.Parent.Parent.Config.GameConfig)

local Score = {}

function Score.NoteScore(judgment: string, combo: number): number
	local weights: { [string]: number } = GameConfig.JudgmentWeights
	local weight = weights[judgment] or 0
	local multiplier = math.min(1 + combo * GameConfig.ComboBonusPerNote, GameConfig.MaxComboMultiplier)
	return math.floor(GameConfig.BaseNoteScore * weight * multiplier + 0.5)
end

function Score.GradeFor(accuracy: number, misses: number): string
	if misses == 0 and accuracy >= 99.995 then
		return "SS"
	end
	for _, entry in GameConfig.Grades do
		if accuracy >= entry.MinAccuracy then
			return entry.Grade
		end
	end
	return "F"
end

function Score.MaxScore(noteCount: number): number
	local total = 0
	for index = 1, noteCount do
		local multiplier = math.min(1 + index * GameConfig.ComboBonusPerNote, GameConfig.MaxComboMultiplier)
		total += math.floor(GameConfig.BaseNoteScore * multiplier + 0.5)
	end
	return total
end

function Score.RankPoints(stars: number, accuracy: number, grade: string): number
	local base = stars * 12 * (math.clamp(accuracy, 0, 100) / 100) ^ 2
	if grade == "SS" then
		base *= 1.25
	elseif grade == "S" then
		base *= 1.1
	end
	return math.max(0, math.floor(base + 0.5))
end

return Score
