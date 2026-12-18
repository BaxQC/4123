--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Charts = require(ReplicatedStorage.Charts)
local GameConfig = require(ReplicatedStorage.Config.GameConfig)
local Engine = require(script.Parent.Engine)

type TrailPoint = {
	X: number,
	Y: number,
}

export type Renderer = {
	Playfield: Frame,
	NoteLayer: Frame,
	Cursor: Frame,
	Pool: { Frame },
	Active: { [number]: Frame },
	Trail: { Frame },
	TrailPoints: { TrailPoint },
}

local Renderer = {}

local function acquire(renderer: Renderer): Frame
	local pooled = table.remove(renderer.Pool)
	if pooled then
		pooled.Visible = true
		return pooled
	end
	local frame = Instance.new("Frame")
	frame.Name = "Note"
	frame.AnchorPoint = Vector2.new(0.5, 0.5)
	frame.BorderSizePixel = 0
	frame.ZIndex = 3
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0.22, 0)
	corner.Parent = frame
	local stroke = Instance.new("UIStroke")
	stroke.Thickness = 4
	stroke.LineJoinMode = Enum.LineJoinMode.Round
	stroke.Parent = frame
	frame.Parent = renderer.NoteLayer
	return frame
end

local function release(renderer: Renderer, index: number)
	local frame = renderer.Active[index]
	if not frame then
		return
	end
	renderer.Active[index] = nil
	frame.Visible = false
	table.insert(renderer.Pool, frame)
end

function Renderer.new(playfield: Frame, noteLayer: Frame, cursor: Frame): Renderer
	local trailFrames: { Frame } = {}
	local trailPoints: { TrailPoint } = {}
	for index = 1, 6 do
		local dot = Instance.new("Frame")
		dot.Name = "TrailDot"
		dot.AnchorPoint = Vector2.new(0.5, 0.5)
		dot.BorderSizePixel = 0
		dot.BackgroundColor3 = Color3.fromRGB(255, 95, 162)
		dot.ZIndex = 2
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(1, 0)
		corner.Parent = dot
		local size = 22 - index * 2
		dot.Size = UDim2.fromOffset(size, size)
		dot.Position = UDim2.fromScale(0.5, 0.5)
		dot.Visible = false
		dot.Parent = noteLayer
		trailFrames[index] = dot
		trailPoints[index] = { X = 0.5, Y = 0.5 }
	end
	return {
		Playfield = playfield,
		NoteLayer = noteLayer,
		Cursor = cursor,
		Pool = {},
		Active = {},
		Trail = trailFrames,
		TrailPoints = trailPoints,
	}
end

function Renderer.Clear(renderer: Renderer)
	for index in renderer.Active do
		release(renderer, index)
	end
	table.clear(renderer.Active)
	for _, child in renderer.NoteLayer:GetChildren() do
		if child.Name == "Pop" then
			child:Destroy()
		end
	end
	for _, dot in renderer.Trail do
		dot.Visible = false
	end
end

function Renderer.Destroy(renderer: Renderer)
	Renderer.Clear(renderer)
	for _, frame in renderer.Pool do
		frame:Destroy()
	end
	for _, dot in renderer.Trail do
		dot:Destroy()
	end
	table.clear(renderer.Pool)
	table.clear(renderer.Trail)
	table.clear(renderer.TrailPoints)
end

function Renderer.ReleaseNote(renderer: Renderer, index: number)
	release(renderer, index)
end

function Renderer.Pop(renderer: Renderer, x: number, y: number, color: Color3, noteScale: number)
	local area = renderer.Playfield.AbsoluteSize
	if area.X <= 0 then
		return
	end
	local baseSize = area.X * GameConfig.NoteSize * noteScale
	local pop = Instance.new("Frame")
	pop.Name = "Pop"
	pop.AnchorPoint = Vector2.new(0.5, 0.5)
	pop.Position = UDim2.fromScale(x, y)
	pop.Size = UDim2.fromOffset(baseSize, baseSize)
	pop.BackgroundTransparency = 1
	pop.BorderSizePixel = 0
	pop.ZIndex = 4
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0.22, 0)
	corner.Parent = pop
	local stroke = Instance.new("UIStroke")
	stroke.Color = color
	stroke.Thickness = 4
	stroke.Transparency = 0
	stroke.Parent = pop
	pop.Parent = renderer.NoteLayer
	local tween = TweenService:Create(
		pop,
		TweenInfo.new(0.24, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
		{ Size = UDim2.fromOffset(baseSize * 1.7, baseSize * 1.7), BackgroundTransparency = 1 }
	)
	local strokeTween = TweenService:Create(
		stroke,
		TweenInfo.new(0.24, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
		{ Transparency = 1, Thickness = 1 }
	)
	tween:Play()
	strokeTween:Play()
	tween.Completed:Connect(function()
		pop:Destroy()
	end)
end

function Renderer.Update(
	renderer: Renderer,
	notes: { Engine.NoteState },
	time: number,
	approachTime: number,
	palette: { Color3 },
	noteScale: number,
	cursorX: number,
	cursorY: number,
	showCursor: boolean
)
	local area = renderer.Playfield.AbsoluteSize
	if area.X <= 0 then
		return
	end
	local baseSize = area.X * GameConfig.NoteSize * noteScale
	local paletteCount = math.max(1, #palette)
	local missTime = GameConfig.HitWindows.Miss

	for index, note in notes do
		if note.State == "pending" then
			local rel = (time - (note.Time - approachTime)) / approachTime
			if rel >= 0 and rel <= 1 + missTime / approachTime then
				local x, y, scale = Charts.NotePosition(note, time, approachTime)
				local size = baseSize * scale
				local color = palette[(note.Index - 1) % paletteCount + 1]

				local frame = renderer.Active[index]
				if not frame then
					frame = acquire(renderer)
					renderer.Active[index] = frame
				end
				frame.Position = UDim2.fromScale(x, y)
				frame.Size = UDim2.fromOffset(size, size)
				frame.BackgroundColor3 = color
				frame.BackgroundTransparency = 1
				local stroke = frame:FindFirstChildOfClass("UIStroke")
				if stroke then
					stroke.Color = color
					stroke.Thickness = math.max(2, 4 * scale)
					stroke.Transparency = 0.16
				end
			elseif renderer.Active[index] then
				release(renderer, index)
			end
		elseif renderer.Active[index] then
			release(renderer, index)
		end
	end

	local cursor = renderer.Cursor
	cursor.Visible = showCursor
	if showCursor then
		cursor.Position = UDim2.fromScale(cursorX, cursorY)
		if palette[1] then
			cursor.BackgroundColor3 = palette[1]
		end
	end

	local points = renderer.TrailPoints
	points[1].X = cursorX
	points[1].Y = cursorY
	for index = 2, #points do
		local point = points[index]
		local previous = points[index - 1]
		point.X += (previous.X - point.X) * 0.45
		point.Y += (previous.Y - point.Y) * 0.45
	end
	for index, dot in renderer.Trail do
		dot.Visible = showCursor
		if showCursor then
			local point = points[index]
			dot.Position = UDim2.fromScale(point.X, point.Y)
			if palette[1] then
				dot.BackgroundColor3 = palette[1]
			end
			dot.BackgroundTransparency = 0.25 + index * 0.1
		end
	end
end

return Renderer
