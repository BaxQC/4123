--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Charts = require(ReplicatedStorage.Charts)
local BorderSkins = require(ReplicatedStorage.Config.BorderSkins)
local ColorSets = require(ReplicatedStorage.Config.ColorSets)
local Maps = require(ReplicatedStorage.Config.Maps)
local Lifecycle = require(ReplicatedStorage.Lifecycle)
local Packets = require(ReplicatedStorage.Packets)
local Score = require(ReplicatedStorage.Utils.Score)

local RhythmService: Lifecycle.System = { Name = "RhythmService" }
local services: { [string]: any } = {}

local function finiteNumber(value: any): boolean
	return type(value) == "number" and value == value and math.abs(value) < math.huge
end

local function natural(value: any): boolean
	return finiteNumber(value) and value >= 0 and value % 1 == 0
end

local function submitScore(
	player: Player,
	mapId: string,
	difficulty: string,
	score: number,
	accuracy: number,
	maxCombo: number,
	misses: number,
	grade: string
): (boolean, boolean, number)
	if type(mapId) ~= "string" or #mapId == 0 or #mapId > 64 then
		return false, false, 0
	end
	local map = Maps.Get(mapId)
	if not map then
		return false, false, 0
	end
	if type(difficulty) ~= "string" or not Charts.IsValidDifficulty(difficulty) then
		return false, false, 0
	end
	if
		not finiteNumber(score)
		or score < 0
		or score % 1 ~= 0
		or not finiteNumber(accuracy)
		or accuracy < 0
		or accuracy > 100
		or not natural(maxCombo)
		or not natural(misses)
		or type(grade) ~= "string"
	then
		return false, false, 0
	end

	local stats = Charts.Stats(map, difficulty)
	local total = stats.NoteCount
	if total <= 0 or misses > total or maxCombo > total - misses then
		return false, false, 0
	end
	if score > Score.MaxScore(total) then
		return false, false, 0
	end
	local hitCount = total - misses
	local maxAccuracy = hitCount / total * 100
	if accuracy > maxAccuracy + 0.01 then
		return false, false, 0
	end
	if grade ~= Score.GradeFor(accuracy, misses) then
		return false, false, 0
	end

	local dataService = services.DataService
	local data = dataService:GetData(player)
	if not data then
		return false, false, 0
	end

	local key = mapId .. ":" .. difficulty
	local existing = data.BestScores[key]
	local isBest = existing == nil
		or score > existing.Score
		or (score == existing.Score and accuracy > existing.Accuracy)

	local rpGained = Score.RankPoints(stats.Stars, accuracy, grade)
	if not dataService:Set(player, { "RhythmPoints" }, data.RhythmPoints + rpGained) then
		return false, false, 0
	end

	if isBest then
		local best = {
			Score = math.floor(score),
			Accuracy = accuracy,
			MaxCombo = maxCombo,
			Misses = misses,
			Grade = grade,
			PlayedAt = os.time(),
		}
		dataService:Set(player, { "BestScores", key }, best)
	end

	if map.StoryIndex and map.StoryIndex > data.StoryProgress then
		dataService:Set(player, { "StoryProgress" }, map.StoryIndex)
	end

	dataService:RequestSave(player)
	return true, isBest, rpGained
end

local function saveSettings(
	player: Player,
	colorSet: string,
	borderSkin: string,
	backgroundChevron: boolean,
	backgroundTunnel: boolean,
	backgroundRays: boolean,
	noteScale: number,
	volume: number,
	hitSound: boolean,
	tutorialSeen: boolean
): boolean
	if type(colorSet) ~= "string" or not ColorSets.IsValid(colorSet) then
		return false
	end
	if type(borderSkin) ~= "string" or not BorderSkins.IsValid(borderSkin) then
		return false
	end
	if
		type(backgroundChevron) ~= "boolean"
		or type(backgroundTunnel) ~= "boolean"
		or type(backgroundRays) ~= "boolean"
		or type(hitSound) ~= "boolean"
		or type(tutorialSeen) ~= "boolean"
	then
		return false
	end
	if not finiteNumber(noteScale) or noteScale < 0.7 or noteScale > 1.3 then
		return false
	end
	if not finiteNumber(volume) or volume < 0 or volume > 1 then
		return false
	end

	local dataService = services.DataService
	local data = dataService:GetData(player)
	if not data then
		return false
	end

	dataService:Set(player, { "Settings", "ColorSet" }, colorSet)
	dataService:Set(player, { "Settings", "BorderSkin" }, borderSkin)
	dataService:Set(player, { "Settings", "BackgroundChevron" }, backgroundChevron)
	dataService:Set(player, { "Settings", "BackgroundTunnel" }, backgroundTunnel)
	dataService:Set(player, { "Settings", "BackgroundRays" }, backgroundRays)
	dataService:Set(player, { "Settings", "NoteScale" }, noteScale)
	dataService:Set(player, { "Settings", "Volume" }, volume)
	dataService:Set(player, { "Settings", "HitSound" }, hitSound)
	dataService:Set(player, { "TutorialSeen" }, tutorialSeen)
	dataService:RequestSave(player)
	return true
end

function RhythmService.Init(_self: Lifecycle.System, registry: { [string]: any })
	services = registry
end

function RhythmService.Start(_self: Lifecycle.System)
	Packets.SubmitScore.OnServerInvoke = function(
		player: Player,
		mapId: string,
		difficulty: string,
		score: number,
		accuracy: number,
		maxCombo: number,
		misses: number,
		grade: string
	)
		return submitScore(player, mapId, difficulty, score, accuracy, maxCombo, misses, grade)
	end
	Packets.SaveSettings.OnServerInvoke = function(
		player: Player,
		colorSet: string,
		borderSkin: string,
		backgroundChevron: boolean,
		backgroundTunnel: boolean,
		backgroundRays: boolean,
		noteScale: number,
		volume: number,
		hitSound: boolean,
		tutorialSeen: boolean
	)
		return saveSettings(
			player,
			colorSet,
			borderSkin,
			backgroundChevron,
			backgroundTunnel,
			backgroundRays,
			noteScale,
			volume,
			hitSound,
			tutorialSeen
		)
	end
end

function RhythmService.Destroy(_self: Lifecycle.System)
	Packets.SubmitScore.OnServerInvoke = nil
	Packets.SaveSettings.OnServerInvoke = nil
end

return RhythmService
