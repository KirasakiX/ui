local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local CoreGui = game:GetService("CoreGui")
local Players = game:GetService("Players")

local LocalPlayer = Players.LocalPlayer

local Library = {}
Library.__index = Library
Library.Flags = {}

local WindowClass = {}
WindowClass.__index = WindowClass

local TabClass = {}
TabClass.__index = TabClass

local SectionClass = {}
SectionClass.__index = SectionClass

local ToggleClass = {}
ToggleClass.__index = ToggleClass

local SliderClass = {}
SliderClass.__index = SliderClass

local DropdownClass = {}
DropdownClass.__index = DropdownClass

local InputClass = {}
InputClass.__index = InputClass

local Theme = {
	Charcoal = Color3.fromRGB(22, 24, 28),
	Sidebar = Color3.fromRGB(17, 19, 23),
	Surface = Color3.fromRGB(29, 32, 38),
	SurfaceHover = Color3.fromRGB(39, 43, 51),
	Accent = Color3.fromRGB(0, 215, 255),
	AccentSoft = Color3.fromRGB(130, 240, 255),
	Secondary = Color3.fromRGB(255, 200, 45),
	SecondaryDark = Color3.fromRGB(56, 44, 14),
	Text = Color3.fromRGB(240, 245, 250),
	TextMuted = Color3.fromRGB(168, 178, 192),
	TextDim = Color3.fromRGB(118, 128, 144),
	Danger = Color3.fromRGB(232, 56, 76),
	DangerSoft = Color3.fromRGB(255, 112, 128),
	Success = Color3.fromRGB(48, 232, 124),
	Track = Color3.fromRGB(35, 39, 47),
	Border = Color3.fromRGB(54, 62, 74),
}

local State = {
	Connections = {},
	Guis = {},
	NotifyGui = nil,
	NotifyHolder = nil,
	ActiveWindow = nil,
	AssetCache = {},
	Config = {
		Name = "Z-01 HUB",
		Tag = "PREMIUM",
		BackgroundImage = "",
		BackgroundTransparency = 0.2,
		ToggleKey = Enum.KeyCode.RightControl,
		AccentColor = Theme.Accent,
		SecondaryColor = Theme.Secondary,
	},
}

local function RegisterConnection(conn)
	if conn then
		table.insert(State.Connections, conn)
	end
	return conn
end

local function RegisterGui(gui)
	if gui then
		table.insert(State.Guis, gui)
	end
	return gui
end

local function MountScreenGui(gui)
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling

	local okCustom = pcall(function()
		if type(gethui) == "function" then
			local container = gethui()
			if container then
				gui.Parent = container
			end
		end
	end)
	if okCustom and gui.Parent then
		return true
	end

	local okCore = pcall(function()
		gui.Parent = CoreGui
	end)
	if okCore and gui.Parent then
		return true
	end

	local okPlayer = pcall(function()
		local player = Players.LocalPlayer
		if player then
			local pg = player:FindFirstChild("PlayerGui") or player:WaitForChild("PlayerGui", 5)
			if pg then
				gui.Parent = pg
			end
		end
	end)
	return okPlayer and gui.Parent ~= nil
end

local function PurgeOldGuis()
	local names = {
		"Z01_CharcoalHUD_Main",
		"Z01_CharcoalHUD_Toggle",
		"Z01_CharcoalHUD_Notify",
	}
	local containers = {}
	pcall(function()
		if type(gethui) == "function" then
			local h = gethui()
			if h then
				table.insert(containers, h)
			end
		end
	end)
	pcall(function()
		table.insert(containers, CoreGui)
	end)
	pcall(function()
		if Players.LocalPlayer then
			local pg = Players.LocalPlayer:FindFirstChild("PlayerGui")
			if pg then
				table.insert(containers, pg)
			end
		end
	end)
	for _, container in ipairs(containers) do
		for _, n in ipairs(names) do
			pcall(function()
				local old = container:FindFirstChild(n)
				if old then
					old:Destroy()
				end
			end)
		end
	end
end

local function ResolveBackgroundAsset(source)
	if type(source) ~= "string" then
		return ""
	end
	local trimmed = string.match(source, "^%s*(.-)%s*$")
	if trimmed == "" then
		return ""
	end
	if string.sub(trimmed, 1, 13) == "rbxassetid://" or string.sub(trimmed, 1, 16) == "rbxasset://" then
		return trimmed
	end
	if string.match(trimmed, "^%d+$") then
		return "rbxassetid://" .. trimmed
	end
	if string.sub(trimmed, 1, 7) == "http://" or string.sub(trimmed, 1, 8) == "https://" then
		if State.AssetCache[trimmed] then
			return State.AssetCache[trimmed]
		end
		local resolved = ""
		pcall(function()
			if type(makefolder) == "function" and type(writefile) == "function" and type(game.HttpGet) == "function" then
				pcall(makefolder, "Z01_HUD_Cache")
				local ext = string.match(trimmed, "%.([%w]+)[%?%#]?.*$") or "png"
				ext = string.lower(ext)
				if ext ~= "png" and ext ~= "jpg" and ext ~= "jpeg" and ext ~= "webp" then
					ext = "png"
				end
				local fileName = "Z01_HUD_Cache/bg_" .. tostring(math.abs(#trimmed * 1315423911 + string.byte(trimmed, 1) * 97 + string.byte(trimmed, -1) * 193)) .. "." .. ext
				local body = game:HttpGet(trimmed)
				if body and #body > 0 then
					writefile(fileName, body)
					if type(getcustomasset) == "function" then
						resolved = getcustomasset(fileName)
					elseif type(getsynasset) == "function" then
						resolved = getsynasset(fileName)
					end
				end
			end
		end)
		if resolved ~= "" then
			State.AssetCache[trimmed] = resolved
			return resolved
		end
		return trimmed
	end
	return trimmed
end

local function Tween(obj, duration, props, style, dir)
	local info = TweenInfo.new(
		duration or 0.2,
		style or Enum.EasingStyle.Quint,
		dir or Enum.EasingDirection.Out
	)
	local tw = TweenService:Create(obj, info, props)
	tw:Play()
	return tw
end

local function Corner(parent, radius)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, radius or 8)
	c.Parent = parent
	return c
end

local function PillCorner(parent)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(1, 0)
	c.Parent = parent
	return c
end

local function Stroke(parent, color, thickness, transparency, mode)
	local s = Instance.new("UIStroke")
	s.Color = color or Theme.Accent
	s.Thickness = thickness or 1.2
	s.Transparency = transparency or 0.25
	s.ApplyStrokeMode = mode or Enum.ApplyStrokeMode.Border
	s.Parent = parent
	return s
end

local function Padding(parent, l, r, t, b)
	local p = Instance.new("UIPadding")
	p.PaddingLeft = UDim.new(0, l or 0)
	p.PaddingRight = UDim.new(0, r or 0)
	p.PaddingTop = UDim.new(0, t or 0)
	p.PaddingBottom = UDim.new(0, b or 0)
	p.Parent = parent
	return p
end

local function ListLayout(parent, gap, direction, hAlign, vAlign, sortOrder)
	local l = Instance.new("UIListLayout")
	l.Padding = UDim.new(0, gap or 6)
	l.FillDirection = direction or Enum.FillDirection.Vertical
	l.HorizontalAlignment = hAlign or Enum.HorizontalAlignment.Left
	l.VerticalAlignment = vAlign or Enum.VerticalAlignment.Top
	l.SortOrder = sortOrder or Enum.SortOrder.LayoutOrder
	l.Parent = parent
	return l
end

local function Gradient(parent, c0, c1, c2, rotation)
	local g = Instance.new("UIGradient")
	if c2 then
		g.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, c0),
			ColorSequenceKeypoint.new(0.5, c1),
			ColorSequenceKeypoint.new(1, c2),
		})
	else
		g.Color = ColorSequence.new(c0, c1)
	end
	g.Rotation = rotation or 0
	g.Parent = parent
	return g
end

