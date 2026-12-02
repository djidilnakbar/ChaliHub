--====================================================
-- CHALIHUB | LUXURY EDITION
-- Emas + zamrud, kaca gelap, bayangan berlapis
-- Muncul di tengah layar | Tab Home (profil, statistik, informasi, koordinat)
-- Komponen siap pakai: NewPage, Section, Row, Toggle, Action, InfoRow, Notify
--====================================================

local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local TextService = game:GetService("TextService")
local Stats = game:GetService("Stats")
local MarketplaceService = game:GetService("MarketplaceService")
local TeleportService = game:GetService("TeleportService")

local Player = Players.LocalPlayer
local PlayerGui = Player:WaitForChild("PlayerGui")

local Old = PlayerGui:FindFirstChild("ChaliHubUI")
if Old then
	Old:Destroy()
end

--====================================================
-- THEME
--====================================================

local White = Color3.new(1, 1, 1)

local Theme = {
	Window     = Color3.fromRGB(12, 18, 20),
	Window2    = Color3.fromRGB(24, 18, 13),
	Top        = Color3.fromRGB(9, 14, 16),
	Row        = Color3.fromRGB(22, 30, 32),
	RowHover   = Color3.fromRGB(32, 43, 44),
	Stroke     = Color3.fromRGB(52, 66, 66),
	ActiveTab  = Color3.fromRGB(40, 54, 46),
	Off        = Color3.fromRGB(58, 72, 70),

	Text       = Color3.fromRGB(245, 249, 243),
	Muted      = Color3.fromRGB(190, 204, 198),
	Dark       = Color3.fromRGB(12, 20, 18),

	Gold       = Color3.fromRGB(226, 186, 118),
	Champagne  = Color3.fromRGB(243, 222, 172),
	Green      = Color3.fromRGB(60, 205, 120),
	LightBlue  = Color3.fromRGB(125, 208, 245),
	Red        = Color3.fromRGB(215, 85, 75),
}

local GoldSeq = ColorSequence.new({
	ColorSequenceKeypoint.new(0.00, Theme.Gold),
	ColorSequenceKeypoint.new(0.25, Theme.Champagne),
	ColorSequenceKeypoint.new(0.50, Theme.Green),
	ColorSequenceKeypoint.new(0.75, Theme.LightBlue),
	ColorSequenceKeypoint.new(1.00, Theme.Gold),
})

-- gradasi kaca tipis untuk kartu dan baris (atas terang, bawah gelap)
local GlassSeq = ColorSequence.new(White, Color3.fromRGB(172, 172, 172))

local Left = Enum.TextXAlignment.Left
local Right = Enum.TextXAlignment.Right
local Center = Enum.TextXAlignment.Center
local FontBold = Enum.Font.GothamBold
local FontBlack = Enum.Font.GothamBlack
local FontMedium = Enum.Font.GothamMedium

-- ukuran dan jarak (satu sistem supaya semuanya sejajar)
local W, H = 640, 352
local Margin = 16
local Gap = 10
local TopH = 56
local TabsY = 62
local ContentY = 98
local FooterH = 24
local Radius = 14

--====================================================
-- HELPERS
--====================================================

local function Create(class, props, parent)
	local obj = Instance.new(class)
	for k, v in pairs(props) do
		obj[k] = v
	end
	obj.Parent = parent
	return obj
end

local function Round(obj, radius)
	return Create("UICorner", { CornerRadius = UDim.new(0, radius) }, obj)
end

local function Pill(obj)
	return Create("UICorner", { CornerRadius = UDim.new(1, 0) }, obj)
end

local function Tween(obj, time, goal, style, dir)
	local t = TweenService:Create(
		obj,
		TweenInfo.new(time, style or Enum.EasingStyle.Quint, dir or Enum.EasingDirection.Out),
		goal
	)
	t:Play()
	return t
end

local function Label(props, parent)
	props.BackgroundTransparency = props.BackgroundTransparency or 1
	props.BorderSizePixel = 0
	props.TextStrokeTransparency = props.TextStrokeTransparency or 0.8
	return Create("TextLabel", props, parent)
end

local function Measure(text, size, font)
	return TextService:GetTextSize(text, size, font, Vector2.new(1000, 100)).X
end

-- ukuran huruf terbesar (<= start) agar teks muat tanpa terpotong
local function FitSize(text, font, start, minSize, maxW)
	local size = start
	while size > minSize and Measure(text, size, font) > maxW do
		size -= 1
	end
	return size
end

local Rotators = {}
local function GStroke(obj, thickness, transparency)
	local stroke = Create("UIStroke", {
		Color = White,
		Thickness = thickness,
		Transparency = transparency,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
	}, obj)
	local grad = Create("UIGradient", { Color = GoldSeq }, stroke)
	table.insert(Rotators, grad)
	return stroke
end

local Orders = {}
local function Order(page)
	Orders[page] = (Orders[page] or 0) + 1
	return Orders[page]
end

local function Drag(object, handle)
	local dragging, startInput, startPosition = false, nil, nil

	handle.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.Touch
		or input.UserInputType == Enum.UserInputType.MouseButton1 then
			dragging = true
			startInput = input.Position
			startPosition = object.Position
		end
	end)

	UIS.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.Touch
		or input.UserInputType == Enum.UserInputType.MouseButton1 then
			dragging = false
		end
	end)

	UIS.InputChanged:Connect(function(input)
		if dragging and (
			input.UserInputType == Enum.UserInputType.Touch
			or input.UserInputType == Enum.UserInputType.MouseMovement
		) then
			local delta = input.Position - startInput
			object.Position = UDim2.new(
				startPosition.X.Scale,
				startPosition.X.Offset + delta.X,
				startPosition.Y.Scale,
				startPosition.Y.Offset + delta.Y
			)
		end
	end)
end

--====================================================
-- WINDOW (pas di tengah layar)
--====================================================

local Gui = Create("ScreenGui", {
	Name = "ChaliHubUI",
	ResetOnSpawn = false,
	DisplayOrder = 999,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	IgnoreGuiInset = false,
}, PlayerGui)

local ShownPos = UDim2.new(0.5, 0, 0.5, 0)
local HiddenPos = UDim2.new(0.5, 0, 0, -H)

local Root = Create("Frame", {
	Name = "Root",
	AnchorPoint = Vector2.new(0.5, 0.5),
	Size = UDim2.fromOffset(W, H),
	Position = HiddenPos,
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
}, Gui)

-- skala otomatis agar pas di layar HP.
-- LeftSafe = ruang kiri/kanan untuk ikon menu Roblox. Naikkan jika masih menabrak.
local LeftSafe = 84
local Fit = Create("UIScale", { Scale = 1 }, Root)
local function UpdateFit()
	local size = Gui.AbsoluteSize
	if size.X <= 0 or size.Y <= 0 then
		local cam = workspace.CurrentCamera
		if not cam then
			return
		end
		size = cam.ViewportSize
	end
	local sx = (size.X - LeftSafe * 2) / W
	local sy = (size.Y - 8) / H
	Fit.Scale = math.clamp(math.min(sx, sy), 0.5, 1.5)
end
UpdateFit()
Gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(UpdateFit)

