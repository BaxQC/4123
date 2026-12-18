--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Charts = require(ReplicatedStorage.Charts)
local GameConfig = require(ReplicatedStorage.Config.GameConfig)
local Engine = require(script.Parent.Engine)

type NoteVisual = {
	Frame: Frame,
	Corner: UICorner,
	Stroke: UIStroke,
}

export type Field = {
	Playfield: Frame,
	NoteLayer: Frame,
	Active: { [number]: NoteVisual },
	Pool: { NoteVisual },
}

local TargetField = {}

local function createNote(noteLayer: Frame): NoteVisual
	local frame = Instance.new("Frame")
	frame.Name = "TravelingTarget"
	frame.AnchorPoint = Vector2.new(0.5, 0.5)
	frame.BackgroundColor3 = Color3.fromRGB(28, 12, 32)
	frame.BackgroundTransparency = 0.06
	frame.BorderSizePixel = 0
	frame.Visible = false
	frame.ZIndex = noteLayer.ZIndex + 2
	frame.Parent = noteLayer

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0.12, 0)
	corner.Parent = frame

	local stroke = Instance.new("UIStroke")
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Thickness = 4
	stroke.Color = Color3.fromRGB(218, 45, 224)
	stroke.Parent = frame

	return {
		Frame = frame,
		Corner = corner,
		Stroke = stroke,
	}
end

local function release(field: Field, index: number)
	local visual = field.Active[index]
	if not visual then
		return
	end
	field.Active[index] = nil
	visual.Frame.Visible = false
	table.insert(field.Pool, visual)
end

function TargetField.new(playfield: Frame, noteLayer: Frame): Field
	local oldViewport = playfield:FindFirstChild("PerspectiveView")
	if oldViewport then
		oldViewport:Destroy()
	end

	local backgroundLayers = playfield:FindFirstChild("BackgroundLayers")
	if backgroundLayers and backgroundLayers:IsA("GuiObject") then
		backgroundLayers.Visible = false
	end
	local gridHints = playfield:FindFirstChild("GridHints")
	if gridHints and gridHints:IsA("GuiObject") then
		gridHints.Visible = false
	end
	noteLayer.ZIndex = math.max(noteLayer.ZIndex, playfield.ZIndex + 2)

	return {
		Playfield = playfield,
		NoteLayer = noteLayer,
		Active = {},
		Pool = {},
	}
end

function TargetField.Clear(field: Field)
	for index in field.Active do
		release(field, index)
	end
	table.clear(field.Active)
end

function TargetField.Destroy(field: Field)
	TargetField.Clear(field)
	for _, visual in field.Pool do
		visual.Frame:Destroy()
	end
	table.clear(field.Pool)
end

function TargetField.ReleaseNote(field: Field, index: number)
	release(field, index)
end

function TargetField.Update(
	field: Field,
	notes: { Engine.NoteState },
	time: number,
	approachTime: number,
	palette: { Color3 },
	noteScale: number
)
	local area = field.Playfield.AbsoluteSize
	if area.X <= 0 or area.Y <= 0 then
		return
	end

	local paletteCount = math.max(1, #palette)
	local missTime = GameConfig.HitWindows.Miss
	local baseSize = area.X * GameConfig.NoteSize * noteScale

	for index, note in notes do
		if note.State == "pending" then
			local progress = (time - (note.Time - approachTime)) / approachTime
			if progress >= 0 and progress <= 1 + missTime / approachTime then
				local x, y, scale = Charts.NotePosition(note, time, approachTime)
				local color = palette[(note.Index - 1) % paletteCount + 1]
				local visual = field.Active[index] or table.remove(field.Pool) or createNote(field.NoteLayer)
				if not field.Active[index] then
					visual.Frame.Parent = field.NoteLayer
					field.Active[index] = visual
				end
				local size = baseSize * scale
				visual.Frame.Position = UDim2.fromScale(x, y)
				visual.Frame.Size = UDim2.fromOffset(size, size)
				visual.Frame.BackgroundColor3 = color:Lerp(Color3.fromRGB(5, 5, 7), 0.84)
				visual.Frame.Visible = true
				visual.Corner.CornerRadius = UDim.new(0.12, 0)
				visual.Stroke.Color = color
				visual.Stroke.Thickness = math.clamp(size * 0.055, 2, 7)
			elseif field.Active[index] then
				release(field, index)
			end
		elseif field.Active[index] then
			release(field, index)
		end
	end
end

return TargetField