local function Ripple(button, color, zIndex)
	button.ClipsDescendants = true
	button.MouseButton1Down:Connect(function(x, y)
		local absPos = button.AbsolutePosition
		local localX = x - absPos.X
		local localY = y - absPos.Y
		local wave = Instance.new("Frame")
		wave.AnchorPoint = Vector2.new(0.5, 0.5)
		wave.Position = UDim2.fromOffset(localX, localY)
		wave.Size = UDim2.fromOffset(6, 6)
		wave.BackgroundColor3 = color or Theme.Accent
		wave.BackgroundTransparency = 0.55
		wave.BorderSizePixel = 0
		wave.ZIndex = zIndex or (button.ZIndex + 2)
		wave.Parent = button
		PillCorner(wave)
		local maxSpan = math.max(button.AbsoluteSize.X, button.AbsoluteSize.Y) * 2.2
		local tw = Tween(wave, 0.42, {
			Size = UDim2.fromOffset(maxSpan, maxSpan),
			BackgroundTransparency = 1,
		}, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
		tw.Completed:Connect(function()
			if wave and wave.Parent then
				wave:Destroy()
			end
		end)
	end)
end

local function MakeDraggable(handle, target, onTap, dragThreshold)
	local dragging = false
	local moved = false
	local activeInput = nil
	local startCursor = Vector3.zero
	local startTargetPos = target.Position
	local threshold = dragThreshold or 7

	handle.InputBegan:Connect(function(input)
		local t = input.UserInputType
		if t == Enum.UserInputType.MouseButton1 or t == Enum.UserInputType.Touch then
			dragging = true
			moved = false
			activeInput = input
			startCursor = input.Position
			startTargetPos = target.Position
		end
	end)

	handle.InputEnded:Connect(function(input)
		if dragging and input == activeInput then
			dragging = false
			activeInput = nil
			if not moved and onTap then
				task.spawn(onTap)
			end
		end
	end)

	RegisterConnection(UserInputService.InputChanged:Connect(function(input)
		if not dragging then
			return
		end
		local t = input.UserInputType
		if t ~= Enum.UserInputType.MouseMovement and t ~= Enum.UserInputType.Touch then
			return
		end
		if activeInput and input.UserInputType ~= activeInput.UserInputType then
			return
		end
		local delta = input.Position - startCursor
		if delta.Magnitude > threshold then
			moved = true
		end
		target.Position = UDim2.new(
			startTargetPos.X.Scale,
			startTargetPos.X.Offset + delta.X,
			startTargetPos.Y.Scale,
			startTargetPos.Y.Offset + delta.Y
		)
	end))
end

local function BuildGearRing(parent, size, teethCount, toothW, toothH, colorA, colorB, zIndex)
	local ring = Instance.new("Frame")
	ring.AnchorPoint = Vector2.new(0.5, 0.5)
	ring.Position = UDim2.fromScale(0.5, 0.5)
	ring.Size = UDim2.fromOffset(size, size)
	ring.BackgroundTransparency = 1
	ring.ZIndex = zIndex
	ring.Parent = parent

	local hub = Instance.new("Frame")
	hub.AnchorPoint = Vector2.new(0.5, 0.5)
	hub.Position = UDim2.fromScale(0.5, 0.5)
	hub.Size = UDim2.new(1, -toothH * 1.5, 1, -toothH * 1.5)
	hub.BackgroundTransparency = 1
	hub.ZIndex = zIndex
	hub.Parent = ring
	PillCorner(hub)
	local hubStroke = Stroke(hub, Color3.new(1, 1, 1), 1.8, 0.15)
	Gradient(hubStroke, colorA, colorB, colorA, 0)

	local radius = size * 0.5 - toothH * 0.45
	for i = 1, teethCount do
		local deg = (i - 1) * (360 / teethCount)
		local rad = math.rad(deg)
		local tooth = Instance.new("Frame")
		tooth.AnchorPoint = Vector2.new(0.5, 0.5)
		tooth.Size = UDim2.fromOffset(toothW, toothH)
		tooth.Position = UDim2.fromOffset(
			size * 0.5 + math.cos(rad) * radius,
			size * 0.5 + math.sin(rad) * radius
		)
		tooth.Rotation = deg + 90
		tooth.BackgroundColor3 = (i % 2 == 0) and colorB or colorA
		tooth.BackgroundTransparency = 0.08
		tooth.BorderSizePixel = 0
		tooth.ZIndex = zIndex + 1
		tooth.Parent = ring
		Corner(tooth, 2)
	end

	return ring
end

local function BuildCyberBackdrop(parent, accent, secondary)
	local root = Instance.new("Frame")
	root.Name = "CyberGridOverlay"
	root.Size = UDim2.fromScale(1, 1)
	root.BackgroundTransparency = 1
	root.BorderSizePixel = 0
	root.ZIndex = 2
	root.Parent = parent

	for i = 1, 11 do
		local v = Instance.new("Frame")
		v.Position = UDim2.new(i / 12, 0, 0, 0)
		v.Size = UDim2.new(0, 1, 1, 0)
		v.BackgroundColor3 = accent
		v.BackgroundTransparency = 0.94
		v.BorderSizePixel = 0
		v.ZIndex = 2
		v.Parent = root
	end

	for j = 1, 7 do
		local h = Instance.new("Frame")
		h.Position = UDim2.new(0, 0, j / 8, 0)
		h.Size = UDim2.new(1, 0, 0, 1)
		h.BackgroundColor3 = accent
		h.BackgroundTransparency = 0.94
		h.BorderSizePixel = 0
		h.ZIndex = 2
		h.Parent = root
	end

	local ring = Instance.new("Frame")
	ring.AnchorPoint = Vector2.new(0.5, 0.5)
	ring.Position = UDim2.new(0.76, 0, 0.64, 0)
	ring.Size = UDim2.fromOffset(186, 186)
	ring.BackgroundTransparency = 1
	ring.ZIndex = 2
	ring.Parent = root
	PillCorner(ring)
	local rStroke = Stroke(ring, Color3.new(1, 1, 1), 1.3, 0.85)
	Gradient(rStroke, accent, secondary, accent, 30)

	local diamond = Instance.new("Frame")
	diamond.AnchorPoint = Vector2.new(0.5, 0.5)
	diamond.Position = UDim2.fromScale(0.5, 0.5)
	diamond.Size = UDim2.fromOffset(122, 122)
	diamond.Rotation = 45
	diamond.BackgroundTransparency = 1
	diamond.ZIndex = 2
	diamond.Parent = ring
	Corner(diamond, 18)
	Stroke(diamond, secondary, 1.1, 0.88)

	local traceX = Instance.new("Frame")
	traceX.Position = UDim2.new(0.05, 0, 0.88, 0)
	traceX.Size = UDim2.new(0.42, 0, 0, 2)
	traceX.BackgroundColor3 = accent
	traceX.BackgroundTransparency = 0.88
	traceX.BorderSizePixel = 0
	traceX.ZIndex = 2
	traceX.Parent = root

	local traceY = Instance.new("Frame")
	traceY.Position = UDim2.new(0.47, 0, 0.75, 0)
	traceY.Size = UDim2.new(0, 2, 0.13, 0)
	traceY.BackgroundColor3 = accent
	traceY.BackgroundTransparency = 0.88
	traceY.BorderSizePixel = 0
	traceY.ZIndex = 2
	traceY.Parent = root

	return ring, diamond
end

local function EnsureNotifyHolder()
	if State.NotifyGui and State.NotifyGui.Parent and State.NotifyHolder and State.NotifyHolder.Parent then
		return State.NotifyHolder
	end
	local gui = Instance.new("ScreenGui")
	gui.Name = "Z01_CharcoalHUD_Notify"
	gui.DisplayOrder = 2147483645
	MountScreenGui(gui)
	RegisterGui(gui)

	local holder = Instance.new("Frame")
	holder.Name = "NotifyList"
	holder.AnchorPoint = Vector2.new(1, 1)
	holder.Position = UDim2.new(1, -18, 1, -18)
	holder.Size = UDim2.fromOffset(306, 440)
	holder.BackgroundTransparency = 1
	holder.ZIndex = 500
	holder.Parent = gui
	ListLayout(holder, 8, Enum.FillDirection.Vertical, Enum.HorizontalAlignment.Right, Enum.VerticalAlignment.Bottom)

	State.NotifyGui = gui
	State.NotifyHolder = holder
	return holder
end

function Library:Notify(opts)
	opts = opts or {}
	local holder = EnsureNotifyHolder()
	local title = tostring(opts.Title or "Notification")
	local content = tostring(opts.Content or "")
	local duration = tonumber(opts.Duration) or 3
	local accent = State.Config.AccentColor
	local secondary = State.Config.SecondaryColor

	local card = Instance.new("Frame")
	card.Size = UDim2.fromOffset(296, 70)
	card.Position = UDim2.fromOffset(340, 0)
	card.BackgroundColor3 = Theme.Charcoal
	card.BackgroundTransparency = 0.12
	card.BorderSizePixel = 0
	card.ClipsDescendants = true
	card.ZIndex = 505
	card.Parent = holder
	Corner(card, 10)
	local st = Stroke(card, Color3.new(1, 1, 1), 1.4, 0.18)
	Gradient(st, accent, secondary, accent, 0)

	local bar = Instance.new("Frame")
	bar.Position = UDim2.fromOffset(6, 6)
	bar.Size = UDim2.new(0, 4, 1, -12)
	bar.BackgroundColor3 = secondary
	bar.BorderSizePixel = 0
	bar.ZIndex = 506
	bar.Parent = card
	PillCorner(bar)

	local tLbl = Instance.new("TextLabel")
	tLbl.Position = UDim2.fromOffset(18, 8)
	tLbl.Size = UDim2.new(1, -28, 0, 18)
	tLbl.BackgroundTransparency = 1
	tLbl.Text = title
	tLbl.Font = Enum.Font.GothamBlack
	tLbl.TextSize = 12
	tLbl.TextColor3 = accent
	tLbl.TextXAlignment = Enum.TextXAlignment.Left
	tLbl.ZIndex = 506
	tLbl.Parent = card

	local cLbl = Instance.new("TextLabel")
	cLbl.Position = UDim2.fromOffset(18, 27)
	cLbl.Size = UDim2.new(1, -28, 0, 34)
	cLbl.BackgroundTransparency = 1
	cLbl.Text = content
	cLbl.Font = Enum.Font.GothamMedium
	cLbl.TextSize = 11
	cLbl.TextColor3 = Theme.Text
	cLbl.TextWrapped = true
	cLbl.TextXAlignment = Enum.TextXAlignment.Left
	cLbl.TextYAlignment = Enum.TextYAlignment.Top
	cLbl.ZIndex = 506
	cLbl.Parent = card

	local track = Instance.new("Frame")
	track.Position = UDim2.new(0, 0, 1, -3)
	track.Size = UDim2.new(1, 0, 0, 3)
	track.BackgroundColor3 = Theme.Track
	track.BorderSizePixel = 0
	track.ZIndex = 507
	track.Parent = card

	local fill = Instance.new("Frame")
	fill.Size = UDim2.fromScale(1, 1)
	fill.BackgroundColor3 = accent
	fill.BorderSizePixel = 0
	fill.ZIndex = 508
	fill.Parent = track

	Tween(card, 0.34, { Position = UDim2.fromOffset(0, 0) }, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
	Tween(fill, duration, { Size = UDim2.new(0, 0, 1, 0) }, Enum.EasingStyle.Linear, Enum.EasingDirection.In)

	task.delay(duration, function()
		if card and card.Parent then
			local tw = Tween(card, 0.26, {
				Position = UDim2.fromOffset(340, 0),
				BackgroundTransparency = 1,
			}, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			tw.Completed:Connect(function()
				if card and card.Parent then
					card:Destroy()
				end
			end)
		end
	end)
end

local function CreateFloatingToggle(config, onToggle)
	local gui = Instance.new("ScreenGui")
	gui.Name = "Z01_CharcoalHUD_Toggle"
	gui.DisplayOrder = 2147483647
	MountScreenGui(gui)
	RegisterGui(gui)

	local holder = Instance.new("Frame")
	holder.Name = "FloatingToggle"
	holder.AnchorPoint = Vector2.new(0.5, 0)
	holder.Position = UDim2.new(0.5, 0, 0, 18)
	holder.Size = UDim2.fromOffset(92, 92)
	holder.BackgroundTransparency = 1
	holder.Visible = true
	holder.ZIndex = 900
	holder.Parent = gui

	local scale = Instance.new("UIScale")
	scale.Scale = 1
	scale.Parent = holder

	local servoRing = Instance.new("Frame")
	servoRing.AnchorPoint = Vector2.new(0.5, 0.5)
	servoRing.Position = UDim2.fromScale(0.5, 0.5)
	servoRing.Size = UDim2.fromOffset(88, 88)
	servoRing.BackgroundTransparency = 1
	servoRing.ZIndex = 901
	servoRing.Parent = holder
	PillCorner(servoRing)
	local servoStroke = Stroke(servoRing, Color3.new(1, 1, 1), 1.6, 0.35)
	local servoGrad = Gradient(servoStroke, config.AccentColor, config.SecondaryColor, config.AccentColor, 0)

	local gearOuter = BuildGearRing(holder, 84, 14, 5, 7, config.AccentColor, config.SecondaryColor, 902)
	local gearInner = BuildGearRing(holder, 68, 8, 4, 5, config.SecondaryColor, config.AccentColor, 904)

	local clampArms = {}
	for i = 1, 4 do
		local armPivot = Instance.new("Frame")
		armPivot.AnchorPoint = Vector2.new(0.5, 0.5)
		armPivot.Position = UDim2.fromScale(0.5, 0.5)
		armPivot.Size = UDim2.fromOffset(92, 92)
		armPivot.Rotation = (i - 1) * 90 + 45
		armPivot.BackgroundTransparency = 1
		armPivot.ZIndex = 906
		armPivot.Parent = holder

		local strut = Instance.new("Frame")
		strut.AnchorPoint = Vector2.new(0.5, 0)
		strut.Position = UDim2.new(0.5, 0, 0, 0)
		strut.Size = UDim2.fromOffset(4, 12)
		strut.BackgroundColor3 = config.SecondaryColor
		strut.BorderSizePixel = 0
		strut.ZIndex = 907
		strut.Parent = armPivot
		Corner(strut, 2)

		local piston = Instance.new("Frame")
		piston.AnchorPoint = Vector2.new(0.5, 0)
		piston.Position = UDim2.new(0.5, 0, 0, 10)
		piston.Size = UDim2.fromOffset(8, 4)
		piston.BackgroundColor3 = config.AccentColor
		piston.BorderSizePixel = 0
		piston.ZIndex = 908
		piston.Parent = armPivot
		Corner(piston, 2)

		table.insert(clampArms, { Pivot = armPivot, Piston = piston })
	end

	local coreBody = Instance.new("Frame")
	coreBody.AnchorPoint = Vector2.new(0.5, 0.5)
	coreBody.Position = UDim2.fromScale(0.5, 0.5)
	coreBody.Size = UDim2.fromOffset(52, 52)
	coreBody.BackgroundColor3 = Theme.Charcoal
	coreBody.BackgroundTransparency = 0.08
	coreBody.BorderSizePixel = 0
	coreBody.ZIndex = 910
	coreBody.Parent = holder
	PillCorner(coreBody)
	local coreStroke = Stroke(coreBody, Color3.new(1, 1, 1), 2.5, 0.05)
	local coreGrad = Gradient(coreStroke, config.AccentColor, config.SecondaryColor, config.AccentColor, 0)

	local antennaStem = Instance.new("Frame")
	antennaStem.AnchorPoint = Vector2.new(0.5, 1)
	antennaStem.Position = UDim2.new(0.5, 0, 0, 4)
	antennaStem.Size = UDim2.fromOffset(2, 7)
	antennaStem.BackgroundColor3 = config.SecondaryColor
	antennaStem.BorderSizePixel = 0
	antennaStem.ZIndex = 912
	antennaStem.Parent = coreBody

	local antennaTip = Instance.new("Frame")
	antennaTip.AnchorPoint = Vector2.new(0.5, 0.5)
	antennaTip.Position = UDim2.new(0.5, 0, 0, 0)
	antennaTip.Size = UDim2.fromOffset(6, 6)
	antennaTip.BackgroundColor3 = Theme.Success
	antennaTip.BorderSizePixel = 0
	antennaTip.ZIndex = 913
	antennaTip.Parent = antennaStem
	PillCorner(antennaTip)

	local visor = Instance.new("Frame")
	visor.AnchorPoint = Vector2.new(0.5, 0.5)
	visor.Position = UDim2.fromScale(0.5, 0.55)
	visor.Size = UDim2.fromOffset(34, 16)
	visor.BackgroundColor3 = Theme.Sidebar
	visor.BorderSizePixel = 0
	visor.ZIndex = 912
	visor.Parent = coreBody
	Corner(visor, 6)
	Stroke(visor, config.AccentColor, 1, 0.45)

	local eyeL = Instance.new("Frame")
	eyeL.Position = UDim2.fromOffset(5, 4)
	eyeL.Size = UDim2.fromOffset(8, 8)
	eyeL.BackgroundColor3 = config.AccentColor
	eyeL.BorderSizePixel = 0
	eyeL.ZIndex = 913
	eyeL.Parent = visor
	PillCorner(eyeL)

	local eyeR = Instance.new("Frame")
	eyeR.Position = UDim2.fromOffset(21, 4)
	eyeR.Size = UDim2.fromOffset(8, 8)
	eyeR.BackgroundColor3 = config.SecondaryColor
	eyeR.BorderSizePixel = 0
	eyeR.ZIndex = 913
	eyeR.Parent = visor
	PillCorner(eyeR)

	local scanLine = Instance.new("Frame")
	scanLine.Position = UDim2.fromOffset(3, 1)
	scanLine.Size = UDim2.new(1, -6, 0, 2)
	scanLine.BackgroundColor3 = Theme.Success
	scanLine.BackgroundTransparency = 0.25
	scanLine.BorderSizePixel = 0
	scanLine.ZIndex = 914
	scanLine.Parent = visor

	local hitBtn = Instance.new("TextButton")
	hitBtn.Size = UDim2.fromScale(1, 1)
	hitBtn.BackgroundTransparency = 1
	hitBtn.Text = ""
	hitBtn.AutoButtonColor = false
	hitBtn.Active = true
	hitBtn.ZIndex = 925
	hitBtn.Parent = holder
	PillCorner(hitBtn)
	Ripple(hitBtn, config.AccentColor, 926)

	local angle = 0
	local elapsed = 0
	local burst = 0
	local windowOpen = false

	local conn = RegisterConnection(RunService.RenderStepped:Connect(function(dt)
		if not holder or not holder.Parent then
			return
		end
		dt = math.min(dt, 0.1)
		elapsed += dt
		burst = math.max(0, burst - dt * 2.2)

		local speed = (windowOpen and 140 or 95) + burst * 420
		angle = (angle + dt * speed) % 360

		gearOuter.Rotation = angle
		gearInner.Rotation = -angle * 1.45
		servoGrad.Rotation = angle * 1.8
		coreGrad.Rotation = -angle * 1.2

		local armShift = math.sin(elapsed * 5.2) * 3.5 + burst * 4
		for i, arm in ipairs(clampArms) do
			local dirSign = (i % 2 == 0) and 1 or -1
			arm.Pivot.Rotation = (i - 1) * 90 + 45 + math.sin(elapsed * 2.4) * 16 * dirSign
			arm.Piston.Position = UDim2.new(0.5, 0, 0, math.clamp(10 - armShift * 0.45, 5, 13))
		end

		local scanY = 1 + (math.sin(elapsed * 7.5) * 0.5 + 0.5) * 12
		scanLine.Position = UDim2.fromOffset(3, scanY)

		local blink = math.sin(elapsed * 6.8) > 0.965
		local eyeH = blink and 2 or 8
		local eyeY = blink and 7 or 4
		eyeL.Size = UDim2.fromOffset(8, eyeH)
		eyeR.Size = UDim2.fromOffset(8, eyeH)
		eyeL.Position = UDim2.fromOffset(5, eyeY)
		eyeR.Position = UDim2.fromOffset(21, eyeY)

		local breath = 1 + math.sin(elapsed * 4.2) * 0.03 + burst * 0.12
		scale.Scale += (breath - scale.Scale) * math.clamp(dt * 14, 0, 1)
	end))

	local function triggerPulse()
		burst = 1.0
		antennaTip.BackgroundColor3 = config.SecondaryColor
		eyeL.BackgroundColor3 = Theme.Success
		eyeR.BackgroundColor3 = Theme.Success
		task.delay(0.28, function()
			if antennaTip and antennaTip.Parent then
				antennaTip.BackgroundColor3 = windowOpen and Theme.Success or config.AccentColor
				eyeL.BackgroundColor3 = config.AccentColor
				eyeR.BackgroundColor3 = config.SecondaryColor
			end
		end)
	end

	hitBtn.MouseEnter:Connect(function()
		burst = math.max(burst, 0.45)
		Tween(coreStroke, 0.16, { Thickness = 3.2, Transparency = 0 })
	end)
	hitBtn.MouseLeave:Connect(function()
		Tween(coreStroke, 0.16, { Thickness = 2.5, Transparency = 0.05 })
	end)

	MakeDraggable(hitBtn, holder, function()
		triggerPulse()
		if onToggle then
			onToggle()
		end
	end, 7)

	return {
		Holder = holder,
		SetOpenState = function(isOpen)
			windowOpen = isOpen == true
			triggerPulse()
		end,
		Destroy = function()
			if conn then
				pcall(function() conn:Disconnect() end)
			end
			if gui then
				pcall(function() gui:Destroy() end)
			end
		end,
	}
end

function Library:CreateWindow(opts)
	PurgeOldGuis()
	State.Connections = {}
	State.Guis = {}
	Library.Flags = {}

	opts = opts or {}
	local config = {
		Name = tostring(opts.Name or State.Config.Name),
		Tag = tostring(opts.Tag or State.Config.Tag),
		BackgroundImage = tostring(opts.BackgroundImage or ""),
		BackgroundTransparency = tonumber(opts.BackgroundTransparency) or 0.2,
		ToggleKey = opts.ToggleKey or State.Config.ToggleKey,
		AccentColor = opts.AccentColor or State.Config.AccentColor,
		SecondaryColor = opts.SecondaryColor or State.Config.SecondaryColor,
	}
	State.Config = config

	local gui = Instance.new("ScreenGui")
	gui.Name = "Z01_CharcoalHUD_Main"
	gui.DisplayOrder = 1000
	MountScreenGui(gui)
	RegisterGui(gui)

	local mainFrame = Instance.new("Frame")
	mainFrame.Name = "MainFrame"
	mainFrame.AnchorPoint = Vector2.new(0.5, 0.5)
	mainFrame.Position = UDim2.fromScale(0.5, 0.5)
	mainFrame.Size = UDim2.fromOffset(620, 400)
	mainFrame.BackgroundColor3 = Theme.Charcoal
	mainFrame.BackgroundTransparency = config.BackgroundTransparency
	mainFrame.BorderSizePixel = 0
	mainFrame.ClipsDescendants = true
	mainFrame.Visible = false
	mainFrame.ZIndex = 10
	mainFrame.Parent = gui
	Corner(mainFrame, 12)

	local mainStroke = Stroke(mainFrame, Color3.new(1, 1, 1), 1.8, 0.12)
	local mainGrad = Gradient(mainStroke, config.AccentColor, config.SecondaryColor, config.AccentColor, 20)

	local bgImage = Instance.new("ImageLabel")
	bgImage.Name = "BackgroundImage"
	bgImage.Size = UDim2.fromScale(1, 1)
	bgImage.BackgroundTransparency = 1
	bgImage.BorderSizePixel = 0
	bgImage.ScaleType = Enum.ScaleType.Crop
	bgImage.Image = ""
	bgImage.Visible = false
	bgImage.ZIndex = 0
	bgImage.Parent = mainFrame
	Corner(bgImage, 12)

	local bgOverlay = Instance.new("Frame")
	bgOverlay.Name = "BackgroundOverlay"
	bgOverlay.Size = UDim2.fromScale(1, 1)
	bgOverlay.BackgroundColor3 = Theme.Charcoal
	bgOverlay.BackgroundTransparency = 0.45
	bgOverlay.BorderSizePixel = 0
	bgOverlay.Visible = false
	bgOverlay.ZIndex = 1
	bgOverlay.Parent = mainFrame
	Corner(bgOverlay, 12)

	local bgRing, bgDiamond = BuildCyberBackdrop(mainFrame, config.AccentColor, config.SecondaryColor)

	local uiScale = Instance.new("UIScale")
	uiScale.Scale = 0.75
	uiScale.Parent = mainFrame

	local function clampViewportScale()
		local cam = workspace.CurrentCamera
		local vp = cam and cam.ViewportSize or Vector2.new(1280, 720)
		local ratio = math.min((vp.X - 24) / 620, (vp.Y - 24) / 400)
		local fit = math.clamp(ratio, 0.75, 1.1)
		uiScale:SetAttribute("FitScale", fit)
		if mainFrame.Visible then
			uiScale.Scale = fit
		end
	end
	clampViewportScale()
	if workspace.CurrentCamera then
		RegisterConnection(workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(clampViewportScale))
	end

	local sidebar = Instance.new("Frame")
	sidebar.Name = "Sidebar"
	sidebar.Size = UDim2.new(0.26, 0, 1, 0)
	sidebar.BackgroundColor3 = Theme.Sidebar
	sidebar.BackgroundTransparency = 0.16
	sidebar.BorderSizePixel = 0
	sidebar.Active = true
	sidebar.ZIndex = 15
	sidebar.Parent = mainFrame

	local sideLine = Instance.new("Frame")
	sideLine.Position = UDim2.new(1, -1, 0, 0)
	sideLine.Size = UDim2.new(0, 1, 1, 0)
	sideLine.BackgroundColor3 = config.AccentColor
	sideLine.BackgroundTransparency = 0.72
	sideLine.BorderSizePixel = 0
	sideLine.ZIndex = 16
	sideLine.Parent = sidebar

	local brandBox = Instance.new("Frame")
	brandBox.Position = UDim2.fromOffset(14, 14)
	brandBox.Size = UDim2.new(1, -28, 0, 62)
	brandBox.BackgroundTransparency = 1
	brandBox.ZIndex = 18
	brandBox.Parent = sidebar

	local hubTitle = Instance.new("TextLabel")
	hubTitle.Size = UDim2.new(1, 0, 0, 28)
	hubTitle.BackgroundTransparency = 1
	hubTitle.Text = config.Name
	hubTitle.Font = Enum.Font.GothamBlack
	hubTitle.TextSize = 19
	hubTitle.TextColor3 = Color3.new(1, 1, 1)
	hubTitle.TextXAlignment = Enum.TextXAlignment.Left
	hubTitle.ZIndex = 19
	hubTitle.Parent = brandBox
	Gradient(hubTitle, config.AccentColor, Theme.AccentSoft, config.AccentColor, 0)

	local tagPill = Instance.new("Frame")
	tagPill.Position = UDim2.fromOffset(0, 33)
	tagPill.Size = UDim2.fromOffset(92, 22)
	tagPill.BackgroundColor3 = Theme.SecondaryDark
	tagPill.BackgroundTransparency = 0.2
	tagPill.BorderSizePixel = 0
	tagPill.ZIndex = 19
	tagPill.Parent = brandBox
	PillCorner(tagPill)
	Stroke(tagPill, config.SecondaryColor, 1.1, 0.2)

	local tagText = Instance.new("TextLabel")
	tagText.Size = UDim2.fromScale(1, 1)
	tagText.BackgroundTransparency = 1
	tagText.Text = string.upper(config.Tag)
	tagText.Font = Enum.Font.GothamBold
	tagText.TextSize = 10
	tagText.TextColor3 = config.SecondaryColor
	tagText.ZIndex = 20
	tagText.Parent = tagPill

	local tabScroll = Instance.new("ScrollingFrame")
	tabScroll.Name = "TabList"
	tabScroll.Position = UDim2.fromOffset(10, 84)
	tabScroll.Size = UDim2.new(1, -20, 1, -132)
	tabScroll.BackgroundTransparency = 1
	tabScroll.BorderSizePixel = 0
	tabScroll.ScrollBarThickness = 0
	tabScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
	tabScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
	tabScroll.ZIndex = 18
	tabScroll.Parent = sidebar
	ListLayout(tabScroll, 6)

	local collapseBtn = Instance.new("TextButton")
	collapseBtn.Name = "CollapseButton"
	collapseBtn.Position = UDim2.new(0, 10, 1, -40)
	collapseBtn.Size = UDim2.new(1, -20, 0, 30)
	collapseBtn.BackgroundColor3 = Theme.Surface
	collapseBtn.BackgroundTransparency = 0.2
	collapseBtn.Text = "<"
	collapseBtn.Font = Enum.Font.GothamBold
	collapseBtn.TextSize = 12
	collapseBtn.TextColor3 = Theme.TextMuted
	collapseBtn.AutoButtonColor = false
	collapseBtn.ZIndex = 20
	collapseBtn.Parent = sidebar
	Corner(collapseBtn, 6)
	Stroke(collapseBtn, config.AccentColor, 1, 0.65)
	Ripple(collapseBtn, config.AccentColor, 22)

	local contentArea = Instance.new("Frame")
	contentArea.Name = "ContentArea"
	contentArea.Position = UDim2.new(0.26, 0, 0, 0)
	contentArea.Size = UDim2.new(0.74, 0, 1, 0)
	contentArea.BackgroundTransparency = 1
	contentArea.BorderSizePixel = 0
	contentArea.ClipsDescendants = true
	contentArea.ZIndex = 12
	contentArea.Parent = mainFrame

	local topBar = Instance.new("Frame")
	topBar.Name = "TopBar"
	topBar.Size = UDim2.new(1, 0, 0, 56)
	topBar.BackgroundColor3 = Theme.Surface
	topBar.BackgroundTransparency = 0.35
	topBar.BorderSizePixel = 0
	topBar.Active = true
	topBar.ZIndex = 25
	topBar.Parent = contentArea

	local topLine = Instance.new("Frame")
	topLine.Position = UDim2.new(0, 0, 1, -1)
	topLine.Size = UDim2.new(1, 0, 0, 1)
	topLine.BackgroundColor3 = config.AccentColor
	topLine.BackgroundTransparency = 0.78
	topLine.BorderSizePixel = 0
	topLine.ZIndex = 26
	topLine.Parent = topBar

	local searchPill = Instance.new("Frame")
	searchPill.Name = "SearchPill"
	searchPill.Position = UDim2.fromOffset(14, 10)
	searchPill.Size = UDim2.new(1, -138, 0, 32)
	searchPill.BackgroundColor3 = Theme.Sidebar
	searchPill.BackgroundTransparency = 0.2
	searchPill.BorderSizePixel = 0
	searchPill.ZIndex = 27
	searchPill.Parent = topBar
	PillCorner(searchPill)
	local searchStroke = Stroke(searchPill, config.AccentColor, 1.1, 0.55)

	local lensRing = Instance.new("Frame")
	lensRing.Position = UDim2.fromOffset(12, 9)
	lensRing.Size = UDim2.fromOffset(11, 11)
	lensRing.BackgroundTransparency = 1
	lensRing.ZIndex = 28
	lensRing.Parent = searchPill
	PillCorner(lensRing)
	Stroke(lensRing, config.AccentColor, 1.6, 0.1)

	local lensHandle = Instance.new("Frame")
	lensHandle.Position = UDim2.fromOffset(20, 18)
	lensHandle.Size = UDim2.fromOffset(6, 2)
	lensHandle.Rotation = 45
	lensHandle.BackgroundColor3 = config.AccentColor
	lensHandle.BorderSizePixel = 0
	lensHandle.ZIndex = 28
	lensHandle.Parent = searchPill
	Corner(lensHandle, 2)

	local searchBox = Instance.new("TextBox")
	searchBox.Position = UDim2.fromOffset(32, 0)
	searchBox.Size = UDim2.new(1, -40, 1, 0)
	searchBox.BackgroundTransparency = 1
	searchBox.PlaceholderText = "Search..."
	searchBox.PlaceholderColor3 = Theme.TextDim
	searchBox.Text = ""
	searchBox.Font = Enum.Font.GothamMedium
	searchBox.TextSize = 11.5
	searchBox.TextColor3 = Theme.Text
	searchBox.TextXAlignment = Enum.TextXAlignment.Left
	searchBox.ClearTextOnFocus = false
	searchBox.ZIndex = 28
	searchBox.Parent = searchPill

	searchBox.Focused:Connect(function()
		Tween(searchStroke, 0.16, { Transparency = 0.05, Thickness = 1.5 })
	end)
	searchBox.FocusLost:Connect(function()
		Tween(searchStroke, 0.16, { Transparency = 0.55, Thickness = 1.1 })
	end)

	local controls = Instance.new("Frame")
	controls.AnchorPoint = Vector2.new(1, 0)
	controls.Position = UDim2.new(1, -14, 0, 10)
	controls.Size = UDim2.fromOffset(102, 28)
	controls.BackgroundTransparency = 1
	controls.ZIndex = 28
	controls.Parent = topBar
	ListLayout(controls, 6, Enum.FillDirection.Horizontal, Enum.HorizontalAlignment.Right)

	local function makeControlBtn(symbol, isClose)
		local btn = Instance.new("TextButton")
		btn.Size = UDim2.fromOffset(30, 28)
		btn.BackgroundColor3 = Theme.Surface
		btn.BackgroundTransparency = 0.25
		btn.Text = symbol
		btn.Font = Enum.Font.GothamBold
		btn.TextSize = 12
		btn.TextColor3 = Theme.Text
		btn.AutoButtonColor = false
		btn.ZIndex = 29
		btn.Parent = controls
		Corner(btn, 6)
		local st = Stroke(btn, config.AccentColor, 1, 0.65)
		Ripple(btn, isClose and Theme.Danger or config.AccentColor, 31)

		btn.MouseEnter:Connect(function()
			if isClose then
				Tween(btn, 0.14, { BackgroundColor3 = Theme.Danger, TextColor3 = Color3.new(1, 1, 1) })
				Tween(st, 0.14, { Color = Theme.DangerSoft, Transparency = 0 })
			else
				Tween(btn, 0.14, { BackgroundColor3 = Theme.SurfaceHover, TextColor3 = config.AccentColor })
				Tween(st, 0.14, { Transparency = 0.15 })
			end
		end)
		btn.MouseLeave:Connect(function()
			Tween(btn, 0.14, { BackgroundColor3 = Theme.Surface, TextColor3 = Theme.Text })
			Tween(st, 0.14, { Color = config.AccentColor, Transparency = 0.65 })
		end)
		return btn
	end

	local minBtn = makeControlBtn("-", false)
	local maxBtn = makeControlBtn("□", false)
	local closeBtn = makeControlBtn("X", true)

	local statusStrip = Instance.new("Frame")
	statusStrip.AnchorPoint = Vector2.new(1, 0)
	statusStrip.Position = UDim2.new(1, -14, 0, 41)
	statusStrip.Size = UDim2.fromOffset(146, 13)
	statusStrip.BackgroundTransparency = 1
	statusStrip.ZIndex = 28
	statusStrip.Parent = topBar

	local statusDot = Instance.new("Frame")
	statusDot.Position = UDim2.fromOffset(0, 3)
	statusDot.Size = UDim2.fromOffset(7, 7)
	statusDot.BackgroundColor3 = Theme.Success
	statusDot.BorderSizePixel = 0
	statusDot.ZIndex = 29
	statusDot.Parent = statusStrip
	PillCorner(statusDot)

	local statusLabel = Instance.new("TextLabel")
	statusLabel.Position = UDim2.fromOffset(12, 0)
	statusLabel.Size = UDim2.new(1, -12, 1, 0)
	statusLabel.BackgroundTransparency = 1
	statusLabel.Text = "ONLINE  |  " .. tostring(#Players:GetPlayers())
	statusLabel.Font = Enum.Font.GothamBold
	statusLabel.TextSize = 9.5
	statusLabel.TextColor3 = Theme.TextMuted
	statusLabel.TextXAlignment = Enum.TextXAlignment.Right
	statusLabel.ZIndex = 29
	statusLabel.Parent = statusStrip

	local function refreshPlayers()
		if statusLabel and statusLabel.Parent then
			statusLabel.Text = "ONLINE  |  " .. tostring(#Players:GetPlayers())
		end
	end
	RegisterConnection(Players.PlayerAdded:Connect(refreshPlayers))
	RegisterConnection(Players.PlayerRemoving:Connect(refreshPlayers))

	local pageHost = Instance.new("Frame")
	pageHost.Name = "PageHost"
	pageHost.Position = UDim2.fromOffset(12, 64)
	pageHost.Size = UDim2.new(1, -24, 1, -74)
	pageHost.BackgroundTransparency = 1
	pageHost.ClipsDescendants = true
	pageHost.ZIndex = 16
	pageHost.Parent = contentArea

	local window = setmetatable({
		Gui = gui,
		MainFrame = mainFrame,
		Config = config,
		Tabs = {},
		ActiveTab = nil,
		Collapsed = false,
		Maximized = false,
		Destroyed = false,
		_searchQuery = "",
		_bgImage = bgImage,
		_bgOverlay = bgOverlay,
		_toggle = nil,
		_tabScroll = tabScroll,
		_pageHost = pageHost,
	}, WindowClass)

	function window:SetBackground(imageUrlOrId, transparency)
		if transparency ~= nil then
			self.Config.BackgroundTransparency = math.clamp(tonumber(transparency) or 0.2, 0, 0.9)
			self.MainFrame.BackgroundTransparency = self.Config.BackgroundTransparency
		end
		local resolved = ResolveBackgroundAsset(imageUrlOrId)
		if resolved == "" then
			self.Config.BackgroundImage = ""
			self._bgImage.Image = ""
			self._bgImage.Visible = false
			self._bgOverlay.Visible = false
			self.MainFrame.BackgroundColor3 = Theme.Charcoal
		else
			self.Config.BackgroundImage = resolved
			self._bgImage.Image = resolved
			self._bgImage.ImageTransparency = 0
			self._bgImage.Visible = true
			self._bgOverlay.BackgroundColor3 = Theme.Charcoal
			self._bgOverlay.BackgroundTransparency = 0.45
			self._bgOverlay.Visible = true
		end
	end

	window:SetBackground(config.BackgroundImage, config.BackgroundTransparency)

	local openToken = 0

	local function setWindowVisible(shouldOpen)
		if window.Destroyed then
			return
		end
		openToken += 1
		local token = openToken
		if window._toggle then
			window._toggle.SetOpenState(shouldOpen)
		end
		if shouldOpen then
			mainFrame.Visible = true
			mainFrame.BackgroundTransparency = 1
			local targetFit = uiScale:GetAttribute("FitScale") or 1
			uiScale.Scale = 0.75
			Tween(mainFrame, 0.26, { BackgroundTransparency = window.Config.BackgroundTransparency }, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
			Tween(uiScale, 0.34, { Scale = targetFit }, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
		else
			Tween(uiScale, 0.2, { Scale = 0.75 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			Tween(mainFrame, 0.2, { BackgroundTransparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			task.delay(0.21, function()
				if openToken == token and not window.Destroyed and mainFrame then
					mainFrame.Visible = false
				end
			end)
		end
	end

	window._toggle = CreateFloatingToggle(config, function()
		setWindowVisible(not mainFrame.Visible)
	end)

	minBtn.MouseButton1Click:Connect(function()
		setWindowVisible(false)
	end)

	maxBtn.MouseButton1Click:Connect(function()
		window.Maximized = not window.Maximized
		local nextSize = window.Maximized and UDim2.fromOffset(760, 470) or UDim2.fromOffset(620, 400)
		Tween(mainFrame, 0.28, { Size = nextSize }, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
		maxBtn.Text = window.Maximized and "❐" or "□"
		task.delay(0.29, clampViewportScale)
	end)

	closeBtn.MouseButton1Click:Connect(function()
		Library:Destroy()
	end)

	collapseBtn.MouseButton1Click:Connect(function()
		window.Collapsed = not window.Collapsed
		if window.Collapsed then
			Tween(sidebar, 0.25, { Size = UDim2.new(0, 56, 1, 0) })
			Tween(contentArea, 0.25, { Position = UDim2.new(0, 56, 0, 0), Size = UDim2.new(1, -56, 1, 0) })
			brandBox.Visible = false
			collapseBtn.Text = ">"
			for _, t in ipairs(window.Tabs) do
				t.Label.Visible = false
				t.Indicator.Visible = false
			end
		else
			Tween(sidebar, 0.25, { Size = UDim2.new(0.26, 0, 1, 0) })
			Tween(contentArea, 0.25, { Position = UDim2.new(0.26, 0, 0, 0), Size = UDim2.new(0.74, 0, 1, 0) })
			task.delay(0.12, function()
				if not window.Collapsed then
					brandBox.Visible = true
					collapseBtn.Text = "<"
					for _, t in ipairs(window.Tabs) do
						t.Label.Visible = true
						t.Indicator.Visible = (t == window.ActiveTab)
					end
				end
			end)
		end
	end)

	MakeDraggable(topBar, mainFrame)
	MakeDraggable(sidebar, mainFrame)

	RegisterConnection(UserInputService.InputBegan:Connect(function(input, processed)
		if processed or window.Destroyed then
			return
		end
		if input.KeyCode == config.ToggleKey then
			setWindowVisible(not mainFrame.Visible)
		end
	end))

	local gradAngle = 0
	local coreAngle = 0
	RegisterConnection(RunService.RenderStepped:Connect(function(dt)
		if window.Destroyed or not mainFrame.Visible then
			return
		end
		dt = math.min(dt, 0.1)
		gradAngle = (gradAngle + dt * 54) % 360
		mainGrad.Rotation = gradAngle
		coreAngle = (coreAngle + dt * 16) % 360
		bgRing.Rotation = coreAngle
		bgDiamond.Rotation = 45 - coreAngle * 1.4
	end))

	local function applyFilter()
		local q = string.lower(window._searchQuery or "")
		for _, tab in ipairs(window.Tabs) do
			for _, item in ipairs(tab.SearchEntries) do
				if q == "" then
					item.Frame.Visible = true
				else
					item.Frame.Visible = string.find(item.Key, q, 1, true) ~= nil
				end
			end
		end
	end

	searchBox:GetPropertyChangedSignal("Text"):Connect(function()
		window._searchQuery = searchBox.Text
		applyFilter()
	end)

	State.ActiveWindow = window
	return window
end

function WindowClass:CreateTab(opts)
	opts = opts or {}
	local name = tostring(opts.Name or ("Tab " .. tostring(#self.Tabs + 1)))
	local accent = self.Config.AccentColor

	local btn = Instance.new("TextButton")
	btn.Name = "Tab_" .. name
	btn.LayoutOrder = #self.Tabs + 1
	btn.Size = UDim2.new(1, 0, 0, 36)
	btn.BackgroundColor3 = Theme.SurfaceHover
	btn.BackgroundTransparency = 1
	btn.Text = ""
	btn.AutoButtonColor = false
	btn.ZIndex = 19
	btn.Parent = self._tabScroll
	Corner(btn, 8)
	local st = Stroke(btn, accent, 1.1, 1)
	Ripple(btn, accent, 22)

	local indicator = Instance.new("Frame")
	indicator.Position = UDim2.fromOffset(3, 7)
	indicator.Size = UDim2.fromOffset(3, 22)
	indicator.BackgroundColor3 = accent
	indicator.BorderSizePixel = 0
	indicator.Visible = false
	indicator.ZIndex = 21
	indicator.Parent = btn
	PillCorner(indicator)

	local iconDot = Instance.new("Frame")
	iconDot.AnchorPoint = Vector2.new(0, 0.5)
	iconDot.Position = UDim2.new(0, 14, 0.5, 0)
	iconDot.Size = UDim2.fromOffset(8, 8)
	iconDot.Rotation = 45
	iconDot.BackgroundColor3 = Theme.TextMuted
	iconDot.BorderSizePixel = 0
	iconDot.ZIndex = 21
	iconDot.Parent = btn
	Corner(iconDot, 2)

	local label = Instance.new("TextLabel")
	label.Position = UDim2.fromOffset(32, 0)
	label.Size = UDim2.new(1, -40, 1, 0)
	label.BackgroundTransparency = 1
	label.Text = name
	label.Font = Enum.Font.GothamBold
	label.TextSize = 12
	label.TextColor3 = Theme.TextMuted
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.ZIndex = 21
	label.Parent = btn

	local page = Instance.new("ScrollingFrame")
	page.Name = "Page_" .. name
	page.Size = UDim2.fromScale(1, 1)
	page.BackgroundTransparency = 1
	page.BorderSizePixel = 0
	page.ScrollBarThickness = 3
	page.ScrollBarImageColor3 = accent
	page.CanvasSize = UDim2.new(0, 0, 0, 0)
	page.AutomaticCanvasSize = Enum.AutomaticSize.Y
	page.Visible = false
	page.ZIndex = 17
	page.Parent = self._pageHost
	Padding(page, 2, 8, 2, 10)
	ListLayout(page, 8)

	local tab = setmetatable({
		Window = self,
		Name = name,
		Button = btn,
		Stroke = st,
		Indicator = indicator,
		IconDot = iconDot,
		Label = label,
		Page = page,
		Order = 0,
		SearchEntries = {},
	}, TabClass)

	local function activate()
		for _, other in ipairs(self.Tabs) do
			other.Page.Visible = false
			other.Indicator.Visible = false
			Tween(other.Button, 0.16, { BackgroundTransparency = 1 })
			Tween(other.Stroke, 0.16, { Transparency = 1 })
			Tween(other.Label, 0.16, { TextColor3 = Theme.TextMuted })
			Tween(other.IconDot, 0.16, { BackgroundColor3 = Theme.TextMuted })
		end
		page.Visible = true
		indicator.Visible = not self.Collapsed
		Tween(btn, 0.18, { BackgroundTransparency = 0.85 })
		Tween(st, 0.18, { Transparency = 0.3 })
		Tween(label, 0.18, { TextColor3 = Theme.Text })
		Tween(iconDot, 0.18, { BackgroundColor3 = accent })
		self.ActiveTab = tab
	end

	btn.MouseEnter:Connect(function()
		if self.ActiveTab ~= tab then
			Tween(btn, 0.14, { BackgroundTransparency = 0.92 })
			Tween(label, 0.14, { TextColor3 = Theme.Text })
		end
	end)
	btn.MouseLeave:Connect(function()
		if self.ActiveTab ~= tab then
			Tween(btn, 0.14, { BackgroundTransparency = 1 })
			Tween(label, 0.14, { TextColor3 = Theme.TextMuted })
		end
	end)
	btn.MouseButton1Click:Connect(activate)

	table.insert(self.Tabs, tab)
	if #self.Tabs == 1 then
		activate()
	end
	return tab
end

function TabClass:CreateSection(title)
	self.Order += 1
	local frame = Instance.new("Frame")
	frame.LayoutOrder = self.Order
	frame.Size = UDim2.new(1, 0, 0, 26)
	frame.BackgroundTransparency = 1
	frame.ZIndex = 18
	frame.Parent = self.Page

	local lbl = Instance.new("TextLabel")
	lbl.Position = UDim2.fromOffset(2, 0)
	lbl.Size = UDim2.new(1, -4, 1, -2)
	lbl.BackgroundTransparency = 1
	lbl.Text = string.upper(tostring(title or "SECTION"))
	lbl.Font = Enum.Font.GothamBlack
	lbl.TextSize = 10.5
	lbl.TextColor3 = self.Window.Config.SecondaryColor
	lbl.TextXAlignment = Enum.TextXAlignment.Left
	lbl.TextYAlignment = Enum.TextYAlignment.Bottom
	lbl.ZIndex = 19
	lbl.Parent = frame

	local line = Instance.new("Frame")
	line.Position = UDim2.new(0, 0, 1, -1)
	line.Size = UDim2.new(1, 0, 0, 1)
	line.BackgroundColor3 = self.Window.Config.AccentColor
	line.BackgroundTransparency = 0.72
	line.BorderSizePixel = 0
	line.ZIndex = 19
	line.Parent = frame

	return setmetatable({ Frame = frame, Label = lbl }, SectionClass)
end

function TabClass:CreateLabel(text)
	self.Order += 1
	local card = Instance.new("Frame")
	card.LayoutOrder = self.Order
	card.Size = UDim2.new(1, 0, 0, 34)
	card.BackgroundColor3 = Theme.Surface
	card.BackgroundTransparency = 0.22
	card.BorderSizePixel = 0
	card.ZIndex = 18
	card.Parent = self.Page
	Corner(card, 8)
	Stroke(card, Theme.Border, 1, 0.5)

	local lbl = Instance.new("TextLabel")
	lbl.Position = UDim2.fromOffset(12, 0)
	lbl.Size = UDim2.new(1, -24, 1, 0)
	lbl.BackgroundTransparency = 1
	lbl.Text = tostring(text or "")
	lbl.Font = Enum.Font.GothamMedium
	lbl.TextSize = 11.5
	lbl.TextColor3 = Theme.Text
	lbl.TextXAlignment = Enum.TextXAlignment.Left
	lbl.TextWrapped = true
	lbl.ZIndex = 19
	lbl.Parent = card

	table.insert(self.SearchEntries, { Frame = card, Key = string.lower(lbl.Text) })
	return {
		Set = function(_, newText)
			lbl.Text = tostring(newText or "")
		end,
	}
end

function TabClass:CreateParagraph(opts)
	opts = opts or {}
	local title = tostring(opts.Title or "")
	local content = tostring(opts.Content or "")
	self.Order += 1

	local card = Instance.new("Frame")
	card.LayoutOrder = self.Order
	card.Size = UDim2.new(1, 0, 0, 62)
	card.AutomaticSize = Enum.AutomaticSize.Y
	card.BackgroundColor3 = Theme.Surface
	card.BackgroundTransparency = 0.2
	card.BorderSizePixel = 0
	card.ZIndex = 18
	card.Parent = self.Page
	Corner(card, 8)
	Stroke(card, self.Window.Config.AccentColor, 1, 0.65)
	Padding(card, 12, 12, 10, 10)
	ListLayout(card, 4)

	local tLbl = Instance.new("TextLabel")
	tLbl.Size = UDim2.new(1, 0, 0, 18)
	tLbl.BackgroundTransparency = 1
	tLbl.Text = title
	tLbl.Font = Enum.Font.GothamBold
	tLbl.TextSize = 12
	tLbl.TextColor3 = self.Window.Config.AccentColor
	tLbl.TextXAlignment = Enum.TextXAlignment.Left
	tLbl.ZIndex = 19
	tLbl.Parent = card

	local cLbl = Instance.new("TextLabel")
	cLbl.Size = UDim2.new(1, 0, 0, 0)
	cLbl.AutomaticSize = Enum.AutomaticSize.Y
	cLbl.BackgroundTransparency = 1
	cLbl.Text = content
	cLbl.Font = Enum.Font.GothamMedium
	cLbl.TextSize = 11
	cLbl.TextColor3 = Theme.TextMuted
	cLbl.TextXAlignment = Enum.TextXAlignment.Left
	cLbl.TextWrapped = true
	cLbl.ZIndex = 19
	cLbl.Parent = card

	table.insert(self.SearchEntries, { Frame = card, Key = string.lower(title .. " " .. content) })
	return {
		Set = function(_, newOpts)
			newOpts = newOpts or {}
			if newOpts.Title then
				tLbl.Text = tostring(newOpts.Title)
			end
			if newOpts.Content then
				cLbl.Text = tostring(newOpts.Content)
			end
		end,
	}
end

function TabClass:CreateButton(opts)
	opts = opts or {}
	local name = tostring(opts.Name or "Button")
	local desc = tostring(opts.Description or "")
	local callback = opts.Callback
	local accent = self.Window.Config.AccentColor
	self.Order += 1

	local card = Instance.new("TextButton")
	card.LayoutOrder = self.Order
	card.Size = UDim2.new(1, 0, 0, desc ~= "" and 52 or 40)
	card.BackgroundColor3 = Theme.Surface
	card.BackgroundTransparency = 0.18
	card.Text = ""
	card.AutoButtonColor = false
	card.ZIndex = 18
	card.Parent = self.Page
	Corner(card, 8)
	local st = Stroke(card, accent, 1.1, 0.55)
	Ripple(card, accent, 23)

	local iconBox = Instance.new("Frame")
	iconBox.AnchorPoint = Vector2.new(0, 0.5)
	iconBox.Position = UDim2.new(0, 10, 0.5, 0)
	iconBox.Size = UDim2.fromOffset(30, 30)
	iconBox.BackgroundColor3 = Theme.Sidebar
	iconBox.BackgroundTransparency = 0.2
	iconBox.BorderSizePixel = 0
	iconBox.ZIndex = 19
	iconBox.Parent = card
	Corner(iconBox, 6)
	Stroke(iconBox, accent, 1, 0.6)

	local iconCore = Instance.new("Frame")
	iconCore.AnchorPoint = Vector2.new(0.5, 0.5)
	iconCore.Position = UDim2.fromScale(0.5, 0.5)
	iconCore.Size = UDim2.fromOffset(10, 10)
	iconCore.Rotation = 45
	iconCore.BackgroundColor3 = accent
	iconCore.BorderSizePixel = 0
	iconCore.ZIndex = 20
	iconCore.Parent = iconBox
	Corner(iconCore, 2)

	local titleLbl = Instance.new("TextLabel")
	titleLbl.Position = UDim2.fromOffset(48, desc ~= "" and 8 or 0)
	titleLbl.Size = UDim2.new(1, -94, 0, desc ~= "" and 18 or 40)
	titleLbl.BackgroundTransparency = 1
	titleLbl.Text = name
	titleLbl.Font = Enum.Font.GothamBold
	titleLbl.TextSize = 12
	titleLbl.TextColor3 = Theme.Text
	titleLbl.TextXAlignment = Enum.TextXAlignment.Left
	titleLbl.ZIndex = 19
	titleLbl.Parent = card

	if desc ~= "" then
		local descLbl = Instance.new("TextLabel")
		descLbl.Position = UDim2.fromOffset(48, 26)
		descLbl.Size = UDim2.new(1, -94, 0, 18)
		descLbl.BackgroundTransparency = 1
		descLbl.Text = desc
		descLbl.Font = Enum.Font.GothamMedium
		descLbl.TextSize = 10.5
		descLbl.TextColor3 = Theme.TextMuted
		descLbl.TextXAlignment = Enum.TextXAlignment.Left
		descLbl.TextTruncate = Enum.TextTruncate.AtEnd
		descLbl.ZIndex = 19
		descLbl.Parent = card
	end

	local arrowRing = Instance.new("Frame")
	arrowRing.AnchorPoint = Vector2.new(1, 0.5)
	arrowRing.Position = UDim2.new(1, -12, 0.5, 0)
	arrowRing.Size = UDim2.fromOffset(26, 26)
	arrowRing.BackgroundColor3 = Theme.Sidebar
	arrowRing.BackgroundTransparency = 0.2
	arrowRing.BorderSizePixel = 0
	arrowRing.ZIndex = 19
	arrowRing.Parent = card
	PillCorner(arrowRing)
	local aStroke = Stroke(arrowRing, accent, 1.1, 0.45)

	local arrowLbl = Instance.new("TextLabel")
	arrowLbl.Size = UDim2.fromScale(1, 1)
	arrowLbl.BackgroundTransparency = 1
	arrowLbl.Text = "→"
	arrowLbl.Font = Enum.Font.GothamBold
	arrowLbl.TextSize = 13
	arrowLbl.TextColor3 = accent
	arrowLbl.ZIndex = 20
	arrowLbl.Parent = arrowRing

	card.MouseEnter:Connect(function()
		Tween(card, 0.14, { BackgroundColor3 = Theme.SurfaceHover })
		Tween(st, 0.14, { Transparency = 0.15 })
		Tween(aStroke, 0.14, { Transparency = 0.05 })
		Tween(arrowRing, 0.14, { Position = UDim2.new(1, -9, 0.5, 0) })
	end)
	card.MouseLeave:Connect(function()
		Tween(card, 0.14, { BackgroundColor3 = Theme.Surface })
		Tween(st, 0.14, { Transparency = 0.55 })
		Tween(aStroke, 0.14, { Transparency = 0.45 })
		Tween(arrowRing, 0.14, { Position = UDim2.new(1, -12, 0.5, 0) })
	end)
	card.MouseButton1Click:Connect(function()
		if callback then
			task.spawn(callback)
		end
	end)

	table.insert(self.SearchEntries, { Frame = card, Key = string.lower(name .. " " .. desc) })
	return card
end

function TabClass:CreateToggle(opts)
	opts = opts or {}
	local name = tostring(opts.Name or "Toggle")
	local desc = tostring(opts.Description or "")
	local value = opts.Default == true
	local flag = opts.Flag
	local callback = opts.Callback
	local accent = self.Window.Config.AccentColor
	local secondary = self.Window.Config.SecondaryColor
	self.Order += 1

	local card = Instance.new("TextButton")
	card.LayoutOrder = self.Order
	card.Size = UDim2.new(1, 0, 0, desc ~= "" and 50 or 40)
	card.BackgroundColor3 = Theme.Surface
	card.BackgroundTransparency = 0.2
	card.Text = ""
	card.AutoButtonColor = false
	card.ZIndex = 18
	card.Parent = self.Page
	Corner(card, 8)
	local st = Stroke(card, value and secondary or Theme.Border, 1.1, value and 0.25 or 0.5)
	Ripple(card, secondary, 23)

	local titleLbl = Instance.new("TextLabel")
	titleLbl.Position = UDim2.fromOffset(12, desc ~= "" and 7 or 0)
	titleLbl.Size = UDim2.new(1, -76, 0, desc ~= "" and 18 or 40)
	titleLbl.BackgroundTransparency = 1
	titleLbl.Text = name
	titleLbl.Font = Enum.Font.GothamBold
	titleLbl.TextSize = 12
	titleLbl.TextColor3 = value and secondary or Theme.Text
	titleLbl.TextXAlignment = Enum.TextXAlignment.Left
	titleLbl.ZIndex = 19
	titleLbl.Parent = card

	if desc ~= "" then
		local descLbl = Instance.new("TextLabel")
		descLbl.Position = UDim2.fromOffset(12, 25)
		descLbl.Size = UDim2.new(1, -76, 0, 18)
		descLbl.BackgroundTransparency = 1
		descLbl.Text = desc
		descLbl.Font = Enum.Font.GothamMedium
		descLbl.TextSize = 10.5
		descLbl.TextColor3 = Theme.TextMuted
		descLbl.TextXAlignment = Enum.TextXAlignment.Left
		descLbl.TextTruncate = Enum.TextTruncate.AtEnd
		descLbl.ZIndex = 19
		descLbl.Parent = card
	end

	local pill = Instance.new("Frame")
	pill.AnchorPoint = Vector2.new(1, 0.5)
	pill.Position = UDim2.new(1, -12, 0.5, 0)
	pill.Size = UDim2.fromOffset(42, 22)
	pill.BackgroundColor3 = value and secondary or Theme.Track
	pill.BorderSizePixel = 0
	pill.ZIndex = 19
	pill.Parent = card
	PillCorner(pill)
	Stroke(pill, value and secondary or accent, 1, 0.4)

	local knob = Instance.new("Frame")
	knob.AnchorPoint = Vector2.new(0, 0.5)
	knob.Position = value and UDim2.new(1, -19, 0.5, 0) or UDim2.new(0, 3, 0.5, 0)
	knob.Size = UDim2.fromOffset(16, 16)
	knob.BackgroundColor3 = value and Theme.Charcoal or Theme.TextMuted
	knob.BorderSizePixel = 0
	knob.ZIndex = 20
	knob.Parent = pill
	PillCorner(knob)

	local toggleObj = setmetatable({
		Value = value,
		Flag = flag,
		_callback = callback,
	}, ToggleClass)

	function toggleObj:Set(newVal, silent)
		self.Value = newVal == true
		if self.Flag then
			Library.Flags[self.Flag] = self.Value
		end
		Tween(pill, 0.16, { BackgroundColor3 = self.Value and secondary or Theme.Track })
		Tween(knob, 0.18, {
			Position = self.Value and UDim2.new(1, -19, 0.5, 0) or UDim2.new(0, 3, 0.5, 0),
			BackgroundColor3 = self.Value and Theme.Charcoal or Theme.TextMuted,
		}, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
		Tween(titleLbl, 0.16, { TextColor3 = self.Value and secondary or Theme.Text })
		Tween(st, 0.16, {
			Color = self.Value and secondary or Theme.Border,
			Transparency = self.Value and 0.25 or 0.5,
		})
		if not silent and self._callback then
			task.spawn(self._callback, self.Value)
		end
	end

	if flag then
		Library.Flags[flag] = value
	end

	card.MouseButton1Click:Connect(function()
		toggleObj:Set(not toggleObj.Value, false)
	end)

	table.insert(self.SearchEntries, { Frame = card, Key = string.lower(name .. " " .. desc) })
	return toggleObj
end

function TabClass:CreateSlider(opts)
	opts = opts or {}
	local name = tostring(opts.Name or "Slider")
	local minVal = tonumber(opts.Min) or 0
	local maxVal = tonumber(opts.Max) or 100
	local inc = tonumber(opts.Increment) or 1
	local suffix = tostring(opts.Suffix or "")
	local flag = opts.Flag
	local callback = opts.Callback
	local accent = self.Window.Config.AccentColor
	local current = math.clamp(tonumber(opts.Default) or minVal, minVal, maxVal)
	self.Order += 1

	local card = Instance.new("Frame")
	card.LayoutOrder = self.Order
	card.Size = UDim2.new(1, 0, 0, 52)
	card.BackgroundColor3 = Theme.Surface
	card.BackgroundTransparency = 0.2
	card.BorderSizePixel = 0
	card.ZIndex = 18
	card.Parent = self.Page
	Corner(card, 8)
	Stroke(card, accent, 1, 0.55)

	local titleLbl = Instance.new("TextLabel")
	titleLbl.Position = UDim2.fromOffset(12, 7)
	titleLbl.Size = UDim2.new(0.65, 0, 0, 18)
	titleLbl.BackgroundTransparency = 1
	titleLbl.Text = name
	titleLbl.Font = Enum.Font.GothamBold
	titleLbl.TextSize = 11.5
	titleLbl.TextColor3 = Theme.Text
	titleLbl.TextXAlignment = Enum.TextXAlignment.Left
	titleLbl.ZIndex = 19
	titleLbl.Parent = card

	local valLbl = Instance.new("TextLabel")
	valLbl.AnchorPoint = Vector2.new(1, 0)
	valLbl.Position = UDim2.new(1, -12, 0, 7)
	valLbl.Size = UDim2.new(0.3, 0, 0, 18)
	valLbl.BackgroundTransparency = 1
	valLbl.Text = tostring(current) .. suffix
	valLbl.Font = Enum.Font.GothamBlack
	valLbl.TextSize = 11.5
	valLbl.TextColor3 = accent
	valLbl.TextXAlignment = Enum.TextXAlignment.Right
	valLbl.ZIndex = 19
	valLbl.Parent = card

	local track = Instance.new("TextButton")
	track.Position = UDim2.fromOffset(12, 33)
	track.Size = UDim2.new(1, -24, 0, 8)
	track.BackgroundColor3 = Theme.Track
	track.Text = ""
	track.AutoButtonColor = false
	track.ZIndex = 19
	track.Parent = card
	PillCorner(track)

	local ratio = (current - minVal) / math.max(maxVal - minVal, 1e-6)
	local fill = Instance.new("Frame")
	fill.Size = UDim2.new(math.clamp(ratio, 0, 1), 0, 1, 0)
	fill.BackgroundColor3 = accent
	fill.BorderSizePixel = 0
	fill.ZIndex = 20
	fill.Parent = track
	PillCorner(fill)

	local thumb = Instance.new("Frame")
	thumb.AnchorPoint = Vector2.new(0.5, 0.5)
	thumb.Position = UDim2.new(math.clamp(ratio, 0, 1), 0, 0.5, 0)
	thumb.Size = UDim2.fromOffset(14, 14)
	thumb.BackgroundColor3 = Theme.Text
	thumb.BorderSizePixel = 0
	thumb.ZIndex = 21
	thumb.Parent = track
	PillCorner(thumb)
	Stroke(thumb, accent, 2, 0)

	local sliderObj = setmetatable({
		Value = current,
		Flag = flag,
		_callback = callback,
	}, SliderClass)

	local function applyValue(raw, silent)
		local stepped = math.floor((raw - minVal) / inc + 0.5) * inc + minVal
		local clamped = math.clamp(math.round(stepped * 1000) / 1000, minVal, maxVal)
		sliderObj.Value = clamped
		if flag then
			Library.Flags[flag] = clamped
		end
		local r = (clamped - minVal) / math.max(maxVal - minVal, 1e-6)
		fill.Size = UDim2.new(r, 0, 1, 0)
		thumb.Position = UDim2.new(r, 0, 0.5, 0)
		valLbl.Text = tostring(clamped) .. suffix
		if not silent and callback then
			callback(clamped)
		end
	end

	local sliding = false
	local function updateFromX(x)
		local rel = math.clamp((x - track.AbsolutePosition.X) / math.max(track.AbsoluteSize.X, 1), 0, 1)
		applyValue(minVal + (maxVal - minVal) * rel, false)
	end

	track.InputBegan:Connect(function(input)
		local t = input.UserInputType
		if t == Enum.UserInputType.MouseButton1 or t == Enum.UserInputType.Touch then
			sliding = true
			updateFromX(input.Position.X)
		end
	end)
	RegisterConnection(UserInputService.InputEnded:Connect(function(input)
		local t = input.UserInputType
		if t == Enum.UserInputType.MouseButton1 or t == Enum.UserInputType.Touch then
			sliding = false
		end
	end))
	RegisterConnection(UserInputService.InputChanged:Connect(function(input)
		if not sliding then
			return
		end
		local t = input.UserInputType
		if t == Enum.UserInputType.MouseMovement or t == Enum.UserInputType.Touch then
			updateFromX(input.Position.X)
		end
	end))

	function sliderObj:Set(newVal, silent)
		applyValue(tonumber(newVal) or minVal, silent == true)
	end

	if flag then
		Library.Flags[flag] = current
	end

	table.insert(self.SearchEntries, { Frame = card, Key = string.lower(name) })
	return sliderObj
end

function TabClass:CreateDropdown(opts)
	opts = opts or {}
	local name = tostring(opts.Name or "Dropdown")
	local options = opts.Options or {}
	local flag = opts.Flag
	local callback = opts.Callback
	local accent = self.Window.Config.AccentColor
	local selected = opts.Default or options[1] or ""
	self.Order += 1

	local root = Instance.new("Frame")
	root.LayoutOrder = self.Order
	root.Size = UDim2.new(1, 0, 0, 42)
	root.BackgroundTransparency = 1
	root.ClipsDescendants = true
	root.ZIndex = 18
	root.Parent = self.Page

	local headerBtn = Instance.new("TextButton")
	headerBtn.Size = UDim2.new(1, 0, 0, 42)
	headerBtn.BackgroundColor3 = Theme.Surface
	headerBtn.BackgroundTransparency = 0.2
	headerBtn.Text = ""
	headerBtn.AutoButtonColor = false
	headerBtn.ZIndex = 19
	headerBtn.Parent = root
	Corner(headerBtn, 8)
	Stroke(headerBtn, accent, 1, 0.55)
	Ripple(headerBtn, accent, 22)

	local titleLbl = Instance.new("TextLabel")
	titleLbl.Position = UDim2.fromOffset(12, 0)
	titleLbl.Size = UDim2.new(0.5, -12, 1, 0)
	titleLbl.BackgroundTransparency = 1
	titleLbl.Text = name
	titleLbl.Font = Enum.Font.GothamBold
	titleLbl.TextSize = 11.5
	titleLbl.TextColor3 = Theme.Text
	titleLbl.TextXAlignment = Enum.TextXAlignment.Left
	titleLbl.ZIndex = 20
	titleLbl.Parent = headerBtn

	local valLbl = Instance.new("TextLabel")
	valLbl.Position = UDim2.new(0.5, 0, 0, 0)
	valLbl.Size = UDim2.new(0.5, -34, 1, 0)
	valLbl.BackgroundTransparency = 1
	valLbl.Text = tostring(selected)
	valLbl.Font = Enum.Font.GothamBold
	valLbl.TextSize = 11
	valLbl.TextColor3 = accent
	valLbl.TextXAlignment = Enum.TextXAlignment.Right
	valLbl.ZIndex = 20
	valLbl.Parent = headerBtn

	local arrowLbl = Instance.new("TextLabel")
	arrowLbl.AnchorPoint = Vector2.new(1, 0.5)
	arrowLbl.Position = UDim2.new(1, -12, 0.5, 0)
	arrowLbl.Size = UDim2.fromOffset(18, 18)
	arrowLbl.BackgroundTransparency = 1
	arrowLbl.Text = "▾"
	arrowLbl.Font = Enum.Font.GothamBold
	arrowLbl.TextSize = 13
	arrowLbl.TextColor3 = Theme.TextMuted
	arrowLbl.ZIndex = 20
	arrowLbl.Parent = headerBtn

	local listFrame = Instance.new("Frame")
	listFrame.Position = UDim2.fromOffset(0, 46)
	listFrame.Size = UDim2.new(1, 0, 0, 0)
	listFrame.BackgroundColor3 = Theme.Sidebar
	listFrame.BackgroundTransparency = 0.16
	listFrame.BorderSizePixel = 0
	listFrame.ZIndex = 20
	listFrame.Parent = root
	Corner(listFrame, 8)
	Stroke(listFrame, accent, 1, 0.5)
	Padding(listFrame, 4, 4, 4, 4)
	ListLayout(listFrame, 4)

	local open = false
	local dropObj = setmetatable({
		Value = selected,
		Options = options,
		Flag = flag,
		_callback = callback,
	}, DropdownClass)

	local function rebuildOptions(items)
		for _, child in ipairs(listFrame:GetChildren()) do
			if child:IsA("TextButton") then
				child:Destroy()
			end
		end
		for _, opt in ipairs(items) do
			local optText = tostring(opt)
			local item = Instance.new("TextButton")
			item.Size = UDim2.new(1, 0, 0, 30)
			item.BackgroundColor3 = Theme.Surface
			item.BackgroundTransparency = 0.25
			item.Text = optText
			item.Font = Enum.Font.GothamMedium
			item.TextSize = 11
			item.TextColor3 = (optText == tostring(dropObj.Value)) and accent or Theme.Text
			item.AutoButtonColor = false
			item.ZIndex = 21
			item.Parent = listFrame
			Corner(item, 6)
			item.MouseButton1Click:Connect(function()
				dropObj:Set(optText, false)
				open = false
				Tween(arrowLbl, 0.18, { Rotation = 0 })
				Tween(listFrame, 0.2, { Size = UDim2.new(1, 0, 0, 0) })
				Tween(root, 0.2, { Size = UDim2.new(1, 0, 0, 42) })
			end)
		end
	end

	function dropObj:Set(newVal, silent)
		self.Value = tostring(newVal or "")
		valLbl.Text = self.Value
		if self.Flag then
			Library.Flags[self.Flag] = self.Value
		end
		for _, child in ipairs(listFrame:GetChildren()) do
			if child:IsA("TextButton") then
				child.TextColor3 = (child.Text == self.Value) and accent or Theme.Text
			end
		end
		if not silent and self._callback then
			task.spawn(self._callback, self.Value)
		end
	end

	function dropObj:Refresh(newItems, keepValue)
		self.Options = newItems or {}
		rebuildOptions(self.Options)
		if not keepValue then
			local first = self.Options[1] or ""
			self:Set(first, true)
		end
	end

	rebuildOptions(options)
	if flag then
		Library.Flags[flag] = selected
	end

	headerBtn.MouseButton1Click:Connect(function()
		open = not open
		local listHeight = math.max(#dropObj.Options * 34 + 8, 12)
		Tween(arrowLbl, 0.18, { Rotation = open and 180 or 0 })
		Tween(listFrame, 0.22, { Size = open and UDim2.new(1, 0, 0, listHeight) or UDim2.new(1, 0, 0, 0) })
		Tween(root, 0.22, { Size = open and UDim2.new(1, 0, 0, 48 + listHeight) or UDim2.new(1, 0, 0, 42) })
	end)

	table.insert(self.SearchEntries, { Frame = root, Key = string.lower(name) })
	return dropObj
end

function TabClass:CreateInput(opts)
	opts = opts or {}
	local name = tostring(opts.Name or "Input")
	local placeholder = tostring(opts.Placeholder or "Enter text...")
	local callback = opts.Callback
	local accent = self.Window.Config.AccentColor
	self.Order += 1

	local card = Instance.new("Frame")
	card.LayoutOrder = self.Order
	card.Size = UDim2.new(1, 0, 0, 44)
	card.BackgroundColor3 = Theme.Surface
	card.BackgroundTransparency = 0.2
	card.BorderSizePixel = 0
	card.ZIndex = 18
	card.Parent = self.Page
	Corner(card, 8)
	local st = Stroke(card, accent, 1, 0.55)

	local titleLbl = Instance.new("TextLabel")
	titleLbl.Position = UDim2.fromOffset(12, 0)
	titleLbl.Size = UDim2.new(0.42, -12, 1, 0)
	titleLbl.BackgroundTransparency = 1
	titleLbl.Text = name
	titleLbl.Font = Enum.Font.GothamBold
	titleLbl.TextSize = 11.5
	titleLbl.TextColor3 = Theme.Text
	titleLbl.TextXAlignment = Enum.TextXAlignment.Left
	titleLbl.ZIndex = 19
	titleLbl.Parent = card

	local boxHolder = Instance.new("Frame")
	boxHolder.AnchorPoint = Vector2.new(1, 0.5)
	boxHolder.Position = UDim2.new(1, -10, 0.5, 0)
	boxHolder.Size = UDim2.new(0.54, 0, 0, 30)
	boxHolder.BackgroundColor3 = Theme.Sidebar
	boxHolder.BackgroundTransparency = 0.15
	boxHolder.BorderSizePixel = 0
	boxHolder.ZIndex = 19
	boxHolder.Parent = card
	Corner(boxHolder, 6)
	local bStroke = Stroke(boxHolder, Theme.Border, 1, 0.35)

	local box = Instance.new("TextBox")
	box.Position = UDim2.fromOffset(8, 0)
	box.Size = UDim2.new(1, -16, 1, 0)
	box.BackgroundTransparency = 1
	box.PlaceholderText = placeholder
	box.PlaceholderColor3 = Theme.TextDim
	box.Text = ""
	box.Font = Enum.Font.GothamMedium
	box.TextSize = 11
	box.TextColor3 = Theme.Text
	box.TextXAlignment = Enum.TextXAlignment.Left
	box.ClearTextOnFocus = false
	box.ZIndex = 20
	box.Parent = boxHolder

	box.Focused:Connect(function()
		Tween(st, 0.15, { Transparency = 0.15 })
		Tween(bStroke, 0.15, { Color = accent, Transparency = 0.1 })
	end)
	box.FocusLost:Connect(function(enterPressed)
		Tween(st, 0.15, { Transparency = 0.55 })
		Tween(bStroke, 0.15, { Color = Theme.Border, Transparency = 0.35 })
		if callback then
			task.spawn(callback, box.Text, enterPressed)
		end
	end)

	table.insert(self.SearchEntries, { Frame = card, Key = string.lower(name) })
	return {
		Set = function(_, newText)
			box.Text = tostring(newText or "")
		end,
		Get = function()
			return box.Text
		end,
	}
end

function Library:Destroy()
	if State.ActiveWindow then
		State.ActiveWindow.Destroyed = true
		if State.ActiveWindow._toggle then
			State.ActiveWindow._toggle.Destroy()
		end
		State.ActiveWindow = nil
	end
	for _, conn in ipairs(State.Connections) do
		pcall(function()
			conn:Disconnect()
		end)
	end
	State.Connections = {}
	for _, gui in ipairs(State.Guis) do
		pcall(function()
			gui:Destroy()
		end)
	end
	State.Guis = {}
	State.NotifyGui = nil
	State.NotifyHolder = nil
	PurgeOldGuis()
end

local TestWindow = Library:CreateWindow({ Name = "Z-01 HUB", Tag = "PREMIUM", BackgroundImage = "", BackgroundTransparency = 0.2, ToggleKey = Enum.KeyCode.RightControl })
local TestTab = TestWindow:CreateTab({ Name = "Main" })
Library:Notify({ Title = "Z-01 HUB", Content = "UI Library ready.", Duration = 2.5 })

return Library
