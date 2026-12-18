--!strict

local Visuals = {}

type Piece = {
	Frame: Frame,
	Corner: UICorner?,
	Stroke: UIStroke?,
}

local function piece(container: Instance, name: string): Piece?
	local child = container:FindFirstChild(name)
	if not child or not child:IsA("Frame") then
		return nil
	end
	local corner = child:FindFirstChildOfClass("UICorner") :: UICorner?
	if not corner then
		local newCorner = Instance.new("UICorner")
		newCorner.Parent = child
		corner = newCorner
	end
	return {
		Frame = child,
		Corner = corner,
		Stroke = child:FindFirstChildOfClass("UIStroke"),
	}
end

local function hide(item: Piece?)
	if item then
		item.Frame.Visible = false
	end
end

local function show(item: Piece?, color: Color3, thickness: number)
	if item then
		item.Frame.Visible = true
		item.Frame.BackgroundColor3 = color
		item.Frame.BorderSizePixel = 0
		item.Frame.BackgroundTransparency = 0
		if item.Stroke then
			item.Stroke.Enabled = false
		end
	end
end

local function setBar(
	item: Piece?,
	color: Color3,
	anchor: Vector2,
	position: UDim2,
	size: UDim2,
	radius: UDim,
	rotation: number?
)
	if not item then
		return
	end
	show(item, color, 0)
	item.Frame.AnchorPoint = anchor
	item.Frame.Position = position
	item.Frame.Size = size
	if item.Corner then
		item.Corner.CornerRadius = radius
	end
	if rotation then
		item.Frame.Rotation = rotation
	end
end

