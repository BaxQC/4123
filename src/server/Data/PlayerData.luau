--!strict

export type Settings = {
	ColorSet: string,
	BorderSkin: string,
	BackgroundChevron: boolean,
	BackgroundTunnel: boolean,
	BackgroundRays: boolean,
	NoteScale: number,
	Volume: number,
	HitSound: boolean,
}

export type BestScore = {
	Score: number,
	Accuracy: number,
	MaxCombo: number,
	Misses: number,
	Grade: string,
	PlayedAt: number,
}

export type Data = {
	SchemaVersion: number,
	Cash: number,
	LastSeenAt: number,
	Receipts: { [string]: number },
	RhythmPoints: number,
	BestScores: { [string]: BestScore },
	StoryProgress: number,
	TutorialSeen: boolean,
	Settings: Settings,
}

local PlayerData = {}

local defaultSettings: Settings = {
	ColorSet = "Default",
	BorderSkin = "corners",
	BackgroundChevron = true,
	BackgroundTunnel = false,
	BackgroundRays = true,
	NoteScale = 1,
	Volume = 0.8,
	HitSound = true,
}

PlayerData.DefaultSettings = defaultSettings

PlayerData.Template = {
	SchemaVersion = 1,
	Cash = 0,
	LastSeenAt = 0,
	Receipts = {},
	RhythmPoints = 0,
	BestScores = {},
	StoryProgress = 0,
	TutorialSeen = false,
	Settings = {
		ColorSet = "Default",
		BorderSkin = "corners",
		BackgroundChevron = true,
		BackgroundTunnel = false,
		BackgroundRays = true,
		NoteScale = 1,
		Volume = 0.8,
		HitSound = true,
	},
} :: Data

local function natural(value: any): boolean
	return type(value) == "number"
		and value == value
		and math.abs(value) < math.huge
		and value >= 0
		and value % 1 == 0
end

local function finite(value: any): boolean
	return type(value) == "number" and value == value and math.abs(value) < math.huge
end

function PlayerData.Validate(data: any): boolean
	if type(data) ~= "table" or (data.SchemaVersion ~= nil and data.SchemaVersion ~= 1) then
		return false
	end
	for _, key in { "Cash", "LastSeenAt", "RhythmPoints", "StoryProgress" } do
		if data[key] ~= nil and not natural(data[key]) then
			return false
		end
	end
	if data.Receipts ~= nil then
		if type(data.Receipts) ~= "table" then
			return false
		end
		for purchaseId, grantedAt in data.Receipts do
			if type(purchaseId) ~= "string" or #purchaseId == 0 or not natural(grantedAt) then
				return false
			end
		end
	end
	if data.TutorialSeen ~= nil and type(data.TutorialSeen) ~= "boolean" then
		return false
	end
	if data.BestScores ~= nil then
		if type(data.BestScores) ~= "table" then
			return false
		end
		local count = 0
		for key, best in data.BestScores do
			count += 1
			if count > 500 or type(key) ~= "string" or #key == 0 or #key > 128 or type(best) ~= "table" then
				return false
			end
			if
				not natural(best.Score)
				or not natural(best.MaxCombo)
				or not natural(best.Misses)
				or not natural(best.PlayedAt)
			then
				return false
			end
			if not finite(best.Accuracy) or best.Accuracy < 0 or best.Accuracy > 100 then
				return false
			end
			if type(best.Grade) ~= "string" or #best.Grade == 0 or #best.Grade > 4 then
				return false
			end
		end
	end
	if data.Settings ~= nil then
		if type(data.Settings) ~= "table" then
			return false
		end
		local settings = data.Settings
		for _, key in { "ColorSet", "BorderSkin" } do
			if
				settings[key] ~= nil
				and (type(settings[key]) ~= "string" or #settings[key] == 0 or #settings[key] > 64)
			then
				return false
			end
		end
		for _, key in { "BackgroundChevron", "BackgroundTunnel", "BackgroundRays", "HitSound" } do
			if settings[key] ~= nil and type(settings[key]) ~= "boolean" then
				return false
			end
		end
		if settings.NoteScale ~= nil then
			if not finite(settings.NoteScale) or settings.NoteScale < 0.5 or settings.NoteScale > 2 then
				return false
			end
		end
		if settings.Volume ~= nil then
			if not finite(settings.Volume) or settings.Volume < 0 or settings.Volume > 1 then
				return false
			end
		end
	end
	return true
end

function PlayerData.Migrate(data: any)
	if type(data.RhythmPoints) ~= "number" then
		data.RhythmPoints = 0
	end
	if type(data.BestScores) ~= "table" then
		data.BestScores = {}
	end
	if type(data.StoryProgress) ~= "number" then
		data.StoryProgress = 0
	end
	if type(data.TutorialSeen) ~= "boolean" then
		data.TutorialSeen = false
	end
	local settings = data.Settings
	if type(settings) ~= "table" then
		settings = {}
		data.Settings = settings
	end
	if type(settings.ColorSet) ~= "string" then
		settings.ColorSet = defaultSettings.ColorSet
	end
	if type(settings.BorderSkin) ~= "string" then
		settings.BorderSkin = defaultSettings.BorderSkin
	end
	if type(settings.BackgroundChevron) ~= "boolean" then
		settings.BackgroundChevron = defaultSettings.BackgroundChevron
	end
	if type(settings.BackgroundTunnel) ~= "boolean" then
		settings.BackgroundTunnel = defaultSettings.BackgroundTunnel
	end
	if type(settings.BackgroundRays) ~= "boolean" then
		settings.BackgroundRays = defaultSettings.BackgroundRays
	end
	if type(settings.NoteScale) ~= "number" then
		settings.NoteScale = defaultSettings.NoteScale
	end
	if type(settings.Volume) ~= "number" then
		settings.Volume = defaultSettings.Volume
	end
	if type(settings.HitSound) ~= "boolean" then
		settings.HitSound = defaultSettings.HitSound
	end
end

return PlayerData
