--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local GuiService = game:GetService("GuiService")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Charts = require(ReplicatedStorage.Charts)
local ColorSets = require(ReplicatedStorage.Config.ColorSets)
local GameConfig = require(ReplicatedStorage.Config.GameConfig)
local Maps = require(ReplicatedStorage.Config.Maps)
local Signal = require(ReplicatedStorage.Packages.Signal)
local Visuals = require(ReplicatedStorage.Utils.Visuals)
local SettingsUtil = require(script.Parent.Parent.Utils.SettingsUtil)
local Engine = require(script.Engine)
local Renderer = require(script.Renderer)
local Types = require(script.Types)

type Connection = { Disconnect: (self: any) -> () }

local GameController = {
	Name = "GameController",
	RunStarted = Signal.new() :: Signal.Signal<(Types.RunInfo)>,
	RunFinished = Signal.new() :: Signal.Signal<(Types.Result)>,
	PauseRequested = Signal.new() :: Signal.Signal<()>,
}

local registry: { [string]: any } = {}
local connections: { Connection } = {}
local hudGui: ScreenGui? = nil
local root: Frame? = nil
local playfield: Frame? = nil
local noteLayer: Frame? = nil
local cursor: Frame? = nil
local borderElements: Frame? = nil
local backgroundLayers: Frame? = nil
local leftPanel: Frame? = nil
local rightPanel: Frame? = nil
local bottomBarFill: Frame? = nil
local sound: Sound? = nil
local hitSound: Sound? = nil
local missSound: Sound? = nil
local missFilter: EqualizerSoundEffect? = nil
local missFilterTween: Tween? = nil
local missFilterToken = 0

local phase: Types.Phase = "idle"
local mapInfo: Maps.MapInfo? = nil
local difficulty = "Medium"
local chart: Charts.Chart? = nil
local engine: Engine.Engine? = nil
local renderer: Renderer.Renderer? = nil
local settings: SettingsUtil.Settings = SettingsUtil.Defaults
local palette: { Color3 } = {}
local useAudio = false
local songTime = 0
local fallbackTime = 0
local countdown = 0
local runToken = 0
local cursorX = 0.5
local cursorY = 0.5
local touchPos: Vector2? = nil
local pendingMapId: string? = nil
local pendingDifficulty: string? = nil
local hasQueuedRun = false
local lastResult: Types.Result? = nil

local snapshot: Types.Snapshot = {
	Phase = "idle",
	SongTime = 0,
	Duration = 0,
	Combo = 0,
	MaxCombo = 0,
	Score = 0,
	Accuracy = 0,
	HasAccuracy = false,
	Misses = 0,
	NotesHit = 0,
	TotalNotes = 0,
	Grade = "--",
	Pauses = 0,
	Health = 1,
	Countdown = 0,
	JudgeText = "",
	JudgeSerial = 0,
	MapTitle = "",
	Difficulty = "",
	Progress = 0,
}

local function findFrame(ancestor: Instance?, name: string): Frame?
	if not ancestor then
		return nil
	end
	local child = ancestor:FindFirstChild(name, true)
	if child and child:IsA("Frame") then
		return child
	end
	return nil
end

local function resolveHud(): boolean
	local gui = hudGui
	if not gui then
		return false
	end
	root = findFrame(gui, "Root")
	playfield = findFrame(gui, "Playfield")
	noteLayer = findFrame(gui, "NoteLayer")
	cursor = findFrame(gui, "Cursor")
	borderElements = findFrame(gui, "BorderElements")
	local layers = if playfield then playfield:FindFirstChild("BackgroundLayers") else nil
	backgroundLayers = if layers and layers:IsA("Frame") then layers else nil
	leftPanel = findFrame(gui, "LeftPanel")
	rightPanel = findFrame(gui, "RightPanel")
	bottomBarFill = findFrame(gui, "BottomBarFill")
	return root ~= nil and playfield ~= nil and noteLayer ~= nil and cursor ~= nil
end

