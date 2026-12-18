--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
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

	local function render()
		local snapshot = gameController:GetSnapshot()
		setText(gui, "ComboLabel", tostring(snapshot.Combo))
		setText(gui, "MaxComboLabel", tostring(snapshot.MaxCombo))
		setText(gui, "ScoreLabel", string.format("%08d", snapshot.Score))
		setText(
			gui,
			"AccuracyLabel",
			if snapshot.HasAccuracy then string.format("%.2f%%", snapshot.Accuracy) else "--.--%"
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
		local judge = find(gui, "JudgeLabel", "TextLabel") :: TextLabel?
		if judge then
			judge.TextColor3 = if snapshot.JudgeText == "MISS"
				then Color3.fromRGB(255, 92, 92)
				elseif snapshot.JudgeText == "PERFECT" then Color3.fromRGB(255, 212, 59)
				else Color3.fromRGB(246, 243, 252)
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
