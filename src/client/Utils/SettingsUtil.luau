--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Packets = require(ReplicatedStorage.Packets)

export type Settings = {
	ColorSet: string,
	BorderSkin: string,
	BackgroundChevron: boolean,
	BackgroundTunnel: boolean,
	BackgroundRays: boolean,
	NoteScale: number,
	Volume: number,
	HitSound: boolean,
	TutorialSeen: boolean,
}

local defaults: Settings = {
	ColorSet = "Default",
	BorderSkin = "corners",
	BackgroundChevron = true,
	BackgroundTunnel = false,
	BackgroundRays = true,
	NoteScale = 1,
	Volume = 0.8,
	HitSound = true,
	TutorialSeen = false,
}

local SettingsUtil = {
	Defaults = table.freeze(defaults),
}

function SettingsUtil.Get(controllers: { [string]: any }): Settings
	local dataController = controllers.DataController
	if not dataController then
		return table.clone(defaults)
	end
	local result: any = table.clone(defaults)
	local data = dataController:Get({ "Settings" })
	if type(data) == "table" then
		for key, value in data do
			if result[key] ~= nil and type(value) == type(result[key]) then
				result[key] = value
			end
		end
	end
	result.TutorialSeen = dataController:Get({ "TutorialSeen" }) == true
	result.NoteScale = math.clamp(result.NoteScale, 0.7, 1.3)
	result.Volume = math.clamp(result.Volume, 0, 1)
	return result :: Settings
end

function SettingsUtil.Save(controllers: { [string]: any }, settings: Settings): boolean
	local _ = controllers
	local ok = Packets.SaveSettings:Fire(
		settings.ColorSet,
		settings.BorderSkin,
		settings.BackgroundChevron,
		settings.BackgroundTunnel,
		settings.BackgroundRays,
		settings.NoteScale,
		settings.Volume,
		settings.HitSound,
		settings.TutorialSeen
	)
	return ok == true
end

return SettingsUtil
