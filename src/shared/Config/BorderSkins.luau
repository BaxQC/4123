--!strict

export type BorderSkin = {
	Id: string,
	Name: string,
}

local list: { BorderSkin } = {
	{ Id = "none", Name = "none" },
	{ Id = "border", Name = "border" },
	{ Id = "corners", Name = "corners" },
	{ Id = "diamonds", Name = "diamonds" },
	{ Id = "dots", Name = "dots" },
	{ Id = "rounded", Name = "rounded" },
	{ Id = "roundedshort", Name = "roundedshort" },
	{ Id = "sides", Name = "sides" },
	{ Id = "small-corners", Name = "small-corners" },
	{ Id = "thick-corners", Name = "thick-corners" },
}

local byId: { [string]: BorderSkin } = {}
for _, skin in list do
	byId[skin.Id] = skin
end

local BorderSkins = {
	List = list,
	DefaultId = "none",
	Get = function(id: string): BorderSkin
		return byId[id] or byId.corners
	end,
	IsValid = function(id: string): boolean
		return byId[id] ~= nil
	end,
}

return BorderSkins
