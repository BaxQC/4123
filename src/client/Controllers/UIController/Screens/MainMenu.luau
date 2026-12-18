--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Trove = require(ReplicatedStorage.Packages.Trove)
local Charts = require(ReplicatedStorage.Charts)
local Maps = require(ReplicatedStorage.Config.Maps)
local Types = require(script.Parent.Parent.Types)

local MainMenu = {}

local function find(gui: Instance, name: string, className: string): Instance?
	local item = gui:FindFirstChild(name, true)
	if item and item:IsA(className) then
		return item
	end
	return nil
end

local function formatDuration(seconds: number): string
	local rounded = math.floor(seconds + 0.5)
	return string.format("%02d:%02d", math.floor(rounded / 60), rounded % 60)
end

local function starColor(stars: number): Color3
	if stars < 1 then
		return Color3.fromRGB(76, 217, 100)
	elseif stars < 1.8 then
		return Color3.fromRGB(255, 212, 59)
	elseif stars < 3.5 then
		return Color3.fromRGB(255, 92, 92)
	end
	return Color3.fromRGB(180, 140, 255)
end

function MainMenu.new(context: Types.Context, gui: ScreenGui): Types.Screen
	local trove = Trove.new()
	local player = Players.LocalPlayer
	local root = find(gui, "Root", "Frame") :: Frame?
	local scroll = find(gui, "MapScroll", "ScrollingFrame") :: ScrollingFrame?
	local templates = find(gui, "Templates", "Frame") :: Frame?
	local template = if templates then templates:FindFirstChild("MapCard") else nil
	local selectedMap = Maps.List[1]
	local selectedDifficulty = "Medium"
	local selectedTab = "Story"
	local cards: { { Frame: GuiObject, Map: Maps.MapInfo } } = {}
	local favoriteId: string? = nil
	local username = find(gui, "UsernameLabel", "TextLabel") :: TextLabel?
	local initial = find(gui, "InitialLabel", "TextLabel") :: TextLabel?
	if player and username then
		username.Text = player.DisplayName
	end
	if player and initial then
		initial.Text = string.upper(string.sub(player.DisplayName, 1, 1))
	end

	local function setLabel(name: string, text: string)
		local label = find(gui, name, "TextLabel")
		if label then
			local textLabel = label :: TextLabel
			textLabel.Text = text
		end
	end

	local function setSelected(map: Maps.MapInfo)
		selectedMap = map
		setLabel("MapTitle", map.Title)
		setLabel("CoverTitle", map.Title)
		setLabel("CoverArtist", map.Artist)
		setLabel("CoverMapper", "Mapped by " .. map.Mapper)
		setLabel("MapperLabel", "Mapped by " .. map.Mapper)
		setLabel(
			"StarsLabel",
			string.format("%.2f stars", Charts.DifficultyStars(map.Stars, selectedDifficulty))
		)
		setLabel("RankedLabel", if map.Ranked then "Ranked" else "Unranked")
		setLabel("NotesLabel", string.format("%d notes", Charts.Stats(map, selectedDifficulty).NoteCount))
		setLabel("DurationLabel", formatDuration(map.Duration))
		setLabel("CoverBadge", string.upper(map.Artist))
		local cover = find(gui, "Cover", "Frame") :: Frame?
		if cover then
			cover.BackgroundColor3 = map.CoverA
			local gradient = cover:FindFirstChild("CoverGradient")
			if gradient and gradient:IsA("UIGradient") then
				gradient.Color = ColorSequence.new({
					ColorSequenceKeypoint.new(0, map.CoverA),
					ColorSequenceKeypoint.new(0.55, map.CoverB),
					ColorSequenceKeypoint.new(1, map.CoverC),
				})
			end
		end
		local nextDiff = find(gui, "DiffLabel", "TextLabel")
		if nextDiff then
			local difficultyLabel = nextDiff :: TextLabel
			difficultyLabel.Text = selectedDifficulty
			difficultyLabel.TextColor3 = starColor(Charts.DifficultyStars(map.Stars, selectedDifficulty))
		end
		for _, entry in cards do
			local stroke = entry.Frame:FindFirstChild("Stroke")
			if stroke and stroke:IsA("UIStroke") then
				stroke.Color = entry.Map.CoverA
				stroke.Thickness = if entry.Map.Id == map.Id then 3 else 0
				stroke.Transparency = if entry.Map.Id == map.Id then 0.1 else 1
			end
		end
	end

	local function rebuildCards()
		if not scroll or not template or not template:IsA("GuiObject") then
			return
		end
		for _, entry in cards do
			entry.Frame:Destroy()
		end
		table.clear(cards)
		local queryBox = find(gui, "SearchBox", "TextBox") :: TextBox?
		local query = if queryBox then string.lower(queryBox.Text) else ""
		for index, map in Maps.List do
			local tabMatch = table.find(map.Tabs, selectedTab) ~= nil
			local queryMatch = query == ""
				or string.find(string.lower(map.Title), query, 1, true) ~= nil
				or string.find(string.lower(map.Artist), query, 1, true) ~= nil
				or string.find(string.lower(map.Mapper), query, 1, true) ~= nil
			if not tabMatch or not queryMatch then
				continue
			end

			local card = (template :: GuiObject):Clone()
			card.Name = "Card_" .. map.Id
			card.Visible = true
			card.LayoutOrder = index
			card.BackgroundColor3 = map.CoverB
			card.Parent = scroll
			local cardGradient = card:FindFirstChild("Sheen")
			if cardGradient and cardGradient:IsA("UIGradient") then
				cardGradient.Color = ColorSequence.new({
					ColorSequenceKeypoint.new(0, map.CoverA),
					ColorSequenceKeypoint.new(0.55, map.CoverB),
					ColorSequenceKeypoint.new(1, map.CoverC),
				})
				cardGradient.Transparency = NumberSequence.new({
					NumberSequenceKeypoint.new(0, 0.18),
					NumberSequenceKeypoint.new(0.55, 0.28),
					NumberSequenceKeypoint.new(1, 0.18),
				})
			end
			local thumb = card:FindFirstChild("Thumb", true)
			if thumb and thumb:IsA("Frame") then
				thumb.BackgroundColor3 = map.CoverA
				local gradient = thumb:FindFirstChild("ThumbGradient")
				if gradient and gradient:IsA("UIGradient") then
					gradient.Color = ColorSequence.new({
						ColorSequenceKeypoint.new(0, map.CoverA),
						ColorSequenceKeypoint.new(0.55, map.CoverB),
						ColorSequenceKeypoint.new(1, map.CoverC),
					})
				end
				local title = thumb:FindFirstChild("ThumbTitle")
				if title and title:IsA("TextLabel") then
					title.Text = string.upper(map.Title)
				end
				local artist = thumb:FindFirstChild("ThumbArtist")
				if artist and artist:IsA("TextLabel") then
					artist.Text = string.upper(map.Artist)
				end
			end
			local title = card:FindFirstChild("TitleLabel", true)
			if title and title:IsA("TextLabel") then
				title.Text = map.Title
			end
			local mapper = card:FindFirstChild("MapperLabel", true)
			if mapper and mapper:IsA("TextLabel") then
				mapper.Text = "Mapped by " .. map.Mapper
			end
			local stars = card:FindFirstChild("StarsLabel", true)
			if stars and stars:IsA("TextLabel") then
				stars.Text = string.format(
					"★ %.2f stars  •  %s",
					Charts.DifficultyStars(map.Stars, selectedDifficulty),
					formatDuration(map.Duration)
				)
				stars.TextColor3 = starColor(Charts.DifficultyStars(map.Stars, selectedDifficulty))
			end
			local button = card :: GuiButton
			trove:Add(button.Activated:Connect(function()
				setSelected(map)
			end))
			table.insert(cards, { Frame = card, Map = map })
		end
		setSelected(selectedMap)
	end

	local tabNames = { "Story", "Ranked", "Online", "Collections", "Downloaded" }
	for _, tabName in tabNames do
		local button = find(gui, tabName .. "Tab", "TextButton") :: TextButton?
		if button then
			trove:Add(button.Activated:Connect(function()
				selectedTab = tabName
				for _, name in tabNames do
					local tab = find(gui, name .. "Tab", "TextButton") :: TextButton?
					if tab then
						local underline = tab:FindFirstChild("Underline")
						if underline and underline:IsA("Frame") then
							underline.Visible = name == selectedTab
						end
						tab.TextColor3 = if name == selectedTab
							then Color3.fromRGB(246, 243, 252)
							else Color3.fromRGB(156, 150, 176)
					end
				end
				rebuildCards()
			end))
		end
	end

	local diffPrev = find(gui, "DiffPrev", "TextButton") :: TextButton?
	local diffNext = find(gui, "DiffNext", "TextButton") :: TextButton?
	local difficulties = { "Easy", "Medium", "Hard" }
	local function changeDifficulty(delta: number)
		local currentIndex = table.find(difficulties, selectedDifficulty) or 2
		currentIndex = ((currentIndex - 1 + delta) % #difficulties) + 1
		selectedDifficulty = difficulties[currentIndex]
		setSelected(selectedMap)
		for _, entry in cards do
			local label = entry.Frame:FindFirstChild("StarsLabel", true)
			if label and label:IsA("TextLabel") then
				label.Text = string.format(
					"★ %.2f stars  •  %s",
					Charts.DifficultyStars(entry.Map.Stars, selectedDifficulty),
					formatDuration(entry.Map.Duration)
				)
				label.TextColor3 = starColor(Charts.DifficultyStars(entry.Map.Stars, selectedDifficulty))
			end
		end
	end
	if diffPrev then
		trove:Add(diffPrev.Activated:Connect(function()
			changeDifficulty(-1)
		end))
	end
	if diffNext then
		trove:Add(diffNext.Activated:Connect(function()
			changeDifficulty(1)
		end))
	end

	local search = find(gui, "SearchBox", "TextBox") :: TextBox?
	if search then
		trove:Add(search:GetPropertyChangedSignal("Text"):Connect(rebuildCards))
	end

	local settingsButton = find(gui, "SettingsButton", "TextButton") :: TextButton?
	if settingsButton then
		trove:Add(settingsButton.Activated:Connect(function()
			context.Open("Settings")
		end))
	end

	local favoriteButton = find(gui, "FavoriteButton", "TextButton") :: TextButton?
	if favoriteButton then
		trove:Add(favoriteButton.Activated:Connect(function()
			favoriteId = if favoriteId == selectedMap.Id then nil else selectedMap.Id
			favoriteButton.TextColor3 = if favoriteId
				then Color3.fromRGB(255, 212, 59)
				else Color3.fromRGB(156, 150, 176)
		end))
	end

	local playButton = find(gui, "PlayButton", "TextButton") :: TextButton?
	if playButton then
		trove:Add(playButton.Activated:Connect(function()
			local gameController = context.Controllers.GameController
			gameController:QueueRun(selectedMap.Id, selectedDifficulty)
			context.Close("MainMenu")
			local dataController = context.Controllers.DataController
			if dataController:Get({ "TutorialSeen" }) ~= true then
				context.Open("Tutorial")
			else
				gameController:ConfirmQueuedRun()
			end
		end))
	end

	local dataController = context.Controllers.DataController
	if dataController then
		trove:Add(dataController:Observe({ "RhythmPoints" }, function(points: any)
			setLabel("RPLabel", if type(points) == "number" then string.format("%d RP", points) else "0 RP")
		end))
	end

	if root then
		root.Visible = true
	end
	if template and template:IsA("GuiObject") then
		template.Visible = false
	end
	rebuildCards()

	return {
		Modal = false,
		StartsOpen = true,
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

return MainMenu
