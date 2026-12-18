--!strict

export type Phase = "idle" | "loading" | "countdown" | "playing" | "paused" | "finished"

export type Snapshot = {
	Phase: Phase,
	SongTime: number,
	Duration: number,
	Combo: number,
	MaxCombo: number,
	Score: number,
	Accuracy: number,
	HasAccuracy: boolean,
	Misses: number,
	NotesHit: number,
	TotalNotes: number,
	Grade: string,
	Pauses: number,
	Health: number,
	Countdown: number,
	JudgeText: string,
	JudgeSerial: number,
	MapTitle: string,
	Difficulty: string,
	Progress: number,
}

export type Result = {
	MapId: string,
	Difficulty: string,
	Score: number,
	Accuracy: number,
	MaxCombo: number,
	Misses: number,
	NotesHit: number,
	TotalNotes: number,
	Grade: string,
	FullCombo: boolean,
	Pauses: number,
}

export type RunInfo = {
	MapId: string,
	Difficulty: string,
	Title: string,
	Artist: string,
	Duration: number,
	Stars: number,
	NoteCount: number,
}

return {}