-- glow berlapis tiga warna
local function Glow(pad, color, transparency, radius)
	local f = Create("Frame", {
		Size = UDim2.fromOffset(W + pad * 2, H + pad * 2),
		Position = UDim2.fromOffset(-pad, -pad),
		BackgroundColor3 = color,
		BackgroundTransparency = transparency,
		BorderSizePixel = 0,
	}, Root)
	Round(f, radius)
end
Glow(22, Theme.LightBlue, 0.985, 44)
Glow(12, Theme.Green, 0.965, 34)
Glow(5, Theme.Gold, 0.92, 27)

local Main = Create("Frame", {
	Name = "Main",
	Size = UDim2.fromScale(1, 1),
	BackgroundColor3 = White,
	BorderSizePixel = 0,
}, Root)
Round(Main, 22)
Create("UIGradient", {
	Color = ColorSequence.new(Theme.Window, Theme.Window2),
	Rotation = 60,
}, Main)
GStroke(Main, 1.6, 0.1)

-- cahaya ambient di dalam jendela (terlihat di sela kartu)
local function Orb(size, x, y, color, transparency)
	local o = Create("Frame", {
		Size = UDim2.fromOffset(size, size),
		Position = UDim2.fromOffset(x, y),
		BackgroundColor3 = color,
		BackgroundTransparency = transparency,
		BorderSizePixel = 0,
	}, Main)
	Pill(o)
end
Orb(220, W - 230, 40, Theme.Gold, 0.95)
Orb(130, W - 185, 85, Theme.Gold, 0.92)
Orb(230, 8, H - 240, Theme.Green, 0.95)
Orb(130, 58, H - 190, Theme.Green, 0.92)

--====================================================
-- TOP BAR
--====================================================

local TopBar = Create("Frame", {
	Name = "TopBar",
	Size = UDim2.new(1, 0, 0, TopH),
	BackgroundColor3 = Theme.Top,
	BackgroundTransparency = 0.05,
	BorderSizePixel = 0,
}, Main)
Round(TopBar, 22)
Create("UIGradient", {
	Color = ColorSequence.new(Theme.Top, Color3.fromRGB(20, 26, 24)),
}, TopBar)

-- menutup sudut bawah top bar agar rata
local TopFill = Create("Frame", {
	Size = UDim2.new(1, 0, 0, 22),
	Position = UDim2.new(0, 0, 1, -22),
	BackgroundColor3 = Theme.Top,
	BackgroundTransparency = 0.05,
	BorderSizePixel = 0,
}, TopBar)
Create("UIGradient", {
	Color = ColorSequence.new(Theme.Top, Color3.fromRGB(20, 26, 24)),
}, TopFill)

-- garis pemisah emas yang memudar di ujung
local Divider = Create("Frame", {
	Size = UDim2.new(1, -40, 0, 1),
	Position = UDim2.fromOffset(20, TopH),
	BackgroundColor3 = Theme.Gold,
	BorderSizePixel = 0,
}, Main)
Create("UIGradient", {
	Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.5, 0.45),
		NumberSequenceKeypoint.new(1, 1),
	}),
}, Divider)

-- kilau yang bergerak di garis pemisah
local Shine = Create("Frame", {
	Size = UDim2.new(1, -40, 0, 1),
	Position = UDim2.fromOffset(20, TopH),
	BackgroundColor3 = Theme.Champagne,
	BorderSizePixel = 0,
}, Main)
local ShineGrad = Create("UIGradient", {
	Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.42, 1),
		NumberSequenceKeypoint.new(0.5, 0),
		NumberSequenceKeypoint.new(0.58, 1),
		NumberSequenceKeypoint.new(1, 1),
	}),
}, Shine)

-- logo bulat
local LogoRing = Create("Frame", {
	Size = UDim2.fromOffset(38, 38),
	Position = UDim2.fromOffset(Margin, 9),
	BackgroundColor3 = White,
	BorderSizePixel = 0,
}, TopBar)
Pill(LogoRing)
table.insert(Rotators, Create("UIGradient", { Color = GoldSeq }, LogoRing))

local Logo = Create("Frame", {
	Size = UDim2.fromOffset(32, 32),
	Position = UDim2.fromOffset(3, 3),
	BackgroundColor3 = Theme.Top,
	BorderSizePixel = 0,
}, LogoRing)
Pill(Logo)
Label({
	Size = UDim2.fromScale(1, 1),
	Text = "C",
	TextColor3 = Theme.Champagne,
	Font = FontBlack,
	TextSize = 18,
}, Logo)

-- judul dengan gradasi emas (lebar diukur supaya lencana pas di sampingnya)
local TitleW = Measure("ChaliHub", 20, FontBlack)
local Title = Label({
	Size = UDim2.fromOffset(TitleW + 4, 24),
	Position = UDim2.fromOffset(64, 16),
	Text = "ChaliHub",
	TextColor3 = White,
	Font = FontBlack,
	TextSize = 20,
	TextXAlignment = Left,
}, TopBar)
Create("UIGradient", {
	Color = ColorSequence.new(Theme.Champagne, Theme.Gold),
}, Title)

local Badge = Label({
	Size = UDim2.fromOffset(44, 18),
	Position = UDim2.fromOffset(64 + TitleW + 10, 19),
	BackgroundColor3 = Theme.Dark,
	BackgroundTransparency = 0.2,
	Text = "V2.0",
	TextColor3 = Theme.Gold,
	Font = FontBlack,
	TextSize = 11,
}, TopBar)
Pill(Badge)
Create("UIStroke", { Color = Theme.Gold, Thickness = 1, Transparency = 0.5 }, Badge)

-- tombol bulat kecil (minimize / close)
local function TopButton(x, color, text, textColor)
	local btn = Create("TextButton", {
		Size = UDim2.fromOffset(26, 26),
		Position = UDim2.new(1, x, 0, 15),
		BackgroundColor3 = color,
		Text = text,
		TextColor3 = textColor,
		Font = FontBlack,
		TextSize = 12,
		AutoButtonColor = false,
		BorderSizePixel = 0,
	}, TopBar)
	Pill(btn)
	Create("UIStroke", { Color = White, Thickness = 1, Transparency = 0.85 }, btn)
	btn.MouseEnter:Connect(function()
		Tween(btn, 0.15, { BackgroundColor3 = color:Lerp(White, 0.25) })
	end)
	btn.MouseLeave:Connect(function()
		Tween(btn, 0.15, { BackgroundColor3 = color })
	end)
	return btn
end

local CloseBtn = TopButton(-42, Theme.Red, "X", White)
local MinimizeBtn = TopButton(-74, Theme.Off, "-", Theme.Text)

Drag(Root, TopBar)

--====================================================
-- PLAKAT SAMBUTAN (di header, ruang kosong antara judul dan tombol)
-- Tidak menutupi konten apa pun, muncul halus lalu menetap.
--====================================================

