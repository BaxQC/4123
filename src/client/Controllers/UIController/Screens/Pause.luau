--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Trove = require(ReplicatedStorage.Packages.Trove)
local Types = require(script.Parent.Parent.Types)

local Pause = {}

local function find(gui: Instance, name: string): GuiButton?
	local item = gui:FindFirstChild(name, true)
	return if item and item:IsA("GuiButton") then item else nil
end

function Pause.new(context: Types.Context, gui: ScreenGui): Types.Screen
	local trove = Trove.new()
	local gameController = context.Controllers.GameController
	local resume = find(gui, "ResumeButton")
	local retry = find(gui, "RetryButton")
	local settings = find(gui, "SettingsButton")
	local quit = find(gui, "QuitButton")

	if resume then
		trove:Add(resume.Activated:Connect(function()
			context.Close("Pause")
			gameController:Resume()
		end))
	end
	if retry then
		trove:Add(retry.Activated:Connect(function()
			context.Close("Pause")
			gameController:Restart()
		end))
	end
	if settings then
		trove:Add(settings.Activated:Connect(function()
			context.Open("Settings")
		end))
	end
	if quit then
		trove:Add(quit.Activated:Connect(function()
			gameController:Exit()
			context.Close("Pause")
			context.Close("GameHud")
			context.Close("Results")
			context.Open("MainMenu")
		end))
	end

	return {
		Modal = true,
		StartsOpen = false,
		Open = function(_self: Types.Screen)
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

return Pause