local function applyTheme(colorSet: ColorSets.ColorSet, current: SettingsUtil.Settings)
	if root then
		root.BackgroundColor3 = colorSet.Background
	end
	if leftPanel then
		leftPanel.BackgroundColor3 = colorSet.Panel
	end
	if rightPanel then
		rightPanel.BackgroundColor3 = colorSet.Panel
	end
	if bottomBarFill then
		bottomBarFill.BackgroundColor3 = Color3.fromRGB(190, 190, 194)
	end
	if borderElements then
		Visuals.ApplyBorder(borderElements, current.BorderSkin, colorSet.Accent)
	end
	if backgroundLayers then
		Visuals.ApplyBackgrounds(
			backgroundLayers,
			current.BackgroundChevron,
			current.BackgroundTunnel,
			current.BackgroundRays,
			colorSet.Accent
		)
	end
	if cursor then
		cursor.BackgroundColor3 = Color3.fromRGB(190, 104, 232)
	end
end

local function updateSnapshot()
	local currentEngine = engine
	local currentMap = mapInfo
	if not currentEngine or not currentMap then
		snapshot.Phase = phase
		snapshot.SongTime = 0
		snapshot.Duration = 0
		snapshot.Combo = 0
		snapshot.MaxCombo = 0
		snapshot.Score = 0
		snapshot.Accuracy = 0
		snapshot.HasAccuracy = false
		snapshot.Misses = 0
		snapshot.NotesHit = 0
		snapshot.TotalNotes = 0
		snapshot.Grade = "--"
		snapshot.Pauses = 0
		snapshot.Health = 1
		snapshot.Countdown = 0
		snapshot.JudgeText = ""
		snapshot.MapTitle = ""
		snapshot.Difficulty = ""
		snapshot.Progress = 0
		return
	end
	snapshot.Phase = phase
	snapshot.SongTime = songTime
	snapshot.Duration = currentMap.Duration
	snapshot.Combo = currentEngine.Combo
	snapshot.MaxCombo = currentEngine.MaxCombo
	snapshot.Score = currentEngine.Score
	snapshot.Accuracy = Engine.Accuracy(currentEngine)
	snapshot.HasAccuracy = currentEngine.Judged > 0
	snapshot.Misses = currentEngine.Misses
	snapshot.NotesHit = currentEngine.NotesHit
	snapshot.TotalNotes = #currentEngine.Notes
	snapshot.Grade = Engine.Grade(currentEngine)
	snapshot.Pauses = currentEngine.Pauses
	snapshot.Health = currentEngine.Health
	snapshot.Countdown = countdown
	snapshot.JudgeText = currentEngine.JudgeText
	snapshot.JudgeSerial = currentEngine.JudgeSerial
	snapshot.MapTitle = currentMap.Title
	snapshot.Difficulty = difficulty
	snapshot.Progress = math.clamp(songTime / currentMap.Duration, 0, 1)
end

local function toNormalized(screenX: number, screenY: number): (number, number)
	local pf = playfield
	if not pf then
		return 0.5, 0.5
	end
	local inset = GuiService:GetGuiInset()
	local position = pf.AbsolutePosition
	local size = pf.AbsoluteSize
	local nx = if size.X > 0 then (screenX - inset.X - position.X) / size.X else 0.5
	local ny = if size.Y > 0 then (screenY - inset.Y - position.Y) / size.Y else 0.5
	return math.clamp(nx, 0, 1), math.clamp(ny, 0, 1)
end

local function playHitSound(judgment: string)
	if not settings.HitSound then
		return
	end
	local hs = hitSound
	if not hs then
		return
	end
	if judgment == "Perfect" then
		hs.PlaybackSpeed = 1.05
	elseif judgment == "Great" then
		hs.PlaybackSpeed = 0.95
	else
		hs.PlaybackSpeed = 0.85
	end
	hs.Volume = settings.Volume * 0.45
	hs:Play()
end

local function playMissSound()
	if not settings.HitSound then
		return
	end
	local ms = missSound
	if not ms then
		return
	end
	ms.PlaybackSpeed = 0.55
	ms.Volume = settings.Volume * 0.32
	ms:Play()