local Welcome, WelcomeStroke
do
	local leftEdge = 64 + TitleW + 10 + 44 + 16 -- ujung kanan lencana + jarak
	local rightEdge = 90 -- jarak dari tepi kanan (di kiri tombol minimize)
	local maxW = W - leftEdge - rightEdge

	local line1 = "SELAMAT DATANG"
	local line2 = Player.DisplayName
	local textX = 46
	local padR = 18
	local maxText = maxW - textX - padR

	-- nama panjang: kecilkan huruf dulu, potong rapi (dengan "…") hanya pilihan terakhir
	local nameSize = 15
	while nameSize > 11 and Measure(line2, nameSize, FontBlack) > maxText do
		nameSize -= 1
	end
	local trimmed = false
	while utf8.len(line2) > 1
		and Measure(trimmed and (line2 .. "…") or line2, nameSize, FontBlack) > maxText do
		line2 = string.sub(line2, 1, (utf8.offset(line2, -1) or 1) - 1)
		trimmed = true
	end
	if trimmed then
		line2 = line2 .. "…"
	end

	-- lebar teks diukur lalu diberi ruang cadangan agar tidak pernah terpotong
	local w1 = Measure(line1, 10, FontBlack)
	local w2 = Measure(line2, nameSize, FontBlack)
	local textW = math.ceil(math.max(w1, w2)) + 10
	local plaqueW = textX + textW + padR

	Welcome = Create("CanvasGroup", {
		Name = "Welcome",
		AnchorPoint = Vector2.new(1, 0),
		Size = UDim2.fromOffset(plaqueW, 38),
		Position = UDim2.new(1, -rightEdge, 0, 9),
		BackgroundColor3 = Theme.Dark,
		BackgroundTransparency = 0.2,
		BorderSizePixel = 0,
		GroupTransparency = 1,
	}, TopBar)
	Pill(Welcome)
	Create("UIGradient", {
		Color = ColorSequence.new(White, Color3.fromRGB(150, 150, 150)),
		Rotation = 90,
	}, Welcome)
	WelcomeStroke = GStroke(Welcome, 1.2, 1)

	-- avatar kecil dengan cincin emas
	local ring = Create("Frame", {
		Size = UDim2.fromOffset(30, 30),
		Position = UDim2.fromOffset(4, 4),
		BackgroundColor3 = White,
		BorderSizePixel = 0,
	}, Welcome)
	Pill(ring)
	table.insert(Rotators, Create("UIGradient", { Color = GoldSeq }, ring))
	local face = Create("ImageLabel", {
		Size = UDim2.fromOffset(26, 26),
		Position = UDim2.fromOffset(2, 2),
		BackgroundColor3 = Theme.Off,
		BorderSizePixel = 0,
		Image = "rbxthumb://type=AvatarHeadShot&id=" .. Player.UserId .. "&w=150&h=150",
	}, ring)
	Pill(face)

	-- teks dua baris: sapaan kecil (emas) + nama (gradasi sampanye)
	Label({
		Size = UDim2.fromOffset(textW, 12),
		Position = UDim2.fromOffset(textX, 6),
		Text = line1,
		TextColor3 = Theme.Gold,
		Font = FontBlack,
		TextSize = 10,
		TextXAlignment = Left,
	}, Welcome)
	local nameLabel = Label({
		Size = UDim2.fromOffset(textW, 16),
		Position = UDim2.fromOffset(textX, 18),
		Text = line2,
		TextColor3 = White,
		Font = FontBlack,
		TextSize = nameSize,
		TextXAlignment = Left,
	}, Welcome)
	Create("UIGradient", {
		Color = ColorSequence.new(Theme.Champagne, Theme.Gold),
	}, nameLabel)
end

--====================================================
-- NOTIFIKASI (toast) - Notify("teks", warna)
--====================================================

local CurrentToast
local function Notify(text, color)
	color = color or Theme.Gold
	if CurrentToast and CurrentToast.Parent then
		CurrentToast:Destroy()
	end

	-- lebar mengikuti teks (tidak pernah terpotong), tampil di ruang kosong baris tab
	local width = math.min(math.ceil(Measure(text, 12, FontBold)) + 62, 340)
	local toast = Create("CanvasGroup", {
		AnchorPoint = Vector2.new(0.5, 0),
		Size = UDim2.fromOffset(width, 30),
		Position = UDim2.new(0.5, 0, 0, TabsY + 1),
		BackgroundColor3 = Theme.Top,
		BorderSizePixel = 0,
		GroupTransparency = 1,
		ZIndex = 30,
	}, Main)
	CurrentToast = toast
	Pill(toast)
	local stroke = Create("UIStroke", { Color = color, Thickness = 1.2, Transparency = 1 }, toast)
	local dot = Create("Frame", {
		Size = UDim2.fromOffset(8, 8),
		Position = UDim2.fromOffset(16, 11),
		BackgroundColor3 = color,
		BorderSizePixel = 0,
		ZIndex = 31,
	}, toast)
	Pill(dot)
	Label({
		Size = UDim2.new(1, -44, 1, 0),
		Position = UDim2.fromOffset(32, 0),
		Text = text,
		TextColor3 = Theme.Text,
		Font = FontBold,
		TextSize = 12,
		TextXAlignment = Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
		ZIndex = 31,
	}, toast)

	-- isi dan garis tepi memudar serempak
	local sine, inOut = Enum.EasingStyle.Sine, Enum.EasingDirection.InOut
	Tween(toast, 0.3, { GroupTransparency = 0 }, sine, inOut)
	Tween(stroke, 0.3, { Transparency = 0.25 }, sine, inOut)
	task.delay(2.6, function()
		if toast.Parent then
			Tween(toast, 0.4, { GroupTransparency = 1 }, sine, inOut)
			Tween(stroke, 0.4, { Transparency = 1 }, sine, inOut)
			task.wait(0.45)
			if toast.Parent then
				toast:Destroy()
			end
		end
	end)
end

--====================================================
-- TABS (pil) + JAM + CONTENT + FOOTER
-- Tambah tab baru: isi TabDefs, lalu buat halamannya dengan NewPage("id")
--====================================================

local TabBar = Create("Frame", {
	Position = UDim2.fromOffset(Margin, TabsY),
	Size = UDim2.new(1, -180, 0, 32),
	BackgroundTransparency = 1,
}, Main)
Create("UIListLayout", {
	FillDirection = Enum.FillDirection.Horizontal,
	Padding = UDim.new(0, 8),
	SortOrder = Enum.SortOrder.LayoutOrder,
}, TabBar)

-- jam di kanan baris tab (tepi kanan sejajar dengan konten)
local ClockChip = Create("Frame", {
	Size = UDim2.fromOffset(116, 32),
	Position = UDim2.new(1, -(Margin + 116), 0, TabsY),
	BackgroundColor3 = Theme.Top,
	BackgroundTransparency = 0.1,
	BorderSizePixel = 0,
}, Main)
Pill(ClockChip)
local ClockLabel = Label({
	Size = UDim2.fromScale(1, 1),
	Text = "00:00:00",
	TextColor3 = Theme.Champagne,
	Font = FontBold,
	TextSize = 14,
}, ClockChip)

local ContentH = H - ContentY - FooterH - 8
local Content = Create("Frame", {
	Position = UDim2.fromOffset(Margin, ContentY),
	Size = UDim2.new(1, -Margin * 2, 0, ContentH),
	BackgroundTransparency = 1,
	ClipsDescendants = true,
}, Main)