function Visuals.ApplyBorder(container: Instance, skinId: string, color: Color3)
	local base = piece(container, "Frame")
	local tlh = piece(container, "TLH")
	local tlv = piece(container, "TLV")
	local trh = piece(container, "TRH")
	local trv = piece(container, "TRV")
	local blh = piece(container, "BLH")
	local blv = piece(container, "BLV")
	local brh = piece(container, "BRH")
	local brv = piece(container, "BRV")
	local sideTop = piece(container, "SideTop")
	local sideBottom = piece(container, "SideBottom")
	local sideLeft = piece(container, "SideLeft")
	local sideRight = piece(container, "SideRight")
	local dotTL = piece(container, "DotTL")
	local dotTR = piece(container, "DotTR")
	local dotBL = piece(container, "DotBL")
	local dotBR = piece(container, "DotBR")

	local all = {
		base,
		tlh,
		tlv,
		trh,
		trv,
		blh,
		blv,
		brh,
		brv,
		sideTop,
		sideBottom,
		sideLeft,
		sideRight,
		dotTL,
		dotTR,
		dotBL,
		dotBR,
	}
	for _, item in all do
		hide(item)
	end

	if base then
		base.Frame.Rotation = 0
	end

	if skinId == "border" then
		if base then
			base.Frame.Visible = true
			base.Frame.BackgroundTransparency = 1
			base.Frame.Position = UDim2.fromScale(0, 0)
			base.Frame.AnchorPoint = Vector2.new(0, 0)
			base.Frame.Size = UDim2.fromScale(1, 1)
			if base.Corner then
				base.Corner.CornerRadius = UDim.new(0, 14)
			end
			local stroke = base.Stroke or Instance.new("UIStroke")
			stroke.Parent = base.Frame
			base.Stroke = stroke
			stroke.Enabled = true
			stroke.Color = color
			stroke.Thickness = 3
			stroke.Transparency = 0
		end
		return
	end

	local inset = 0
	local length = 0.16
	local thickness = 5
	local radius = UDim.new(0, 1)
	local dotsVisible = false
	local dotRotation = 0
	local dotSize = 9
	local dotInset = 0.012
	local sidesOnly = false

	if skinId == "corners" then
		length = 0.16
		thickness = 4
		radius = UDim.new(0, 1)
	elseif skinId == "rounded" then
		inset = 0.035
		length = 0.15
		thickness = 5
		radius = UDim.new(0.5, 0)
	elseif skinId == "roundedshort" then
		inset = 0.04
		length = 0.085
		thickness = 5
		radius = UDim.new(0.5, 0)
	elseif skinId == "small-corners" then
		length = 0.065
		thickness = 5
		radius = UDim.new(0, 1)
	elseif skinId == "thick-corners" then
		length = 0.17
		thickness = 8
		radius = UDim.new(0, 1)
	elseif skinId == "diamonds" then
		inset = 0.02
		length = 0.085
		thickness = 4
		radius = UDim.new(0.5, 0)
		dotsVisible = true
		dotRotation = 45
		dotSize = 9
		dotInset = 0.02
	elseif skinId == "dots" then
		dotsVisible = true
		dotRotation = 0
		dotSize = 9
		dotInset = 0.015
	elseif skinId == "sides" then
		sidesOnly = true
	end

	if sidesOnly then
		local sideThickness = 5
		setBar(
			sideLeft,
			color,
			Vector2.new(0, 0.5),
			UDim2.fromScale(0.02, 0.5),
			UDim2.new(0, sideThickness, 0.56, 0),
			UDim.new(0.5, 0)
		)
		setBar(
			sideRight,
			color,
			Vector2.new(0, 0.5),
			UDim2.fromScale(0.98, 0.5),
			UDim2.new(0, sideThickness, 0.56, 0),
			UDim.new(0.5, 0)
		)
		return
	end

	if dotsVisible then
		local function placeDot(item: Piece?, position: UDim2)
			if not item then
				return
			end
			show(item, color, 0)
			item.Frame.AnchorPoint = Vector2.new(0.5, 0.5)
			item.Frame.Position = position
			item.Frame.Size = UDim2.fromOffset(dotSize, dotSize)
			item.Frame.Rotation = dotRotation
			if item.Corner then
				item.Corner.CornerRadius = UDim.new(0.2, 0)
			end
		end
		placeDot(dotTL, UDim2.fromScale(dotInset, dotInset))
		placeDot(dotTR, UDim2.fromScale(1 - dotInset, dotInset))
		placeDot(dotBL, UDim2.fromScale(dotInset, 1 - dotInset))
		placeDot(dotBR, UDim2.fromScale(1 - dotInset, 1 - dotInset))
		if skinId == "dots" then
			return
		end
	end

	local rightInset = 1 - inset
	local bottomInset = 1 - inset

	local horizontalSize = UDim2.new(length, 0, 0, thickness)
	local verticalSize = UDim2.new(0, thickness, length, 0)

	setBar(tlh, color, Vector2.new(0, 0), UDim2.fromScale(inset, inset), horizontalSize, radius)
	setBar(trh, color, Vector2.new(1, 0), UDim2.fromScale(rightInset, inset), horizontalSize, radius)
	setBar(blh, color, Vector2.new(0, 1), UDim2.fromScale(inset, bottomInset), horizontalSize, radius)
	setBar(brh, color, Vector2.new(1, 1), UDim2.fromScale(rightInset, bottomInset), horizontalSize, radius)

	setBar(tlv, color, Vector2.new(0, 0), UDim2.fromScale(inset, inset), verticalSize, radius)
	setBar(trv, color, Vector2.new(1, 0), UDim2.fromScale(rightInset, inset), verticalSize, radius)
	setBar(blv, color, Vector2.new(0, 1), UDim2.fromScale(inset, bottomInset), verticalSize, radius)
	setBar(brv, color, Vector2.new(1, 1), UDim2.fromScale(rightInset, bottomInset), verticalSize, radius)
end

local function recolor(layer: Instance, accent: Color3)
	for _, descendant in layer:GetDescendants() do
		if descendant:IsA("Frame") then
			descendant.BackgroundColor3 = accent
		elseif descendant:IsA("UIStroke") then
			descendant.Color = accent
		end
	end
end

local function setLayer(layers: Instance, name: string, enabled: boolean, accent: Color3)
	local layer = layers:FindFirstChild(name)
	if not layer or not layer:IsA("GuiObject") then
		return
	end
	layer.Visible = enabled
	if enabled then
		recolor(layer, accent)
	end
end

function Visuals.ApplyBackgrounds(
	layers: Instance,
	chevron: boolean,
	tunnel: boolean,
	rays: boolean,
	accent: Color3
)
	setLayer(layers, "Chevrons", chevron, accent)
	setLayer(layers, "Tunnel", tunnel, accent)
	setLayer(layers, "Rays", rays, accent)
end

return Visuals
