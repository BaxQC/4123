--!strict

export type BackgroundEffect = {
	Id: string,
	Name: string,
	Description: string,
	Key: string,
}

local list: { BackgroundEffect } = {
	{
		Id = "Chevron",
		Name = "Chevron BG",
		Description = "Chevron pattern",
		Key = "BackgroundChevron",
	},
	{
		Id = "Tunnel",
		Name = "Tunnel BG",
		Description = "Tunnel depth",
		Key = "BackgroundTunnel",
	},
	{
		Id = "Rays",
		Name = "Rays",
		Description = "Light rays",
		Key = "BackgroundRays",
	},
}

return table.freeze(list)