-- footer
local FooterLine = Create("Frame", {
	Size = UDim2.new(1, -40, 0, 1),
	Position = UDim2.new(0, 20, 1, -FooterH - 2),
	BackgroundColor3 = Theme.Gold,
	BackgroundTransparency = 0.6,
	BorderSizePixel = 0,
}, Main)
Create("UIGradient", {
	Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.5, 0),
		NumberSequenceKeypoint.new(1, 1),
	}),
}, FooterLine)

local FooterDot = Create("Frame", {
	Size = UDim2.fromOffset(6, 6),
	Position = UDim2.new(0, 22, 1, -FooterH + 8),
	BackgroundColor3 = Theme.Green,
	BorderSizePixel = 0,
}, Main)
Pill(FooterDot)
local FooterText = Label({
	Size = UDim2.new(1, -60, 0, 16),
	Position = UDim2.new(0, 34, 1, -FooterH + 3),
	Text = "ChaliHub  •  Memuat...",
	TextColor3 = Theme.Muted,
	Font = FontBold,
	TextSize = 12,
	TextXAlignment = Left,
}, Main)

local TabDefs = {
	{ id = "Home", title = "Home" },
}

local Tabs, Pages = {}, {}

local function SelectTab(id)
	for _, def in ipairs(TabDefs) do
		local t = Tabs[def.id]
		local on = def.id == id
		Tween(t.Btn, 0.2, { BackgroundColor3 = on and Theme.ActiveTab or Theme.Row })
		Tween(t.Name, 0.2, { TextColor3 = on and Theme.Champagne or Theme.Muted })
		t.Stroke.Transparency = on and 0.35 or 1
		if Pages[def.id] then
			Pages[def.id].Visible = on
		end
	end
end

for i, def in ipairs(TabDefs) do
	local btn = Create("TextButton", {
		Size = UDim2.fromOffset(128, 32),
		BackgroundColor3 = Theme.Row,
		Text = "",
		AutoButtonColor = false,
		BorderSizePixel = 0,
		LayoutOrder = i,
	}, TabBar)
	Pill(btn)
	Create("UIGradient", { Color = GlassSeq, Rotation = 90 }, btn)
	local stroke = Create("UIStroke", { Color = Theme.Gold, Thickness = 1, Transparency = 1 }, btn)

	local name = Label({
		Size = UDim2.fromScale(1, 1),
		Text = def.title,
		TextColor3 = Theme.Muted,
		Font = FontBold,
		TextSize = 14,
		TextXAlignment = Center,
	}, btn)

	btn.MouseEnter:Connect(function()
		if Pages[def.id] and not Pages[def.id].Visible then
			Tween(btn, 0.15, { BackgroundColor3 = Theme.RowHover })
		end
	end)
	btn.MouseLeave:Connect(function()
		if Pages[def.id] and not Pages[def.id].Visible then
			Tween(btn, 0.15, { BackgroundColor3 = Theme.Row })
		end
	end)
	btn.Activated:Connect(function()
		SelectTab(def.id)
	end)

	Tabs[def.id] = { Btn = btn, Name = name, Stroke = stroke }
end

--====================================================
-- KOMPONEN SIAP PAKAI (untuk fitur yang kamu tambah sendiri)
--====================================================

local function NewPage(id)
	local page = Create("ScrollingFrame", {
		Name = id,
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollBarThickness = 3,
		ScrollBarImageColor3 = Theme.Gold,
		ScrollBarImageTransparency = 0.4,
		VerticalScrollBarInset = Enum.ScrollBarInset.None,
		ScrollingDirection = Enum.ScrollingDirection.Y,
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		Visible = false,
	}, Content)
	Create("UIListLayout", {
		Padding = UDim.new(0, Gap),
		SortOrder = Enum.SortOrder.LayoutOrder,
	}, page)
	-- padding 2px di empat sisi supaya garis tepi kartu tidak terpotong
	Create("UIPadding", {
		PaddingLeft = UDim.new(0, 2),
		PaddingRight = UDim.new(0, 2),
		PaddingTop = UDim.new(0, 2),
		PaddingBottom = UDim.new(0, 2),
	}, page)
	Pages[id] = page
	return page
end

local function Section(page, text)
	local holder = Create("Frame", {
		Size = UDim2.new(1, 0, 0, 16),
		BackgroundTransparency = 1,
		LayoutOrder = Order(page),
	}, page)
	local dot = Create("Frame", {
		Size = UDim2.fromOffset(7, 7),
		Position = UDim2.fromOffset(3, 4),
		BackgroundColor3 = Theme.Gold,
		BorderSizePixel = 0,
	}, holder)
	Pill(dot)

	local up = string.upper(text)
	local tw = Measure(up, 11, FontBlack)
	Label({
		Size = UDim2.fromOffset(tw + 2, 16),
		Position = UDim2.fromOffset(16, 0),
		Text = up,
		TextColor3 = Theme.Gold,
		Font = FontBlack,
		TextSize = 11,
		TextXAlignment = Left,
	}, holder)

	-- garis tipis memudar di kanan judul seksi
	local line = Create("Frame", {
		Size = UDim2.new(1, -(16 + tw + 14), 0, 1),
		Position = UDim2.new(0, 16 + tw + 10, 0.5, 0),
		BackgroundColor3 = Theme.Gold,
		BackgroundTransparency = 0.7,
		BorderSizePixel = 0,
	}, holder)
	Create("UIGradient", {
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.2),
			NumberSequenceKeypoint.new(1, 1),
		}),
	}, line)
end

local function Row(page, height)
	local row = Create("Frame", {
		Size = UDim2.new(1, 0, 0, height),
		BackgroundColor3 = Theme.Row,
		BackgroundTransparency = 0.14,
		BorderSizePixel = 0,
		LayoutOrder = Order(page),
	}, page)
	Round(row, Radius)
	Create("UIGradient", { Color = GlassSeq, Rotation = 90 }, row)

	-- kilau tipis di tepi atas (pengganti garis tepi)
	local sheen = Create("Frame", {
		Size = UDim2.new(1, -28, 0, 1),
		Position = UDim2.fromOffset(14, 0),
		BackgroundColor3 = Theme.Champagne,
		BackgroundTransparency = 0.7,
		BorderSizePixel = 0,
	}, row)
	Create("UIGradient", {
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.5, 0),
			NumberSequenceKeypoint.new(1, 1),
		}),
	}, sheen)
	return row
end

local function RowTexts(row, title, desc, rightSpace)
	Label({
		Size = UDim2.new(1, -rightSpace, 0, 16),
		Position = UDim2.fromOffset(16, 9),
		Text = title,
		TextColor3 = Theme.Text,
		Font = FontBold,
		TextSize = 13,
		TextXAlignment = Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
	}, row)
	return Label({
		Size = UDim2.new(1, -rightSpace, 0, 14),
		Position = UDim2.fromOffset(16, 27),
		Text = desc,
		TextColor3 = Theme.Muted,
		Font = FontMedium,
		TextSize = 11,
		TextXAlignment = Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
	}, row)
end

