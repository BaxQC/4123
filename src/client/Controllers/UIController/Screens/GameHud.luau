--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Trove = require(ReplicatedStorage.Packages.Trove)
local Types = require(script.Parent.Parent.Types)

local GameHud = {}

local function find(gui: Instance, name: string, className: string): Instance?
	local item = gui:FindFirstChild(name, true)
	if item and item:IsA(className) then
		return item
	end
	return nil
end

local function setText(gui: Instance, name: string, value: string)
	local label = find(gui, name, "TextLabel")
	if label then
		local textLabel = label :: TextLabel
		textLabel.Text = value
	end
end

local function formatDuration(seconds: number): string
	local rounded = math.max(0, math.floor(seconds + 0.5))
	return string.format("%02d:%02d", math.floor(rounded / 60), rounded % 60)
end

function GameHud.new(context: Types.Context, gui: ScreenGui): Types.Screen
	local trove = Trove.new()
	local gameController = context.Controllers.GameController
	gameController:Attach(gui)
	local root = find(gui, "Root", "Frame") :: Frame?
	local pauseButton = find(gui, "PauseButton", "TextButton") :: TextButton?
	local judgeLabel = find(gui, "JudgeLabel", "TextLabel") :: TextLabel?
	local comboLabel = find(gui, "ComboLabel", "TextLabel") :: TextLabel?
	local scoreLabel = find(gui, "ScoreLabel", "TextLabel") :: TextLabel?
	local judgeScale = if judgeLabel then judgeLabel:FindFirstChildOfClass("UIScale") else nil
	local comboScale = if comboLabel then comboLabel:FindFirstChildOfClass("UIScale") else nil
	local scoreScale = if scoreLabel then scoreLabel:FindFirstChildOfClass("UIScale") else nil
	if judgeLabel and not judgeScale then
		local scale = Instance.new("UIScale")
		scale.Parent = judgeLabel
		judgeScale = scale
	end
	if comboLabel and not comboScale then
		local scale = Instance.new("UIScale")
		scale.Parent = comboLabel
		comboScale = scale
	end
	if scoreLabel and not scoreScale then
		local scale = Instance.new("UIScale")
		scale.Parent = scoreLabel
		scoreScale = scale
	end
	local lastJudgeSerial = -1
	local lastCombo = -1
	local lastScore = -1

	local function pulse(scale: UIScale?, peak: number)
		if not scale then
			return
		end
		scale.Scale = 1
		local up = TweenService:Create(
			scale,
			TweenInfo.new(0.08, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
			{ Scale = peak }
		)
		local down = TweenService:Create(
			scale,
			TweenInfo.new(0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
			{ Scale = 1 }
		)
		up.Completed:Once(function(playbackState: Enum.PlaybackState)
			if playbackState == Enum.PlaybackState.Completed then
				down:Play()
			end
		end)
		up:Play()
	end

	local function render()
		if not gui.Enabled then
			return
		end
		local snapshot = gameController:GetSnapshot()
		setText(gui, "ComboLabel", tostring(snapshot.Combo))
		setText(gui, "MaxComboLabel", tostring(snapshot.MaxCombo))
		setText(gui, "ScoreLabel", tostring(snapshot.Score))
		setText(
			gui,
			"AccuracyLabel",
			if snapshot.HasAccuracy then string.format("%.0f%%", snapshot.Accuracy) else "--%"
		)
		setText(gui, "GradeLabel", snapshot.Grade)
		setText(gui, "MissesLabel", tostring(snapshot.Misses))
		setText(gui, "NotesLabel", string.format("%d / %d", snapshot.NotesHit, snapshot.TotalNotes))
		setText(gui, "MapTitleLabel", snapshot.MapTitle)
		setText(gui, "MapTitleTop", snapshot.MapTitle)
		setText(gui, "DifficultyLabel", snapshot.Difficulty)
		setText(gui, "SongTimeLabel", formatDuration(snapshot.SongTime))
		setText(gui, "SongLengthLabel", formatDuration(snapshot.Duration))
		setText(
			gui,
			"CountdownLabel",
			if snapshot.Phase == "countdown" then tostring(math.max(1, math.ceil(snapshot.Countdown))) else ""
		)
		setText(gui, "JudgeLabel", snapshot.JudgeText)
		setText(gui, "PauseCountLabel", tostring(snapshot.Pauses))
		if snapshot.JudgeSerial ~= lastJudgeSerial then
			lastJudgeSerial = snapshot.JudgeSerial
			if snapshot.JudgeText ~= "" then
				pulse(judgeScale, if snapshot.JudgeText == "PERFECT" then 1.3 else 1.18)
			end
		end
		if snapshot.Combo > lastCombo then
			pulse(comboScale, 1.12)
		end
		lastCombo = snapshot.Combo
		if snapshot.Score > lastScore then
			pulse(scoreScale, 1.045)
		end
		lastScore = snapshot.Score

		local fill = find(gui, "BottomBarFill", "Frame") :: Frame?
		if fill then
			fill.Size = UDim2.new(snapshot.Progress, 0, 1, 0)
		end
		local healthFill = find(gui, "HealthFill", "Frame") :: Frame?
		if healthFill then
			healthFill.Size = UDim2.new(snapshot.Health, 0, 1, 0)
		end
		local grade = find(gui, "GradeLabel", "TextLabel") :: TextLabel?
		if grade then
			grade.TextColor3 = if snapshot.Grade == "SS" or snapshot.Grade == "S"
				then Color3.fromRGB(255, 212, 59)
				elseif snapshot.Grade == "A" then Color3.fromRGB(76, 217, 100)
				elseif snapshot.Grade == "F" then Color3.fromRGB(255, 92, 92)
				else Color3.fromRGB(246, 243, 252)
		end
		if judgeLabel then
			judgeLabel.TextColor3 = if snapshot.JudgeText == "MISS"
				then Color3.fromRGB(255, 92, 92)
				elseif snapshot.JudgeText == "PERFECT" then Color3.fromRGB(255, 212, 59)
				elseif snapshot.JudgeText == "GREAT" then Color3.fromRGB(255, 255, 255)
				else Color3.fromRGB(188, 192, 204)
		end
	end

	trove:Add(gameController.RunStarted:Connect(function(_runInfo)
		if root then
			root.Visible = true
		end
		context.Open("GameHud")
	end))
	trove:Add(gameController.PauseRequested:Connect(function()
		context.Open("Pause")
	end))
	trove:Add(gameController.RunFinished:Connect(function(_result)
		context.Close("GameHud")
		context.Open("Results")
	end))
	if pauseButton then
		trove:Add(pauseButton.Activated:Connect(function()
			gameController:Pause()
		end))
	end
	trove:Add(RunService.RenderStepped:Connect(render))

	return {
		Modal = false,
		StartsOpen = false,
		Open = function(_self: Types.Screen)
			gui.Enabled = true
			render()
		end,
		Close = function(_self: Types.Screen)
			gui.Enabled = false
		end,
		Destroy = function(_self: Types.Screen)
			trove:Destroy()
		end,
	}
end

return GameHud
