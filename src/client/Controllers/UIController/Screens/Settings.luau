--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Trove = require(ReplicatedStorage.Packages.Trove)
local ColorSets = require(ReplicatedStorage.Config.ColorSets)
local BorderSkins = require(ReplicatedStorage.Config.BorderSkins)
local SettingsUtil = require(script.Parent.Parent.Parent.Parent.Utils.SettingsUtil)
local Types = require(script.Parent.Parent.Types)
local Visuals = require(ReplicatedStorage.Utils.Visuals)

local Settings = {}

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
		(label :: TextLabel).Text = text
	end
end

function Settings.new(context: Types.Context, gui: ScreenGui): Types.Screen
	local trove = Trove.new()
	local settings = SettingsUtil.Get(context.Controllers)
	local selectedColor = 1
	local selectedBorder = 1
	local colorGrid = find(gui, "ColorSetGrid", "ScrollingFrame") :: ScrollingFrame?
	local borderGrid = find(gui, "BorderGrid", "ScrollingFrame") :: ScrollingFrame?
	local colorTemplate = find(gui, "ColorSetCard", "TextButton") :: TextButton?
	local borderTemplate = find(gui, "BorderCard", "TextButton") :: TextButton?
	local colorCards: { GuiObject } = {}
	local borderCards: { GuiObject } = {}
	local saveSerial = 0

	for index, colorSet in ColorSets.List do
		if colorSet.Id == settings.ColorSet then
			selectedColor = index
			break
		end
	end
	for index, skin in BorderSkins.List do
		if skin.Id == settings.BorderSkin then
			selectedBorder = index
			break
		end
	end

	local function setColor(index: number)
		selectedColor = ((index - 1) % #ColorSets.List) + 1
		settings.ColorSet = ColorSets.List[selectedColor].Id
	end

	local function setBorder(index: number)
		selectedBorder = ((index - 1) % #BorderSkins.List) + 1
		settings.BorderSkin = BorderSkins.List[selectedBorder].Id
	end

	local function sync()
		local colorSet = ColorSets.List[selectedColor]
		local skin = BorderSkins.List[selectedBorder]
		setLabel(gui, "ColorSetName", colorSet.Name)
		setLabel(gui, "BorderName", skin.Name)
		setLabel(gui, "NoteScaleLabel", string.format("%.0f%%", settings.NoteScale * 100))
		setLabel(gui, "VolumeLabel", string.format("%.0f%%", settings.Volume * 100))
		setLabel(gui, "ChevronToggle", if settings.BackgroundChevron then "CHEVRONS  ON" else "CHEVRONS  OFF")
		setLabel(gui, "TunnelToggle", if settings.BackgroundTunnel then "TUNNEL  ON" else "TUNNEL  OFF")
		setLabel(gui, "RaysToggle", if settings.BackgroundRays then "RAYS  ON" else "RAYS  OFF")
		setLabel(gui, "HitSoundToggle", if settings.HitSound then "HIT SOUND  ON" else "HIT SOUND  OFF")
		local preview = find(gui, "PreviewPlayfield", "Frame")
		if preview then
			local previewFrame = preview :: Frame
			previewFrame.BackgroundColor3 = colorSet.Background
			local borderElements = previewFrame:FindFirstChild("BorderElements")
			if borderElements then
				Visuals.ApplyBorder(borderElements, settings.BorderSkin, colorSet.Accent)
			end
			local layers = preview:FindFirstChild("BackgroundLayers")
			if layers then
				Visuals.ApplyBackgrounds(
					layers,
					settings.BackgroundChevron,
					settings.BackgroundTunnel,
					settings.BackgroundRays,
					colorSet.Accent
				)
			end
			local noteLayer = preview:FindFirstChild("PreviewNotes")
			if noteLayer then
				for index, child in noteLayer:GetChildren() do
					if child:IsA("Frame") and child.Name ~= "PreviewCursor" then
						local noteColor = colorSet.Notes[(index - 1) % #colorSet.Notes + 1]
						local noteIndex = tonumber(string.match(child.Name, "%d+")) or index
						local noteScales = { 0.035, 0.05, 0.07, 0.1, 0.13 }
						local noteSize = noteScales[math.clamp(noteIndex, 1, #noteScales)]
						child.BackgroundColor3 = noteColor
						child.Size =
							UDim2.fromScale(noteSize * settings.NoteScale, noteSize * settings.NoteScale)
						local stroke = child:FindFirstChildOfClass("UIStroke")
						if stroke then
							stroke.Color = noteColor
						end
					end
				end
			end
		end
		for index, card in colorCards do
			local stroke = card:FindFirstChildOfClass("UIStroke")
			if stroke then
				stroke.Thickness = if index == selectedColor then 2 else 0
				stroke.Color = colorSet.Accent
			end
		end
		for index, card in borderCards do
			local stroke = card:FindFirstChildOfClass("UIStroke")
			if stroke then
				stroke.Thickness = if index == selectedBorder then 2 else 0
				stroke.Color = colorSet.Accent
			end
		end
	end

	if colorGrid and colorTemplate then
		colorTemplate.Visible = false
		for index, colorSet in ColorSets.List do
			local card = colorTemplate:Clone()
			card.Name = "Color_" .. colorSet.Id
			card.Visible = true
			card.LayoutOrder = index
			card.Text = colorSet.Name
			card.BackgroundColor3 = colorSet.Panel
			card.Parent = colorGrid
			local swatch = card:FindFirstChild("Swatch")
			if swatch and swatch:IsA("Frame") then
				swatch.BackgroundColor3 = colorSet.Accent
			end
			table.insert(colorCards, card)
			trove:Add(card.Activated:Connect(function()
				setColor(index)
				sync()
			end))
		end
	end

	if borderGrid and borderTemplate then
		borderTemplate.Visible = false
		for index, skin in BorderSkins.List do
			local card = borderTemplate:Clone()
			card.Name = "Border_" .. skin.Id
			card.Visible = true
			card.LayoutOrder = index
			card.Text = skin.Name
			card.Parent = borderGrid
			table.insert(borderCards, card)
			trove:Add(card.Activated:Connect(function()
				setBorder(index)
				sync()
			end))
		end
	end

	local function bindButton(name: string, callback: () -> ())
		local button = find(gui, name, "GuiButton") :: GuiButton?
		if button then
			trove:Add(button.Activated:Connect(callback))
		end
	end

	bindButton("ColorSetPrev", function()
		setColor(selectedColor - 1)
		sync()
	end)
	bindButton("ColorSetNext", function()
		setColor(selectedColor + 1)
		sync()
	end)
	bindButton("BorderPrev", function()
		setBorder(selectedBorder - 1)
		sync()
	end)
	bindButton("BorderNext", function()
		setBorder(selectedBorder + 1)
		sync()
	end)
	bindButton("ChevronToggle", function()
		settings.BackgroundChevron = not settings.BackgroundChevron
		sync()
	end)
	bindButton("TunnelToggle", function()
		settings.BackgroundTunnel = not settings.BackgroundTunnel
		sync()
	end)
	bindButton("RaysToggle", function()
		settings.BackgroundRays = not settings.BackgroundRays
		sync()
	end)
	bindButton("NoteScaleDown", function()
		settings.NoteScale = math.max(0.7, math.round((settings.NoteScale - 0.1) * 10) / 10)
		sync()
	end)
	bindButton("NoteScaleUp", function()
		settings.NoteScale = math.min(1.3, math.round((settings.NoteScale + 0.1) * 10) / 10)
		sync()
	end)
	bindButton("VolumeDown", function()
		settings.Volume = math.max(0, math.round((settings.Volume - 0.1) * 10) / 10)
		sync()
	end)
	bindButton("VolumeUp", function()
		settings.Volume = math.min(1, math.round((settings.Volume + 0.1) * 10) / 10)
		sync()
	end)
	bindButton("HitSoundToggle", function()
		settings.HitSound = not settings.HitSound
		sync()
	end)
	bindButton("CloseButton", function()
		context.Close("Settings")
		if context.Controllers.GameController:GetSnapshot().Phase == "paused" then
			context.Open("Pause")
		end
	end)
	bindButton("SaveButton", function()
		saveSerial += 1
		local serial = saveSerial
		local saved = find(gui, "SavedLabel", "TextLabel") :: TextLabel?
		if saved then
			saved.Text = "SAVING..."
		end
		task.spawn(function()
			local succeeded = SettingsUtil.Save(context.Controllers, settings)
			if serial ~= saveSerial or not saved then
				return
			end
			saved.Text = if succeeded then "SAVED" else "SAVE FAILED"
		end)
	end)

	sync()

	return {
		Modal = true,
		StartsOpen = false,
		Open = function(_self: Types.Screen)
			settings = SettingsUtil.Get(context.Controllers)
			for index, colorSet in ColorSets.List do
				if colorSet.Id == settings.ColorSet then
					selectedColor = index
				end
			end
			for index, skin in BorderSkins.List do
				if skin.Id == settings.BorderSkin then
					selectedBorder = index
				end
			end
			sync()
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

return Settings