-- switch on/off: Toggle(page, { title, desc, callback = function(state) end })
local function Toggle(page, cfg)
	local row = Row(page, 52)
	RowTexts(row, cfg.title, cfg.desc, 84)

	local track = Create("Frame", {
		Size = UDim2.fromOffset(44, 24),
		Position = UDim2.new(1, -60, 0.5, -12),
		BackgroundColor3 = Theme.Off,
		BorderSizePixel = 0,
	}, row)
	Pill(track)
	local knob = Create("Frame", {
		Size = UDim2.fromOffset(18, 18),
		Position = UDim2.fromOffset(3, 3),
		BackgroundColor3 = White,
		BorderSizePixel = 0,
	}, track)
	Pill(knob)

	local enabled = false
	local hit = Create("TextButton", {
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		Text = "",
		AutoButtonColor = false,
		BorderSizePixel = 0,
	}, row)
	hit.MouseEnter:Connect(function()
		Tween(row, 0.15, { BackgroundColor3 = Theme.RowHover })
	end)
	hit.MouseLeave:Connect(function()
		Tween(row, 0.15, { BackgroundColor3 = Theme.Row })
	end)
	hit.Activated:Connect(function()
		enabled = not enabled
		Tween(track, 0.2, { BackgroundColor3 = enabled and Theme.Green or Theme.Off })
		Tween(knob, 0.25, {
			Position = enabled and UDim2.fromOffset(23, 3) or UDim2.fromOffset(3, 3),
		}, Enum.EasingStyle.Back)
		if cfg.callback then
			cfg.callback(enabled)
		end
	end)
end

-- tombol aksi: Action(page, { title, desc, text, color, callback = function(btn) end })
local function Action(page, cfg)
	local row = Row(page, 52)
	local desc = RowTexts(row, cfg.title, cfg.desc, 124)

	local base = cfg.color or Theme.Gold
	local btn = Create("TextButton", {
		Size = UDim2.fromOffset(96, 30),
		Position = UDim2.new(1, -112, 0.5, -15),
		BackgroundColor3 = base,
		Text = cfg.text,
		TextColor3 = cfg.textColor or Theme.Dark,
		Font = FontBlack,
		TextSize = 11,
		AutoButtonColor = false,
		BorderSizePixel = 0,
	}, row)
	Pill(btn)
	Create("UIGradient", {
		Color = ColorSequence.new(White, Color3.fromRGB(205, 205, 205)),
		Rotation = 90,
	}, btn)
	btn.MouseEnter:Connect(function()
		Tween(btn, 0.15, { BackgroundColor3 = base:Lerp(White, 0.25) })
	end)
	btn.MouseLeave:Connect(function()
		Tween(btn, 0.15, { BackgroundColor3 = base })
	end)
	btn.Activated:Connect(function()
		if cfg.callback then
			cfg.callback(btn)
		end
	end)
	return btn, desc
end

-- baris info kiri-kanan: v = InfoRow(page, "Judul", "nilai", warna)  ->  v.Text = "baru"
local function InfoRow(page, key, value, valueColor)
	local row = Row(page, 34)
	local dot = Create("Frame", {
		Size = UDim2.fromOffset(5, 5),
		Position = UDim2.new(0, 16, 0.5, -2),
		BackgroundColor3 = Theme.Gold,
		BorderSizePixel = 0,
	}, row)
	Pill(dot)
	Label({
		Size = UDim2.new(0.4, 0, 1, 0),
		Position = UDim2.fromOffset(30, 0),
		Text = key,
		TextColor3 = Theme.Muted,
		Font = FontBold,
		TextSize = 12,
		TextXAlignment = Left,
	}, row)
	return Label({
		Size = UDim2.new(0.6, -32, 1, 0),
		Position = UDim2.new(0.4, 16, 0, 0),
		Text = value,
		TextColor3 = valueColor or Theme.Text,
		Font = FontBold,
		TextSize = 12,
		TextXAlignment = Right,
		TextTruncate = Enum.TextTruncate.AtEnd,
	}, row)
end

-- strip info: satu baris dibagi rata jadi beberapa kolom bersekat
-- InfoStrip(page, { {"JUDUL", "nilai", warna}, ... }) -> daftar label nilai
local function InfoStrip(page, items)
	local row = Row(page, 44)
	local n = #items
	local values = {}
	for i, item in ipairs(items) do
		Label({
			Size = UDim2.new(1 / n, -12, 0, 13),
			Position = UDim2.new((i - 1) / n, 6, 0, 6),
			Text = item[1],
			TextColor3 = Theme.Muted,
			Font = FontBold,
			TextSize = 11,
			TextXAlignment = Center,
		}, row)
		values[i] = Label({
			Size = UDim2.new(1 / n, -12, 0, 18),
			Position = UDim2.new((i - 1) / n, 6, 0, 21),
			Text = item[2],
			TextColor3 = item[3] or Theme.Text,
			Font = FontBlack,
			TextSize = 15,
			TextXAlignment = Center,
			TextTruncate = Enum.TextTruncate.AtEnd,
		}, row)
		if i < n then
			local sep = Create("Frame", {
				Size = UDim2.fromOffset(1, 26),
				Position = UDim2.new(i / n, 0, 0.5, -13),
				BackgroundColor3 = Theme.Gold,
				BackgroundTransparency = 0.6,
				BorderSizePixel = 0,
			}, row)
			Create("UIGradient", {
				Transparency = NumberSequence.new({
					NumberSequenceKeypoint.new(0, 1),
					NumberSequenceKeypoint.new(0.5, 0),
					NumberSequenceKeypoint.new(1, 1),
				}),
				Rotation = 90,
			}, sep)
		end
	end
	return values
end

-- kartu statistik dengan meteran di bawah (dipakai dalam grid 2 x 2)
-- card = StatCard(parent, "JUDUL", warna, urutan); card.Value.Text = "..."; card.Set(0..1, warna)
-- card.Card = frame kartu (untuk menambah tombol di atasnya)
local function StatCard(parent, caption, accent, order)
	local card = Create("Frame", {
		BackgroundColor3 = Theme.Row,
		BackgroundTransparency = 0.14,
		BorderSizePixel = 0,
		LayoutOrder = order,
	}, parent)
	Round(card, Radius)
	Create("UIGradient", { Color = GlassSeq, Rotation = 90 }, card)

	-- cahaya lembut di bawah garis aksen
	local glow = Create("Frame", {
		Size = UDim2.new(1, -24, 0, 26),
		Position = UDim2.fromOffset(12, 2),
		BackgroundColor3 = accent,
		BackgroundTransparency = 0.88,
		BorderSizePixel = 0,
	}, card)
	Round(glow, 10)
	Create("UIGradient", {
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0),
			NumberSequenceKeypoint.new(1, 1),
		}),
		Rotation = 90,
	}, glow)

	local bar = Create("Frame", {
		Size = UDim2.new(1, -32, 0, 2),
		Position = UDim2.fromOffset(16, 0),
		BackgroundColor3 = accent,
		BorderSizePixel = 0,
	}, card)
	Round(bar, 1)
	Create("UIGradient", {
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.5, 0),
			NumberSequenceKeypoint.new(1, 1),
		}),
	}, bar)

	local value = Label({
		Size = UDim2.new(1, 0, 0, 28),
		Position = UDim2.fromOffset(0, 12),
		Text = "-",
		TextColor3 = Theme.Text,
		Font = FontBlack,
		TextSize = 22,
	}, card)
	Label({
		Size = UDim2.new(1, 0, 0, 14),
		Position = UDim2.fromOffset(0, 42),
		Text = caption,
		TextColor3 = Theme.Muted,
		Font = FontBold,
		TextSize = 11,
	}, card)

	-- meteran tipis
	local track = Create("Frame", {
		Size = UDim2.new(1, -32, 0, 4),
		Position = UDim2.fromOffset(16, 62),
		BackgroundColor3 = Theme.Off,
		BackgroundTransparency = 0.35,
		BorderSizePixel = 0,
	}, card)
	Pill(track)
	local fill = Create("Frame", {
		Size = UDim2.new(0, 0, 1, 0),
		BackgroundColor3 = accent,
		BorderSizePixel = 0,
	}, track)
	Pill(fill)

	return {
		Card = card,
		Value = value,
		Set = function(fraction, color)
			Tween(fill, 0.45, {
				Size = UDim2.new(math.clamp(fraction, 0, 1), 0, 1, 0),
				BackgroundColor3 = color or accent,
			})
		end,
	}
