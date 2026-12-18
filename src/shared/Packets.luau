--!strict

local Packet = require(script.Parent.Packet)

local Packets = {
	Ping = Packet("Ping"):Response(Packet.NumberF64):RateLimit(5, 1),
	SubmitScore = Packet(
		"SubmitScore",
		Packet.String,
		Packet.String,
		Packet.NumberF64,
		Packet.NumberF64,
		Packet.NumberF64,
		Packet.NumberF64,
		Packet.String
	):Response(Packet.Boolean8, Packet.Boolean8, Packet.NumberF64):RateLimit(10, 5),
	SaveSettings = Packet(
		"SaveSettings",
		Packet.String,
		Packet.String,
		Packet.Boolean8,
		Packet.Boolean8,
		Packet.Boolean8,
		Packet.NumberF64,
		Packet.NumberF64,
		Packet.Boolean8,
		Packet.Boolean8
	):Response(Packet.Boolean8):RateLimit(30, 1),
}

return Packets
