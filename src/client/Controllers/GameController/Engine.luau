--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Charts = require(ReplicatedStorage.Charts)
local GameConfig = require(ReplicatedStorage.Config.GameConfig)
local Score = require(ReplicatedStorage.Utils.Score)
local Types = require(script.Parent.Types)

export type NoteState = {
	Time: number,
	StartX: number,
	StartY: number,
	X: number,
	Y: number,
	Index: number,
	State: string,
	Judgment: string?,
}

export type Event = {
	Type: string,
	Index: number,
	Judgment: string,
	Time: number,
	ScoreDelta: number,
}

export type Engine = {
	Notes: { NoteState },
	ApproachTime: number,
	NoteScale: number,
	Score: number,
	Combo: number,
	MaxCombo: number,
	Misses: number,
	NotesHit: number,
	Judged: number,
	AccuracySum: number,
	Pauses: number,
	Health: number,
	JudgeText: string,
	JudgeSerial: number,
	LastEvent: Event?,
}

local Engine = {}

function Engine.new(chart: Charts.Chart, noteScale: number): Engine
	local notes: { NoteState } = table.create(#chart.Notes)
	for index, note in chart.Notes do
		notes[index] = {
			Time = note.Time,
			StartX = note.StartX,
			StartY = note.StartY,
			X = note.X,
			Y = note.Y,
			Index = note.Index,
			State = "pending",
			Judgment = nil,
		}
	end
	return {
		Notes = notes,
		ApproachTime = chart.ApproachTime,
		NoteScale = noteScale,
		Score = 0,
		Combo = 0,
		MaxCombo = 0,
		Misses = 0,
		NotesHit = 0,
		Judged = 0,
		AccuracySum = 0,
		Pauses = 0,
		Health = 1,
		JudgeText = "",
		JudgeSerial = 0,
		LastEvent = nil,
	}
end

local function hit(engine: Engine, note: NoteState, index: number, time: number): Event
	local windows = GameConfig.HitWindows
	local delta = math.abs(note.Time - time)
	local judgment = "Good"
	if delta <= windows.Perfect then
		judgment = "Perfect"
	elseif delta <= windows.Great then
		judgment = "Great"
	end

	note.State = "hit"
	note.Judgment = judgment
	engine.Combo += 1
	if engine.Combo > engine.MaxCombo then
		engine.MaxCombo = engine.Combo
	end
	engine.NotesHit += 1
	engine.Judged += 1
	engine.AccuracySum += GameConfig.JudgmentWeights[judgment]
	local previousScore = engine.Score
	engine.Score += Score.NoteScore(judgment, engine.Combo)
	engine.Health = math.min(1, engine.Health + 0.015)
	engine.JudgeText = string.upper(judgment)
	engine.JudgeSerial += 1

	local event: Event = {
		Type = "hit",
		Index = index,
		Judgment = judgment,
		Time = time,
		ScoreDelta = engine.Score - previousScore,
	}
	engine.LastEvent = event
	return event
end

function Engine.Update(engine: Engine, time: number, cursorX: number, cursorY: number): { Event }
	local windows = GameConfig.HitWindows
	local events: { Event } = {}
	for index, note in engine.Notes do
		if note.State ~= "pending" then
			continue
		end
		if time >= note.Time - windows.Good and time <= note.Time + windows.Miss then
			local noteX, noteY, noteScale = Charts.NotePosition(note, time, engine.ApproachTime)
			local halfSize = GameConfig.NoteSize * engine.NoteScale * noteScale * 0.5
			if math.abs(cursorX - noteX) <= halfSize and math.abs(cursorY - noteY) <= halfSize then
				table.insert(events, hit(engine, note, index, time))
				continue
			end
		end
		if time > note.Time + windows.Miss then
			note.State = "missed"
			note.Judgment = "Miss"
			engine.Misses += 1
			engine.Combo = 0
			engine.Judged += 1
			engine.Health = math.max(0, engine.Health - 0.07)
			engine.JudgeText = "MISS"
			engine.JudgeSerial += 1
			local event: Event = {
				Type = "miss",
				Index = index,
				Judgment = "MISS",
				Time = time,
				ScoreDelta = 0,
			}
			table.insert(events, event)
			engine.LastEvent = event
		end
	end
	return events
end

function Engine.Accuracy(engine: Engine): number
	if engine.Judged <= 0 then
		return 0
	end
	return engine.AccuracySum / engine.Judged * 100
end

function Engine.Grade(engine: Engine): string
	if engine.Judged <= 0 then
		return "--"
	end
	return Score.GradeFor(Engine.Accuracy(engine), engine.Misses)
end

function Engine.Result(engine: Engine, mapId: string, difficulty: string): Types.Result
	local accuracy = Engine.Accuracy(engine)
	local grade = Score.GradeFor(accuracy, engine.Misses)
	return {
		MapId = mapId,
		Difficulty = difficulty,
		Score = engine.Score,
		Accuracy = accuracy,
		MaxCombo = engine.MaxCombo,
		Misses = engine.Misses,
		NotesHit = engine.NotesHit,
		TotalNotes = #engine.Notes,
		Grade = grade,
		FullCombo = engine.Misses == 0,
		Pauses = engine.Pauses,
	}
end

return Engine