end

-- chip kecil berbentuk pil (otomatis menyesuaikan lebar teks)
-- mengembalikan chip, dan titik berdenyut kalau withDot = true
local function Chip(parent, text, textColor, withDot)
	local chip = Create("TextLabel", {
		Size = UDim2.fromOffset(0, 26),
		AutomaticSize = Enum.AutomaticSize.X,
		BackgroundColor3 = Theme.Window,
		BackgroundTransparency = 0.1,
		BorderSizePixel = 0,
		Text = text,
		TextColor3 = textColor,
		Font = FontBold,
		TextSize = 11,
		TextStrokeTransparency = 0.8,
	}, parent)
	Pill(chip)
	Create("UIPadding", {
		PaddingLeft = UDim.new(0, withDot and 20 or 9),
		PaddingRight = UDim.new(0, 9),
	}, chip)
	local dot
	if withDot then
		dot = Create("Frame", {
			Size = UDim2.fromOffset(8, 8),
			Position = UDim2.fromOffset(-14, 9),
			BackgroundColor3 = Theme.Green,
			BorderSizePixel = 0,
		}, chip)
		Pill(dot)
	end
	return chip, dot
end

--====================================================
-- HALAMAN: HOME
-- Baris atas: profil (kiri) + statistik 2x2 (kanan). Bawah: satu strip informasi + koordinat.
-- Total 164 + 10 + 44 = pas satu layar tanpa scroll
--====================================================

local Home = NewPage("Home")

local BannerGrad, OnlineDot, ChipDot

local TopRow = Create("Frame", {
	Size = UDim2.new(1, 0, 0, 164),
	BackgroundTransparency = 1,
	LayoutOrder = Order(Home),
}, Home)
local ProfileW = 360

-- PROFIL -------------------------------------------------
do
	local row = Row(TopRow, 164)
	row.Size = UDim2.new(0, ProfileW, 1, 0)
	row.Position = UDim2.fromOffset(0, 0)

	-- banner gradasi emas ke zamrud
	local banner = Create("Frame", {
		Size = UDim2.new(1, -16, 0, 42),
		Position = UDim2.fromOffset(8, 8),
		BackgroundColor3 = White,
		BorderSizePixel = 0,
		ClipsDescendants = true,
	}, row)
	Round(banner, 12)
	BannerGrad = Create("UIGradient", {
		Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Theme.Gold),
			ColorSequenceKeypoint.new(0.55, Theme.Green),
			ColorSequenceKeypoint.new(1, Theme.LightBlue),
		}),
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.55),
			NumberSequenceKeypoint.new(1, 0.9),
		}),
	}, banner)
	Create("UIStroke", { Color = Theme.Gold, Thickness = 1, Transparency = 0.7 }, banner)

	-- garis diagonal tipis sebagai motif banner
	for i = 0, 9 do
		Create("Frame", {
			Size = UDim2.fromOffset(2, 110),
			Position = UDim2.fromOffset(i * 44 - 20, -34),
			Rotation = 28,
			BackgroundColor3 = White,
			BackgroundTransparency = 0.93,
			BorderSizePixel = 0,
		}, banner)
	end

	-- status keanggotaan di kanan banner
	local member = Player.MembershipType == Enum.MembershipType.Premium and "ROBLOX PREMIUM" or "MEMBER"
	local mw = Measure(member, 12, FontBlack)
	Label({
		AnchorPoint = Vector2.new(1, 0),
		Size = UDim2.new(0, mw + 2, 1, 0),
		Position = UDim2.new(1, -16, 0, 0),
		Text = member,
		TextColor3 = Theme.Text,
		Font = FontBlack,
		TextSize = 12,
		TextStrokeTransparency = 0.5,
		TextXAlignment = Right,
	}, banner)
	local diamond = Create("Frame", {
		Size = UDim2.fromOffset(8, 8),
		Position = UDim2.new(1, -(16 + mw + 16), 0.5, -4),
		Rotation = 45,
		BackgroundColor3 = White,
		BorderSizePixel = 0,
	}, banner)
	Create("UIGradient", { Color = GoldSeq }, diamond)

	-- halo lembut di belakang avatar
	local halo = Create("Frame", {
		Size = UDim2.fromOffset(116, 116),
		Position = UDim2.fromOffset(8, 28),
		BackgroundColor3 = Theme.Gold,
		BackgroundTransparency = 0.9,
		BorderSizePixel = 0,
	}, row)
	Pill(halo)

	-- avatar bulat dengan cincin warna berputar
	local ring = Create("Frame", {
		Size = UDim2.fromOffset(96, 96),
		Position = UDim2.fromOffset(18, 38),
		BackgroundColor3 = White,
		BorderSizePixel = 0,
	}, row)
	Pill(ring)
	table.insert(Rotators, Create("UIGradient", { Color = GoldSeq }, ring))

	local avatar = Create("ImageLabel", {
		Size = UDim2.fromOffset(88, 88),
		Position = UDim2.fromOffset(4, 4),
		BackgroundColor3 = Theme.Off,
		BorderSizePixel = 0,
		Image = "rbxthumb://type=AvatarHeadShot&id=" .. Player.UserId .. "&w=150&h=150",
	}, ring)
	Pill(avatar)

	-- titik online
	OnlineDot = Create("Frame", {
		Size = UDim2.fromOffset(20, 20),
		Position = UDim2.fromOffset(70, 70),
		BackgroundColor3 = Theme.Green,
		BorderSizePixel = 0,
	}, ring)
	Pill(OnlineDot)
	Create("UIStroke", { Color = Theme.Champagne, Thickness = 2, Transparency = 0.25 }, OnlineDot)

	-- kolom teks: nama, username, chip (semua mulai di x = 134)
	Label({
		Size = UDim2.new(1, -148, 0, 28),
		Position = UDim2.fromOffset(134, 56),
		Text = Player.DisplayName,
		TextColor3 = Theme.Text,
		Font = FontBlack,
		TextSize = FitSize(Player.DisplayName, FontBlack, 22, 13, ProfileW - 152),
		TextXAlignment = Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
	}, row)
	Label({
		Size = UDim2.new(1, -148, 0, 20),
		Position = UDim2.fromOffset(134, 85),
		Text = "@" .. Player.Name,
		TextColor3 = Theme.Gold,
		Font = FontBold,
		TextSize = FitSize("@" .. Player.Name, FontBold, 15, 11, ProfileW - 152),
		TextXAlignment = Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
	}, row)

	local chips = Create("Frame", {
		Size = UDim2.new(1, -148, 0, 26),
		Position = UDim2.fromOffset(134, 114),
		BackgroundTransparency = 1,
	}, row)
	Create("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		Padding = UDim.new(0, 6),
		SortOrder = Enum.SortOrder.LayoutOrder,
	}, chips)

	Chip(chips, "ID " .. Player.UserId, Theme.Muted, false).LayoutOrder = 1
	local onChip, onDot = Chip(chips, "ONLINE", Theme.Green, true)
	onChip.LayoutOrder = 2
	ChipDot = onDot
