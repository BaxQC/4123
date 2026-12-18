--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Trove = require(ReplicatedStorage.Packages.Trove)
local Packets = require(ReplicatedStorage.Packets)
local Maps = require(ReplicatedStorage.Config.Maps)
local Types = require(script.Parent.Parent.Types)

local Results = {}

local function find(gui: Instance, name: string, className: string): Instance?
	local item = gui:FindFirstChild(name, true)
	if item and item:IsA(className) then
		return item
	end
	return nil
end

local function setLabel(gui: Instance, name: string, text: string)
	local label = find(gui, name, "TextLabel")
	if label then
		local textLabel = label :: TextLabel
		textLabel.Text = text
	end
end

function Results.new(context: Types.Context, gui: ScreenGui): Types.Screen
	local trove = Trove.new()
	local gameController = context.Controllers.GameController
	local runSerial = 0

	local function showResult()
		local result = gameController:GetLastResult()
		if not result then
			return
		end
		runSerial += 1
		local serial = runSerial
		local map = Maps.Get(result.MapId)
		setLabel(gui, "MapTitleLabel", if map then map.Title else result.MapId)
		setLabel(gui, "GradeLabel", result.Grade)
		setLabel(gui, "AccuracyLabel", string.format("%.2f%%", result.Accuracy))
		setLabel(gui, "ScoreLabel", string.format("%08d", result.Score))
		setLabel(gui, "ComboLabel", string.format("%d MAX COMBO", result.MaxCombo))
		setLabel(gui, "MissesLabel", tostring(result.Misses))
		setLabel(gui, "NotesLabel", string.format("%d / %d NOTES HIT", result.NotesHit, result.TotalNotes))
		setLabel(gui, "RankPointsLabel", "CALCULATING RP...")
		setLabel(gui, "BestLabel", "")
		task.spawn(function()
			local ok, isBest, rpGained = Packets.SubmitScore:Fire(
				result.MapId,
				result.Difficulty,
				result.Score,
				result.Accuracy,
				result.MaxCombo,
				result.Misses,
				result.Grade
			)
			if serial ~= runSerial then
				return
			end
			if ok then
				setLabel(gui, "RankPointsLabel", string.format("+%d RP", rpGained or 0))
				setLabel(gui, "BestLabel", if isBest then "NEW PERSONAL BEST" else "PERSONAL BEST SAVED")
			else
				setLabel(gui, "RankPointsLabel", "SCORE NOT SAVED")
				setLabel(gui, "BestLabel", "Please try again later")
			end
		end)
	end

	local retry = find(gui, "RetryButton", "GuiButton") :: GuiButton?
	local menu = find(gui, "MenuButton", "GuiButton") :: GuiButton?
	if retry then
		trove:Add(retry.Activated:Connect(function()
			context.Close("Results")
			gameController:Restart()
		end))
	end
	if menu then
		trove:Add(menu.Activated:Connect(function()
			gameController:Exit()
			context.Close("Results")
			context.Close("GameHud")
			context.Open("MainMenu")
		end))
	end
	return {
		Modal = true,
		StartsOpen = false,
		Open = function(_self: Types.Screen)
			gui.Enabled = true
			showResult()
		end,
		Close = function(_self: Types.Screen)
			gui.Enabled = false
		end,
		Destroy = function(_self: Types.Screen)
			runSerial += 1
			trove:Destroy()
		end,
	}
end

return Results
