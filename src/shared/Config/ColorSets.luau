--!strict

export type ColorSet = {
	Id: string,
	Name: string,
	Accent: Color3,
	Secondary: Color3,
	Background: Color3,
	Panel: Color3,
	Notes: { Color3 },
}

local list: { ColorSet } = {
	{
		Id = "Default",
		Name = "Rhythm",
		Accent = Color3.fromRGB(255, 77, 141),
		Secondary = Color3.fromRGB(255, 209, 102),
		Background = Color3.fromRGB(22, 9, 19),
		Panel = Color3.fromRGB(58, 20, 40),
		Notes = {
			Color3.fromRGB(255, 95, 162),
			Color3.fromRGB(255, 209, 102),
			Color3.fromRGB(77, 216, 255),
			Color3.fromRGB(180, 140, 255),
			Color3.fromRGB(224, 77, 255),
		},
	},
	{
		Id = "AdminsChoice",
		Name = "Admin's Choice",
		Accent = Color3.fromRGB(255, 47, 126),
		Secondary = Color3.fromRGB(236, 236, 236),
		Background = Color3.fromRGB(20, 16, 24),
		Panel = Color3.fromRGB(42, 34, 51),
		Notes = {
			Color3.fromRGB(255, 47, 126),
			Color3.fromRGB(236, 236, 236),
			Color3.fromRGB(138, 133, 148),
			Color3.fromRGB(255, 122, 89),
		},
	},
	{
		Id = "Apple",
		Name = "Apple",
		Accent = Color3.fromRGB(255, 107, 122),
		Secondary = Color3.fromRGB(155, 227, 164),
		Background = Color3.fromRGB(16, 24, 18),
		Panel = Color3.fromRGB(36, 53, 43),
		Notes = {
			Color3.fromRGB(155, 227, 164),
			Color3.fromRGB(255, 107, 122),
		},
	},
	{
		Id = "Arctic",
		Name = "Arctic",
		Accent = Color3.fromRGB(127, 211, 255),
		Secondary = Color3.fromRGB(243, 246, 250),
		Background = Color3.fromRGB(12, 20, 32),
		Panel = Color3.fromRGB(30, 50, 71),
		Notes = {
			Color3.fromRGB(243, 246, 250),
			Color3.fromRGB(127, 211, 255),
			Color3.fromRGB(74, 168, 224),
			Color3.fromRGB(207, 232, 255),
		},
	},
	{
		Id = "ArtistsChoice",
		Name = "Artist's Choice",
		Accent = Color3.fromRGB(79, 179, 155),
		Secondary = Color3.fromRGB(255, 182, 185),
		Background = Color3.fromRGB(14, 22, 24),
		Panel = Color3.fromRGB(31, 53, 50),
		Notes = {
			Color3.fromRGB(79, 179, 155),
			Color3.fromRGB(44, 107, 95),
			Color3.fromRGB(238, 242, 240),
			Color3.fromRGB(255, 182, 185),
			Color3.fromRGB(232, 112, 112),
			Color3.fromRGB(143, 45, 56),
		},
	},
	{
		Id = "AshsChoice",
		Name = "Ash's Choice",
		Accent = Color3.fromRGB(180, 140, 255),
		Secondary = Color3.fromRGB(255, 209, 102),
		Background = Color3.fromRGB(21, 16, 31),
		Panel = Color3.fromRGB(48, 37, 74),
		Notes = {
			Color3.fromRGB(255, 90, 95),
			Color3.fromRGB(168, 230, 161),
			Color3.fromRGB(255, 209, 102),
			Color3.fromRGB(180, 140, 255),
		},
	},
	{
		Id = "AutumnDaze",
		Name = "Autumn Daze",
		Accent = Color3.fromRGB(242, 165, 65),
		Secondary = Color3.fromRGB(217, 79, 61),
		Background = Color3.fromRGB(26, 17, 12),
		Panel = Color3.fromRGB(58, 36, 24),
		Notes = {
			Color3.fromRGB(181, 82, 59),
			Color3.fromRGB(242, 165, 65),
			Color3.fromRGB(111, 191, 63),
			Color3.fromRGB(165, 29, 36),
		},
	},
	{
		Id = "av",
		Name = "av",
		Accent = Color3.fromRGB(245, 197, 24),
		Secondary = Color3.fromRGB(139, 139, 139),
		Background = Color3.fromRGB(18, 17, 16),
		Panel = Color3.fromRGB(46, 44, 41),
		Notes = {
			Color3.fromRGB(139, 139, 139),
			Color3.fromRGB(245, 197, 24),
		},
	},
	{
		Id = "AzersChoice",
		Name = "Azer's Choice",
		Accent = Color3.fromRGB(255, 62, 165),
		Secondary = Color3.fromRGB(62, 166, 255),
		Background = Color3.fromRGB(18, 14, 34),
		Panel = Color3.fromRGB(42, 34, 80),
		Notes = {
			Color3.fromRGB(62, 166, 255),
			Color3.fromRGB(242, 244, 250),
			Color3.fromRGB(255, 62, 165),
			Color3.fromRGB(215, 217, 224),
		},
	},
	{
		Id = "Ballistic",
		Name = "Ballistic",
		Accent = Color3.fromRGB(255, 123, 46),
		Secondary = Color3.fromRGB(45, 212, 191),
		Background = Color3.fromRGB(18, 12, 22),
		Panel = Color3.fromRGB(51, 32, 58),
		Notes = {
			Color3.fromRGB(124, 92, 255),
			Color3.fromRGB(45, 212, 191),
			Color3.fromRGB(255, 176, 46),
			Color3.fromRGB(255, 90, 54),
			Color3.fromRGB(240, 240, 245),
		},
	},
}

local byId: { [string]: ColorSet } = {}
for _, colorSet in list do
	byId[colorSet.Id] = colorSet
end

local ColorSets = {
	List = list,
	DefaultId = "Default",
	Get = function(id: string): ColorSet
		return byId[id] or list[1]
	end,
	IsValid = function(id: string): boolean
		return byId[id] ~= nil
	end,
}

return ColorSets