end

-- STATISTIK (grid 2 x 2 di kanan profil) -------------------
local PingCard, FpsCard, PlayersCard, RejoinCard
do
	local holder = Create("Frame", {
		Size = UDim2.new(1, -(ProfileW + Gap), 1, 0),
		Position = UDim2.fromOffset(ProfileW + Gap, 0),
		BackgroundTransparency = 1,
	}, TopRow)
	Create("UIGridLayout", {
		CellSize = UDim2.new(0.5, -5, 0.5, -5),
		CellPadding = UDim2.fromOffset(Gap, Gap),
		SortOrder = Enum.SortOrder.LayoutOrder,
	}, holder)

	PingCard = StatCard(holder, "PING", Theme.LightBlue, 1)
	FpsCard = StatCard(holder, "FPS", Theme.Green, 2)
	PlayersCard = StatCard(holder, "PEMAIN", Theme.Gold, 3)

	-- kartu REJOIN: ketuk untuk masuk ulang ke game
	RejoinCard = StatCard(holder, "KETUK DI SINI", Theme.Champagne, 4)
	RejoinCard.Value.Text = "REJOIN"
	RejoinCard.Value.TextColor3 = Theme.Champagne
	RejoinCard.Set(1)

	local hit = Create("TextButton", {
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		Text = "",
		AutoButtonColor = false,
		BorderSizePixel = 0,
		ZIndex = 5,
	}, RejoinCard.Card)

	hit.MouseEnter:Connect(function()
		Tween(RejoinCard.Card, 0.15, { BackgroundColor3 = Theme.RowHover })
	end)
	hit.MouseLeave:Connect(function()
		Tween(RejoinCard.Card, 0.15, { BackgroundColor3 = Theme.Row })
	end)

	local busy = false
	hit.Activated:Connect(function()
		if busy then
			return
		end
		busy = true
		RejoinCard.Value.Text = "..."
		Notify("Masuk ulang ke server...", Theme.Champagne)
		local ok = pcall(function()
			if #Players:GetPlayers() <= 1 then
				-- sendirian di server: join server baru
				TeleportService:Teleport(game.PlaceId, Player)
			else
				-- masuk lagi ke server yang sama
				TeleportService:TeleportToPlaceInstance(game.PlaceId, game.JobId, Player)
			end
		end)
		if not ok then
			busy = false
			RejoinCard.Value.Text = "REJOIN"
			Notify("Rejoin gagal", Theme.Red)
		end
	end)
end

-- INFORMASI + KOORDINAT ----------------------------------
-- Satu strip rapi: SESI BERMAIN | POSISI X | POSISI Y | POSISI Z | [SALIN]
-- (nama game ditampilkan penuh di footer jendela)
-- Tombol SALIN menyalin koordinat dalam format "x, y, z".
local StartClock = os.clock()
local LastPos = nil
local CoordValues = {}
local SessionValue

-- salin ke clipboard (butuh executor yang mendukung setclipboard)
local function CopyText(text)
	local fn = setclipboard or toclipboard or set_clipboard
	if fn then
		return (pcall(fn, text))
	end
	return false
end

-- ganti teks tombol sementara lalu kembalikan (aman jika diketuk berulang)
local FlashId = 0
local function FlashButton(btn, tempText, baseText)
	FlashId += 1
	local id = FlashId
	btn.Text = tempText
	task.delay(1.4, function()
		if FlashId == id and btn.Parent then
			btn.Text = baseText
		end
	end)
end

do
	local row = Row(Home, 44)
	local BtnSpace = 124 -- ruang tombol di sisi kanan

	-- { judul, nilai awal, warna judul, warna nilai, lebar relatif }
	local cols = {
		{ "SESI BERMAIN", "00:00:00", Theme.Muted, Theme.Champagne, 0.25 },
		{ "POSISI X", "-", Theme.LightBlue, Theme.Text, 0.25 },
		{ "POSISI Y", "-", Theme.Green, Theme.Text, 0.25 },
		{ "POSISI Z", "-", Theme.Gold, Theme.Text, 0.25 },
	}

	local area = Create("Frame", {
		Size = UDim2.new(1, -BtnSpace, 1, 0),
		BackgroundTransparency = 1,
	}, row)

	-- sekat emas tipis yang memudar di ujung
	local function Separator(parent, position)
		local sep = Create("Frame", {
			Size = UDim2.fromOffset(1, 26),
			Position = position,
			BackgroundColor3 = Theme.Gold,
			BackgroundTransparency = 0.6,
			BorderSizePixel = 0,
		}, parent)
		Create("UIGradient", {
			Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 1),
				NumberSequenceKeypoint.new(0.5, 0),
				NumberSequenceKeypoint.new(1, 1),
			}),
			Rotation = 90,
		}, sep)
	end

	local values = {}
	local x = 0
	for i, c in ipairs(cols) do
		local w = c[5]
		Label({
			Size = UDim2.new(w, -12, 0, 13),
			Position = UDim2.new(x, 6, 0, 6),
			Text = c[1],
			TextColor3 = c[3],
			Font = FontBold,
			TextSize = 11,
		}, area)
		values[i] = Label({
			Size = UDim2.new(w, -12, 0, 18),
			Position = UDim2.new(x, 6, 0, 21),
			Text = c[2],
			TextColor3 = c[4],
			Font = FontBlack,
			TextSize = 16,
		}, area)
		x += w
		if i < #cols then
			Separator(area, UDim2.new(x, 0, 0.5, -13))
		end
	end
	SessionValue = values[1]
	CoordValues = { values[2], values[3], values[4] }

	-- sekat antara angka dan tombol
	Separator(row, UDim2.new(1, -BtnSpace, 0.5, -13))

	local btn = Create("TextButton", {
		Size = UDim2.fromOffset(96, 28),
		Position = UDim2.new(1, -112, 0.5, -14),
		BackgroundColor3 = Theme.Gold,
		Text = "SALIN",
		TextColor3 = Theme.Dark,
		Font = FontBlack,
		TextSize = 11,
		AutoButtonColor = false,
		BorderSizePixel = 0,
	}, row)
	Pill(btn)
	Create("UIGradient", {
		Color = ColorSequence.new(White, Color3.fromRGB(205, 205, 205)),
		Rotation = 90,
	}, btn)

	btn.MouseEnter:Connect(function()
		Tween(btn, 0.15, { BackgroundColor3 = Theme.Gold:Lerp(White, 0.25) })
	end)
	btn.MouseLeave:Connect(function()
		Tween(btn, 0.15, { BackgroundColor3 = Theme.Gold })
	end)
	btn.Activated:Connect(function()
		if not LastPos then
			FlashButton(btn, "BELUM ADA", "SALIN")
			return
		end
		local text = string.format("%.2f, %.2f, %.2f", LastPos.X, LastPos.Y, LastPos.Z)
		if CopyText(text) then
			FlashButton(btn, "TERSALIN", "SALIN")
		else
			FlashButton(btn, "GAGAL", "SALIN")
			Notify("Salin tidak didukung di executor ini", Theme.Red)
		end
	end)
