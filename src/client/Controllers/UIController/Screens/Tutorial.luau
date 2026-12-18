--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Trove = require(ReplicatedStorage.Packages.Trove)
local SettingsUtil = require(script.Parent.Parent.Parent.Parent.Utils.SettingsUtil)
local Types = require(script.Parent.Parent.Types)

local Tutorial = {}

function Tutorial.new(context: Types.Context, gui: ScreenGui): Types.Screen
	local trove = Trove.new()
	local finish = gui:FindFirstChild("FinishButton", true)
	local skip = gui:FindFirstChild("SkipButton", true)
	local subtitle = gui:FindFirstChild("SubtitleLabel", true)
	local controls = gui:FindFirstChild("ControlsLabel", true)
	local timing = gui:FindFirstChild("TimingLabel", true)
	local completed = false

	if subtitle and subtitle:IsA("TextLabel") then
		subtitle.Text = "Targets move through the open field and grow as the beat approaches."
	end
	if controls and controls:IsA("TextLabel") then
		controls.Text = "Move your mouse or finger into each square. No clicking is needed."
	end
	if timing and timing:IsA("TextLabel") then
		timing.Text = "Be inside the square as it reaches the beat. Accurate hits build your combo."
	end

	local function beginRun()
		if completed then
			return
		end
		completed = true
		local settings = SettingsUtil.Get(context.Controllers)
		settings.TutorialSeen = true
		task.spawn(function()
			SettingsUtil.Save(context.Controllers, settings)
		end)
		context.Close("Tutorial")
		context.Controllers.GameController:ConfirmQueuedRun()
	end

	if finish and finish:IsA("GuiButton") then
		trove:Add(finish.Activated:Connect(beginRun))
	end
	if skip and skip:IsA("GuiButton") then
		trove:Add(skip.Activated:Connect(beginRun))
	end

	return {
		Modal = true,
		StartsOpen = false,
		Open = function(_self: Types.Screen)
			completed = false
			gui.Enabled = true
		end,
		Close = function(_self: Types.Screen)
			gui.Enabled = false
		end,
		Destroy = function(_self: Types.Screen)
			trove:Destroy()
		end,
	}
end

return Tutorial
