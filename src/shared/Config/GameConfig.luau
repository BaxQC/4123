--!strict

local GameConfig = {
	Name = "Rhythm",
	Version = "1.0.0",
	LeadIn = 2.4,
	ApproachTime = 1.15,
	NoteSize = 0.125,
	CountdownTime = 1.5,
	BaseNoteScore = 1000,
	ComboBonusPerNote = 0.02,
	MaxComboMultiplier = 3,
	HitWindows = {
		Perfect = 0.045,
		Great = 0.085,
		Good = 0.125,
		Miss = 0.16,
	},
	JudgmentWeights = {
		Perfect = 1.0,
		Great = 0.8,
		Good = 0.5,
	},
	Grades = {
		{ Grade = "S", MinAccuracy = 95 },
		{ Grade = "A", MinAccuracy = 90 },
		{ Grade = "B", MinAccuracy = 80 },
		{ Grade = "C", MinAccuracy = 70 },
		{ Grade = "D", MinAccuracy = 60 },
		{ Grade = "F", MinAccuracy = 0 },
	},
}

return table.freeze(GameConfig)