end

task.spawn(function()
	local ok, info = pcall(function()
		return MarketplaceService:GetProductInfo(game.PlaceId)
	end)
	if FooterText.Parent then
		FooterText.Text = "ChaliHub  •  " .. ((ok and info and info.Name) or "Tidak diketahui")
	end
end)

local function UpdateCoords()
	local char = Player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if root then
		local p = root.Position
		LastPos = p
		CoordValues[1].Text = string.format("%.1f", p.X)
		CoordValues[2].Text = string.format("%.1f", p.Y)
		CoordValues[3].Text = string.format("%.1f", p.Z)
	else
		LastPos = nil
		for i = 1, 3 do
			CoordValues[i].Text = "-"
		end
	end
end

--====================================================
-- TOMBOL KECIL BULAT (saat minimize) + BUKA / TUTUP
--====================================================

local Open = Create("TextButton", {
	Name = "OpenButton",
	Size = UDim2.fromOffset(36, 36),
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0, 8),
	BackgroundColor3 = Theme.Top,
	Text = "",
	AutoButtonColor = false,
	BorderSizePixel = 0,
	Visible = false,
}, Gui)
Pill(Open)
GStroke(Open, 2, 0)
Label({
	Size = UDim2.fromScale(1, 1),
	Text = "C",
	TextColor3 = Theme.Champagne,
	Font = FontBlack,
	TextSize = 16,
}, Open)
Drag(Open, Open)

local function SetOpen(visible)
	if visible then
		Open.Visible = false
		Root.Visible = true
		Root.Position = HiddenPos
		Tween(Root, 0.5, { Position = ShownPos }, Enum.EasingStyle.Back)
	else
		Root.Visible = false
		Open.Visible = true
	end
end

MinimizeBtn.Activated:Connect(function()
	SetOpen(false)
end)
Open.Activated:Connect(function()
	SetOpen(true)
end)
CloseBtn.Activated:Connect(function()
	Gui:Destroy()
end)

UIS.InputBegan:Connect(function(input, processed)
	if not processed and input.KeyCode == Enum.KeyCode.RightControl then
		SetOpen(not Root.Visible)
	end
end)

--====================================================
-- STATISTIK LIVE + ANIMASI
--====================================================

local function GetPing()
	local ok, v = pcall(function()
		return Stats.Network.ServerStatsItem["Data Ping"]:GetValue()
	end)
	if ok and v then
		return math.floor(v)
	end
	local ok2, p = pcall(function()
		return Player:GetNetworkPing() * 1000
	end)
	if ok2 and p then
		return math.floor(p)
	end
	return nil
end

local function Quality(good, ok, value, higherIsBetter)
	if higherIsBetter then
		return value >= good and Theme.Green or (value >= ok and Theme.Gold or Theme.Red)
	end
	return value < good and Theme.Green or (value < ok and Theme.Gold or Theme.Red)
end

local function UpdateStats(fps)
	ClockLabel.Text = os.date("%H:%M:%S")

	local ping = GetPing()
	if ping then
		local c = Quality(80, 160, ping, false)
		PingCard.Value.Text = ping .. " ms"
		PingCard.Value.TextColor3 = c
		PingCard.Set(1 - ping / 250, c)
	else
		PingCard.Value.Text = "-"
		PingCard.Set(0)
	end

	local fc = Quality(50, 30, fps, true)
	FpsCard.Value.Text = tostring(fps)
	FpsCard.Value.TextColor3 = fc
	FpsCard.Set(fps / 60, fc)

	local count, max = #Players:GetPlayers(), Players.MaxPlayers
	PlayersCard.Value.Text = count .. "/" .. max
	PlayersCard.Set(count / math.max(max, 1))

	local elapsed = math.floor(os.clock() - StartClock)
	SessionValue.Text = string.format("%02d:%02d:%02d", elapsed // 3600, (elapsed % 3600) // 60, elapsed % 60)
end

task.spawn(function()
	local rotation, t, acc, frames, ct = 0, 0, 0, 0, 0
	UpdateStats(60)
	UpdateCoords()
	while Gui.Parent do
		local dt = task.wait()
		t += dt
		rotation = (rotation + dt * 70) % 360
		for _, grad in ipairs(Rotators) do
			if grad.Parent then
				grad.Rotation = rotation
			end
		end

		-- kilau menyapu garis pemisah, banner bergeser pelan, titik online berdenyut
		ShineGrad.Offset = Vector2.new(((t * 0.35) % 2) - 1, 0)
		BannerGrad.Offset = Vector2.new(math.sin(t * 0.8) * 0.3, 0)
		local pulse = (math.sin(t * 3) + 1) / 2 * 0.55
		FooterDot.BackgroundTransparency = pulse
		ChipDot.BackgroundTransparency = pulse
		OnlineDot.BackgroundTransparency = pulse * 0.5

		-- koordinat: diperbarui tiap 0,1 detik, hanya saat jendela terlihat
		ct += dt
		if ct >= 0.1 then
			ct = 0
			if Root.Visible then
				UpdateCoords()
			end
		end

		frames += 1
		acc += dt
		if acc >= 0.5 then
			UpdateStats(math.floor(frames / acc + 0.5))
			frames, acc = 0, 0
		end
	end
end)

--====================================================
-- START
--====================================================

-- bingkai emas tipis di dalam jendela (kesan double border)
local Inner = Create("Frame", {
	Size = UDim2.new(1, -10, 1, -10),
	Position = UDim2.fromOffset(5, 5),
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
	ZIndex = 2,
}, Main)
Round(Inner, 18)
Create("UIStroke", { Color = Theme.Gold, Thickness = 1, Transparency = 0.82 }, Inner)

SelectTab("Home")
Tween(Root, 0.8, { Position = ShownPos }, Enum.EasingStyle.Back)
task.delay(0.9, function()
	if not (Gui.Parent and Welcome) then
		return
	end
	-- isi dan garis tepi memudar serempak (tanpa bergeser) supaya bersih
	local sine = Enum.EasingStyle.Sine
	local inOut = Enum.EasingDirection.InOut

	-- masuk
	Tween(Welcome, 0.6, { GroupTransparency = 0 }, sine, inOut)
	Tween(WelcomeStroke, 0.6, { Transparency = 0.35 }, sine, inOut)

	-- tampil sebentar
	task.wait(0.6 + 4)

	-- keluar, lalu dihapus setelah benar-benar tak terlihat
	if Welcome.Parent then
		Tween(Welcome, 0.6, { GroupTransparency = 1 }, sine, inOut)
		Tween(WelcomeStroke, 0.6, { Transparency = 1 }, sine, inOut)
		task.wait(0.7)
		Welcome:Destroy()
	end
end)
