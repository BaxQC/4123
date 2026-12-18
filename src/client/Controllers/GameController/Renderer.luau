--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local GameConfig = require(ReplicatedStorage.Config.GameConfig)
local Engine = require(script.Parent.Engine)
local TargetField = require(script.Parent.TargetField)

type TrailPoint = {
	X: number,
	Y: number,
}

export type Renderer = {
	Playfield: Frame,
	NoteLayer: Frame,
	Cursor: Frame,
	Field: TargetField.Field,
	Trail: { Frame },
	TrailPoints: { TrailPoint },
}

local Renderer = {}

function Renderer.new(playfield: Frame, noteLayer: Frame, cursor: Frame): Renderer
	local field = TargetField.new(playfield, noteLayer)
	local cursorStroke = cursor:FindFirstChildOfClass("UIStroke")
	if cursorStroke then
		cursorStroke.Transparency = 1
	end
	cursor.ZIndex = noteLayer.ZIndex + 3
	local trailFrames: { Frame } = {}
	local trailPoints: { TrailPoint } = {}
	for index = 1, 16 do
		local dot = Instance.new("Frame")
		dot.Name = "TrailDot"
		dot.AnchorPoint = Vector2.new(0.5, 0.5)
		dot.BorderSizePixel = 0
		dot.BackgroundColor3 = Color3.fromHSV(0.78, 0.92, 1)
		dot.ZIndex = noteLayer.ZIndex + 1
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(1, 0)
		corner.Parent = dot
		local size = math.max(2, 12 - (index - 1) * 0.62)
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
		Field = field,
		Trail = trailFrames,
		TrailPoints = trailPoints,
	}
end

function Renderer.Clear(renderer: Renderer)
	TargetField.Clear(renderer.Field)
	for _, child in renderer.NoteLayer:GetChildren() do
		if child.Name == "Pop" or child.Name == "ScorePop" or child.Name == "HitSpark" then
			child:Destroy()
		end
	end
	for _, dot in renderer.Trail do
		dot.Visible = false
	end
end

function Renderer.Destroy(renderer: Renderer)
	Renderer.Clear(renderer)
	TargetField.Destroy(renderer.Field)
	for _, dot in renderer.Trail do
		dot:Destroy()
	end
	table.clear(renderer.Trail)
	table.clear(renderer.TrailPoints)
end

function Renderer.ReleaseNote(renderer: Renderer, index: number)
	TargetField.ReleaseNote(renderer.Field, index)
end

function Renderer.Pop(
	renderer: Renderer,
	x: number,
	y: number,
	color: Color3,
	noteScale: number,
	scoreDelta: number,
	judgment: string
)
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

	local score = Instance.new("TextLabel")
	score.Name = "ScorePop"
	score.AnchorPoint = Vector2.new(0.5, 0.5)
	score.Position = UDim2.fromScale(x, math.max(0.08, y - 0.035))
	score.Size = UDim2.fromOffset(112, 24)
	score.BackgroundTransparency = 1
	score.BorderSizePixel = 0
	score.Font = Enum.Font.GothamBlack
	score.Text = string.format("+%d", scoreDelta)
	score.TextColor3 = if judgment == "Perfect"
		then Color3.fromRGB(255, 219, 132)
		else Color3.fromRGB(255, 255, 255)
	score.TextSize = 17
	score.TextStrokeColor3 = Color3.fromRGB(18, 12, 16)
	score.TextStrokeTransparency = 0.3
	score.ZIndex = 8
	score.Parent = renderer.NoteLayer
	local scoreTween =
		TweenService:Create(score, TweenInfo.new(0.42, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			Position = UDim2.fromScale(x, math.max(0.04, y - 0.13)),
			TextTransparency = 1,
			TextStrokeTransparency = 1,
		})
	scoreTween.Completed:Once(function()
		score:Destroy()
	end)
	scoreTween:Play()

	local burstDistance = math.max(16, area.X * 0.045)
	for index = 1, 8 do
		local angle = (index - 1) * math.pi / 4
		local particle = Instance.new("Frame")
		particle.Name = "HitSpark"
		particle.AnchorPoint = Vector2.new(0.5, 0.5)
		particle.Position = UDim2.fromScale(x, y)
		particle.Size = UDim2.fromOffset(if index % 2 == 0 then 5 else 7, if index % 2 == 0 then 5 else 7)
		particle.Rotation = if index % 2 == 0 then 45 else 0
		particle.BackgroundColor3 = if judgment == "Perfect" then Color3.fromRGB(255, 219, 132) else color
		particle.BorderSizePixel = 0
		particle.ZIndex = 7
		local particleCorner = Instance.new("UICorner")
		particleCorner.CornerRadius = UDim.new(0, 1)
		particleCorner.Parent = particle
		particle.Parent = renderer.NoteLayer
		local distanceX = math.cos(angle) * burstDistance
		local distanceY = math.sin(angle) * burstDistance
		local sparkTween = TweenService:Create(
			particle,
			TweenInfo.new(0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
			{
				Position = UDim2.new(x, distanceX, y, distanceY),
				Size = UDim2.fromOffset(1, 1),
				BackgroundTransparency = 1,
			}
		)
		sparkTween.Completed:Once(function()
			particle:Destroy()
		end)
		sparkTween:Play()
	end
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
	TargetField.Update(renderer.Field, notes, time, approachTime, palette, noteScale)

	local cursor = renderer.Cursor
	cursor.Visible = showCursor
	local cursorSize = area.X * 0.075
	cursor.Size = UDim2.fromOffset(cursorSize, cursorSize)
	if showCursor then
		cursor.Position = UDim2.fromScale(cursorX, cursorY)
		cursor.BackgroundColor3 = Color3.fromRGB(190, 104, 232)
	end

	local points = renderer.TrailPoints
	points[1].X = cursorX
	points[1].Y = cursorY
	for index = 2, #points do
		local point = points[index]
		local previous = points[index - 1]
		point.X += (previous.X - point.X) * 0.46
		point.Y += (previous.Y - point.Y) * 0.46
	end
	for index, dot in renderer.Trail do
		dot.Visible = showCursor
		if showCursor then
			local point = points[index]
			dot.Position = UDim2.fromScale(point.X, point.Y)
			local progress = (index - 1) / math.max(1, #renderer.Trail - 1)
			local size = math.max(2, area.X * 0.06 * (1 - progress * 0.94))
			dot.Size = UDim2.fromOffset(size, size)
			dot.BackgroundColor3 = Color3.fromHSV((0.78 + progress * 0.57) % 1, 0.92, 1)
			dot.BackgroundTransparency = 0.04 + progress * 0.78
		end
	end
end

return Renderer