end

local function resetMissFilter()
	missFilterToken += 1
	if missFilterTween then
		missFilterTween:Cancel()
		missFilterTween = nil
	end
	local filter = missFilter
	if filter then
		filter.LowGain = 0
		filter.MidGain = 0
		filter.HighGain = 0
	end
end

local function affectMusicOnMiss()
	local filter = missFilter
	if not filter then
		return
	end

	missFilterToken += 1
	local token = missFilterToken
	if missFilterTween then
		missFilterTween:Cancel()
	end

	local drop = TweenService:Create(
		filter,
		TweenInfo.new(0.035, Enum.EasingStyle.Linear),
		{ LowGain = -4, MidGain = -18, HighGain = -45 }
	)
	missFilterTween = drop
	drop.Completed:Once(function(playbackState: Enum.PlaybackState)
		if playbackState ~= Enum.PlaybackState.Completed or token ~= missFilterToken then
			return
		end
		local recovery = TweenService:Create(
			filter,
			TweenInfo.new(0.32, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
			{ LowGain = 0, MidGain = 0, HighGain = 0 }
		)
		missFilterTween = recovery
		recovery.Completed:Once(function(state: Enum.PlaybackState)
			if state == Enum.PlaybackState.Completed and token == missFilterToken then
				missFilterTween = nil
			end
		end)
		recovery:Play()
	end)
	drop:Play()
end

local function finishRun()
	if phase == "finished" then
		return
	end
	local currentEngine = engine
	local currentMap = mapInfo
	if not currentEngine or not currentMap then
		return
	end
	phase = "finished"
	local snd = sound
	if snd then
		snd:Stop()
	end
	resetMissFilter()
	UserInputService.MouseIconEnabled = true
	touchPos = nil
	updateSnapshot()
	local result = Engine.Result(currentEngine, currentMap.Id, difficulty)
	lastResult = result
	GameController.RunFinished:Fire(result)
end

local function onRender(dt: number)
	if phase == "idle" or phase == "loading" or phase == "finished" then
		return
	end
	local currentEngine = engine
	if not currentEngine then
		return
	end

	local pf = playfield
	if pf then
		local touch = touchPos
		if touch then
			cursorX, cursorY = toNormalized(touch.X, touch.Y)
		else
			local mouse = UserInputService:GetMouseLocation()
			cursorX, cursorY = toNormalized(mouse.X, mouse.Y)
		end
	end

	if phase == "countdown" then
		countdown -= dt
		if countdown <= 0 then
			phase = "playing"
			countdown = 0
			songTime = 0
			fallbackTime = 0
			local snd = sound
			if useAudio and snd then
				snd.TimePosition = 0
				snd:Play()
			end
		end
	elseif phase == "playing" then
		fallbackTime += dt
		local snd = sound
		if useAudio and snd then
			local audioTime = snd.TimePosition
			if snd.IsPlaying or audioTime > 0 then
				songTime = audioTime
				fallbackTime = audioTime
			else
				songTime = fallbackTime
			end
		else
			songTime = fallbackTime
		end

		local events = Engine.Update(currentEngine, songTime, cursorX, cursorY)
		for _, event in events do
			local note = currentEngine.Notes[event.Index]
			local r = renderer
			if event.Type == "hit" then
				if r and note then
					local paletteCount = math.max(1, #palette)
					local color = palette[(note.Index - 1) % paletteCount + 1]
						or Color3.fromRGB(255, 255, 255)
					local currentChart = chart
					if currentChart then
						local x, y = Charts.NotePosition(note, songTime, currentChart.ApproachTime)
						Renderer.ReleaseNote(r, event.Index)
						Renderer.Pop(r, x, y, color, settings.NoteScale, event.ScoreDelta, event.Judgment)
					end
				end
				playHitSound(event.Judgment)
			else
				affectMusicOnMiss()
				playMissSound()
			end
		end

		local currentMap = mapInfo
		if currentMap and songTime >= currentMap.Duration - 0.15 then
			finishRun()
			return
		end
	end

	local r = renderer
	local currentChart = chart
	if r and currentChart then
		Renderer.Update(
			r,
			currentEngine.Notes,
			songTime,
			currentChart.ApproachTime,
			palette,
			settings.NoteScale,
			cursorX,
			cursorY,
			phase ~= "paused"
		)
	end
	updateSnapshot()
end

local function onInputBegan(input: InputObject, _gameProcessed: boolean)
	if input.KeyCode == Enum.KeyCode.Escape then
		if phase == "playing" then
			GameController:Pause()
		end
		return
	end
	if phase ~= "playing" then
		return
	end
	if input.UserInputType == Enum.UserInputType.Touch then
		touchPos = Vector2.new(input.Position.X, input.Position.Y)
		local nx, ny = toNormalized(input.Position.X, input.Position.Y)
		cursorX = nx
		cursorY = ny
	end
end

local function onInputChanged(input: InputObject, _gameProcessed: boolean)
	if input.UserInputType == Enum.UserInputType.Touch and touchPos ~= nil then
		touchPos = Vector2.new(input.Position.X, input.Position.Y)
	end
end

local function onTouchEnded(_input: InputObject, _gameProcessed: boolean)
	touchPos = nil
end

local function startRun(mapId: string, difficultyName: string)
	local map = Maps.Get(mapId)
	if not map then
		warn(`[GameController] Unknown map: {mapId}`)
		return
	end
	if not Charts.IsValidDifficulty(difficultyName) then
		difficultyName = "Medium"
	end
	if not resolveHud() then
		warn("[GameController] GameHud elements are missing; gameplay cannot render")
	end
	runToken += 1
	local token = runToken
	local snd = sound
	if snd then
		snd:Stop()
	end
	resetMissFilter()
	phase = "loading"
	mapInfo = map
	difficulty = difficultyName
	local currentChart = Charts.Build(map, difficultyName)
	chart = currentChart
	settings = SettingsUtil.Get(registry)
	local colorSet = ColorSets.Get(settings.ColorSet)
	palette = colorSet.Notes
	engine = Engine.new(currentChart, settings.NoteScale)
	songTime = 0
	fallbackTime = 0
	countdown = GameConfig.CountdownTime
	useAudio = false
	lastResult = nil
	touchPos = nil
	cursorX = 0.5
	cursorY = 0.5
	if renderer then
		Renderer.Clear(renderer)
	elseif playfield and noteLayer and cursor then
		renderer = Renderer.new(playfield, noteLayer, cursor)
	end
	if not playfield or not noteLayer or not cursor then
		renderer = nil
	end
	applyTheme(colorSet, settings)
	if snd then
		snd.SoundId = "rbxassetid://" .. map.AudioId
		snd.TimePosition = 0
		snd.Volume = settings.Volume
		snd.PlaybackSpeed = 1
	end
	updateSnapshot()
	GameController.RunStarted:Fire({
		MapId = map.Id,
		Difficulty = difficultyName,
		Title = map.Title,
		Artist = map.Artist,
		Duration = map.Duration,
		Stars = currentChart.Stars,
		NoteCount = #currentChart.Notes,
	})

	task.spawn(function()
		local loaded = false
		local audio = sound
		if audio then
			local deadline = os.clock() + 4
			task.wait()
			while
				runToken == token
				and (not audio.IsLoaded or audio.TimeLength <= 0)
				and os.clock() < deadline
			do
				task.wait(0.05)
			end
			loaded = audio.IsLoaded and audio.TimeLength > 0
		end
		if runToken ~= token or phase ~= "loading" then
			return
		end
		useAudio = loaded
		phase = "countdown"
		countdown = GameConfig.CountdownTime
		UserInputService.MouseIconEnabled = false
	end)
end

function GameController.Init(_self: any, controllers: { [string]: any })
	registry = controllers
end

function GameController.Start(_self: any)
	local songSound = Instance.new("Sound")
	songSound.Name = "RhythmSong"
	songSound.Volume = 0.8
	songSound.Parent = SoundService
	sound = songSound

	local newMissFilter = Instance.new("EqualizerSoundEffect")
	newMissFilter.Name = "MissFilter"
	newMissFilter.Parent = songSound
	missFilter = newMissFilter

	local newHitSound = Instance.new("Sound")
	newHitSound.Name = "RhythmHit"
	newHitSound.SoundId = "rbxasset://sounds/electronicpingshort.wav"
	newHitSound.Volume = 0.4
	newHitSound.Parent = SoundService
	hitSound = newHitSound

	local newMissSound = Instance.new("Sound")
	newMissSound.Name = "RhythmMiss"
	newMissSound.SoundId = "rbxasset://sounds/electronicpingshort.wav"
	newMissSound.Volume = 0.3
	newMissSound.Parent = SoundService
	missSound = newMissSound

	table.insert(connections, game:GetService("RunService").RenderStepped:Connect(onRender))
	table.insert(connections, UserInputService.InputBegan:Connect(onInputBegan))
	table.insert(connections, UserInputService.InputChanged:Connect(onInputChanged))
	table.insert(connections, UserInputService.TouchEnded:Connect(onTouchEnded))
end

function GameController.Attach(_self: any, gui: ScreenGui)
	hudGui = gui
end

function GameController.QueueRun(_self: any, mapId: string, difficultyName: string)
	pendingMapId = mapId
	pendingDifficulty = difficultyName
	hasQueuedRun = true
end

function GameController.ConfirmQueuedRun(_self: any)
	if not hasQueuedRun then
		return
	end
	hasQueuedRun = false
	local mapId = pendingMapId
	local difficultyName = pendingDifficulty or "Medium"
	pendingMapId = nil
	pendingDifficulty = nil
	if mapId then
		startRun(mapId, difficultyName)
	end
end

function GameController.StartRun(_self: any, mapId: string, difficultyName: string)
	hasQueuedRun = false
	startRun(mapId, difficultyName)
end

function GameController.Pause(_self: any)
	if phase ~= "playing" then
		return
	end
	local currentEngine = engine
	if currentEngine then
		currentEngine.Pauses += 1
	end
	phase = "paused"
	local snd = sound
	if useAudio and snd then
		snd:Pause()
	end
	UserInputService.MouseIconEnabled = true
	updateSnapshot()
	GameController.PauseRequested:Fire()
end

function GameController.Resume(_self: any)
	if phase ~= "paused" then
		return
	end
	phase = "playing"
	local snd = sound
	if useAudio and snd then
		snd:Resume()
	end
	UserInputService.MouseIconEnabled = false
end

function GameController.Restart(_self: any)
	local map = mapInfo
	if map then
		startRun(map.Id, difficulty)
	end
end

function GameController.Exit(_self: any)
	runToken += 1
	local snd = sound
	if snd then
		snd:Stop()
	end
	resetMissFilter()
	if renderer then
		Renderer.Destroy(renderer)
		renderer = nil
	end
	phase = "idle"
	engine = nil
	chart = nil
	mapInfo = nil
	lastResult = nil
	hasQueuedRun = false
	pendingMapId = nil
	pendingDifficulty = nil
	touchPos = nil
	UserInputService.MouseIconEnabled = true
	updateSnapshot()
end

function GameController.GetSnapshot(_self: any): Types.Snapshot
	return snapshot
end

function GameController.GetLastResult(_self: any): Types.Result?
	return lastResult
end

function GameController.IsRunning(_self: any): boolean
	return phase ~= "idle"
end

function GameController.Destroy(_self: any)
	runToken += 1
	resetMissFilter()
	for _, connection in connections do
		connection:Disconnect()
	end
	table.clear(connections)
	for _, instance in { sound, hitSound, missSound } do
		if instance then
			instance:Destroy()
		end
	end
	sound = nil
	hitSound = nil
	missSound = nil
	missFilter = nil
	if renderer then
		Renderer.Destroy(renderer)
		renderer = nil
	end
	UserInputService.MouseIconEnabled = true
	phase = "idle"
end

return GameController
