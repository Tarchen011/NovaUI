--[[
    NovaUI · lightweight Roblox UI library (written from scratch, Instance.new only)
    ------------------------------------------------------------------------------
    This file is the standalone library module — it ends with `return NovaUI`.

    Loading:
        -- executor (file in your workspace)
        local NovaUI = loadstring(readfile("NovaUI.luau"))()
        -- or from a URL:  local NovaUI = loadstring(game:HttpGet("https://raw.githubusercontent.com/Tarchen011/NovaUI/main/NovaUI.luau"))()
        -- ModuleScript:   local NovaUI = require(path.to.NovaUI)

    Usage:
        local Window = NovaUI:CreateWindow({ Title = "My Panel", Subtitle = "v1.0", ToggleKey = Enum.KeyCode.RightShift })
        local tab = Window:AddTab("Main")
        local section = tab:AddSection("General")
        section:AddToggle({ Name = "Enable", Default = false, Callback = function(v) print(v) end })

    Elements: AddButton, AddToggle, AddSlider, AddDropdown (Searchable / Multi), AddInput
              (Password), AddKeybind (click to record), AddColorPicker, AddSegmented,
              AddProgressBar, AddParagraph, AddDivider
              Icons: every element accepts Icon = "★" (glyph / emoji) or Image = "rbxassetid://..."
              (AddTab(name, icon), AddSection(title, icon) also accept a string or { Icon=..., Image=... })
    Window:   AddTab, Notify (info / success / warning / error), Confirm, AddTooltip, SetAccent,
              SetTheme, GetTheme, SetOpacity, SetSize, GetSize, SaveConfig, LoadConfig,
              ResetConfig, Toggle, Open, Close, SetMinimized, Destroy
    Options:  Title, Subtitle, Icon/Image (logo), ToggleKey, Width, Height, MinWidth (540),
              MinHeight (360), MaxWidth (1600), MaxHeight (1100), Opacity (extra see-through
              0..0.85, default 0.10), MaxToasts (default 4), Config (true / path /
              { File = path }), Theme (name from NovaUI.Themes / NovaUI.ThemeOrder)
    Resize:   drag any edge or corner (mouse / touch) — size + position are saved in Config
    Themes:   midnight, daylight, contrast-yellow, contrast-cyan, contrast-red, contrast-green,
              contrast-white  (built-in palettes: normal, light, and high-contrast pairs)
    Icons:    NovaUI.LoadIcon(name) / NovaUI.Icons = { house, interface, info } (Lucide, ISC)
    Config:   control values, theme, accent, opacity, panel + mini-pill positions (writefile)
    Font:     BuilderSans by default; optional Espial Regular 15 if you drop the font file
              into the executor workspace (novaui/Espial-Regular15.ttf) — font not bundled
--]]

local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local TextService = game:GetService("TextService")
local Players = game:GetService("Players")
local HttpService = game:GetService("HttpService")

local genv = (typeof(getgenv) == "function" and getgenv()) or _G
if type(genv.__NovaUI_Destroy) == "function" then
    pcall(genv.__NovaUI_Destroy)
    genv.__NovaUI_Destroy = nil
end

local NovaUI = {}
NovaUI.Version = "1.5.0"
NovaUI._capturing = false

local function rgb(r, g, b)
    return Color3.fromRGB(r, g, b)
end

-- Built-in palettes. Every token is a Color3; OnAccent = foreground drawn on accent surfaces.
NovaUI.Themes = {
    midnight = {
        Label = "Midnight",
        Accent = rgb(124, 92, 255), Window = rgb(15, 16, 22), Sidebar = rgb(20, 21, 29),
        Card = rgb(25, 27, 36), CardHover = rgb(33, 36, 48), Track = rgb(45, 48, 63),
        Inset = rgb(18, 19, 26), Text = rgb(243, 244, 248), Muted = rgb(138, 142, 163),
        Dim = rgb(92, 96, 114), Line = rgb(36, 38, 50), Stroke = rgb(228, 231, 240),
        White = rgb(255, 255, 255), OnAccent = rgb(255, 255, 255),
    },
    daylight = {
        Label = "Daylight",
        Accent = rgb(37, 99, 235), Window = rgb(241, 245, 249), Sidebar = rgb(232, 237, 245),
        Card = rgb(250, 251, 253), CardHover = rgb(226, 232, 240), Track = rgb(203, 213, 225),
        Inset = rgb(236, 241, 247), Text = rgb(15, 23, 42), Muted = rgb(71, 85, 105),
        Dim = rgb(107, 123, 145), Line = rgb(214, 222, 234), Stroke = rgb(51, 65, 85),
        White = rgb(255, 255, 255), OnAccent = rgb(255, 255, 255),
    },
    ["contrast-yellow"] = {
        Label = "Black × Yellow",
        Accent = rgb(255, 214, 10), Window = rgb(10, 10, 10), Sidebar = rgb(16, 16, 16),
        Card = rgb(22, 22, 22), CardHover = rgb(36, 36, 36), Track = rgb(58, 58, 58),
        Inset = rgb(13, 13, 13), Text = rgb(255, 228, 92), Muted = rgb(194, 169, 59),
        Dim = rgb(125, 107, 36), Line = rgb(53, 45, 16), Stroke = rgb(230, 194, 0),
        White = rgb(255, 255, 255), OnAccent = rgb(12, 12, 12),
    },
    ["contrast-cyan"] = {
        Label = "Black × Cyan",
        Accent = rgb(0, 229, 255), Window = rgb(5, 8, 10), Sidebar = rgb(10, 15, 18),
        Card = rgb(16, 22, 26), CardHover = rgb(28, 37, 43), Track = rgb(51, 64, 73),
        Inset = rgb(8, 12, 15), Text = rgb(230, 252, 255), Muted = rgb(127, 182, 194),
        Dim = rgb(77, 118, 128), Line = rgb(27, 42, 48), Stroke = rgb(0, 184, 212),
        White = rgb(255, 255, 255), OnAccent = rgb(0, 19, 24),
    },
    ["contrast-red"] = {
        Label = "Black × Red",
        Accent = rgb(255, 59, 59), Window = rgb(10, 6, 6), Sidebar = rgb(16, 9, 9),
        Card = rgb(23, 13, 13), CardHover = rgb(38, 22, 22), Track = rgb(62, 42, 42),
        Inset = rgb(12, 7, 7), Text = rgb(255, 229, 229), Muted = rgb(201, 147, 147),
        Dim = rgb(138, 90, 90), Line = rgb(48, 26, 26), Stroke = rgb(204, 47, 47),
        White = rgb(255, 255, 255), OnAccent = rgb(255, 255, 255),
    },
    ["contrast-green"] = {
        Label = "Black × Green",
        Accent = rgb(57, 255, 136), Window = rgb(5, 10, 7), Sidebar = rgb(9, 16, 12),
        Card = rgb(15, 23, 19), CardHover = rgb(26, 38, 32), Track = rgb(49, 66, 58),
        Inset = rgb(7, 13, 10), Text = rgb(225, 255, 238), Muted = rgb(134, 184, 157),
        Dim = rgb(82, 122, 100), Line = rgb(26, 42, 34), Stroke = rgb(0, 204, 102),
        White = rgb(255, 255, 255), OnAccent = rgb(4, 21, 12),
    },
    ["contrast-white"] = {
        Label = "Black × White",
        Accent = rgb(240, 240, 240), Window = rgb(8, 8, 8), Sidebar = rgb(14, 14, 14),
        Card = rgb(20, 20, 20), CardHover = rgb(34, 34, 34), Track = rgb(61, 61, 61),
        Inset = rgb(11, 11, 11), Text = rgb(250, 250, 250), Muted = rgb(199, 199, 199),
        Dim = rgb(138, 138, 138), Line = rgb(43, 43, 43), Stroke = rgb(200, 200, 200),
        White = rgb(255, 255, 255), OnAccent = rgb(11, 11, 11),
    },
}
NovaUI.ThemeOrder = {
    "midnight", "daylight", "contrast-yellow", "contrast-cyan",
    "contrast-red", "contrast-green", "contrast-white",
}
NovaUI.DefaultTheme = "midnight"
NovaUI.DefaultAccent = NovaUI.Themes.midnight.Accent

local THEME_TOKEN_ORDER = {
    "Accent", "Window", "Sidebar", "Card", "CardHover", "Track", "Inset",
    "Text", "Muted", "Dim", "Line", "Stroke", "White", "OnAccent",
}

local Theme = {}
for k, v in pairs(NovaUI.Themes.midnight) do
    if k ~= "Label" then
        Theme[k] = v
    end
end
NovaUI.Theme = Theme

-- Live theme switching: remember which palette token a Color3 property came from.
NovaUI._themeProps = setmetatable({}, { __mode = "k" })

local function applyThemePalette(name)
    local pal = NovaUI.Themes[name] or NovaUI.Themes[NovaUI.DefaultTheme]
    for k, v in pairs(pal) do
        if k ~= "Label" then
            Theme[k] = v
        end
    end
    return pal
end

local function tokenForColor(color, propName, className)
    if typeof(color) ~= "Color3" then
        return nil
    end
    local matches = {}
    for _, name in ipairs(THEME_TOKEN_ORDER) do
        if Theme[name] == color then
            matches[#matches + 1] = name
        end
    end
    if #matches == 0 then
        return nil
    end
    if #matches == 1 then
        return matches[1]
    end
    local function has(n)
        for _, m in ipairs(matches) do
            if m == n then
                return true
            end
        end
        return false
    end
    if className == "UIStroke" and propName == "Color" and has("Stroke") then
        return "Stroke"
    end
    if propName == "TextColor3" or propName == "ImageColor3" then
        if has("OnAccent") then
            return "OnAccent"
        end
        if has("Accent") then
            return "Accent"
        end
        if has("White") then
            return "White"
        end
    end
    if propName == "BackgroundColor3" then
        if has("White") and not has("Card") then
            return "White"
        end
        if has("Card") then
            return "Card"
        end
    end
    if has("Accent") then
        return "Accent"
    end
    return matches[1]
end

local function registerThemeProp(inst, propName, token)
    if not token then
        return
    end
    local list = NovaUI._themeProps[inst]
    if not list then
        list = {}
        NovaUI._themeProps[inst] = list
    end
    for _, e in ipairs(list) do
        if e.Prop == propName then
            e.Token = token
            return
        end
    end
    list[#list + 1] = { Prop = propName, Token = token }
end

-- Toast kinds (Type = "info" | "success" | "warning" | "error")
local TOAST_TYPES = {
    info = { color = nil, glyph = "i" },
    success = { color = Color3.fromRGB(74, 222, 128), glyph = "✓" },
    warning = { color = Color3.fromRGB(251, 191, 36), glyph = "!" },
    error = { color = Color3.fromRGB(248, 113, 113), glyph = "×" },
}
NovaUI.ToastTypes = TOAST_TYPES

-- Fonts: assigned by the "Custom font" section right before the demo window.
-- BuilderSans is the default; Espial Regular 15 is optional (user-supplied file only).
local F_REGULAR, F_MEDIUM, F_BOLD, F_BLACK
local F_ENUM_BOLD = Enum.Font.BuilderSansBold

local TWEEN_FAST = TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local TWEEN_MED = TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

local function new(class, props)
    local inst = Instance.new(class)
    for k, v in pairs(props or {}) do
        if typeof(v) == "Color3" then
            local token = tokenForColor(v, k, class)
            if token then
                registerThemeProp(inst, k, token)
            end
        end
        inst[k] = v
    end
    return inst
end

local function round(inst, radius)
    local c = Instance.new("UICorner")
    c.CornerRadius = UDim.new(0, radius)
    c.Parent = inst
    return c
end

local function edge(inst, color, transparency, thickness)
    local s = Instance.new("UIStroke")
    local c = color or Theme.Stroke
    s.Color = c
    local token = tokenForColor(c, "Color", "UIStroke")
    if token then
        registerThemeProp(s, "Color", token)
    end
    s.Transparency = transparency == nil and 0.92 or transparency
    s.Thickness = thickness or 1
    s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
    s.Parent = inst
    return s
end

local function anim(inst, animated, props)
    if animated then
        TweenService:Create(inst, TWEEN_FAST, props):Play()
    else
        for k, v in pairs(props) do
            inst[k] = v
        end
    end
end

local function fmtNum(v, decimals)
    if decimals then
        return string.format("%." .. tostring(decimals) .. "f", v)
    end
    if math.abs(v - math.floor(v + 0.5)) < 1e-6 then
        return tostring(math.floor(v + 0.5))
    end
    return string.format("%.2f", v)
end

-- Icons: accepts a glyph/emoji string, an image asset string/table, or { Icon = ..., Image = ... }
local function resolveIcon(spec)
    if spec == nil or spec == false then
        return nil
    end
    if type(spec) == "string" then
        if spec == "" then
            return nil
        end
        if string.match(spec, "^rbxasset") or string.match(spec, "^https?://") then
            return { image = spec }
        end
        return { glyph = spec }
    end
    if type(spec) == "table" then
        local img = spec.image or spec.Image or spec.ImageId or spec.Asset
        if img then
            return { image = tostring(img) }
        end
        local g = spec.glyph or spec.Icon or spec.Glyph or spec.Text
        if g ~= nil and tostring(g) ~= "" then
            return { glyph = tostring(g) }
        end
    end
    return nil
end

local function iconFromOpts(opts)
    if not opts then
        return nil
    end
    if opts.Image or opts.ImageId then
        return { image = tostring(opts.Image or opts.ImageId) }
    end
    if opts.Icon ~= nil then
        return resolveIcon(opts.Icon)
    end
    return nil
end

local function makeIcon(parent, spec, size, color, pos, zindex)
    local ic = resolveIcon(spec)
    if not ic then
        return nil
    end
    if ic.image then
        return new("ImageLabel", {
            Parent = parent,
            Position = pos or UDim2.fromOffset(0, 0),
            Size = UDim2.fromOffset(size, size),
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            Image = ic.image,
            ImageColor3 = color or Theme.Muted,
            ImageTransparency = 0,
            ScaleType = Enum.ScaleType.Fit,
            ZIndex = zindex or 6,
        })
    end
    return new("TextLabel", {
        Parent = parent,
        Position = pos or UDim2.fromOffset(0, 0),
        Size = UDim2.fromOffset(size, size),
        BackgroundTransparency = 1,
        Text = ic.glyph,
        FontFace = F_BOLD,
        TextSize = math.max(10, math.floor(size * 0.82)),
        TextColor3 = color or Theme.Muted,
        TextXAlignment = Enum.TextXAlignment.Center,
        TextYAlignment = Enum.TextYAlignment.Center,
        ZIndex = zindex or 6,
    })
end

local function setIconColor(icon, color)
    if not icon then
        return
    end
    if icon:IsA("ImageLabel") then
        icon.ImageColor3 = color
    else
        icon.TextColor3 = color
    end
end

local function packUDim2(pos)
    return { xs = pos.X.Scale, xo = pos.X.Offset, ys = pos.Y.Scale, yo = pos.Y.Offset }
end

local function unpackUDim2(t, fallback)
    if type(t) ~= "table" then
        return fallback
    end
    return UDim2.new(
        tonumber(t.xs) or fallback.X.Scale,
        tonumber(t.xo) or fallback.X.Offset,
        tonumber(t.ys) or fallback.Y.Scale,
        tonumber(t.yo) or fallback.Y.Offset
    )
end

-- Drag with mouse or touch; optional bounds clamping + lifecycle callbacks.
-- opts = { getBounds = fn -> Vector2, onStart, onMove, onEnd } (all optional)
local function makeDraggable(frames, handle, opts)
    opts = opts or {}
    handle.InputBegan:Connect(function(input)
        if input.UserInputType ~= Enum.UserInputType.MouseButton1 and input.UserInputType ~= Enum.UserInputType.Touch then
            return
        end
        if opts.canStart and not opts.canStart() then
            return
        end
        if opts.onStart then
            opts.onStart()
        end
        local starts = {}
        for i, f in ipairs(frames) do
            starts[i] = f.Position
        end
        local main = frames[1]
        local startAbs = Vector2.new(main.AbsolutePosition.X, main.AbsolutePosition.Y)
        local boxSize = Vector2.new(main.AbsoluteSize.X, main.AbsoluteSize.Y)
        local startMouse = input.Position
        local moved = false
        local moveConn, endConn
        local function cleanup()
            if moveConn then moveConn:Disconnect() end
            if endConn then endConn:Disconnect() end
            moveConn, endConn = nil, nil
        end
        moveConn = UserInputService.InputChanged:Connect(function(inp)
            if inp.UserInputType ~= Enum.UserInputType.MouseMovement and inp.UserInputType ~= Enum.UserInputType.Touch then
                return
            end
            local d = inp.Position - startMouse
            if not moved and (math.abs(d.X) + math.abs(d.Y)) < 3 then
                return
            end
            moved = true
            if opts.getBounds then
                local b = opts.getBounds()
                if b then
                    local nx = math.clamp(startAbs.X + d.X, 0, math.max(0, b.X - boxSize.X))
                    local ny = math.clamp(startAbs.Y + d.Y, 0, math.max(0, b.Y - boxSize.Y))
                    d = Vector2.new(nx - startAbs.X, ny - startAbs.Y)
                end
            end
            for i, f in ipairs(frames) do
                local sp = starts[i]
                f.Position = UDim2.new(sp.X.Scale, sp.X.Offset + d.X, sp.Y.Scale, sp.Y.Offset + d.Y)
            end
            if opts.onMove then
                opts.onMove()
            end
        end)
        endConn = UserInputService.InputEnded:Connect(function(inp)
            if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
                cleanup()
                if moved and opts.onEnd then
                    opts.onEnd()
                end
            end
        end)
    end)
end

local Window, Tab, Section = {}, {}, {}
Window.__index = Window
Tab.__index = Tab
Section.__index = Section

--------------------------------------------------------------- helpers
local function refreshTab(tab, animated)
    local win = tab.Window
    local selected = win.ActiveTab == tab
    local hovered = tab._hovered
    local bg = selected and Theme.Accent or Theme.Card
    local trans = (selected or hovered) and 0 or 1
    local fg = selected and Theme.OnAccent or (hovered and Theme.Text or Theme.Muted)
    anim(tab.Button, animated, { BackgroundColor3 = bg, BackgroundTransparency = trans })
    anim(tab.Label, animated, { TextColor3 = fg })
    if tab.IconLabel then
        if tab.IconLabel:IsA("ImageLabel") then
            anim(tab.IconLabel, animated, { ImageColor3 = fg })
        else
            anim(tab.IconLabel, animated, { TextColor3 = fg })
        end
    end
end

local function hoverCard(card)
    card.MouseEnter:Connect(function()
        TweenService:Create(card, TWEEN_FAST, { BackgroundColor3 = Theme.CardHover }):Play()
    end)
    card.MouseLeave:Connect(function()
        TweenService:Create(card, TWEEN_FAST, { BackgroundColor3 = Theme.Card }):Play()
    end)
end

--------------------------------------------------------------- Window
function NovaUI:CreateWindow(opts)
    opts = opts or {}
    local self = setmetatable({}, Window)
    self.Title = opts.Title or "NovaUI"
    self.Subtitle = opts.Subtitle or ("v" .. NovaUI.Version)
    self.MinWidth = opts.MinWidth or 540
    self.MinHeight = opts.MinHeight or 360
    self.MaxWidth = opts.MaxWidth or 1600
    self.MaxHeight = opts.MaxHeight or 1100
    self.Width = math.clamp(opts.Width or 720, self.MinWidth, self.MaxWidth)
    self.Height = math.clamp(opts.Height or 480, self.MinHeight, self.MaxHeight)
    self.DefaultWidth = self.Width
    self.DefaultHeight = self.Height
    self.TitleHeight = 54
    self.ToggleKey = opts.ToggleKey or Enum.KeyCode.RightShift
    self.Tabs = {}
    self.Bindings = {}
    self.Conns = {}
    self.ElementCounts = {}
    self.IsOpen = true
    self.Minimized = false
    self.ToastCount = 0
    self.ToastEntries = {}
    self.Opacity = 0
    self.Surfaces = {}
    self.Destroyed = false
    self.MaxToasts = opts.MaxToasts or 4
    self.Controls = {}
    self.ControlKeys = {}
    self.ConfigEnabled = false
    self.ConfigPath = nil
    self.SaveQueued = false
    self.ModalActive = nil
    self.TooltipTarget = nil
    self.TooltipTweenList = {}
    self.TooltipToken = 0
    self.MiniPos = UDim2.new(0.5, 0, 0, 14)
    self.MiniCustom = false
    self.FitScale = 1
    local themeName = (type(opts.Theme) == "string" and NovaUI.Themes[opts.Theme] and opts.Theme) or NovaUI.DefaultTheme
    applyThemePalette(themeName)
    self.ThemeName = themeName

    local cfg = opts.Config
    if cfg then
        if cfg == true then
            self.ConfigPath = "novaui/config.json"
        elseif type(cfg) == "string" then
            self.ConfigPath = cfg
        elseif type(cfg) == "table" then
            self.ConfigPath = cfg.File or "novaui/config.json"
        end
        if type(self.ConfigPath) == "string" and self.ConfigPath ~= "" then
            self.ConfigEnabled = true
        end
    end

    local gui = Instance.new("ScreenGui")
    gui.Name = "NovaUI"
    gui.ResetOnSpawn = false
    gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    gui.DisplayOrder = 9999

    local parented = false
    pcall(function()
        local hidden = gethui and gethui()
        if hidden then
            gui.Parent = hidden
            parented = true
        end
    end)
    if not parented or not gui.Parent then
        local ok = pcall(function()
            gui.Parent = game:GetService("CoreGui")
        end)
        if not ok or not gui.Parent then
            gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
        end
    end
    self.Gui = gui

    local shadow = new("Frame", {
        Name = "Shadow",
        Parent = gui,
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(0.5, 0.5),
        Size = UDim2.fromOffset(self.Width + 12, self.Height + 12),
        BackgroundColor3 = Color3.new(0, 0, 0),
        BackgroundTransparency = 0.5,
        BorderSizePixel = 0,
        ZIndex = 1,
    })
    round(shadow, 19)
    self.Shadow = shadow

    -- CanvasGroup lets the whole window fade smoothly as one unit (GroupTransparency)
    local main = new("CanvasGroup", {
        Name = "Main",
        Parent = gui,
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(0.5, 0.5),
        Size = UDim2.fromOffset(self.Width, self.Height),
        BackgroundColor3 = Theme.Window,
        BackgroundTransparency = 0.12,
        BorderSizePixel = 0,
        GroupTransparency = 0,
        ZIndex = 2,
    })
    round(main, 15)
    edge(main, Theme.Stroke, 0.9, 1)
    self.Main = main
    self.MainScale = new("UIScale", { Parent = main, Scale = 1 })
    self.MainRestPos = main.Position
    self.FitScale = 1
    self.TweenList = {}
    self.AnimToken = 0
    self:RegisterSurface(main, 0.12)

    -- Title bar -------------------------------------------------
    local titleBar = new("Frame", {
        Name = "TitleBar",
        Parent = main,
        BackgroundTransparency = 1,
        Size = UDim2.new(1, 0, 0, self.TitleHeight),
        ZIndex = 3,
    })

    local logo = new("Frame", {
        Parent = titleBar,
        Position = UDim2.fromOffset(18, 13),
        Size = UDim2.fromOffset(28, 28),
        BackgroundColor3 = Theme.Accent,
        BorderSizePixel = 0,
        ZIndex = 4,
    })
    round(logo, 8)
    local logoIcon = nil
    if opts.Icon ~= nil or opts.Image ~= nil then
        logoIcon = makeIcon(logo, iconFromOpts(opts), 16, Theme.OnAccent, UDim2.fromOffset(6, 6), 5)
    end
    if not logoIcon then
        new("TextLabel", {
            Parent = logo,
            BackgroundTransparency = 1,
            Size = UDim2.fromScale(1, 1),
            Text = string.upper(string.sub(self.Title, 1, 1)),
            FontFace = F_BLACK,
            TextSize = 15,
            TextColor3 = Theme.OnAccent,
            ZIndex = 5,
        })
    end
    self:AddBinding(function(accent)
        logo.BackgroundColor3 = accent
    end)

    new("TextLabel", {
        Parent = titleBar,
        Position = UDim2.fromOffset(56, 10),
        Size = UDim2.new(0, 300, 0, 18),
        BackgroundTransparency = 1,
        Text = self.Title,
        FontFace = F_BOLD,
        TextSize = 15,
        TextColor3 = Theme.Text,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd,
        ZIndex = 4,
    })
    new("TextLabel", {
        Parent = titleBar,
        Position = UDim2.fromOffset(56, 28),
        Size = UDim2.new(0, 300, 0, 14),
        BackgroundTransparency = 1,
        Text = self.Subtitle,
        FontFace = F_REGULAR,
        TextSize = 11,
        TextColor3 = Theme.Muted,
        TextXAlignment = Enum.TextXAlignment.Left,
        ZIndex = 4,
    })

    local function titleButton(glyph, order, callback, hoverColor)
        local b = new("TextButton", {
            Parent = titleBar,
            AnchorPoint = Vector2.new(1, 0),
            Position = UDim2.new(1, -16 - order * 34, 0, 13),
            Size = UDim2.fromOffset(28, 28),
            BackgroundColor3 = Theme.CardHover,
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            Text = glyph,
            FontFace = F_BOLD,
            TextSize = 15,
            TextColor3 = Theme.Muted,
            AutoButtonColor = false,
            ZIndex = 5,
        })
        round(b, 8)
        b.MouseEnter:Connect(function()
            TweenService:Create(b, TWEEN_FAST, { BackgroundTransparency = 0, BackgroundColor3 = hoverColor or Theme.CardHover, TextColor3 = Theme.Text }):Play()
        end)
        b.MouseLeave:Connect(function()
            TweenService:Create(b, TWEEN_FAST, { BackgroundTransparency = 1 }):Play()
            TweenService:Create(b, TWEEN_FAST, { TextColor3 = Theme.Muted }):Play()
        end)
        b.Activated:Connect(callback)
        self:AddTooltip(b, order == 0 and "Close panel" or "Minimize")
        return b
    end

    titleButton("x", 0, function()
        self:Close()
    end, Color3.fromRGB(226, 74, 90))
    titleButton("-", 1, function()
        self:SetMinimized(not self.Minimized)
    end)

    local dragRegion = new("Frame", {
        Parent = titleBar,
        BackgroundTransparency = 1,
        Size = UDim2.new(1, -110, 1, 0),
        ZIndex = 10,
    })
    makeDraggable({ main, shadow }, dragRegion, {
        onStart = function()
            self:HideTooltip()
        end,
        getBounds = function()
            return self.Gui and self.Gui.AbsoluteSize or nil
        end,
        onMove = function()
            self.MainRestPos = main.Position
        end,
        onEnd = function()
            self.MainRestPos = main.Position
            self:QueueSave()
        end,
    })

    -- Sidebar ---------------------------------------------------
    local sidebar = new("Frame", {
        Parent = main,
        Position = UDim2.fromOffset(10, self.TitleHeight),
        Size = UDim2.new(0, 170, 1, -(self.TitleHeight + 10)),
        BackgroundColor3 = Theme.Sidebar,
        BackgroundTransparency = 0.12,
        BorderSizePixel = 0,
        ZIndex = 3,
    })
    round(sidebar, 12)
    edge(sidebar, Theme.Stroke, 0.95, 1)
    self.Sidebar = sidebar
    self:RegisterSurface(sidebar, 0.12)

    local searchWrap = new("Frame", {
        Parent = sidebar,
        Position = UDim2.fromOffset(10, 10),
        Size = UDim2.new(1, -20, 0, 32),
        BackgroundColor3 = Theme.Card,
        BorderSizePixel = 0,
        ZIndex = 4,
    })
    round(searchWrap, 8)
    local searchStroke = edge(searchWrap, Theme.Stroke, 0.95, 1)

    local searchBox = new("TextBox", {
        Parent = searchWrap,
        Position = UDim2.fromOffset(10, 0),
        Size = UDim2.new(1, -20, 1, 0),
        BackgroundTransparency = 1,
        Text = "",
        PlaceholderText = "Search tabs...",
        PlaceholderColor3 = Theme.Dim,
        FontFace = F_REGULAR,
        TextSize = 12,
        TextColor3 = Theme.Text,
        TextXAlignment = Enum.TextXAlignment.Left,
        ClearTextOnFocus = false,
        ZIndex = 5,
    })
    searchBox.Focused:Connect(function()
        TweenService:Create(searchStroke, TWEEN_FAST, { Color = Theme.Accent, Transparency = 0.25 }):Play()
    end)
    searchBox.FocusLost:Connect(function()
        TweenService:Create(searchStroke, TWEEN_FAST, { Color = Theme.Stroke, Transparency = 0.95 }):Play()
    end)
    searchBox:GetPropertyChangedSignal("Text"):Connect(function()
        local q = string.lower(searchBox.Text)
        for _, tab in ipairs(self.Tabs) do
            tab.Button.Visible = q == "" or string.find(string.lower(tab.Name), q, 1, true) ~= nil
        end
    end)

    local tabList = new("ScrollingFrame", {
        Parent = sidebar,
        Position = UDim2.fromOffset(8, 50),
        Size = UDim2.new(1, -16, 1, -164),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        CanvasSize = UDim2.new(0, 0, 0, 0),
        AutomaticCanvasSize = Enum.AutomaticSize.Y,
        ScrollBarThickness = 2,
        ScrollBarImageColor3 = Theme.Muted,
        ScrollBarImageTransparency = 0.9,
        ScrollingDirection = Enum.ScrollingDirection.Y,
        ElasticBehavior = Enum.ElasticBehavior.Never,
        ZIndex = 4,
    })
    new("UIListLayout", {
        Parent = tabList,
        Padding = UDim.new(0, 4),
        SortOrder = Enum.SortOrder.LayoutOrder,
        FillDirection = Enum.FillDirection.Vertical,
    })
    self.TabList = tabList

    -- Profile card (local player, FPS, map) ----------------------
    local profile = new("Frame", {
        Parent = sidebar,
        Name = "ProfileCard",
        AnchorPoint = Vector2.new(0.5, 1),
        Position = UDim2.new(0.5, 0, 1, -8),
        Size = UDim2.new(1, -16, 0, 98),
        BackgroundColor3 = Theme.Card,
        BorderSizePixel = 0,
        ZIndex = 4,
    })
    round(profile, 10)
    edge(profile, Theme.Stroke, 0.95, 1)
    self:RegisterSurface(profile, 0.02)
    self.ProfileCard = profile

    local player = Players.LocalPlayer
    local avatarFrame = new("Frame", {
        Parent = profile,
        Position = UDim2.fromOffset(9, 9),
        Size = UDim2.fromOffset(36, 36),
        BackgroundColor3 = Theme.CardHover,
        BorderSizePixel = 0,
        ZIndex = 5,
    })
    round(avatarFrame, 10)
    local avatarLetter = new("TextLabel", {
        Parent = avatarFrame,
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        Text = player and string.upper(string.sub(player.DisplayName, 1, 1)) or "?",
        FontFace = F_BLACK,
        TextSize = 15,
        TextColor3 = Theme.Muted,
        ZIndex = 6,
    })
    local avatar = new("ImageLabel", {
        Parent = avatarFrame,
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        Image = "",
        ZIndex = 7,
    })
    round(avatar, 10)
    if player then
        task.spawn(function()
            local ok, content = pcall(function()
                local c = Players:GetUserThumbnailAsync(player.UserId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size100x100)
                return c
            end)
            if ok and type(content) == "string" and content ~= "" and avatarFrame.Parent then
                avatar.Image = content
                avatarLetter.Visible = false
            end
        end)
    end
    -- online dot on the avatar
    local dot = new("Frame", {
        Parent = avatarFrame,
        AnchorPoint = Vector2.new(1, 1),
        Position = UDim2.new(1, 2, 1, 2),
        Size = UDim2.fromOffset(10, 10),
        BackgroundColor3 = Color3.fromRGB(74, 222, 128),
        BorderSizePixel = 0,
        ZIndex = 8,
    })
    round(dot, 999)
    local dotRing = edge(dot, Theme.Sidebar, 0, 2)
    self:AddBinding(function()
        dotRing.Color = Theme.Sidebar
    end)

    local displayName = (player and (player.DisplayName ~= "" and player.DisplayName or player.Name)) or "Player"
    local userName = (player and player.Name) or "unknown"

    local nameLabel = new("TextLabel", {
        Parent = profile,
        Position = UDim2.fromOffset(52, 9),
        Size = UDim2.new(1, -60, 0, 15),
        BackgroundTransparency = 1,
        Text = displayName,
        FontFace = F_BOLD,
        TextSize = 12,
        TextColor3 = Theme.Text,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd,
        ZIndex = 6,
    })
    new("TextLabel", {
        Parent = profile,
        Position = UDim2.fromOffset(52, 24),
        Size = UDim2.new(1, -60, 0, 13),
        BackgroundTransparency = 1,
        Text = "@" .. userName,
        FontFace = F_REGULAR,
        TextSize = 10,
        TextColor3 = Theme.Dim,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd,
        ZIndex = 6,
    })

    new("Frame", {
        Parent = profile,
        Position = UDim2.fromOffset(10, 52),
        Size = UDim2.new(1, -20, 0, 1),
        BackgroundColor3 = Theme.Line,
        BorderSizePixel = 0,
        ZIndex = 5,
    })

    local function statLabel(text, y)
        new("TextLabel", {
            Parent = profile,
            AnchorPoint = Vector2.new(0, 0.5),
            Position = UDim2.new(0, 11, 0, y),
            Size = UDim2.fromOffset(36, 14),
            BackgroundTransparency = 1,
            Text = text,
            FontFace = F_BOLD,
            TextSize = 9,
            TextColor3 = Theme.Dim,
            TextXAlignment = Enum.TextXAlignment.Left,
            ZIndex = 6,
        })
    end

    statLabel("FPS", 63)
    local fpsValue = new("TextLabel", {
        Parent = profile,
        AnchorPoint = Vector2.new(1, 0.5),
        Position = UDim2.new(1, -10, 0, 63),
        Size = UDim2.new(1, -56, 0, 14),
        BackgroundTransparency = 1,
        Text = "--",
        FontFace = F_BOLD,
        TextSize = 11,
        TextColor3 = Theme.Muted,
        TextXAlignment = Enum.TextXAlignment.Right,
        ZIndex = 6,
    })

    statLabel("MAP", 81)
    local mapValue = new("TextLabel", {
        Parent = profile,
        AnchorPoint = Vector2.new(1, 0.5),
        Position = UDim2.new(1, -10, 0, 81),
        Size = UDim2.new(1, -52, 0, 14),
        BackgroundTransparency = 1,
        Text = (game.Name ~= "" and game.Name) or "Unknown map",
        FontFace = F_MEDIUM,
        TextSize = 10,
        TextColor3 = Theme.Muted,
        TextXAlignment = Enum.TextXAlignment.Right,
        TextTruncate = Enum.TextTruncate.AtEnd,
        ZIndex = 6,
    })
    self.MapLabel = mapValue

    -- Live FPS counter (updated ~3x per second)
    local fpsFrames, fpsTime = 0, 0
    self.Conns[#self.Conns + 1] = RunService.Heartbeat:Connect(function(dt)
        fpsFrames += 1
        fpsTime += dt
        if fpsTime >= 0.33 then
            local fps = math.floor(fpsFrames / fpsTime + 0.5)
            fpsValue.Text = tostring(fps)
            if fps >= 50 then
                fpsValue.TextColor3 = Color3.fromRGB(74, 222, 128)
            elseif fps >= 30 then
                fpsValue.TextColor3 = Color3.fromRGB(251, 191, 36)
            else
                fpsValue.TextColor3 = Color3.fromRGB(248, 113, 113)
            end
            fpsFrames, fpsTime = 0, 0
        end
    end)

    -- Content ---------------------------------------------------
    local content = new("Frame", {
        Parent = main,
        Position = UDim2.fromOffset(190, self.TitleHeight),
        Size = UDim2.new(1, -200, 1, -(self.TitleHeight + 10)),
        BackgroundTransparency = 1,
        ZIndex = 3,
    })
    self.Content = content

    -- Toasts ----------------------------------------------------
    local toasts = new("Frame", {
        Parent = gui,
        AnchorPoint = Vector2.new(1, 1),
        Position = UDim2.new(1, -16, 1, -16),
        Size = UDim2.fromOffset(280, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundTransparency = 1,
        ZIndex = 55,
    })
    new("UIListLayout", {
        Parent = toasts,
        Padding = UDim.new(0, 8),
        SortOrder = Enum.SortOrder.LayoutOrder,
        FillDirection = Enum.FillDirection.Vertical,
        HorizontalAlignment = Enum.HorizontalAlignment.Right,
        VerticalAlignment = Enum.VerticalAlignment.Bottom,
    })
    self.Toasts = toasts

    -- Tooltip (floating card above everything, shown on hover) -------
    local tooltip = new("Frame", {
        Parent = gui,
        Name = "Tooltip",
        Visible = false,
        BackgroundColor3 = Theme.Inset,
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        Size = UDim2.fromOffset(10, 10),
        ZIndex = 200,
    })
    round(tooltip, 7)
    local tooltipStroke = edge(tooltip, Theme.Stroke, 1, 1)
    local tooltipLabel = new("TextLabel", {
        Parent = tooltip,
        Position = UDim2.fromOffset(10, 7),
        Size = UDim2.fromOffset(10, 14),
        BackgroundTransparency = 1,
        Text = "",
        FontFace = F_MEDIUM,
        TextSize = 11,
        TextColor3 = Theme.Text,
        TextTransparency = 1,
        TextWrapped = true,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextYAlignment = Enum.TextYAlignment.Top,
        ZIndex = 201,
    })
    self.Tooltip = tooltip
    self.TooltipLabel = tooltipLabel
    self.TooltipStroke = tooltipStroke

    -- Mini pill (shown when the window is minimized) -----------------
    local mini = new("TextButton", {
        Parent = gui,
        Name = "MiniBar",
        AnchorPoint = Vector2.new(0.5, 0),
        Position = UDim2.new(0.5, 0, 0, -54),
        Size = UDim2.fromOffset(232, 38),
        BackgroundColor3 = Theme.Sidebar,
        BackgroundTransparency = 0.04,
        BorderSizePixel = 0,
        Text = "",
        AutoButtonColor = false,
        Visible = false,
        ZIndex = 20,
    })
    round(mini, 19)
    local miniStroke = edge(mini, Theme.Stroke, 0.9, 1)
    local miniScale = new("UIScale", { Parent = mini, Scale = 1 })

    local miniLogo = new("Frame", {
        Parent = mini,
        AnchorPoint = Vector2.new(0, 0.5),
        Position = UDim2.new(0, 10, 0.5, 0),
        Size = UDim2.fromOffset(22, 22),
        BackgroundColor3 = Theme.Accent,
        BorderSizePixel = 0,
        ZIndex = 21,
    })
    round(miniLogo, 7)
    new("TextLabel", {
        Parent = miniLogo,
        BackgroundTransparency = 1,
        Size = UDim2.fromScale(1, 1),
        Text = string.upper(string.sub(self.Title, 1, 1)),
        FontFace = F_BLACK,
        TextSize = 12,
        TextColor3 = Theme.OnAccent,
        ZIndex = 22,
    })
    local miniTitle = new("TextLabel", {
        Parent = mini,
        Position = UDim2.fromOffset(40, 0),
        Size = UDim2.new(1, -84, 1, 0),
        BackgroundTransparency = 1,
        Text = self.Title,
        FontFace = F_BOLD,
        TextSize = 13,
        TextColor3 = Theme.Text,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd,
        ZIndex = 21,
    })
    local miniChevron = new("TextLabel", {
        Parent = mini,
        AnchorPoint = Vector2.new(1, 0.5),
        Position = UDim2.new(1, -14, 0.5, 0),
        Size = UDim2.fromOffset(16, 16),
        BackgroundTransparency = 1,
        Text = "▼",
        FontFace = F_BOLD,
        TextSize = 9,
        TextColor3 = Theme.Muted,
        ZIndex = 21,
    })

    local miniHovered = false
    local function paintMini(animated)
        local col = miniHovered and Theme.CardHover or Theme.Sidebar
        local trans = miniHovered and 0 or 0.04
        local strokeCol = miniHovered and Theme.Accent or Theme.Stroke
        local strokeTrans = miniHovered and 0.25 or 0.9
        local titleCol = Theme.Text
        local chevCol = miniHovered and Theme.Accent or Theme.Muted
        if animated then
            local ti = TweenInfo.new(0.16, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
            TweenService:Create(mini, ti, { BackgroundColor3 = col, BackgroundTransparency = trans }):Play()
            TweenService:Create(miniStroke, ti, { Color = strokeCol, Transparency = strokeTrans }):Play()
            TweenService:Create(miniScale, ti, { Scale = miniHovered and 1.04 or 1 }):Play()
            TweenService:Create(miniTitle, ti, { TextColor3 = titleCol }):Play()
            TweenService:Create(miniChevron, ti, { TextColor3 = chevCol }):Play()
        else
            mini.BackgroundColor3 = col
            mini.BackgroundTransparency = trans
            miniStroke.Color = strokeCol
            miniStroke.Transparency = strokeTrans
            miniScale.Scale = miniHovered and 1.04 or 1
            miniTitle.TextColor3 = titleCol
            miniChevron.TextColor3 = chevCol
        end
    end

    mini.MouseEnter:Connect(function()
        miniHovered = true
        paintMini(true)
    end)
    mini.MouseLeave:Connect(function()
        miniHovered = false
        paintMini(true)
    end)
    -- click to restore, drag (mouse or touch) to move the pill around
    mini.InputBegan:Connect(function(input)
        if input.UserInputType ~= Enum.UserInputType.MouseButton1 and input.UserInputType ~= Enum.UserInputType.Touch then
            return
        end
        if self.Minimized ~= true then
            return
        end
        self:HideTooltip()
        local startMouse = input.Position
        local startPos = mini.Position
        local startAbs = Vector2.new(mini.AbsolutePosition.X, mini.AbsolutePosition.Y)
        local boxSize = Vector2.new(mini.AbsoluteSize.X, mini.AbsoluteSize.Y)
        local moved = false
        local moveConn, endConn
        local function cleanup()
            if moveConn then
                moveConn:Disconnect()
            end
            if endConn then
                endConn:Disconnect()
            end
            moveConn, endConn = nil, nil
        end
        moveConn = UserInputService.InputChanged:Connect(function(inp)
            if inp.UserInputType ~= Enum.UserInputType.MouseMovement and inp.UserInputType ~= Enum.UserInputType.Touch then
                return
            end
            local d = inp.Position - startMouse
            if not moved and (math.abs(d.X) + math.abs(d.Y)) < 4 then
                return
            end
            moved = true
            local guiSize = (self.Gui and self.Gui.AbsoluteSize) or Vector2.new(1280, 720)
            local nx = math.clamp(startAbs.X + d.X, 6, math.max(6, guiSize.X - boxSize.X - 6))
            local ny = math.clamp(startAbs.Y + d.Y, 6, math.max(6, guiSize.Y - boxSize.Y - 6))
            local dx, dy = nx - startAbs.X, ny - startAbs.Y
            local pos = UDim2.new(startPos.X.Scale, startPos.X.Offset + dx, startPos.Y.Scale, startPos.Y.Offset + dy)
            mini.Position = pos
            self.MiniPos = pos
            self.MiniCustom = true
        end)
        endConn = UserInputService.InputEnded:Connect(function(inp)
            if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
                cleanup()
                if moved then
                    self.MiniPos = mini.Position
                    self.MiniCustom = true
                    self:QueueSave()
                else
                    self:SetMinimized(false)
                end
            end
        end)
    end)
    self:AddTooltip(mini, "Click to restore · drag to move")
    self:AddBinding(function(accent)
        miniLogo.BackgroundColor3 = accent
        paintMini(false)
    end)
    self.Mini = mini
    self.MiniScale = miniScale

    self.Conns[#self.Conns + 1] = UserInputService.InputBegan:Connect(function(input, gpe)
        if gpe then
            return
        end
        if self.ToggleKey and input.KeyCode == self.ToggleKey and not NovaUI._capturing then
            self:Toggle()
        end
    end)

    -- Resize handles: 4 edges + 4 corners (drag with mouse or touch) ----------
    local RESIZE_MARGIN = 4
    local resizeHandles = {
        { rx = 1, ry = 0, anchor = Vector2.new(1, 0.5), pos = UDim2.new(1, 0, 0.5, 0), size = UDim2.new(0, 6, 1, -24) },
        { rx = -1, ry = 0, anchor = Vector2.new(0, 0.5), pos = UDim2.new(0, 0, 0.5, 0), size = UDim2.new(0, 6, 1, -24) },
        { rx = 0, ry = 1, anchor = Vector2.new(0.5, 1), pos = UDim2.new(0.5, 0, 1, 0), size = UDim2.new(1, -24, 0, 6) },
        { rx = 0, ry = -1, anchor = Vector2.new(0.5, 0), pos = UDim2.new(0.5, 0, 0, 0), size = UDim2.new(1, -24, 0, 6) },
        { rx = 1, ry = 1, anchor = Vector2.new(1, 1), pos = UDim2.new(1, 0, 1, 0), size = UDim2.fromOffset(16, 16) },
        { rx = -1, ry = 1, anchor = Vector2.new(0, 1), pos = UDim2.new(0, 0, 1, 0), size = UDim2.fromOffset(12, 12) },
        { rx = 1, ry = -1, anchor = Vector2.new(1, 0), pos = UDim2.new(1, 0, 0, 0), size = UDim2.fromOffset(12, 12) },
        { rx = -1, ry = -1, anchor = Vector2.new(0, 0), pos = UDim2.new(0, 0, 0, 0), size = UDim2.fromOffset(12, 12) },
    }
    for _, hdef in ipairs(resizeHandles) do
        local handle = new("Frame", {
            Parent = main,
            AnchorPoint = hdef.anchor,
            Position = hdef.pos,
            Size = hdef.size,
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            Active = true,
            ZIndex = 88,
        })
        local rx, ry = hdef.rx, hdef.ry
        if rx == 1 and ry == 1 then
            for i = 1, 3 do
                local dot = new("Frame", {
                    Parent = handle,
                    AnchorPoint = Vector2.new(1, 1),
                    Position = UDim2.new(1, -(4 + (i - 1) * 4), 1, -(4 + (i - 1) * 4)),
                    Size = UDim2.fromOffset(3, 3),
                    BackgroundColor3 = Theme.Muted,
                    BackgroundTransparency = 0.2,
                    BorderSizePixel = 0,
                    ZIndex = 89,
                })
                round(dot, 999)
            end
            self:AddTooltip(handle, "Drag edges or corners to resize")
        end
        handle.InputBegan:Connect(function(input)
            if input.UserInputType ~= Enum.UserInputType.MouseButton1 and input.UserInputType ~= Enum.UserInputType.Touch then
                return
            end
            self:HideTooltip()
            local startMouse = input.Position
            local startW, startH = self.Width, self.Height
            local startRest = self.MainRestPos
            local startAbs = Vector2.new(main.AbsolutePosition.X, main.AbsolutePosition.Y)
            local guiSize = (self.Gui and self.Gui.AbsoluteSize) or Vector2.new(1280, 720)
            local fit = self.FitScale or 1
            local startWVisual, startHVisual = startW * fit, startH * fit
            local minW, minH = self.MinWidth or 540, self.MinHeight or 360
            local maxW, maxH = self.MaxWidth or 1600, self.MaxHeight or 1100
            if rx == 1 then
                maxW = math.min(maxW, math.max(minW, (guiSize.X - startAbs.X - RESIZE_MARGIN) / fit))
            elseif rx == -1 then
                maxW = math.min(maxW, math.max(minW, (startAbs.X + startWVisual - RESIZE_MARGIN) / fit))
            else
                maxW = startW
            end
            if ry == 1 then
                maxH = math.min(maxH, math.max(minH, (guiSize.Y - startAbs.Y - RESIZE_MARGIN) / fit))
            elseif ry == -1 then
                maxH = math.min(maxH, math.max(minH, (startAbs.Y + startHVisual - RESIZE_MARGIN) / fit))
            else
                maxH = startH
            end
            local moveConn, endConn
            local function cleanup()
                if moveConn then
                    moveConn:Disconnect()
                end
                if endConn then
                    endConn:Disconnect()
                end
                moveConn, endConn = nil, nil
            end
            moveConn = UserInputService.InputChanged:Connect(function(inp)
                if inp.UserInputType ~= Enum.UserInputType.MouseMovement and inp.UserInputType ~= Enum.UserInputType.Touch then
                    return
                end
                local d = inp.Position - startMouse
                local dx, dy = d.X / fit, d.Y / fit
                local newW = startW
                local newH = startH
                if rx ~= 0 then
                    newW = math.floor(math.clamp(startW + rx * dx, minW, maxW) + 0.5)
                end
                if ry ~= 0 then
                    newH = math.floor(math.clamp(startH + ry * dy, minH, maxH) + 0.5)
                end
                if newW == self.Width and newH == self.Height then
                    return
                end
                self.Width, self.Height = newW, newH
                main.Size = UDim2.fromOffset(newW, newH)
                shadow.Size = UDim2.fromOffset(newW + 12, newH + 12)
                local shiftX = rx * (newW - startW) * fit * 0.5
                local shiftY = ry * (newH - startH) * fit * 0.5
                self.MainRestPos = UDim2.new(startRest.X.Scale, startRest.X.Offset + shiftX, startRest.Y.Scale, startRest.Y.Offset + shiftY)
                main.Position = self.MainRestPos
                shadow.Position = self.MainRestPos
            end)
            endConn = UserInputService.InputEnded:Connect(function(inp)
                if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
                    cleanup()
                    if self.Width ~= startW or self.Height ~= startH then
                        self:QueueSave()
                    end
                end
            end)
        end)
    end

    -- Slightly see-through by default (override with opts.Opacity or Window:SetOpacity)
    local defaultOpacity = opts.Opacity
    if defaultOpacity == nil then
        defaultOpacity = 0.10
    end
    self:SetOpacity(defaultOpacity, false)

    -- Auto-fit scale (keeps the 720x480 panel inside small windows / phones)
    self:UpdateFitScale()
    local function bindCamera(cam)
        if cam then
            self.Conns[#self.Conns + 1] = cam:GetPropertyChangedSignal("ViewportSize"):Connect(function()
                self:UpdateFitScale()
            end)
        end
    end
    bindCamera(workspace.CurrentCamera)
    self.Conns[#self.Conns + 1] = workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function()
        bindCamera(workspace.CurrentCamera)
        self:UpdateFitScale()
    end)

    -- Saved settings (loaded once after the caller has finished building the UI)
    if self.ConfigEnabled then
        task.defer(function()
            if not self.Destroyed then
                self:LoadConfig(true)
            end
        end)
    end

    return self
end

--------------------------------------------------------------- Window methods
function Window:AddBinding(fn)
    self.Bindings[#self.Bindings + 1] = fn
end

function Window:SetAccent(color)
    Theme.Accent = color
    for _, fn in ipairs(self.Bindings) do
        pcall(fn, color)
    end
end

-- Switch palette live (repaints every registered token colour + runs accent bindings)
function Window:SetTheme(name, silent)
    if type(name) ~= "string" or not NovaUI.Themes[name] then
        return false
    end
    self.ThemeName = name
    applyThemePalette(name)
    for inst, entries in pairs(NovaUI._themeProps) do
        local okP, parent = pcall(function()
            return inst.Parent
        end)
        if okP and parent ~= nil then
            for _, e in ipairs(entries) do
                local c = Theme[e.Token]
                if c then
                    pcall(function()
                        inst[e.Prop] = c
                    end)
                end
            end
        end
    end
    self:SetAccent(Theme.Accent)
    if not silent and self.ConfigEnabled then
        self:QueueSave()
    end
    return true
end

function Window:GetTheme()
    return self.ThemeName or NovaUI.DefaultTheme
end

-- Slight see-through (glass) control: Opacity 0 = solid, 0.85 = nearly invisible
function Window:RegisterSurface(inst, baseTransparency)
    baseTransparency = baseTransparency or 0
    local entry = { Inst = inst, Base = baseTransparency }
    self.Surfaces[#self.Surfaces + 1] = entry
    local extra = self.Opacity or 0
    if extra > 0 then
        inst.BackgroundTransparency = math.clamp(baseTransparency + extra, 0, 1)
    end
    return entry
end

function Window:SetOpacity(value, animated)
    value = tonumber(value) or 0
    value = math.clamp(value, 0, 0.85)
    self.Opacity = value
    local ti = TweenInfo.new(0.22, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
    for i = #self.Surfaces, 1, -1 do
        local entry = self.Surfaces[i]
        local inst = entry.Inst
        if inst and inst.Parent then
            local target = math.clamp(entry.Base + value, 0, 1)
            if animated then
                TweenService:Create(inst, ti, { BackgroundTransparency = target }):Play()
            else
                inst.BackgroundTransparency = target
            end
        else
            table.remove(self.Surfaces, i)
        end
    end
end

function Window:GetOpacity()
    return self.Opacity
end

-- Window size (drag edges/corners or call these) ------------------------------
function Window:SetSize(width, height, silent)
    local minW, minH = self.MinWidth or 540, self.MinHeight or 360
    local maxW, maxH = self.MaxWidth or 1600, self.MaxHeight or 1100
    width = math.floor(math.clamp(tonumber(width) or self.Width or 720, minW, maxW) + 0.5)
    height = math.floor(math.clamp(tonumber(height) or self.Height or 480, minH, maxH) + 0.5)
    self.Width = width
    self.Height = height
    if self.Main then
        self.Main.Size = UDim2.fromOffset(width, height)
    end
    if self.Shadow then
        self.Shadow.Size = UDim2.fromOffset(width + 12, height + 12)
    end
    self:UpdateFitScale()
    if not silent and self.ConfigEnabled then
        self:QueueSave()
    end
    return width, height
end

function Window:GetSize()
    return self.Width, self.Height
end

-- Tooltips ------------------------------------------------------------------
function Window:ShowTooltip(target, text)
    local tip, label, stroke = self.Tooltip, self.TooltipLabel, self.TooltipStroke
    if not tip or not tip.Parent or not label then
        return
    end
    self.TooltipToken = (self.TooltipToken or 0) + 1
    self.TooltipTarget = target
    for _, tw in ipairs(self.TooltipTweenList or {}) do
        pcall(function()
            tw:Cancel()
        end)
    end
    self.TooltipTweenList = {}
    label.Text = text
    local w, h = 0, 14
    local ok, size = pcall(function()
        local params = Instance.new("GetTextBoundsParams")
        params.Text = text
        params.Font = F_MEDIUM
        params.Size = 11
        params.Width = 260
        return TextService:GetTextBoundsAsync(params)
    end)
    if ok and size then
        w = math.ceil(size.X)
        h = math.ceil(size.Y)
    else
        local ok2, size2 = pcall(function()
            return TextService:GetTextSize(text, 11, F_ENUM_BOLD, Vector2.new(260, 400))
        end)
        if ok2 and size2 then
            w, h = math.ceil(size2.X), math.ceil(size2.Y)
        else
            w, h = math.min(#text * 7, 260), 14
        end
    end
    w = math.clamp(w, 8, 260)
    h = math.max(h, 13)
    label.Size = UDim2.fromOffset(w, h)
    local padX, padY = 10, 7
    local tw, th = w + padX * 2, h + padY * 2
    local guiSize = (self.Gui and self.Gui.AbsoluteSize) or Vector2.new(1280, 720)
    local ax, ay = target.AbsolutePosition.X, target.AbsolutePosition.Y
    local aw, ah = target.AbsoluteSize.X, target.AbsoluteSize.Y
    local px = ax + aw * 0.5 - tw * 0.5
    local py = ay - th - 8
    if py < 4 then
        py = ay + ah + 8
    end
    px = math.clamp(px, 6, math.max(6, guiSize.X - tw - 6))
    py = math.clamp(py, 4, math.max(4, guiSize.Y - th - 4))
    tip.Size = UDim2.fromOffset(tw, th)
    tip.Position = UDim2.fromOffset(px, py + 4)
    tip.Visible = true
    tip.BackgroundTransparency = 1
    if stroke then
        stroke.Transparency = 1
    end
    label.TextTransparency = 1
    local ti = TweenInfo.new(0.16, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
    local function play(inst, props)
        local twObj = TweenService:Create(inst, ti, props)
        self.TooltipTweenList[#self.TooltipTweenList + 1] = twObj
        twObj:Play()
    end
    play(tip, { Position = UDim2.fromOffset(px, py), BackgroundTransparency = 0.03 })
    if stroke then
        play(stroke, { Transparency = 0.8 })
    end
    play(label, { TextTransparency = 0 })
end

function Window:HideTooltip()
    self.TooltipToken = (self.TooltipToken or 0) + 1
    local token = self.TooltipToken
    self.TooltipTarget = nil
    local tip, label, stroke = self.Tooltip, self.TooltipLabel, self.TooltipStroke
    if not tip or not tip.Visible then
        return
    end
    for _, tw in ipairs(self.TooltipTweenList or {}) do
        pcall(function()
            tw:Cancel()
        end)
    end
    self.TooltipTweenList = {}
    local ti = TweenInfo.new(0.1, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
    local a = TweenService:Create(tip, ti, { BackgroundTransparency = 1 })
    local b = stroke and TweenService:Create(stroke, ti, { Transparency = 1 }) or nil
    local c = label and TweenService:Create(label, ti, { TextTransparency = 1 }) or nil
    a:Play()
    if b then
        b:Play()
    end
    if c then
        c:Play()
    end
    task.delay(0.12, function()
        if self.TooltipToken == token and tip then
            pcall(function()
                tip.Visible = false
            end)
        end
    end)
end

function Window:AddTooltip(target, text)
    if not target or not text then
        return
    end
    text = tostring(text)
    if text == "" then
        return
    end
    target.MouseEnter:Connect(function()
        self:ShowTooltip(target, text)
    end)
    target.MouseLeave:Connect(function()
        if self.TooltipTarget == target then
            self:HideTooltip()
        end
    end)
end

-- Config (save / load control values + window state through writefile) -------
function Window:RegisterControl(control, kind, key, default)
    control.Default = default
    if not self.ConfigEnabled then
        return nil
    end
    local base = tostring(key or "control")
    local unique = base
    local n = 2
    while self.ControlKeys[unique] do
        unique = base .. "#" .. tostring(n)
        n = n + 1
    end
    self.ControlKeys[unique] = true
    local entry = { Key = unique, Kind = kind, Control = control, Default = default }
    self.Controls[#self.Controls + 1] = entry
    control.ConfigKey = unique
    return entry
end

function Window:QueueSave()
    if not self.ConfigEnabled or self.Destroyed or self.SaveQueued then
        return
    end
    self.SaveQueued = true
    task.delay(0.35, function()
        self.SaveQueued = false
        if self.ConfigEnabled and not self.Destroyed then
            self:SaveConfig()
        end
    end)
end

function Window:SaveConfig()
    if not self.ConfigEnabled or not self.ConfigPath then
        return false
    end
    local data = {
        Version = 1,
        Theme = self.ThemeName or NovaUI.DefaultTheme,
        Accent = { r = Theme.Accent.R, g = Theme.Accent.G, b = Theme.Accent.B },
        Opacity = self.Opacity or 0,
        Width = self.Width or 720,
        Height = self.Height or 480,
        Pos = packUDim2(self.MainRestPos or UDim2.fromScale(0.5, 0.5)),
        MiniPos = packUDim2(self.MiniPos or UDim2.new(0.5, 0, 0, 14)),
        MiniCustom = self.MiniCustom == true,
        Controls = {},
    }
    for _, entry in ipairs(self.Controls) do
        local ok, value = pcall(function()
            return entry.Control:Get()
        end)
        if ok then
            if entry.Kind == "keybind" then
                if value ~= nil then
                    local okName, keyName = pcall(function()
                        return value.Name
                    end)
                    value = (okName and type(keyName) == "string") and keyName or false
                else
                    value = false
                end
            elseif entry.Kind == "color" then
                if typeof(value) == "Color3" then
                    value = { r = value.R, g = value.G, b = value.B }
                end
            elseif entry.Kind == "multi" then
                if type(value) == "table" then
                    local arr = {}
                    for i, v in ipairs(value) do
                        arr[i] = v
                    end
                    value = arr
                end
            end
            data.Controls[entry.Key] = value
        end
    end
    local ok, json = pcall(function()
        return HttpService:JSONEncode(data)
    end)
    if not ok then
        return false
    end
    local saved = pcall(function()
        if type(writefile) ~= "function" then
            error("writefile missing")
        end
        if type(makefolder) == "function" then
            pcall(makefolder, "novaui")
        end
        writefile(self.ConfigPath, json)
    end)
    return saved
end

function Window:LoadConfig(applyCallbacks)
    if not self.ConfigEnabled or not self.ConfigPath then
        return false
    end
    if type(isfile) ~= "function" or type(readfile) ~= "function" or not isfile(self.ConfigPath) then
        return false
    end
    local okRead, raw = pcall(readfile, self.ConfigPath)
    if not okRead or type(raw) ~= "string" or raw == "" then
        return false
    end
    local ok, data = pcall(function()
        return HttpService:JSONDecode(raw)
    end)
    if not ok or type(data) ~= "table" then
        return false
    end
    local silent = not applyCallbacks
    self.LoadingConfig = true
    if type(data.Theme) == "string" and NovaUI.Themes[data.Theme] then
        self:SetTheme(data.Theme, true)
    end
    if type(data.Accent) == "table" then
        local okC, color = pcall(function()
            return Color3.new(tonumber(data.Accent.r) or 0.49, tonumber(data.Accent.g) or 0.36, tonumber(data.Accent.b) or 1)
        end)
        if okC and color then
            self:SetAccent(color)
        end
    end
    if type(data.Opacity) == "number" then
        self:SetOpacity(data.Opacity, false)
    end
    if type(data.Width) == "number" or type(data.Height) == "number" then
        self:SetSize(tonumber(data.Width) or self.Width, tonumber(data.Height) or self.Height, true)
    end
    if type(data.Pos) == "table" then
        self.MainRestPos = unpackUDim2(data.Pos, UDim2.fromScale(0.5, 0.5))
        self:ClampMainPos()
        if self.Main and self.Main.Visible then
            self.Main.Position = self.MainRestPos
            if self.Shadow then
                self.Shadow.Position = self.MainRestPos
            end
        end
    end
    if type(data.MiniPos) == "table" then
        self.MiniPos = unpackUDim2(data.MiniPos, UDim2.new(0.5, 0, 0, 14))
        self.MiniCustom = data.MiniCustom == true
    end
    local cdata = type(data.Controls) == "table" and data.Controls or {}
    for _, entry in ipairs(self.Controls) do
        local saved = cdata[entry.Key]
        if saved ~= nil then
            if entry.Kind == "keybind" then
                local k = nil
                if type(saved) == "string" then
                    k = Enum.KeyCode[saved]
                end
                if k ~= nil or saved == false then
                    pcall(function()
                        entry.Control:Set(k, silent)
                    end)
                end
            elseif entry.Kind == "color" then
                if type(saved) == "table" then
                    local okC, color = pcall(function()
                        return Color3.new(tonumber(saved.r) or 0.5, tonumber(saved.g) or 0.5, tonumber(saved.b) or 0.5)
                    end)
                    if okC and color then
                        pcall(function()
                            entry.Control:Set(color, silent)
                        end)
                    end
                end
            else
                pcall(function()
                    entry.Control:Set(saved, silent)
                end)
            end
        end
    end
    self.LoadingConfig = false
    return true
end

function Window:ResetConfig()
    self.LoadingConfig = true
    self:SetTheme(NovaUI.DefaultTheme or "midnight", true)
    self:SetAccent(NovaUI.DefaultAccent or Theme.Accent)
    self:SetOpacity(0.10, false)
    self:SetSize(self.DefaultWidth or 720, self.DefaultHeight or 480, true)
    self.MainRestPos = UDim2.fromScale(0.5, 0.5)
    self.MiniPos = UDim2.new(0.5, 0, 0, 14)
    self.MiniCustom = false
    if self.Main and self.Main.Visible then
        self.Main.Position = self.MainRestPos
        if self.Shadow then
            self.Shadow.Position = self.MainRestPos
        end
    end
    for _, entry in ipairs(self.Controls) do
        local ctrl = entry.Control
        if type(ctrl.Reset) == "function" then
            pcall(ctrl.Reset, ctrl)
        elseif type(ctrl.Set) == "function" then
            pcall(ctrl.Set, ctrl, entry.Default)
        end
    end
    self.LoadingConfig = false
    if self.ConfigEnabled and self.ConfigPath then
        pcall(function()
            writefile(self.ConfigPath, "{}")
        end)
    end
    self:SaveConfig()
end

-- Auto-fit scale + keeping the panel on-screen -------------------------------
function Window:ClampMainPos()
    if not self.Main then
        return
    end
    local guiSize = (self.Gui and self.Gui.AbsoluteSize) or Vector2.new(1280, 720)
    local fit = self.FitScale or 1
    local wA, hA = self.Width * fit, self.Height * fit
    local maxX = math.max(0, (guiSize.X - wA) * 0.5)
    local maxY = math.max(0, (guiSize.Y - hA) * 0.5)
    local pos = self.MainRestPos or UDim2.fromScale(0.5, 0.5)
    local ox = math.clamp(pos.X.Offset, -maxX, maxX)
    local oy = math.clamp(pos.Y.Offset, -maxY, maxY)
    if ox ~= pos.X.Offset or oy ~= pos.Y.Offset then
        self.MainRestPos = UDim2.new(pos.X.Scale, ox, pos.Y.Scale, oy)
    end
end

function Window:UpdateFitScale()
    if not self.Main then
        return
    end
    local guiSize = self.Gui and self.Gui.AbsoluteSize or Vector2.new(0, 0)
    local availW, availH = guiSize.X, guiSize.Y
    if availW <= 0 or availH <= 0 then
        local cam = workspace.CurrentCamera
        local vp = cam and cam.ViewportSize or Vector2.new(1280, 720)
        availW, availH = vp.X, math.max(240, vp.Y - 58)
    end
    local fit = math.clamp(math.min((availW - 20) / self.Width, (availH - 20) / self.Height, 1), 0.35, 1)
    self.FitScale = fit
    self:ClampMainPos()
    if self.MainScale then
        local animating = false
        for _, tw in ipairs(self.TweenList or {}) do
            if tw.PlaybackState == Enum.PlaybackState.Playing then
                animating = true
                break
            end
        end
        if self.Main and self.Main.Visible and not animating then
            self.MainScale.Scale = fit
            self.Main.Position = self.MainRestPos
            if self.Shadow then
                self.Shadow.Position = self.MainRestPos
            end
        end
    end
end

-- Tween bookkeeping for open / close / minimize animations -----------------
function Window:CancelTweens()
    for _, tw in ipairs(self.TweenList or {}) do
        pcall(function()
            tw:Cancel()
        end)
    end
    self.TweenList = {}
end

function Window:PlayTween(inst, info, props)
    local tw = TweenService:Create(inst, info, props)
    self.TweenList[#self.TweenList + 1] = tw
    tw:Play()
    return tw
end

function Window:ResetMainVisual()
    if not self.Main then
        return
    end
    self.Main.GroupTransparency = 0
    self.MainScale.Scale = self.FitScale or 1
    self.Main.Position = self.MainRestPos
    self.Shadow.Position = self.MainRestPos
    self.Shadow.BackgroundTransparency = 0.5
end

-- Fade + lift the window in
function Window:ShowMain(token, animated)
    local main, shadow, scale, mini = self.Main, self.Shadow, self.MainScale, self.Mini
    local base = self.MainRestPos or main.Position
    local fit = self.FitScale or 1
    if mini then
        mini.Visible = false
    end
    if not animated then
        main.Position = base
        shadow.Position = base
        main.GroupTransparency = 0
        scale.Scale = fit
        shadow.BackgroundTransparency = 0.5
        main.Visible = true
        shadow.Visible = true
        return
    end
    local from = UDim2.new(base.X.Scale, base.X.Offset, base.Y.Scale, base.Y.Offset + 16)
    main.Position = from
    shadow.Position = from
    main.GroupTransparency = 1
    scale.Scale = fit * 0.94
    shadow.BackgroundTransparency = 1
    main.Visible = true
    shadow.Visible = true
    local SLIDE = TweenInfo.new(0.36, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
    local FADE = TweenInfo.new(0.3, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
    self:PlayTween(main, SLIDE, { Position = base })
    self:PlayTween(shadow, SLIDE, { Position = base })
    self:PlayTween(main, FADE, { GroupTransparency = 0 })
    self:PlayTween(scale, SLIDE, { Scale = fit })
    self:PlayTween(shadow, FADE, { BackgroundTransparency = 0.5 })
    task.delay(0.38, function()
        if self.AnimToken ~= token or not main.Visible then
            return
        end
        main.Position = base
        shadow.Position = base
    end)
end

-- Fade the window out; collapse = true gives the sucked-up minimize feel
function Window:HideMain(token, animated, collapse, onDone)
    local main, shadow, scale = self.Main, self.Shadow, self.MainScale
    local base = main.Position
    self.MainRestPos = base
    if not animated or not main.Visible then
        main.Visible = false
        shadow.Visible = false
        self:ResetMainVisual()
        if onDone then
            onDone()
        end
        return
    end
    local dy = collapse and -24 or 12
    local toPos = UDim2.new(base.X.Scale, base.X.Offset, base.Y.Scale, base.Y.Offset + dy)
    local targetScale = (self.FitScale or 1) * (collapse and 0.82 or 0.93)
    local DUR = collapse and 0.26 or 0.24
    local SLIDE = TweenInfo.new(DUR, Enum.EasingStyle.Quint, Enum.EasingDirection.In)
    local FADE = TweenInfo.new(DUR - 0.03, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
    self:PlayTween(main, SLIDE, { Position = toPos })
    self:PlayTween(shadow, SLIDE, { Position = toPos })
    self:PlayTween(main, FADE, { GroupTransparency = 1 })
    self:PlayTween(scale, SLIDE, { Scale = targetScale })
    self:PlayTween(shadow, FADE, { BackgroundTransparency = 1 })
    task.delay(DUR + 0.02, function()
        if self.AnimToken ~= token then
            return
        end
        main.Visible = false
        shadow.Visible = false
        self.MainRestPos = base
        self:ResetMainVisual()
        if onDone then
            onDone()
        end
    end)
end

-- Mini pill (shown while minimized) -- pop in from the top edge / slide away
function Window:ShowMini(animated)
    local mini = self.Mini
    if not mini then
        return
    end
    mini.Visible = true
    local home = self.MiniPos or UDim2.new(0.5, 0, 0, 14)
    if not animated then
        mini.Position = home
        self.MiniScale.Scale = 1
        return
    end
    local from = UDim2.new(home.X.Scale, home.X.Offset, home.Y.Scale, home.Y.Offset - 68)
    mini.Position = from
    self.MiniScale.Scale = 0.8
    self:PlayTween(mini, TweenInfo.new(0.36, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Position = home })
    self:PlayTween(self.MiniScale, TweenInfo.new(0.28, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 })
end

function Window:HideMini(token, animated, onDone)
    local mini = self.Mini
    if not mini or not mini.Visible then
        if onDone then
            onDone()
        end
        return
    end
    local home = self.MiniPos or UDim2.new(0.5, 0, 0, 14)
    local away = UDim2.new(home.X.Scale, home.X.Offset, 0, -54)
    if not animated then
        mini.Visible = false
        mini.Position = away
        self.MiniScale.Scale = 1
        if onDone then
            onDone()
        end
        return
    end
    self:PlayTween(mini, TweenInfo.new(0.18, Enum.EasingStyle.Quint, Enum.EasingDirection.In), { Position = away })
    self:PlayTween(self.MiniScale, TweenInfo.new(0.18, Enum.EasingStyle.Quint, Enum.EasingDirection.In), { Scale = 0.86 })
    task.delay(0.19, function()
        mini.Visible = false
        self.MiniScale.Scale = 1
        if self.AnimToken == token and onDone then
            onDone()
        end
    end)
end

function Window:SetOpen(open)
    open = open == true
    if not open then
        self:HideTooltip()
    end
    self.IsOpen = open
    self.AnimToken = self.AnimToken + 1
    local token = self.AnimToken
    self:CancelTweens()
    if open then
        if self.Minimized then
            self:ShowMini(true)
        else
            self:ShowMain(token, true)
        end
    else
        if self.Minimized then
            self:HideMini(token, true, nil)
        else
            self:HideMain(token, true, false, nil)
        end
    end
end

function Window:Toggle()
    if self.Minimized then
        self.IsOpen = true
        self:SetMinimized(false)
    else
        self:SetOpen(not self.IsOpen)
    end
end

function Window:Open()
    self:SetOpen(true)
end

function Window:Close()
    self:SetOpen(false)
end

function Window:SetMinimized(min)
    min = min == true
    if self.Minimized == min then
        return
    end
    self:HideTooltip()
    self.Minimized = min
    self.AnimToken = self.AnimToken + 1
    local token = self.AnimToken
    self:CancelTweens()
    if min then
        self.IsOpen = true
        self:HideMain(token, true, true, function()
            if self.AnimToken == token then
                self:ShowMini(true)
            end
        end)
    else
        self:HideMini(token, true, function()
            if self.AnimToken == token and self.IsOpen then
                self:ShowMain(token, true)
            end
        end)
    end
end

function Window:AddTab(name, icon)
    local index = #self.Tabs + 1
    local tab = setmetatable({ Name = name, Window = self, Order = index, Count = 0 }, Tab)

    local page = new("ScrollingFrame", {
        Parent = self.Content,
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        CanvasSize = UDim2.new(0, 0, 0, 0),
        AutomaticCanvasSize = Enum.AutomaticSize.Y,
        ScrollBarThickness = 3,
        ScrollBarImageColor3 = Theme.Muted,
        ScrollBarImageTransparency = 0.85,
        ScrollingDirection = Enum.ScrollingDirection.Y,
        Visible = false,
        ZIndex = 4,
        ElasticBehavior = Enum.ElasticBehavior.Never,
    })
    new("UIListLayout", {
        Parent = page,
        Padding = UDim.new(0, 8),
        SortOrder = Enum.SortOrder.LayoutOrder,
        FillDirection = Enum.FillDirection.Vertical,
    })
    new("Frame", {
        Parent = page,
        BackgroundTransparency = 1,
        Size = UDim2.new(1, 0, 0, 4),
        LayoutOrder = 999999,
        ZIndex = 4,
    })
    tab.Page = page

    local btn = new("TextButton", {
        Parent = self.TabList,
        Size = UDim2.new(1, -2, 0, 34),
        LayoutOrder = index,
        BackgroundColor3 = Theme.Card,
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        Text = "",
        AutoButtonColor = false,
        ZIndex = 5,
    })
    round(btn, 9)

    local label
    local tabIcon = resolveIcon(icon)
    if tabIcon then
        local iconLabel = makeIcon(btn, tabIcon, 16, Theme.Muted, UDim2.fromOffset(12, 9), 6)
        tab.IconLabel = iconLabel
        label = new("TextLabel", {
            Parent = btn,
            Position = UDim2.fromOffset(34, 0),
            Size = UDim2.new(1, -40, 1, 0),
            BackgroundTransparency = 1,
            Text = tostring(name),
            FontFace = F_MEDIUM,
            TextSize = 13,
            TextColor3 = Theme.Muted,
            TextXAlignment = Enum.TextXAlignment.Left,
            TextTruncate = Enum.TextTruncate.AtEnd,
            ZIndex = 6,
        })
    else
        label = new("TextLabel", {
            Parent = btn,
            Position = UDim2.fromOffset(12, 0),
            Size = UDim2.new(1, -18, 1, 0),
            BackgroundTransparency = 1,
            Text = tostring(name),
            FontFace = F_MEDIUM,
            TextSize = 13,
            TextColor3 = Theme.Muted,
            TextXAlignment = Enum.TextXAlignment.Left,
            TextTruncate = Enum.TextTruncate.AtEnd,
            ZIndex = 6,
        })
    end
    tab.Button = btn
    tab.Label = label

    btn.MouseEnter:Connect(function()
        tab._hovered = true
        refreshTab(tab, true)
    end)
    btn.MouseLeave:Connect(function()
        tab._hovered = false
        refreshTab(tab, true)
    end)
    btn.Activated:Connect(function()
        self:SelectTab(tab)
    end)

    self.Tabs[index] = tab
    self:AddBinding(function()
        refreshTab(tab, false)
    end)
    refreshTab(tab, false)

    if not self.ActiveTab then
        self:SelectTab(tab)
    end
    return tab
end

function Window:SelectTab(tab)
    if self.ActiveTab == tab then
        return
    end
    self.ActiveTab = tab
    for _, t in ipairs(self.Tabs) do
        t.Page.Visible = (t == tab)
        refreshTab(t, true)
    end
    if tab and tab.Page then
        tab.Page.CanvasPosition = Vector2.new(0, 0)
    end
end

function Window:Confirm(opts)
    if type(opts) == "string" then
        opts = { Text = opts }
    end
    opts = opts or {}
    if self.ModalActive or not self.Gui then
        return nil
    end
    local danger = opts.Danger == true
    local tint = opts.Color or (danger and Color3.fromRGB(226, 74, 90) or Theme.Accent)
    local guiSize = self.Gui.AbsoluteSize
    local cardW = math.clamp(guiSize.X - 32, 240, 340)

    local scrim = new("Frame", {
        Parent = self.Gui,
        Name = "ModalScrim",
        Size = UDim2.fromScale(1, 1),
        BackgroundColor3 = Color3.new(0, 0, 0),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        Active = true,
        ZIndex = 150,
    })

    local card = new("Frame", {
        Parent = self.Gui,
        Name = "ModalCard",
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(0.5, 0.5),
        Size = UDim2.fromOffset(cardW, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundColor3 = Theme.Window,
        BackgroundTransparency = 0.03,
        BorderSizePixel = 0,
        ZIndex = 160,
    })
    round(card, 14)
    local cardStroke = edge(card, tint, 0.5, 1.5)
    local cardScale = new("UIScale", { Parent = card, Scale = 0.92 })
    new("UIListLayout", {
        Parent = card,
        Padding = UDim.new(0, 10),
        SortOrder = Enum.SortOrder.LayoutOrder,
        FillDirection = Enum.FillDirection.Vertical,
    })
    new("UIPadding", {
        Parent = card,
        PaddingTop = UDim.new(0, 18),
        PaddingBottom = UDim.new(0, 16),
        PaddingLeft = UDim.new(0, 18),
        PaddingRight = UDim.new(0, 18),
    })
    local fadeParts = {}
    local titleLabel = new("TextLabel", {
        Parent = card,
        Size = UDim2.new(1, 0, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundTransparency = 1,
        Text = tostring(opts.Title or "Are you sure?"),
        FontFace = F_BOLD,
        TextSize = 15,
        TextColor3 = Theme.Text,
        TextTransparency = 1,
        TextWrapped = true,
        TextXAlignment = Enum.TextXAlignment.Left,
        LayoutOrder = 1,
        ZIndex = 161,
    })
    fadeParts[#fadeParts + 1] = { titleLabel, "TextTransparency" }
    if opts.Text and tostring(opts.Text) ~= "" then
        local bodyLabel = new("TextLabel", {
            Parent = card,
            Size = UDim2.new(1, 0, 0, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundTransparency = 1,
            Text = tostring(opts.Text),
            FontFace = F_REGULAR,
            TextSize = 12,
            TextColor3 = Theme.Muted,
            TextTransparency = 1,
            TextWrapped = true,
            TextXAlignment = Enum.TextXAlignment.Left,
            TextYAlignment = Enum.TextYAlignment.Top,
            LayoutOrder = 2,
            ZIndex = 161,
        })
        fadeParts[#fadeParts + 1] = { bodyLabel, "TextTransparency" }
    end
    local row = new("Frame", {
        Parent = card,
        Size = UDim2.new(1, 0, 0, 34),
        BackgroundTransparency = 1,
        LayoutOrder = 3,
        ZIndex = 161,
    })
    local function makeButton(text, isConfirm)
        local btn = new("TextButton", {
            Parent = row,
            Size = UDim2.new(0.5, -4, 1, 0),
            Position = isConfirm and UDim2.new(0.5, 4, 0, 0) or UDim2.new(0, 0, 0, 0),
            BackgroundColor3 = isConfirm and tint or Theme.Card,
            BackgroundTransparency = isConfirm and 0.05 or 0,
            BorderSizePixel = 0,
            Text = text,
            FontFace = F_BOLD,
            TextSize = 12,
            TextColor3 = isConfirm and Theme.OnAccent or Theme.Text,
            TextTransparency = 1,
            AutoButtonColor = false,
            ZIndex = 162,
        })
        round(btn, 8)
        local st = edge(btn, isConfirm and tint or Theme.Stroke, isConfirm and 0.4 or 0.9, 1)
        st.Transparency = 1
        fadeParts[#fadeParts + 1] = { btn, "TextTransparency" }
        fadeParts[#fadeParts + 1] = { btn, "BackgroundTransparency" }
        fadeParts[#fadeParts + 1] = { st, "Transparency" }
        if opts.HideCancel then
            if isConfirm then
                btn.Size = UDim2.new(1, 0, 1, 0)
                btn.Position = UDim2.new(0, 0, 0, 0)
            else
                btn.Visible = false
            end
        end
        btn.MouseEnter:Connect(function()
            TweenService:Create(btn, TWEEN_FAST, { BackgroundColor3 = isConfirm and tint:Lerp(Color3.new(1, 1, 1), 0.14) or Theme.CardHover }):Play()
        end)
        btn.MouseLeave:Connect(function()
            TweenService:Create(btn, TWEEN_FAST, { BackgroundColor3 = isConfirm and tint or Theme.Card }):Play()
        end)
        return btn, st
    end
    local cancelBtn = makeButton(tostring(opts.CancelText or "Cancel"), false)
    local confirmBtn = makeButton(tostring(opts.ConfirmText or "Confirm"), true)

    local closing = false
    local escConn
    local handle = { Instance = card }

    local function finish(result)
        if closing then
            return
        end
        closing = true
        if escConn then
            escConn:Disconnect()
            escConn = nil
        end
        local outTi = TweenInfo.new(0.18, Enum.EasingStyle.Quint, Enum.EasingDirection.In)
        TweenService:Create(scrim, outTi, { BackgroundTransparency = 1 }):Play()
        TweenService:Create(cardScale, outTi, { Scale = 0.94 }):Play()
        for _, pair in ipairs(fadeParts) do
            TweenService:Create(pair[1], outTi, { [pair[2]] = 1 }):Play()
        end
        task.delay(0.2, function()
            pcall(function()
                scrim:Destroy()
            end)
            pcall(function()
                card:Destroy()
            end)
            if self.ModalActive == handle then
                self.ModalActive = nil
            end
            local cb = result and opts.OnYes or opts.OnNo
            if type(cb) == "function" then
                local ok, err = pcall(cb)
                if not ok then
                    warn("[NovaUI] Confirm callback error: " .. tostring(err))
                end
            end
        end)
    end
    function handle:Close(result)
        finish(result == true)
    end
    self.ModalActive = handle

    confirmBtn.Activated:Connect(function()
        finish(true)
    end)
    cancelBtn.Activated:Connect(function()
        finish(false)
    end)
    scrim.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            finish(false)
        end
    end)
    escConn = UserInputService.InputBegan:Connect(function(input, gpe)
        if not closing and input.KeyCode == Enum.KeyCode.Escape then
            finish(false)
        end
    end)
    self.Conns[#self.Conns + 1] = escConn

    TweenService:Create(scrim, TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { BackgroundTransparency = 0.48 }):Play()
    local inTi = TweenInfo.new(0.24, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
    TweenService:Create(cardScale, TweenInfo.new(0.34, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
    for _, pair in ipairs(fadeParts) do
        TweenService:Create(pair[1], inTi, { [pair[2]] = 0 }):Play()
    end
    return handle
end

function Window:Notify(opts)
    if type(opts) == "string" then
        opts = { Text = opts }
    end
    opts = opts or {}
    if not self.Toasts or not self.Toasts.Parent then
        return nil
    end
    local kindName = opts.Type or opts.Kind
    local kind = kindName and TOAST_TYPES[string.lower(tostring(kindName))] or nil
    local tint = opts.Color or (kind and (kind.color or Theme.Accent)) or Theme.Accent
    local toastImage = opts.Image or opts.ImageId
    local glyph = opts.Icon or (not toastImage and (kind and kind.glyph or nil)) or nil
    local hasBadge = (toastImage ~= nil) or (glyph ~= nil)
    self.ToastCount = self.ToastCount + 1
    local duration = opts.Duration or 3.2
    local SLIDE = 300

    -- Wrapper holds the stack slot (UIListLayout) while the card slides inside it
    local wrapper = new("Frame", {
        Parent = self.Toasts,
        Size = UDim2.new(0, 280, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundTransparency = 1,
        LayoutOrder = self.ToastCount,
        ZIndex = 59,
    })

    local toast = new("Frame", {
        Parent = wrapper,
        Position = UDim2.new(0, SLIDE, 0, 0),
        Size = UDim2.new(1, 0, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundColor3 = Theme.Card,
        BackgroundTransparency = 0.04,
        BorderSizePixel = 0,
        ZIndex = 60,
    })
    round(toast, 12)
    local toastStroke = edge(toast, tint, 0.45, 1)
    local toastScale = new("UIScale", { Parent = toast, Scale = 0.96 })

    -- Accent bar on the left edge
    local accentBar = new("Frame", {
        Parent = toast,
        AnchorPoint = Vector2.new(0, 0.5),
        Position = UDim2.new(0, 7, 0.5, 0),
        Size = UDim2.new(0, 3, 1, -14),
        BackgroundColor3 = tint,
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        ZIndex = 62,
    })
    round(accentBar, 2)

    local body = new("Frame", {
        Parent = toast,
        Size = UDim2.new(1, 0, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundTransparency = 1,
        ZIndex = 61,
    })
    new("UIListLayout", {
        Parent = body,
        Padding = UDim.new(0, 3),
        SortOrder = Enum.SortOrder.LayoutOrder,
        FillDirection = Enum.FillDirection.Vertical,
    })
    new("UIPadding", {
        Parent = body,
        PaddingTop = UDim.new(0, 11),
        PaddingBottom = UDim.new(0, 11),
        PaddingLeft = UDim.new(0, hasBadge and 42 or 18),
        PaddingRight = UDim.new(0, 14),
    })

    local fade = {}
    local badge, badgeLabel, badgeImage
    if hasBadge then
        badge = new("Frame", {
            Parent = toast,
            Position = UDim2.fromOffset(13, 12),
            Size = UDim2.fromOffset(20, 20),
            BackgroundColor3 = tint,
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            ZIndex = 62,
        })
        round(badge, 6)
        if toastImage then
            badgeImage = new("ImageLabel", {
                Parent = badge,
                AnchorPoint = Vector2.new(0.5, 0.5),
                Position = UDim2.fromScale(0.5, 0.5),
                Size = UDim2.fromScale(0.72, 0.72),
                BackgroundTransparency = 1,
                BorderSizePixel = 0,
                Image = tostring(toastImage),
                ImageColor3 = Theme.OnAccent,
                ImageTransparency = 1,
                ScaleType = Enum.ScaleType.Fit,
                ZIndex = 63,
            })
        else
            badgeLabel = new("TextLabel", {
                Parent = badge,
                Size = UDim2.fromScale(1, 1),
                BackgroundTransparency = 1,
                Text = tostring(glyph),
                FontFace = F_BLACK,
                TextSize = 11,
                TextColor3 = Theme.OnAccent,
                TextTransparency = 1,
                ZIndex = 63,
            })
        end
    end
    if opts.Title then
        local titleLabel = new("TextLabel", {
            Parent = body,
            Size = UDim2.new(1, 0, 0, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundTransparency = 1,
            Text = tostring(opts.Title),
            FontFace = F_BOLD,
            TextSize = 13,
            TextColor3 = Theme.Text,
            TextTransparency = 1,
            TextWrapped = true,
            TextXAlignment = Enum.TextXAlignment.Left,
            TextYAlignment = Enum.TextYAlignment.Top,
            LayoutOrder = 1,
            ZIndex = 62,
        })
        fade[#fade + 1] = titleLabel
    end
    local textLabel = new("TextLabel", {
        Parent = body,
        Size = UDim2.new(1, 0, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundTransparency = 1,
        Text = tostring(opts.Text or ""),
        FontFace = F_REGULAR,
        TextSize = 12,
        TextColor3 = Theme.Muted,
        TextTransparency = 1,
        TextWrapped = true,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextYAlignment = Enum.TextYAlignment.Top,
        LayoutOrder = 2,
        ZIndex = 62,
    })
    fade[#fade + 1] = textLabel

    -- Slide in from the right edge with a soft fade
    local IN_SLIDE = TweenInfo.new(0.46, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
    local IN_FADE = TweenInfo.new(0.32, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
    TweenService:Create(toast, IN_SLIDE, { Position = UDim2.new(0, 0, 0, 0) }):Play()
    TweenService:Create(toastScale, TweenInfo.new(0.42, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
    TweenService:Create(toast, IN_FADE, { BackgroundTransparency = 0.04 }):Play()
    TweenService:Create(toastStroke, IN_FADE, { Transparency = 0.45 }):Play()
    TweenService:Create(accentBar, IN_FADE, { BackgroundTransparency = 0 }):Play()
    for _, label in ipairs(fade) do
        TweenService:Create(label, IN_FADE, { TextTransparency = 0 }):Play()
    end
    if badge then
        TweenService:Create(badge, IN_FADE, { BackgroundTransparency = 0 }):Play()
        if badgeImage then
            TweenService:Create(badgeImage, IN_FADE, { ImageTransparency = 0 }):Play()
        elseif badgeLabel then
            TweenService:Create(badgeLabel, IN_FADE, { TextTransparency = 0 }):Play()
        end
    end

    local closing = false
    local hovered = false
    local function dismiss()
        if closing or not wrapper.Parent then
            return
        end
        closing = true
        if self.ToastEntries then
            for i, e in ipairs(self.ToastEntries) do
                if e.Wrapper == wrapper then
                    table.remove(self.ToastEntries, i)
                    break
                end
            end
        end
        local OUT_SLIDE = TweenInfo.new(0.3, Enum.EasingStyle.Quint, Enum.EasingDirection.In)
        local OUT_FADE = TweenInfo.new(0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
        TweenService:Create(toast, OUT_SLIDE, { Position = UDim2.new(0, SLIDE, 0, 0) }):Play()
        TweenService:Create(toastScale, OUT_FADE, { Scale = 0.96 }):Play()
        TweenService:Create(toast, OUT_FADE, { BackgroundTransparency = 1 }):Play()
        TweenService:Create(toastStroke, OUT_FADE, { Transparency = 1 }):Play()
        TweenService:Create(accentBar, OUT_FADE, { BackgroundTransparency = 1 }):Play()
        for _, label in ipairs(fade) do
            TweenService:Create(label, OUT_FADE, { TextTransparency = 1 }):Play()
        end
        if badge then
            TweenService:Create(badge, OUT_FADE, { BackgroundTransparency = 1 }):Play()
            if badgeImage then
                TweenService:Create(badgeImage, OUT_FADE, { ImageTransparency = 1 }):Play()
            elseif badgeLabel then
                TweenService:Create(badgeLabel, OUT_FADE, { TextTransparency = 1 }):Play()
            end
        end
        task.delay(0.34, function()
            if wrapper then
                wrapper:Destroy()
            end
        end)
    end

    toast.MouseEnter:Connect(function()
        hovered = true
    end)
    toast.MouseLeave:Connect(function()
        hovered = false
    end)
    if duration and duration > 0 then
        task.delay(duration, function()
            while hovered and wrapper.Parent and not closing do
                task.wait(0.1)
            end
            dismiss()
        end)
    end
    self.ToastEntries = self.ToastEntries or {}
    self.ToastEntries[#self.ToastEntries + 1] = { Wrapper = wrapper, Dismiss = dismiss }
    local maxToasts = opts.MaxToasts or self.MaxToasts or 4
    while #self.ToastEntries > maxToasts do
        local oldest = table.remove(self.ToastEntries, 1)
        if oldest and oldest.Dismiss then
            oldest.Dismiss()
        end
    end
    return toast
end

function Window:Destroy()
    if self.Destroyed then
        return
    end
    if self.ConfigEnabled then
        pcall(function()
            self:SaveConfig()
        end)
    end
    self.Destroyed = true
    pcall(function()
        self:HideTooltip()
    end)
    self.ModalActive = nil
    NovaUI._capturing = false
    self:CancelTweens()
    for _, c in ipairs(self.Conns) do
        pcall(function()
            c:Disconnect()
        end)
    end
    self.Conns = {}
    if self.Gui then
        pcall(function()
            self.Gui:Destroy()
        end)
        self.Gui = nil
    end
end

--------------------------------------------------------------- Tab / Section
local function nextOrder(tab)
    tab.Count = tab.Count + 1
    return tab.Count
end

local function controlKey(tab, sectionTitle, opts, fallback)
    if opts.Flag ~= nil then
        return tostring(opts.Flag)
    end
    return tostring(tab.Name) .. "/" .. tostring(sectionTitle or "") .. "/" .. tostring(opts.Name or fallback or "control")
end

local function attachTip(window, target, opts)
    if not opts then
        return
    end
    local text = opts.Tooltip or opts.Description
    if text then
        window:AddTooltip(target, text)
    end
end

local function makeCard(tab, height, asButton)
    local props = {
        Parent = tab.Page,
        Size = UDim2.new(1, 0, 0, height),
        LayoutOrder = nextOrder(tab),
        BackgroundColor3 = Theme.Card,
        BorderSizePixel = 0,
        ZIndex = 5,
    }
    local inst
    if asButton then
        props.Text = ""
        props.AutoButtonColor = false
        inst = new("TextButton", props)
    else
        inst = new("Frame", props)
    end
    round(inst, 10)
    edge(inst, Theme.Stroke, 0.95, 1)
    tab.Window:RegisterSurface(inst, 0)
    return inst
end

local function cardLabel(card, text, opts)
    local iconSpec = iconFromOpts(opts)
    local labelX = 14
    if iconSpec then
        local cardH = 44
        pcall(function()
            cardH = card.Size.Y.Offset
        end)
        makeIcon(card, iconSpec, 16, Theme.Muted, UDim2.fromOffset(14, math.floor((cardH - 16) / 2)), 6)
        labelX = 38
    end
    return new("TextLabel", {
        Parent = card,
        Position = UDim2.fromOffset(labelX, 0),
        Size = UDim2.new(1, iconSpec and -104 or -80, 1, 0),
        BackgroundTransparency = 1,
        Text = tostring(text),
        FontFace = F_MEDIUM,
        TextSize = 13,
        TextColor3 = Theme.Text,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd,
        ZIndex = 6,
    })
end

function Tab:AddSection(title, icon)
    local s = setmetatable({ Tab = self, Window = self.Window, Title = title or "" }, Section)
    local header = new("Frame", {
        Parent = self.Page,
        BackgroundTransparency = 1,
        Size = UDim2.new(1, 0, 0, 26),
        LayoutOrder = nextOrder(self),
        ZIndex = 4,
    })
    local bar = new("Frame", {
        Parent = header,
        Position = UDim2.fromOffset(2, 7),
        Size = UDim2.fromOffset(3, 12),
        BackgroundColor3 = Theme.Accent,
        BorderSizePixel = 0,
        ZIndex = 5,
    })
    round(bar, 2)
    local iconSpec = resolveIcon(icon)
    local titleX = 12
    local sectionIcon = nil
    if iconSpec then
        sectionIcon = makeIcon(header, iconSpec, 12, Theme.Accent, UDim2.fromOffset(11, 7), 5)
        titleX = 28
    end
    local function paintSectionIcon(accent)
        bar.BackgroundColor3 = accent
        if sectionIcon then
            setIconColor(sectionIcon, accent)
        end
    end
    self.Window:AddBinding(paintSectionIcon)
    paintSectionIcon(Theme.Accent)
    new("TextLabel", {
        Parent = header,
        Position = UDim2.fromOffset(titleX, 0),
        Size = UDim2.new(1, -titleX, 1, 0),
        BackgroundTransparency = 1,
        Text = title or "",
        FontFace = F_BOLD,
        TextSize = 11,
        TextColor3 = Theme.Muted,
        TextXAlignment = Enum.TextXAlignment.Left,
        ZIndex = 5,
    })
    return s
end

function Section:AddButton(opts)
    opts = opts or {}
    local tab = self.Tab
    local hasDesc = opts.Description ~= nil
    local h = hasDesc and 54 or 42
    local btn = makeCard(tab, h, true)
    attachTip(tab.Window, btn, opts)
    local iconSpec = iconFromOpts(opts)
    local labelX = 14
    if iconSpec then
        makeIcon(btn, iconSpec, 16, Theme.Muted, UDim2.fromOffset(14, hasDesc and 10 or math.floor((h - 16) / 2)), 6)
        labelX = 38
    end
    local name = new("TextLabel", {
        Parent = btn,
        Position = UDim2.fromOffset(labelX, hasDesc and 9 or 0),
        Size = UDim2.new(1, -(labelX + 36), 0, hasDesc and 17 or h),
        BackgroundTransparency = 1,
        Text = opts.Name or "Button",
        FontFace = F_MEDIUM,
        TextSize = 13,
        TextColor3 = Theme.Text,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd,
        ZIndex = 6,
    })
    if hasDesc then
        new("TextLabel", {
            Parent = btn,
            Position = UDim2.fromOffset(labelX, 27),
            Size = UDim2.new(1, -(labelX + 28), 0, 14),
            BackgroundTransparency = 1,
            Text = tostring(opts.Description),
            FontFace = F_REGULAR,
            TextSize = 11,
            TextColor3 = Theme.Muted,
            TextXAlignment = Enum.TextXAlignment.Left,
            TextTruncate = Enum.TextTruncate.AtEnd,
            ZIndex = 6,
        })
    end
    local arrow = new("TextLabel", {
        Parent = btn,
        AnchorPoint = Vector2.new(1, 0.5),
        Position = UDim2.new(1, -14, 0.5, 0),
        Size = UDim2.fromOffset(18, 18),
        BackgroundTransparency = 1,
        Text = "›",
        FontFace = F_BOLD,
        TextSize = 16,
        TextColor3 = Theme.Dim,
        ZIndex = 6,
    })
    btn.MouseEnter:Connect(function()
        TweenService:Create(btn, TWEEN_FAST, { BackgroundColor3 = Theme.CardHover }):Play()
        TweenService:Create(arrow, TWEEN_FAST, { TextColor3 = Theme.Text, Position = UDim2.new(1, -11, 0.5, 0) }):Play()
    end)
    btn.MouseLeave:Connect(function()
        TweenService:Create(btn, TWEEN_FAST, { BackgroundColor3 = Theme.Card }):Play()
        TweenService:Create(arrow, TWEEN_FAST, { TextColor3 = Theme.Dim, Position = UDim2.new(1, -14, 0.5, 0) }):Play()
    end)
    btn.Activated:Connect(function()
        if type(opts.Callback) == "function" then
            local ok, err = pcall(opts.Callback)
            if not ok then
                warn("[NovaUI] Button callback error: " .. tostring(err))
            end
        end
    end)
    return {
        Instance = btn,
        SetName = function(text)
            name.Text = tostring(text)
        end,
    }
end

function Section:AddToggle(opts)
    opts = opts or {}
    local tab, window = self.Tab, self.Window
    local card = makeCard(tab, 44, true)
    hoverCard(card)
    attachTip(window, card, opts)
    cardLabel(card, opts.Name or "Toggle", opts)

    local PILL_W, PILL_H, KNOB = 40, 22, 16
    local OFF_X = 3
    local ON_X = PILL_W - KNOB - 3

    local pill = new("Frame", {
        Parent = card,
        AnchorPoint = Vector2.new(1, 0.5),
        Position = UDim2.new(1, -14, 0.5, 0),
        Size = UDim2.fromOffset(PILL_W, PILL_H),
        BackgroundColor3 = Theme.Track,
        BorderSizePixel = 0,
        ZIndex = 6,
    })
    round(pill, 999)
    local pillStroke = edge(pill, Theme.Stroke, 0.92, 1.5)
    -- subtle vertical shading on the track for a soft 3D feel
    local pillGrad = new("UIGradient", {
        Parent = pill,
        Rotation = 90,
        Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.new(0.74, 0.74, 0.74)),
    })

    -- soft accent glow behind the knob when the toggle is on
    local halo = new("Frame", {
        Parent = pill,
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.new(0, OFF_X + KNOB / 2, 0.5, 0),
        Size = UDim2.fromOffset(30, 30),
        BackgroundColor3 = Theme.Accent,
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        ZIndex = 6,
    })
    round(halo, 999)

    local knob = new("Frame", {
        Parent = pill,
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.new(0, OFF_X + KNOB / 2, 0.5, 0),
        Size = UDim2.fromOffset(KNOB, KNOB),
        BackgroundColor3 = Theme.White,
        BorderSizePixel = 0,
        ZIndex = 8,
    })
    round(knob, 999)
    local knobScale = new("UIScale", { Parent = knob, Scale = 1 })
    local knobStroke = edge(knob, Theme.White, 0.75, 1)

    local DEFAULT = opts.Default == true
    local state = DEFAULT
    local hovered = false
    local pressed = false
    local control = { Instance = card }

    local T_COLOR = TweenInfo.new(0.24, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
    local T_MOVE = TweenInfo.new(0.32, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
    local T_SCALE = TweenInfo.new(0.18, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)

    local function knobGoal()
        return state and UDim2.new(0, ON_X + KNOB / 2, 0.5, 0) or UDim2.new(0, OFF_X + KNOB / 2, 0.5, 0)
    end
    local function scaleGoal()
        if pressed then
            return 1.24
        end
        if hovered then
            return 1.1
        end
        return 1
    end

    local function paint(animated)
        local trackColor = state and Theme.Accent or Theme.Track
        local rim = state and Theme.Accent:Lerp(Color3.new(1, 1, 1), 0.45) or Theme.Stroke
        local rimTrans = state and 0.3 or 0.92
        local haloTrans = state and (hovered and 0.76 or 0.82) or 1
        local knobRim = state and Theme.Accent or Theme.White
        local knobRimTrans = state and 0 or 0.75
        if animated then
            TweenService:Create(pill, T_COLOR, { BackgroundColor3 = trackColor }):Play()
            TweenService:Create(pillStroke, T_COLOR, { Color = rim, Transparency = rimTrans }):Play()
            TweenService:Create(halo, T_COLOR, { BackgroundTransparency = haloTrans }):Play()
            TweenService:Create(knobStroke, T_COLOR, { Color = knobRim, Transparency = knobRimTrans }):Play()
            TweenService:Create(knob, T_MOVE, { Position = knobGoal() }):Play()
            TweenService:Create(halo, T_MOVE, { Position = knobGoal() }):Play()
        else
            pill.BackgroundColor3 = trackColor
            pillStroke.Color = rim
            pillStroke.Transparency = rimTrans
            halo.BackgroundTransparency = haloTrans
            knobStroke.Color = knobRim
            knobStroke.Transparency = knobRimTrans
            knob.Position = knobGoal()
            halo.Position = knobGoal()
        end
    end

    local function setHover(value)
        hovered = value
        TweenService:Create(knobScale, T_SCALE, { Scale = scaleGoal() }):Play()
        if state then
            TweenService:Create(halo, T_COLOR, { BackgroundTransparency = value and 0.76 or 0.82 }):Play()
        end
    end

    local function setPressed(value)
        pressed = value
        TweenService:Create(knobScale, T_SCALE, { Scale = scaleGoal() }):Play()
    end

    card.MouseEnter:Connect(function()
        setHover(true)
    end)
    card.MouseLeave:Connect(function()
        setPressed(false)
        setHover(false)
    end)
    card.MouseButton1Down:Connect(function()
        setPressed(true)
    end)
    card.MouseButton1Up:Connect(function()
        setPressed(false)
    end)

    function control:Set(value, silent)
        value = value == true
        local changed = value ~= state
        state = value
        paint(true)
        if changed and not silent then
            window:QueueSave()
            if type(opts.Callback) == "function" then
                local ok, err = pcall(opts.Callback, state)
                if not ok then
                    warn("[NovaUI] Toggle callback error: " .. tostring(err))
                end
            end
        end
    end

    function control:Get()
        return state
    end
    function control:Reset()
        control:Set(DEFAULT)
    end
    window:RegisterControl(control, "toggle", controlKey(tab, self.Title, opts, "Toggle"), DEFAULT)

    card.Activated:Connect(function()
        control:Set(not state)
    end)
    window:AddBinding(function(accent)
        pillGrad.Color = ColorSequence.new(accent:Lerp(Color3.new(1, 1, 1), 0.18), accent:Lerp(Color3.new(0, 0, 0), 0.18))
        halo.BackgroundColor3 = accent
        paint(false)
    end)
    pillGrad.Color = ColorSequence.new(Theme.Accent:Lerp(Color3.new(1, 1, 1), 0.18), Theme.Accent:Lerp(Color3.new(0, 0, 0), 0.18))
    paint(false)
    return control
end

function Section:AddSlider(opts)
    opts = opts or {}
    local tab, window = self.Tab, self.Window
    local minV = opts.Min or 0
    local maxV = opts.Max or 100
    local step = opts.Step or 1
    local decimals = opts.Decimals

    local function snap(v)
        if step and step > 0 then
            v = math.floor((v - minV) / step + 0.5) * step + minV
        end
        return math.clamp(v, minV, maxV)
    end

    local function format(v)
        if type(opts.Format) == "function" then
            return tostring(opts.Format(v))
        end
        return fmtNum(v, decimals) .. (opts.Suffix or "")
    end

    local DEFAULT = snap(tonumber(opts.Default) or minV)
    local value = DEFAULT

    local card = makeCard(tab, 74, false)
    hoverCard(card)
    attachTip(window, card, opts)
    local control = { Instance = card }

    -- thin accent bar on the left edge of the card
    local accentBar = new("Frame", {
        Parent = card,
        Position = UDim2.fromOffset(6, 11),
        Size = UDim2.fromOffset(3, 52),
        BackgroundColor3 = Theme.Accent,
        BorderSizePixel = 0,
        ZIndex = 6,
    })
    round(accentBar, 2)
    window:AddBinding(function(accent)
        accentBar.BackgroundColor3 = accent
    end)

    local sliderIcon = iconFromOpts(opts)
    local sliderNameX = 16
    if sliderIcon then
        makeIcon(card, sliderIcon, 14, Theme.Muted, UDim2.fromOffset(16, 12), 6)
        sliderNameX = 38
    end
    new("TextLabel", {
        Parent = card,
        Position = UDim2.fromOffset(sliderNameX, 10),
        Size = UDim2.new(0.55, -sliderNameX, 0, 16),
        BackgroundTransparency = 1,
        Text = opts.Name or "Slider",
        FontFace = F_MEDIUM,
        TextSize = 13,
        TextColor3 = Theme.Text,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd,
        ZIndex = 6,
    })

    -- value (top-right, plain accent text; click to type an exact number)
    local valuePill = new("TextButton", {
        Parent = card,
        Name = "ValuePill",
        AnchorPoint = Vector2.new(1, 0),
        Position = UDim2.new(1, -16, 0, 8),
        Size = UDim2.fromOffset(44, 20),
        BackgroundColor3 = Theme.Accent,
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        Text = "",
        AutoButtonColor = false,
        ZIndex = 11,
    })
    round(valuePill, 6)
    local pillStroke = edge(valuePill, Theme.Accent, 1, 1)
    local valuePop = new("UIScale", { Parent = valuePill, Scale = 1 })
    local valueLabel = new("TextLabel", {
        Parent = valuePill,
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        Text = "",
        FontFace = F_BOLD,
        TextSize = 12,
        TextColor3 = Theme.Accent,
        TextXAlignment = Enum.TextXAlignment.Right,
        ZIndex = 7,
    })
    local valueInput = new("TextBox", {
        Parent = valuePill,
        Name = "ValueInput",
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        Text = "",
        FontFace = F_BOLD,
        TextSize = 12,
        TextColor3 = Theme.Accent,
        TextXAlignment = Enum.TextXAlignment.Right,
        TextEditable = true,
        ClearTextOnFocus = false,
        Visible = false,
        ZIndex = 8,
    })

    -- rail: invisible lane that the bar, fill, halo and knob live in
    local rail = new("Frame", {
        Parent = card,
        Position = UDim2.fromOffset(52, 37),
        Size = UDim2.new(1, -104, 0, 24),
        BackgroundTransparency = 1,
        ZIndex = 5,
    })
    local bar = new("Frame", {
        Parent = rail,
        AnchorPoint = Vector2.new(0, 0.5),
        Position = UDim2.new(0, 0, 0.5, 0),
        Size = UDim2.new(1, 0, 0, 6),
        BackgroundColor3 = Theme.Track,
        BorderSizePixel = 0,
        ZIndex = 6,
    })
    round(bar, 999)

    local fill = new("Frame", {
        Parent = rail,
        AnchorPoint = Vector2.new(0, 0.5),
        Position = UDim2.new(0, 0, 0.5, 0),
        Size = UDim2.new(0, 0, 0, 6),
        BackgroundColor3 = Theme.Accent,
        BorderSizePixel = 0,
        ZIndex = 7,
    })
    round(fill, 999)
    local fillGrad = new("UIGradient", {
        Parent = fill,
        Color = ColorSequence.new(Theme.Accent:Lerp(Color3.new(1, 1, 1), 0.4), Theme.Accent),
    })

    local halo = new("Frame", {
        Parent = rail,
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.new(0, 0, 0.5, 0),
        Size = UDim2.fromOffset(26, 26),
        BackgroundColor3 = Theme.Accent,
        BackgroundTransparency = 0.95,
        BorderSizePixel = 0,
        ZIndex = 8,
    })
    round(halo, 999)
    local haloScale = new("UIScale", { Parent = halo, Scale = 0.72 })

    local knob = new("Frame", {
        Parent = rail,
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.new(0, 0, 0.5, 0),
        Size = UDim2.fromOffset(14, 14),
        BackgroundColor3 = Theme.White,
        BorderSizePixel = 0,
        ZIndex = 9,
    })
    round(knob, 999)
    local knobScale = new("UIScale", { Parent = knob, Scale = 1 })
    local knobStroke = edge(knob, Theme.Accent, 0, 2)

    local hit = new("Frame", {
        Parent = card,
        Position = UDim2.fromOffset(46, 33),
        Size = UDim2.new(1, -92, 0, 32),
        BackgroundTransparency = 1,
        Active = true,
        ZIndex = 10,
    })

    -- minus / plus step buttons on both sides of the track
    local function stepButton(glyph, anchorPoint, position)
        local b = new("TextButton", {
            Parent = card,
            AnchorPoint = anchorPoint,
            Position = position,
            Size = UDim2.fromOffset(26, 26),
            BackgroundColor3 = Theme.Inset,
            BackgroundTransparency = 0,
            BorderSizePixel = 0,
            Text = glyph,
            FontFace = F_BOLD,
            TextSize = 15,
            TextColor3 = Theme.Text,
            AutoButtonColor = false,
            ZIndex = 12,
        })
        round(b, 7)
        edge(b, Theme.Stroke, 0.92, 1)
        return b
    end
    local minusBtn = stepButton("−", Vector2.new(0, 0), UDim2.fromOffset(16, 36))
    local plusBtn = stepButton("+", Vector2.new(1, 0), UDim2.new(1, -16, 0, 36))
    local minusHover, plusHover = false, false
    local stepInc = (step and step > 0) and step or 1
    local refreshStepButtons
    local function nudge(dir)
        local nv = snap(value + dir * stepInc)
        if nv ~= value then
            control:Set(nv)
        end
    end
    minusBtn.Activated:Connect(function()
        nudge(-1)
    end)
    plusBtn.Activated:Connect(function()
        nudge(1)
    end)
    minusBtn.MouseEnter:Connect(function()
        minusHover = true
        refreshStepButtons()
    end)
    minusBtn.MouseLeave:Connect(function()
        minusHover = false
        refreshStepButtons()
    end)
    plusBtn.MouseEnter:Connect(function()
        plusHover = true
        refreshStepButtons()
    end)
    plusBtn.MouseLeave:Connect(function()
        plusHover = false
        refreshStepButtons()
    end)

    local hovered = false
    local dragging = false
    local disp = 0
    local target = 0
    local speed = 14
    local running = false

    local function alphaOf()
        if maxV == minV then
            return 0
        end
        return (value - minV) / (maxV - minV)
    end

    -- grow / shrink the value text box so the text always fits (also while typing)
    local function fitPill(text)
        local ok, size = pcall(function()
            local params = Instance.new("GetTextBoundsParams")
            params.Text = text
            params.Font = F_BOLD
            params.Size = 12
            params.Width = 1000
            return TextService:GetTextBoundsAsync(params)
        end)
        if not ok then
            ok, size = pcall(function()
                return TextService:GetTextSize(text, 12, F_ENUM_BOLD, Vector2.new(1000, 100))
            end)
        end
        local w = ok and math.ceil(size.X) + 16 or 44
        valuePill.Size = UDim2.fromOffset(math.max(w, 32), 20)
    end

    function refreshStepButtons()
        local canMinus = value > minV + 1e-6
        local canPlus = value < maxV - 1e-6
        minusBtn.TextColor3 = canMinus and (minusHover and Theme.Accent or Theme.Text) or Theme.Dim
        plusBtn.TextColor3 = canPlus and (plusHover and Theme.Accent or Theme.Text) or Theme.Dim
        minusBtn.BackgroundColor3 = (canMinus and minusHover) and Theme.CardHover or Theme.Inset
        plusBtn.BackgroundColor3 = (canPlus and plusHover) and Theme.CardHover or Theme.Inset
    end

    local function setLabel()
        local text = format(value)
        valueLabel.Text = text
        fitPill(text)
        refreshStepButtons()
    end

    local function render()
        fill.Size = UDim2.new(disp, 0, 0, 6)
        knob.Position = UDim2.new(disp, 0, 0.5, 0)
        halo.Position = UDim2.new(disp, 0, 0.5, 0)
    end

    local function kick()
        if running then
            return
        end
        running = true
        local conn
        conn = RunService.RenderStepped:Connect(function(dt)
            local diff = target - disp
            if math.abs(diff) < 0.0004 then
                disp = target
                render()
                running = false
                conn:Disconnect()
                return
            end
            disp = disp + diff * (1 - math.exp(-speed * math.min(dt, 0.05)))
            render()
        end)
    end

    local function refreshInteraction(animated)
        local ti = TweenInfo.new(0.2, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
        local knobGoal = dragging and 1.28 or (hovered and 1.14 or 1)
        local haloGoal = dragging and 1.15 or (hovered and 1.0 or 0.72)
        local haloTrans = dragging and 0.72 or (hovered and 0.86 or 0.95)
        if animated then
            TweenService:Create(knobScale, ti, { Scale = knobGoal }):Play()
            TweenService:Create(haloScale, ti, { Scale = haloGoal }):Play()
            TweenService:Create(halo, ti, { BackgroundTransparency = haloTrans }):Play()
        else
            knobScale.Scale = knobGoal
            haloScale.Scale = haloGoal
            halo.BackgroundTransparency = haloTrans
        end
    end

    local function applyFromPosition(px, fire)
        local width = math.max(rail.AbsoluteSize.X, 1)
        local rel = math.clamp((px - rail.AbsolutePosition.X) / width, 0, 1)
        local raw = snap(minV + rel * (maxV - minV))
        if raw ~= value then
            value = raw
            setLabel()
            if fire and type(opts.Callback) == "function" then
                local ok, err = pcall(opts.Callback, value)
                if not ok then
                    warn("[NovaUI] Slider callback error: " .. tostring(err))
                end
            end
        end
        -- the thumb glides (smoothly) to the nearest snapped position
        target = alphaOf()
        kick()
    end

    hit.InputBegan:Connect(function(input)
        if input.UserInputType ~= Enum.UserInputType.MouseButton1 and input.UserInputType ~= Enum.UserInputType.Touch then
            return
        end
        dragging = true
        speed = 26
        refreshInteraction(true)
        applyFromPosition(input.Position.X, true)
        local moveConn, endConn
        moveConn = UserInputService.InputChanged:Connect(function(inp)
            if dragging and (inp.UserInputType == Enum.UserInputType.MouseMovement or inp.UserInputType == Enum.UserInputType.Touch) then
                applyFromPosition(inp.Position.X, true)
            end
        end)
        endConn = UserInputService.InputEnded:Connect(function(inp)
            if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
                dragging = false
                speed = 16
                refreshInteraction(true)
                if moveConn then
                    moveConn:Disconnect()
                end
                if endConn then
                    endConn:Disconnect()
                end
            end
        end)
    end)

    card.MouseEnter:Connect(function()
        hovered = true
        refreshInteraction(true)
    end)
    card.MouseLeave:Connect(function()
        hovered = false
        refreshInteraction(true)
    end)

    -- click the value text to type an exact value ----------------------------
    local editing = false
    local editConn = nil
    local PILL_TI = TweenInfo.new(0.16, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)

    local function paintPill(active, animated)
        -- idle: plain accent text like the reference design; hover / editing shows a faint outline
        local props = {
            BackgroundTransparency = active and 0.88 or 1,
        }
        local strokeProps = {
            Transparency = active and 0.5 or 1,
        }
        if animated then
            TweenService:Create(valuePill, PILL_TI, props):Play()
            TweenService:Create(pillStroke, PILL_TI, strokeProps):Play()
        else
            for k, v in pairs(props) do
                valuePill[k] = v
            end
            for k, v in pairs(strokeProps) do
                pillStroke[k] = v
            end
        end
    end

    local function parseTyped(text)
        if type(text) ~= "string" then
            return nil
        end
        local s = text
        local suffix = opts.Suffix
        if type(suffix) == "string" and #suffix > 0 then
            local escaped = string.gsub(suffix, "([%^%$%(%)%%%.%[%]%*%+%-%?])", "%%%1")
            s = string.gsub(s, escaped, "")
        end
        s = string.gsub(s, "%%", "")
        s = string.gsub(s, ",", "")
        s = string.gsub(s, "%s", "")
        -- accept optional sign, digits and one decimal point only (e.g. -12.5, +80, 37.5)
        if not string.match(s, "^[%+%-]?%d*%.?%d+$") and not string.match(s, "^[%+%-]?%d+%.?$") then
            return nil
        end
        local n = tonumber(s)
        if not n or n ~= n then
            return nil
        end
        return snap(n)
    end

    local function exitEdit()
        if not editing then
            return
        end
        editing = false
        if editConn then
            editConn:Disconnect()
            editConn = nil
        end
        valueInput:ReleaseFocus()
        valueInput.Visible = false
        valueLabel.Visible = true
        paintPill(false, true)
    end

    local function commitEdit(apply)
        if not editing then
            return
        end
        local typed = valueInput.Text
        if apply and typed ~= fmtNum(value, decimals) then
            local parsed = parseTyped(typed)
            if parsed then
                control:Set(parsed)
            end
        end
        exitEdit()
    end

    local function enterEdit()
        if editing then
            -- editor already open: retry grabbing focus (the game window may have
            -- been unfocused on the first click, in which case CaptureFocus was ignored)
            pcall(function()
                valueInput:CaptureFocus()
            end)
            return
        end
        editing = true
        valueLabel.Visible = false
        valueInput.Visible = true
        valueInput.Text = fmtNum(value, decimals)
        fitPill(valueInput.Text)
        paintPill(true, true)
        valuePop.Scale = 1.12
        TweenService:Create(valuePop, TweenInfo.new(0.24, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
        editConn = UserInputService.InputBegan:Connect(function(input, processed)
            if editing and input.KeyCode == Enum.KeyCode.Escape then
                -- cancel: throw away what was typed
                commitEdit(false)
            end
        end)
        -- wait a frame before grabbing focus: capturing inside Activated (mouse-up)
        -- makes Roblox immediately drop focus again, which closed the editor at once
        task.spawn(function()
            task.wait()
            if editing then
                valueInput:CaptureFocus()
                valueInput.SelectionStart = 1
                valueInput.CursorPosition = -1
            end
        end)
    end

    valuePill.Activated:Connect(function()
        enterEdit()
    end)
    valueInput:GetPropertyChangedSignal("Text"):Connect(function()
        if editing then
            fitPill(valueInput.Text ~= "" and valueInput.Text or fmtNum(value, decimals))
        end
    end)
    valueInput.FocusLost:Connect(function(enterPressed)
        if not editing then
            return
        end
        commitEdit(true)
    end)
    valuePill.MouseEnter:Connect(function()
        if not editing then
            paintPill(true, true)
        end
    end)
    valuePill.MouseLeave:Connect(function()
        if not editing then
            paintPill(false, true)
        end
    end)

    function control:Set(v, silent)
        v = snap(tonumber(v) or minV)
        if v == value then
            return
        end
        value = v
        setLabel()
        target = alphaOf()
        kick()
        valuePop.Scale = 1.14
        TweenService:Create(valuePop, TweenInfo.new(0.24, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
        if not silent then
            window:QueueSave()
            if type(opts.Callback) == "function" then
                local ok, err = pcall(opts.Callback, value)
                if not ok then
                    warn("[NovaUI] Slider callback error: " .. tostring(err))
                end
            end
        end
    end
    function control:Get()
        return value
    end
    function control:Reset()
        control:Set(DEFAULT)
    end
    -- open the number editor programmatically (same as clicking the value pill)
    function control:Edit()
        enterEdit()
    end
    window:RegisterControl(control, "slider", controlKey(tab, self.Title, opts, "Slider"), DEFAULT)

    window:AddBinding(function(accent)
        fill.BackgroundColor3 = accent
        fillGrad.Color = ColorSequence.new(accent:Lerp(Color3.new(1, 1, 1), 0.4), accent)
        knobStroke.Color = accent
        halo.BackgroundColor3 = accent
        valueLabel.TextColor3 = accent
        valueInput.TextColor3 = accent
        valuePill.BackgroundColor3 = accent
        pillStroke.Color = accent
    end)
    disp = alphaOf()
    target = disp
    render()
    setLabel()
    refreshInteraction(false)
    paintPill(false, false)
    return control
end

function Section:AddDropdown(opts)
    opts = opts or {}
    local tab, window = self.Tab, self.Window
    local items = opts.Items or {}
    local searchable = opts.Searchable == true or opts.Search == true
    local multi = opts.Multi == true or opts.Multiple == true
    local CARD_H = 42
    local ITEM_H = 30
    local LIST_PAD = 4
    local SEARCH_H = searchable and 40 or 0
    local MAX_LIST = 200

    local selected, defaultSelected
    if multi then
        selected = {}
        if type(opts.Default) == "table" then
            for _, v in ipairs(opts.Default) do
                selected[v] = true
            end
        elseif opts.Default ~= nil then
            selected[opts.Default] = true
        end
        defaultSelected = {}
        for k in pairs(selected) do
            defaultSelected[k] = true
        end
    else
        selected = opts.Default
        defaultSelected = opts.Default
    end
    local open = false
    local filterText = ""

    local function isSelected(value)
        if multi then
            return selected[value] == true
        end
        return value == selected
    end

    local function selectedList()
        local list = {}
        if multi then
            for _, value in ipairs(items) do
                if selected[value] then
                    list[#list + 1] = value
                end
            end
        elseif selected ~= nil then
            list[1] = selected
        end
        return list
    end

    local function displayText()
        if multi then
            local list = selectedList()
            local count = #list
            if count == 0 then
                return opts.Placeholder or "Select...", false
            end
            if count <= 2 then
                local names = {}
                for i, v in ipairs(list) do
                    names[i] = tostring(v)
                end
                return table.concat(names, ", "), true
            end
            return tostring(list[1]) .. " +" .. tostring(count - 1), true
        end
        if selected ~= nil then
            return tostring(selected), true
        end
        return opts.Placeholder or "Select...", false
    end

    local wrapper = new("Frame", {
        Parent = tab.Page,
        Size = UDim2.new(1, 0, 0, CARD_H),
        BackgroundTransparency = 1,
        LayoutOrder = nextOrder(tab),
        ZIndex = 5,
    })

    local card = new("TextButton", {
        Parent = wrapper,
        Size = UDim2.new(1, 0, 0, CARD_H),
        BackgroundColor3 = Theme.Card,
        BorderSizePixel = 0,
        Text = "",
        AutoButtonColor = false,
        ZIndex = 6,
    })
    round(card, 10)
    edge(card, Theme.Stroke, 0.95, 1)
    attachTip(window, card, opts)
    local dropIcon = iconFromOpts(opts)
    local dropNameX = 14
    if dropIcon then
        makeIcon(card, dropIcon, 16, Theme.Muted, UDim2.fromOffset(14, 13), 7)
        dropNameX = 38
    end
    new("TextLabel", {
        Parent = card,
        Position = UDim2.fromOffset(dropNameX, 0),
        Size = UDim2.new(0.5, -dropNameX, 1, 0),
        BackgroundTransparency = 1,
        Text = opts.Name or "Dropdown",
        FontFace = F_MEDIUM,
        TextSize = 13,
        TextColor3 = Theme.Text,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd,
        ZIndex = 7,
    })
    local valueLabel = new("TextLabel", {
        Parent = card,
        AnchorPoint = Vector2.new(1, 0.5),
        Position = UDim2.new(1, -34, 0.5, 0),
        Size = UDim2.new(0.5, -44, 1, 0),
        BackgroundTransparency = 1,
        Text = "",
        FontFace = F_MEDIUM,
        TextSize = 12,
        TextColor3 = Theme.Muted,
        TextXAlignment = Enum.TextXAlignment.Right,
        TextTruncate = Enum.TextTruncate.AtEnd,
        ZIndex = 7,
    })
    local chevron = new("TextLabel", {
        Parent = card,
        AnchorPoint = Vector2.new(1, 0.5),
        Position = UDim2.new(1, -12, 0.5, 0),
        Size = UDim2.fromOffset(16, 16),
        BackgroundTransparency = 1,
        Text = "▼",
        FontFace = F_BOLD,
        TextSize = 8,
        TextColor3 = Theme.Muted,
        ZIndex = 7,
    })

    local function calcListH(count)
        if count <= 0 then
            return SEARCH_H + 34 + LIST_PAD * 2
        end
        return math.min(count * ITEM_H + LIST_PAD * 2, MAX_LIST) + SEARCH_H
    end
    local listH = calcListH(#items)

    local list = new("Frame", {
        Parent = wrapper,
        Position = UDim2.fromOffset(0, CARD_H + 5),
        Size = UDim2.new(1, 0, 0, listH),
        BackgroundColor3 = Theme.Inset,
        BorderSizePixel = 0,
        Visible = false,
        ClipsDescendants = true,
        ZIndex = 6,
    })
    round(list, 10)
    edge(list, Theme.Stroke, 0.94, 1)
    local listScroll = new("ScrollingFrame", {
        Parent = list,
        Position = UDim2.fromOffset(4, SEARCH_H + 4),
        Size = UDim2.new(1, -8, 1, -(SEARCH_H + 8)),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        CanvasSize = UDim2.new(0, 0, 0, 0),
        AutomaticCanvasSize = Enum.AutomaticSize.Y,
        ScrollBarThickness = 2,
        ScrollBarImageColor3 = Theme.Muted,
        ScrollBarImageTransparency = 0.8,
        ScrollingDirection = Enum.ScrollingDirection.Y,
        ElasticBehavior = Enum.ElasticBehavior.Never,
        ZIndex = 7,
    })
    new("UIListLayout", {
        Parent = listScroll,
        Padding = UDim.new(0, 2),
        SortOrder = Enum.SortOrder.LayoutOrder,
        FillDirection = Enum.FillDirection.Vertical,
    })
    local emptyLabel = new("TextLabel", {
        Parent = listScroll,
        Size = UDim2.new(1, 0, 0, 26),
        LayoutOrder = 9999,
        BackgroundTransparency = 1,
        Text = opts.NoResultsText or "No results",
        FontFace = F_MEDIUM,
        TextSize = 11,
        TextColor3 = Theme.Dim,
        Visible = false,
        ZIndex = 8,
    })

    local control = {}
    local optionButtons = {}

    local function refreshLabel()
        local text, active = displayText()
        valueLabel.Text = text
        valueLabel.TextColor3 = active and Theme.Text or Theme.Dim
    end

    local function refreshOptions()
        for _, ob in ipairs(optionButtons) do
            local isSel = isSelected(ob.Value)
            if multi then
                ob.Check.Visible = isSel
            end
            ob.Button.BackgroundTransparency = isSel and 0 or 1
            ob.Button.BackgroundColor3 = Theme.Card
            ob.Label.TextColor3 = isSel and Theme.Accent or Theme.Text
            ob.Label.FontFace = isSel and F_BOLD or F_MEDIUM
        end
    end

    for i, value in ipairs(items) do
        local ob = { Value = value }
        local itemBtn = new("TextButton", {
            Parent = listScroll,
            Size = UDim2.new(1, -2, 0, ITEM_H),
            LayoutOrder = i,
            BackgroundColor3 = Theme.Card,
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            Text = "",
            AutoButtonColor = false,
            ZIndex = 8,
        })
        round(itemBtn, 7)
        local itemLabel = new("TextLabel", {
            Parent = itemBtn,
            Position = UDim2.fromOffset(10, 0),
            Size = UDim2.new(1, multi and -32 or -20, 1, 0),
            BackgroundTransparency = 1,
            Text = tostring(value),
            FontFace = F_MEDIUM,
            TextSize = 12,
            TextColor3 = Theme.Text,
            TextXAlignment = Enum.TextXAlignment.Left,
            TextTruncate = Enum.TextTruncate.AtEnd,
            ZIndex = 9,
        })
        ob.Button = itemBtn
        ob.Label = itemLabel
        if multi then
            ob.Check = new("TextLabel", {
                Parent = itemBtn,
                AnchorPoint = Vector2.new(1, 0.5),
                Position = UDim2.new(1, -10, 0.5, 0),
                Size = UDim2.fromOffset(16, 16),
                BackgroundTransparency = 1,
                Text = "✓",
                FontFace = F_BOLD,
                TextSize = 11,
                TextColor3 = Theme.Accent,
                Visible = false,
                ZIndex = 9,
            })
        end
        optionButtons[i] = ob
        itemBtn.MouseEnter:Connect(function()
            if not isSelected(ob.Value) then
                TweenService:Create(itemBtn, TWEEN_FAST, { BackgroundTransparency = 0, BackgroundColor3 = Theme.CardHover }):Play()
            end
        end)
        itemBtn.MouseLeave:Connect(function()
            if not isSelected(ob.Value) then
                TweenService:Create(itemBtn, TWEEN_FAST, { BackgroundTransparency = 1 }):Play()
            end
        end)
        itemBtn.Activated:Connect(function()
            if multi then
                if selected[ob.Value] then
                    selected[ob.Value] = nil
                else
                    selected[ob.Value] = true
                end
                refreshLabel()
                refreshOptions()
                window:QueueSave()
                if type(opts.Callback) == "function" then
                    local ok, err = pcall(opts.Callback, selectedList())
                    if not ok then
                        warn("[NovaUI] Dropdown callback error: " .. tostring(err))
                    end
                end
            else
                control:Set(ob.Value)
                control:Close()
            end
        end)
    end

    local refreshFilter
    local searchBox
    if searchable then
        local searchWrap = new("Frame", {
            Parent = list,
            Position = UDim2.fromOffset(6, 6),
            Size = UDim2.new(1, -12, 0, 28),
            BackgroundColor3 = Theme.Card,
            BorderSizePixel = 0,
            ZIndex = 8,
        })
        round(searchWrap, 7)
        local searchStroke = edge(searchWrap, Theme.Stroke, 0.93, 1)
        searchBox = new("TextBox", {
            Parent = searchWrap,
            Position = UDim2.fromOffset(9, 0),
            Size = UDim2.new(1, -18, 1, 0),
            BackgroundTransparency = 1,
            Text = "",
            PlaceholderText = opts.SearchPlaceholder or "Search...",
            PlaceholderColor3 = Theme.Dim,
            FontFace = F_REGULAR,
            TextSize = 11,
            TextColor3 = Theme.Text,
            TextXAlignment = Enum.TextXAlignment.Left,
            ClearTextOnFocus = false,
            ZIndex = 9,
        })
        searchBox.Focused:Connect(function()
            TweenService:Create(searchStroke, TWEEN_FAST, { Color = Theme.Accent, Transparency = 0.3 }):Play()
        end)
        searchBox.FocusLost:Connect(function()
            TweenService:Create(searchStroke, TWEEN_FAST, { Color = Theme.Stroke, Transparency = 0.93 }):Play()
        end)
    end

    function refreshFilter()
        local shown = 0
        for _, ob in ipairs(optionButtons) do
            local match = filterText == "" or string.find(string.lower(tostring(ob.Value)), filterText, 1, true) ~= nil
            ob.Button.Visible = match
            if match then
                shown = shown + 1
            end
        end
        emptyLabel.Visible = shown == 0
        listH = calcListH(shown)
        list.Size = UDim2.new(1, 0, 0, listH)
        if open then
            wrapper.Size = UDim2.new(1, 0, 0, CARD_H + 5 + listH)
        end
    end

    if searchable and searchBox then
        searchBox:GetPropertyChangedSignal("Text"):Connect(function()
            filterText = string.lower(searchBox.Text)
            refreshFilter()
        end)
    end

    local function setOpen(v)
        v = v == true
        if v and searchable and searchBox then
            searchBox.Text = ""
            filterText = ""
            refreshFilter()
        end
        open = v
        list.Visible = open
        chevron.Text = open and "▲" or "▼"
        wrapper.Size = UDim2.new(1, 0, 0, open and (CARD_H + 5 + listH) or CARD_H)
        TweenService:Create(card, TWEEN_FAST, { BackgroundColor3 = open and Theme.CardHover or Theme.Card }):Play()
    end

    function control:Open()
        setOpen(true)
    end
    function control:Close()
        setOpen(false)
    end
    function control:Set(value, silent)
        if multi then
            local newSet = {}
            if type(value) == "table" then
                if #value > 0 then
                    for _, v in ipairs(value) do
                        newSet[v] = true
                    end
                else
                    for k, v in pairs(value) do
                        if v then
                            newSet[k] = true
                        end
                    end
                end
            elseif value ~= nil then
                newSet[value] = true
            end
            local changed = false
            for _, item in ipairs(items) do
                if (selected[item] == true) ~= (newSet[item] == true) then
                    changed = true
                    break
                end
            end
            selected = newSet
            refreshLabel()
            refreshOptions()
            if changed and not silent then
                window:QueueSave()
                if type(opts.Callback) == "function" then
                    local ok, err = pcall(opts.Callback, selectedList())
                    if not ok then
                        warn("[NovaUI] Dropdown callback error: " .. tostring(err))
                    end
                end
            end
        else
            local changed = value ~= selected
            selected = value
            refreshLabel()
            refreshOptions()
            if changed and not silent then
                window:QueueSave()
                if type(opts.Callback) == "function" then
                    local ok, err = pcall(opts.Callback, selected)
                    if not ok then
                        warn("[NovaUI] Dropdown callback error: " .. tostring(err))
                    end
                end
            end
        end
    end
    function control:Get()
        if multi then
            return selectedList()
        end
        return selected
    end
    function control:Reset()
        if multi then
            local def = {}
            if type(defaultSelected) == "table" then
                for k in pairs(defaultSelected) do
                    def[k] = true
                end
            end
            control:Set(def)
        else
            control:Set(defaultSelected)
        end
    end

    card.MouseEnter:Connect(function()
        if not open then
            TweenService:Create(card, TWEEN_FAST, { BackgroundColor3 = Theme.CardHover }):Play()
        end
    end)
    card.MouseLeave:Connect(function()
        if not open then
            TweenService:Create(card, TWEEN_FAST, { BackgroundColor3 = Theme.Card }):Play()
        end
    end)
    card.Activated:Connect(function()
        setOpen(not open)
    end)
    window:AddBinding(function()
        refreshOptions()
    end)
    refreshLabel()
    refreshOptions()
    window:RegisterControl(control, multi and "multi" or "dropdown", controlKey(tab, self.Title, opts, "Dropdown"), defaultSelected)
    control.Instance = card
    return control
end

function Section:AddInput(opts)
    opts = opts or {}
    local tab, window = self.Tab, self.Window
    local isPassword = opts.Password == true
    local card = makeCard(tab, 42, false)
    hoverCard(card)
    attachTip(window, card, opts)
    cardLabel(card, opts.Name or "Input", opts)
    local cardStroke = card:FindFirstChildOfClass("UIStroke")
    local PLACEHOLDER = opts.Placeholder or (isPassword and "Password..." or "Type here...")
    local box = new("TextBox", {
        Parent = card,
        AnchorPoint = Vector2.new(1, 0.5),
        Position = UDim2.new(1, isPassword and -52 or -14, 0.5, 0),
        Size = UDim2.new(0, isPassword and 146 or 180, 1, -8),
        BackgroundTransparency = 1,
        Text = tostring(opts.Default or ""),
        PlaceholderText = PLACEHOLDER,
        PlaceholderColor3 = Theme.Dim,
        FontFace = F_MEDIUM,
        TextSize = 12,
        TextColor3 = Theme.Text,
        TextTransparency = isPassword and 1 or 0,
        TextXAlignment = Enum.TextXAlignment.Right,
        ClearTextOnFocus = false,
        ZIndex = 7,
    })
    local maskLabel, revealBtn, revealed = nil, nil, false
    local function maskText(text)
        if not maskLabel then
            return
        end
        if text == "" then
            maskLabel.Text = PLACEHOLDER
            maskLabel.TextColor3 = Theme.Dim
        else
            local n = #text
            local ok, len = pcall(function()
                return utf8.len(text)
            end)
            if ok and len then
                n = len
            end
            maskLabel.Text = string.rep("•", n)
            maskLabel.TextColor3 = Theme.Text
        end
    end
    if isPassword then
        maskLabel = new("TextLabel", {
            Parent = card,
            AnchorPoint = Vector2.new(1, 0.5),
            Position = UDim2.new(1, -52, 0.5, 0),
            Size = UDim2.new(0, 146, 1, -8),
            BackgroundTransparency = 1,
            Text = PLACEHOLDER,
            FontFace = F_MEDIUM,
            TextSize = 12,
            TextColor3 = Theme.Dim,
            TextXAlignment = Enum.TextXAlignment.Right,
            TextTruncate = Enum.TextTruncate.AtEnd,
            Active = false,
            ZIndex = 8,
        })
        revealBtn = new("TextButton", {
            Parent = card,
            AnchorPoint = Vector2.new(1, 0.5),
            Position = UDim2.new(1, -12, 0.5, 0),
            Size = UDim2.fromOffset(34, 24),
            BackgroundColor3 = Theme.Inset,
            BorderSizePixel = 0,
            Text = "Show",
            FontFace = F_BOLD,
            TextSize = 10,
            TextColor3 = Theme.Muted,
            AutoButtonColor = false,
            ZIndex = 9,
        })
        round(revealBtn, 7)
        local revealStroke = edge(revealBtn, Theme.Stroke, 0.93, 1)
        revealBtn.Activated:Connect(function()
            revealed = not revealed
            if revealed then
                box.TextTransparency = 0
                maskLabel.Visible = false
                revealBtn.Text = "Hide"
                revealBtn.TextColor3 = Theme.Accent
                TweenService:Create(revealStroke, TWEEN_FAST, { Color = Theme.Accent, Transparency = 0.4 }):Play()
            else
                box.TextTransparency = 1
                maskLabel.Visible = true
                revealBtn.Text = "Show"
                revealBtn.TextColor3 = Theme.Muted
                TweenService:Create(revealStroke, TWEEN_FAST, { Color = Theme.Stroke, Transparency = 0.93 }):Play()
            end
            maskText(box.Text)
        end)
        maskText(box.Text)
    end
    local suppress = false
    box.Focused:Connect(function()
        if cardStroke then
            TweenService:Create(cardStroke, TWEEN_FAST, { Color = Theme.Accent, Transparency = 0.25 }):Play()
        end
    end)
    box.FocusLost:Connect(function()
        if cardStroke then
            TweenService:Create(cardStroke, TWEEN_FAST, { Color = Theme.Stroke, Transparency = 0.95 }):Play()
        end
    end)
    box:GetPropertyChangedSignal("Text"):Connect(function()
        if suppress then
            return
        end
        if isPassword then
            maskText(box.Text)
        else
            window:QueueSave()
        end
        if type(opts.Callback) == "function" then
            local ok, err = pcall(opts.Callback, box.Text)
            if not ok then
                warn("[NovaUI] Input callback error: " .. tostring(err))
            end
        end
    end)
    local DEFAULT = tostring(opts.Default or "")
    local control = { Instance = box }
    function control:Get()
        return box.Text
    end
    function control:Set(text)
        suppress = true
        box.Text = tostring(text or "")
        suppress = false
        if isPassword then
            maskText(box.Text)
        end
    end
    function control:Reset()
        suppress = true
        box.Text = DEFAULT
        suppress = false
        if isPassword then
            maskText(box.Text)
        end
    end
    if not isPassword then
        window:RegisterControl(control, "input", controlKey(tab, self.Title, opts, "Input"), DEFAULT)
    end
    return control
end

function Section:AddKeybind(opts)
    opts = opts or {}
    local tab, window = self.Tab, self.Window
    local card = makeCard(tab, 42, true)
    hoverCard(card)
    attachTip(window, card, opts)
    cardLabel(card, opts.Name or "Keybind", opts)
    local pill = new("Frame", {
        Parent = card,
        AnchorPoint = Vector2.new(1, 0.5),
        Position = UDim2.new(1, -12, 0.5, 0),
        Size = UDim2.fromOffset(100, 26),
        BackgroundColor3 = Theme.Inset,
        BorderSizePixel = 0,
        ZIndex = 7,
    })
    round(pill, 7)
    edge(pill, Theme.Stroke, 0.93, 1)
    local keyLabel = new("TextLabel", {
        Parent = pill,
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        Text = "",
        FontFace = F_BOLD,
        TextSize = 11,
        TextColor3 = Theme.Text,
        TextTruncate = Enum.TextTruncate.AtEnd,
        ZIndex = 8,
    })
    local DEFAULT = opts.Default or Enum.KeyCode.RightShift
    local key = DEFAULT
    local listening = false
    local conn
    local control = {}

    local function display()
        if listening then
            keyLabel.Text = "Press a key..."
            keyLabel.TextColor3 = Theme.Accent
        else
            keyLabel.Text = key and key.Name or "None"
            keyLabel.TextColor3 = Theme.Text
        end
    end

    local function stopListening()
        if not listening then
            return
        end
        listening = false
        NovaUI._capturing = false
        if conn then
            conn:Disconnect()
            conn = nil
        end
        display()
    end

    local function startListening()
        if listening then
            return
        end
        listening = true
        NovaUI._capturing = true
        display()
        conn = UserInputService.InputBegan:Connect(function(input, gpe)
            if input.UserInputType ~= Enum.UserInputType.Keyboard then
                return
            end
            if gpe then
                return
            end
            if input.KeyCode == Enum.KeyCode.Escape then
                stopListening()
                return
            end
            key = input.KeyCode
            stopListening()
            window:QueueSave()
            if type(opts.Callback) == "function" then
                local ok, err = pcall(opts.Callback, key)
                if not ok then
                    warn("[NovaUI] Keybind callback error: " .. tostring(err))
                end
            end
        end)
        window.Conns[#window.Conns + 1] = conn
    end

    card.Activated:Connect(function()
        if listening then
            stopListening()
        else
            startListening()
        end
    end)

    function control:Set(newKey, silent)
        key = newKey
        stopListening()
        display()
        if not silent then
            window:QueueSave()
            if type(opts.Callback) == "function" then
                local ok, err = pcall(opts.Callback, key)
                if not ok then
                    warn("[NovaUI] Keybind callback error: " .. tostring(err))
                end
            end
        end
    end
    function control:Get()
        return key
    end
    function control:StopListening()
        stopListening()
    end
    function control:Reset()
        control:Set(DEFAULT)
    end
    window:RegisterControl(control, "keybind", controlKey(tab, self.Title, opts, "Keybind"), DEFAULT)

    control.Instance = card
    display()
    return control
end

function Section:AddParagraph(opts)
    if type(opts) == "string" then
        opts = { Text = opts }
    end
    opts = opts or {}
    local tab = self.Tab
    if opts.Title then
        new("TextLabel", {
            Parent = tab.Page,
            LayoutOrder = nextOrder(tab),
            Size = UDim2.new(1, -4, 0, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundTransparency = 1,
            Text = tostring(opts.Title),
            FontFace = F_BOLD,
            TextSize = 13,
            TextColor3 = Theme.Text,
            TextWrapped = true,
            TextXAlignment = Enum.TextXAlignment.Left,
            TextYAlignment = Enum.TextYAlignment.Top,
            ZIndex = 5,
        })
    end
    return new("TextLabel", {
        Parent = tab.Page,
        LayoutOrder = nextOrder(tab),
        Size = UDim2.new(1, -4, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundTransparency = 1,
        Text = tostring(opts.Text or ""),
        FontFace = F_REGULAR,
        TextSize = 12,
        TextColor3 = Theme.Muted,
        TextWrapped = true,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextYAlignment = Enum.TextYAlignment.Top,
        ZIndex = 5,
    })
end

function Section:AddDivider()
    local tab = self.Tab
    return new("Frame", {
        Parent = tab.Page,
        Size = UDim2.new(1, 0, 0, 1),
        BackgroundColor3 = Theme.Line,
        BorderSizePixel = 0,
        LayoutOrder = nextOrder(tab),
        ZIndex = 5,
    })
end

function Section:AddColorPicker(opts)
    opts = opts or {}
    local tab, window = self.Tab, self.Window
    local colors = opts.Colors or {
        Color3.fromRGB(124, 92, 255),
        Color3.fromRGB(76, 141, 255),
        Color3.fromRGB(34, 211, 238),
        Color3.fromRGB(52, 211, 153),
        Color3.fromRGB(251, 146, 60),
        Color3.fromRGB(244, 114, 182),
    }
    local DEFAULT = opts.Default or colors[1]
    local selected = DEFAULT
    local card = makeCard(tab, 46, false)
    attachTip(window, card, opts)
    cardLabel(card, opts.Name or "Accent Color", opts)
    local row = new("Frame", {
        Parent = card,
        AnchorPoint = Vector2.new(1, 0.5),
        Position = UDim2.new(1, -12, 0.5, 0),
        Size = UDim2.fromOffset(#colors * 26, 26),
        BackgroundTransparency = 1,
        ZIndex = 7,
    })
    local swatches = {}
    local control = {}
    local function refresh()
        for _, sw in ipairs(swatches) do
            sw.Ring.Transparency = (sw.Color == selected) and 0.05 or 1
        end
    end
    for i, color in ipairs(colors) do
        local outer = new("Frame", {
            Parent = row,
            Position = UDim2.fromOffset((i - 1) * 26, 2),
            Size = UDim2.fromOffset(22, 22),
            BackgroundTransparency = 1,
            ZIndex = 8,
        })
        round(outer, 999)
        local ring = edge(outer, Theme.Text, 1, 1.5)
        local dotBtn = new("TextButton", {
            Parent = outer,
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.fromScale(0.5, 0.5),
            Size = UDim2.fromOffset(16, 16),
            BackgroundColor3 = color,
            BorderSizePixel = 0,
            Text = "",
            AutoButtonColor = false,
            ZIndex = 9,
        })
        round(dotBtn, 999)
        swatches[i] = { Color = color, Ring = ring, Dot = dotBtn }
        dotBtn.Activated:Connect(function()
            control:Set(color)
        end)
    end
    function control:Set(color, silent)
        local changed = color ~= selected
        selected = color
        refresh()
        if changed and not silent then
            window:QueueSave()
            if type(opts.Callback) == "function" then
                local ok, err = pcall(opts.Callback, selected)
                if not ok then
                    warn("[NovaUI] ColorPicker callback error: " .. tostring(err))
                end
            end
        end
    end
    function control:Get()
        return selected
    end
    function control:Reset()
        control:Set(DEFAULT)
    end
    window:RegisterControl(control, "color", controlKey(tab, self.Title, opts, "ColorPicker"), DEFAULT)
    control.Instance = card
    refresh()
    return control
end

function Section:AddProgressBar(opts)
    opts = opts or {}
    local tab, window = self.Tab, self.Window
    local minV = opts.Min or 0
    local maxV = opts.Max or 100
    local suffix = opts.Suffix
    if suffix == nil then
        suffix = "%"
    end
    local function clampV(v)
        return math.clamp(tonumber(v) or minV, minV, maxV)
    end
    local function format(v)
        if type(opts.Format) == "function" then
            return tostring(opts.Format(v))
        end
        return fmtNum(v, opts.Decimals) .. tostring(suffix or "")
    end
    local function alphaOf(v)
        if maxV == minV then
            return 0
        end
        return (v - minV) / (maxV - minV)
    end

    local value = clampV(opts.Default or opts.Value or minV)
    local card = makeCard(tab, 62, false)
    attachTip(window, card, opts)
    local progIcon = iconFromOpts(opts)
    local progNameX = 14
    if progIcon then
        makeIcon(card, progIcon, 14, Theme.Muted, UDim2.fromOffset(14, 12), 6)
        progNameX = 36
    end
    new("TextLabel", {
        Parent = card,
        Position = UDim2.fromOffset(progNameX, 11),
        Size = UDim2.new(0.55, -progNameX, 0, 16),
        BackgroundTransparency = 1,
        Text = opts.Name or "Progress",
        FontFace = F_MEDIUM,
        TextSize = 13,
        TextColor3 = Theme.Text,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd,
        ZIndex = 6,
    })
    local valueLabel = new("TextLabel", {
        Parent = card,
        AnchorPoint = Vector2.new(1, 0),
        Position = UDim2.new(1, -14, 0, 10),
        Size = UDim2.fromOffset(100, 16),
        BackgroundTransparency = 1,
        Text = format(value),
        FontFace = F_BOLD,
        TextSize = 11,
        TextColor3 = Theme.Accent,
        TextXAlignment = Enum.TextXAlignment.Right,
        ZIndex = 6,
    })
    local bar = new("Frame", {
        Parent = card,
        Position = UDim2.fromOffset(16, 38),
        Size = UDim2.new(1, -32, 0, 8),
        BackgroundColor3 = Theme.Track,
        BorderSizePixel = 0,
        ZIndex = 6,
    })
    round(bar, 999)
    local fill = new("Frame", {
        Parent = bar,
        Size = UDim2.new(alphaOf(value), 0, 1, 0),
        BackgroundColor3 = Theme.Accent,
        BorderSizePixel = 0,
        ZIndex = 7,
    })
    round(fill, 999)
    local fillGrad = new("UIGradient", {
        Parent = fill,
        Color = ColorSequence.new(Theme.Accent:Lerp(Color3.new(1, 1, 1), 0.4), Theme.Accent),
    })
    local FILL_TI = TweenInfo.new(0.36, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
    local control = { Instance = card }
    function control:Set(v, animated)
        value = clampV(v)
        valueLabel.Text = format(value)
        local alpha = alphaOf(value)
        if animated == false then
            fill.Size = UDim2.new(alpha, 0, 1, 0)
        else
            TweenService:Create(fill, FILL_TI, { Size = UDim2.new(alpha, 0, 1, 0) }):Play()
        end
    end
    function control:Get()
        return value
    end
    window:AddBinding(function(accent)
        fill.BackgroundColor3 = accent
        fillGrad.Color = ColorSequence.new(accent:Lerp(Color3.new(1, 1, 1), 0.4), accent)
        valueLabel.TextColor3 = accent
    end)
    return control
end

function Section:AddSegmented(opts)
    opts = opts or {}
    local tab, window = self.Tab, self.Window
    local items = opts.Items or {}
    local n = math.max(#items, 1)
    local card = makeCard(tab, 44, false)
    hoverCard(card)
    attachTip(window, card, opts)
    local segIcon = iconFromOpts(opts)
    local segNameX = 14
    if segIcon then
        makeIcon(card, segIcon, 16, Theme.Muted, UDim2.fromOffset(14, 14), 6)
        segNameX = 38
    end
    new("TextLabel", {
        Parent = card,
        Position = UDim2.fromOffset(segNameX, 0),
        Size = UDim2.new(0.4, -segNameX, 1, 0),
        BackgroundTransparency = 1,
        Text = opts.Name or "Option",
        FontFace = F_MEDIUM,
        TextSize = 13,
        TextColor3 = Theme.Text,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd,
        ZIndex = 6,
    })
    local segW = opts.Width or math.clamp(n * 52 + 8, 112, 220)
    local wrap = new("Frame", {
        Parent = card,
        AnchorPoint = Vector2.new(1, 0.5),
        Position = UDim2.new(1, -12, 0.5, 0),
        Size = UDim2.fromOffset(segW, 28),
        BackgroundColor3 = Theme.Inset,
        BorderSizePixel = 0,
        ZIndex = 6,
    })
    round(wrap, 8)
    edge(wrap, Theme.Stroke, 0.93, 1)
    local highlight = new("Frame", {
        Parent = wrap,
        Position = UDim2.new(0, 2, 0, 2),
        Size = UDim2.new(1 / n, -4, 1, -4),
        BackgroundColor3 = Theme.Accent,
        BorderSizePixel = 0,
        ZIndex = 7,
    })
    round(highlight, 6)
    local defaultIndex = 1
    for i, item in ipairs(items) do
        if item == opts.Default then
            defaultIndex = i
            break
        end
    end
    local index = defaultIndex
    local buttons = {}
    for i, item in ipairs(items) do
        buttons[i] = new("TextButton", {
            Parent = wrap,
            Position = UDim2.new((i - 1) / n, 0, 0, 0),
            Size = UDim2.new(1 / n, 0, 1, 0),
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            Text = tostring(item),
            FontFace = F_MEDIUM,
            TextSize = 11,
            TextColor3 = Theme.Muted,
            AutoButtonColor = false,
            ZIndex = 8,
        })
    end

    local function refresh(animated)
        local pos = UDim2.new((index - 1) / n, 2, 0, 2)
        if animated then
            local ti = TweenInfo.new(0.24, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
            TweenService:Create(highlight, ti, { Position = pos }):Play()
            for i, b in ipairs(buttons) do
                TweenService:Create(b, TWEEN_FAST, { TextColor3 = (i == index) and Theme.OnAccent or Theme.Muted }):Play()
            end
        else
            highlight.Position = pos
            for i, b in ipairs(buttons) do
                b.TextColor3 = (i == index) and Theme.OnAccent or Theme.Muted
            end
        end
    end

    local control = { Instance = card }
    function control:Set(value, silent)
        local found = nil
        for i, item in ipairs(items) do
            if item == value then
                found = i
                break
            end
        end
        if not found then
            return
        end
        local changed = found ~= index
        index = found
        refresh(true)
        if changed and not silent then
            window:QueueSave()
            if type(opts.Callback) == "function" then
                local ok, err = pcall(opts.Callback, items[index])
                if not ok then
                    warn("[NovaUI] Segmented callback error: " .. tostring(err))
                end
            end
        end
    end
    function control:Get()
        return items[index]
    end
    function control:Reset()
        control:Set(items[defaultIndex])
    end
    for i, b in ipairs(buttons) do
        b.MouseEnter:Connect(function()
            if i ~= index then
                TweenService:Create(b, TWEEN_FAST, { TextColor3 = Theme.Text }):Play()
            end
        end)
        b.MouseLeave:Connect(function()
            if i ~= index then
                TweenService:Create(b, TWEEN_FAST, { TextColor3 = Theme.Muted }):Play()
            end
        end)
        b.Activated:Connect(function()
            control:Set(items[i])
        end)
    end
    window:AddBinding(function(accent)
        highlight.BackgroundColor3 = accent
    end)
    window:RegisterControl(control, "segmented", controlKey(tab, self.Title, opts, "Segmented"), items[defaultIndex])
    refresh(false)
    return control
end

--==================================================================
--  Base64 helper (used for the embedded Lucide PNG icons)
--==================================================================
local function decodeBase64(data)
    local ok, decoded = pcall(function()
        if type(base64_decode) == "function" then
            return base64_decode(data)
        end
        return crypt.base64_decode(data)
    end)
    if ok and type(decoded) == "string" then
        return decoded
    end
    local alphabet = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
    local lookup = {}
    for i = 1, #alphabet do
        lookup[string.byte(alphabet, i)] = i - 1
    end
    local clean = string.gsub(data, "[^" .. alphabet .. "=]", "")
    local out = {}
    for i = 1, #clean, 4 do
        local c1, c2, c3, c4 = string.byte(clean, i, i + 3)
        local v1, v2 = lookup[c1] or 0, lookup[c2] or 0
        local v3, v4 = lookup[c3], lookup[c4]
        local n = v1 * 262144 + v2 * 4096 + (v3 or 0) * 64 + (v4 or 0)
        out[#out + 1] = string.char(math.floor(n / 65536) % 256)
        if c3 and c3 ~= 61 then
            out[#out + 1] = string.char(math.floor(n / 256) % 256)
        end
        if c4 and c4 ~= 61 then
            out[#out + 1] = string.char(n % 256)
        end
    end
    return table.concat(out)
end

--==================================================================
--  Optional custom font: Espial Regular 15
--  Espial is free for personal use only, so the font file is NOT bundled here.
--  If you own a copy, drop Espial-Regular15.ttf into the executor workspace at
--  "novaui/Espial-Regular15.ttf" (or "Espial-Regular15.ttf"); otherwise the
--  library falls back to Roblox's BuilderSans automatically.
--==================================================================
local function setupFonts()
    local weights = {
        { "Regular", 400 },
        { "Medium", 500 },
        { "SemiBold", 600 },
        { "Bold", 700 },
        { "ExtraBold", 800 },
        { "Black", 900 },
    }
    local ok, fonts = pcall(function()
        assert(type(writefile) == "function" and type(getcustomasset) == "function" and type(isfile) == "function", "executor file API missing")
        local ttfPath = nil
        for _, candidate in ipairs({ "novaui/Espial-Regular15.ttf", "novaui/Espial.ttf", "Espial-Regular15.ttf", "Espial.ttf" }) do
            if isfile(candidate) then
                ttfPath = candidate
                break
            end
        end
        if not ttfPath then
            error("Espial-Regular15.ttf not found (optional)")
        end
        local ttfUrl = getcustomasset(ttfPath)
        local faces = {}
        for _, item in ipairs(weights) do
            faces[#faces + 1] = { name = item[1], weight = item[2], style = "normal", assetId = ttfUrl }
        end
        if type(makefolder) == "function" then
            pcall(makefolder, "novaui")
        end
        local jsonPath = "novaui/Espial.json"
        writefile(jsonPath, HttpService:JSONEncode({ name = "Espial", faces = faces }))
        local familyUrl = getcustomasset(jsonPath)
        return {
            regular = Font.new(familyUrl, Enum.FontWeight.Regular, Enum.FontStyle.Normal),
            medium = Font.new(familyUrl, Enum.FontWeight.Medium, Enum.FontStyle.Normal),
            bold = Font.new(familyUrl, Enum.FontWeight.SemiBold, Enum.FontStyle.Normal),
            black = Font.new(familyUrl, Enum.FontWeight.Bold, Enum.FontStyle.Normal),
        }
    end)
    if ok and type(fonts) == "table" then
        F_REGULAR, F_MEDIUM, F_BOLD, F_BLACK = fonts.regular, fonts.medium, fonts.bold, fonts.black
        NovaUI.FontName = "Espial"
    else
        F_REGULAR = Font.fromEnum(Enum.Font.BuilderSans)
        F_MEDIUM = Font.fromEnum(Enum.Font.BuilderSansMedium)
        F_BOLD = Font.fromEnum(Enum.Font.BuilderSansBold)
        F_BLACK = Font.fromEnum(Enum.Font.BuilderSansExtraBold)
        NovaUI.FontName = "BuilderSans"
    end
end
setupFonts()
--==================================================================
--  Lucide tab icons (ISC License · https://lucide.dev/icons/)
--  Icons: house, sliders-horizontal, info — rendered as 64px white PNG,
--  embedded here and written to the executor workspace on first use.
--==================================================================
local ICON_DATA_B64 = {
    house = "iVBORw0KGgoAAAANSUhEUgAAAEAAAABACAYAAACqaXHeAAAEVElEQVR4nO2a0W3jRhRF36vADPKbD6UCMxWYqiByBZEqkFzByhWYqsB0BVYq8LCC0BVEH/kNQlXgnAGFhSzOiKREakWYBzi4H8G8eXM3yw3WUfniDAXgD+Hj4+OOGEnBRlVT8uIoXgweHRDfcIEuYnxU1Zy8CBcrgMdPiGcM8Bg5zlR1TXbORQrg8XMixiYsKGFFdkrnBfB4+6s+ldNIKGFGdoZiJ/DwgHjFSM7DiMg9ReRk63RSAI8fSfH4EH38iQu0xPg7+sjQlrCRlmm9AB4fEm8YoI8HHhOT3+HcgnhCHzmOVTUjW6PVAnjEVIpHBOhii/bjloiD3fkYb9BFjra8RFqitQJYfk7E6MM+PmL5jPTCnJAw4i/BYktckWfTSgEs/UxMxc87Tlh6IzVg3khE1niLPhLmzcizUDwZFg2IV4zET4r28TlZm93sNd6hDyPFxzEnT0LxJFhwJMXjQ/TxoqpTOQPuSUTkD/SRoS1hIydwUgEsFRJvGKCPB5aKybPhvgXxhD5yHGvF98VF4wJYZirFMgG62OKCZRJpkd29Md6gixxt6Yk0oFEBLDEnYvRhHx+xREa2DveHhBF/CRZb/oqsRe0CuPyZmIqfd5xw+UY6hD1GUnwcb9FHwh4zshLFo3BhQLxiJH5StI/Pyc7Z7bTGO/RhpPg45qQXRS+7i94wRB8veuaX/lTYL5HqPyHGeqSEqgLeiEj8PDA8Jn8Y7LggntCHYccx6UTRCYOXUvz1lYstLhicyBXArlMpPs436OJRVZfiwFkAA0ci8je6sI+PGJiRVwM7h4QRfwm/quMD7StgKsXf3x3yjhPXoGuAvUdSfBxv8ZB79rb/7BO+AmJijof8xpCMvFrYPST+wkNW7L4gP+ErwEj5j5h3BoTk1cP+GXGL+6SqGskBTQpI1THgGmmy/1AAlmgyoApmTQg7K8QmZJiq48NVBXcaKe7cJ1XH/p0VwIyAeMYJnsMaZ3rkv+YO4W4jNffvsoBXYoJtsObue7IW3G2k5v6dFMB5+3BbQJvcc/+arIT7jdTcv6sCYmKObbLi/gVZCfcbqbl/VwUYKZ/fYoZ1CPEG90n1vPtTdZy/ZAGpXuH5oQAs0WSAiz6dHwrAEk0GuOjT+aEALNFkgIs+nR8KwBJNBrjo0/mhACzRZICLPp0fCsASTQa46NP5oQAs0WSAiz6dHwrAEgxIpPxj55wBP5GVcN5IzQVctHD+PyLAfV7U8WN8XwFLcf9keMmQR/IonDdy3gOMnHies9+IpZR54HxMfkKxBEMiKf7HCBc5ZniMEAPcJ8cM6xBigPvkmOExQgzQxVhVjRzgLMBCCUbKvwp9JVXPvz3HChhJ0fgN9pktjiggJ0t4C7BQQiT8UAL7WoJ9/ITHG/FwtAALJQTEGvv22yFF+/ic9KJYC4qIpPjIWEdSzc/4C1r+wX+xCaec30jx2zbj4UZqoPilGQrAL81QAH5p/gf2vfdfj8Mk/wAAAABJRU5ErkJggg==",
    interface = "iVBORw0KGgoAAAANSUhEUgAAAEAAAABACAYAAACqaXHeAAADqUlEQVR4nO2awXEiRxiF3x/B4gg8zkCKYGdOvrhKcPLRKILVRuAhAq8jMLr5pqF88c0QwbIRmAyMIpC/LlYu0dMjEHRTjZmv6tXbw2733x/DLBphunB6AeSi6QWQiyYrAU9PT4Wkn0khaW5mEzopRrKAww+ov4nrZxokjOhk5CRgLOk3sgUCks6YdPG3gIBam8vfpzKzuRLRCyBBGMi9F29IoXgsOcyMbsF+tcICppJWOpyVpBn7rukWRlowTCHpMxmQ2DQMM6K3YM9aYQExWJNr9l3Jo0vAVNJPJBWVeZc1e/5O/UhScW9mY3l0CZhLek9S8ZFhPtH/wZ5/Ut+TVCzMrJRHl4Ba6S5Hx3fmXY7s6YR8IKmYmFktj6AABwM11A2JySO5Y5CpPNivVjrpM/Yc0i06BTzDYKXisGaIJR2EfWqFBXwknf9uF+w51yvsFHAqXhFQ2Y5DHMM5CLhGwMFXwC5yEjCkHshLHjn8gE5GNgIcSGioG/LMrQVumDHJSoADCUOq0OYT40qJMXLRJBHAqzjg1Vvzx+yJKoCDjyX9QgZkSW4t4R08BtEEcPhCm0daL1ki4JrOlpgC7ij36vt8g4Q1nSUxBdQKf5CpLOEnuWPpBZAgHGhIfSD7UmgTn8oCAg5Y/xh+ZYaGbmGkxdfhHkgMKvMERF5/X0bM0dBbdAmYK94TocraAuaKt/6+LOwNT4TmijdgZXkImDHHkN6iS4D7i7Eu0craAmKuvy8j5mjoLYICHF+HvCP78i0p1KYyT4DjgPWP4RMzNHQLI1HgQLX+T/8NvpVeQP9ROPjD0BcOf0VnSzQBDiSMxQ2HvCNfyBgBSzpbogo4R3oBJHt4axXaPC1e8Zaa0dHIXgCHH2v7u0MNEkZ0FM5BwD/UgLykskifLbIWwOGvqM/EZ2KBX3UfQu4CSkl/EZ+JnUoAQ7ynksFBFlQQ9i4VFjDVJjt5bX2HkSBs/kANySkI3tiYoVRYwFsJru8ICmDjWuEfbFIyMe+yZo5ScQQ4Juat7+gSMNfpn9gszHtkxRw/UH+QGCzMW9/RJWCqtF+TC3Fv3tfYmKNUvCvg3rz1HV0CCvFrLfKOnIJHcsWAK72AOUrFERBc3xEU4GDzATUkhdKy0uYmtaa3YIZSYQFzcUmTfVipY32HkWx5RcDEAje0Q+gFkKxBwhPlc2uRvjt0DgIa6oY8425oBQLW9NFkL8CBhFpSqc0NrebwK0XiLASkpBdALppeALlo/gUlMHFQ0AdZpQAAAABJRU5ErkJggg==",
    info = "iVBORw0KGgoAAAANSUhEUgAAAEAAAABACAYAAACqaXHeAAAGKklEQVR4nO2Yi1XiWhiF91/B5FZgqMBQwUAFYgUXKxAruFiBWsGECiZWYKzAWMHEDmIF3u9MkMFwEgMkOK9vrb22axb5HzuvAdMfzt8A0EF5eXmJsE/IMVJJqpJnM8vwg9FrACwbSjpBEzTSdqSSEnRLKLl6ovMAWDrC/kUTFKobcpVhLKzjK8RQJ7B4KOkKTVCfxJIuraOrYu8AWDzA3OJTHZZY0gVBFPjO7BUAy59jc0kB+ggKNCeEG3wndg6A5b9gU7XnESXIkaECrROgCDkm6Bi1JSaEM3xrDG0FiwfYHYpQE88oVbl0woAF3ppln8lSI/14ddaRobFt2WerABgqwr6iUM0s0JxhcnUAfUNRT+XbpYlc0il9M7wVhlrBEBF2hwJUxy2aMUCuHmCGUNI1OkF1FGhsLUNoFQCNA+wBhfLzjKY0TfDeYZ6pyiA+IR+5pCHzFHgjht6Fhg9YhHw8oQnNMvxgMFOEpaoPIWOmId6IoUZo9AWbys8jGtGowA8OswVYqvo3RsxsZ3gthmqhwQy7Qj4eKR7hHw5zZtgx8nHBnNe4l9oAKBpg35DzKk8oonCBfzjLWXP5b4cCDaxmVkNeKBrL/9p5RiMKZvhPA/NGWCp/CAszm8qDNwCKhSrPvo9TiiX4XtAjwE6Q45aaBb4X1JxK+oJ8DMzzeq4L4Cs2QVXcoL5/3wrqhypfqwFyFGhI7Vx7Qu1U0mdUZWGeq2AjAApEmBvOx8C6GTLW5u11S+0JvhfUDlV/9Q7pkeErfAFcY+eoysI8Ce4CPVJtnqV7MxupA6gfazNgxw09ZvgKXwDfsFBvcQ8+99TP1QH0mEv6D61zaWZzdQD1Q/mvgpweA3yFoRUNB95y4ATvDHol2Aly3KIpPQq8Eyr11xnY2omsBjDDrlCVMzOL9QvBLlP53wgX7HKNf6caQKrNe9PxDwcV+C8Du4RqcTVXA3jBqjxyQIT/crBOhh2jN7DPau/VHw4O8AVwaR09nA4N68y1+bD1B8CHI+wBVbm03ywAGLJThr8JYKTyF58qp3w4wTuFfhPsHDlueuoxlf9BODazVNAmgLEtP9wV9JpgX9E6p/RJ8M6gz0jv7LQewFz+y2Vsyw93Bb1Sbb5t7q2j/wm+Qp+R/AFc2vK2/hsA+k7Dh8f2+wUwtuVObQLo495MdZgAptriIRhhD6jKpS0vl66gV6rDBDCX/7Ye0ivDfwTg4IAXrMql/WYB0Ge19+oPBwe8YFUyPj/EO4M2qQ4TgLuiI/QG+qz2Xv3h4IBUm4M5/uGYAu+Emj731mEA9Ai1w5ehGXaFqpxZh1+H6ZOq/wCm8j8AL+hzjX+nGkCoFqntC31S9R9Agp2gKgOr+0HEwYG5pCO0ToGG6wfuAz1S9RgA9UP5T+STmYVaw9AbOPgaO0dVFvaH/CgaYQ/Ix8A6uAroEWtzwIV1EDC1Q/nPvmNIjwxfsRGAgyKxNgd0JBQ4xfeC+qF4vaJPyPGMImrn2hNq32EjbbIwT8B1AYSqT/HMOngj0CPAJsiRULPA94KaU/mf/I6BeQL2BuCgWCz/VeAGHVvlUvpomDfC7lCAqtww7wzfoCmAAMv14zJdJ1d5PxX4h7Oc9RtyXsXdXmHdrLUBOCg8w66Qj4yiQ/xDYcYAu0MR8nFmDbdsYwAOGsTy3wqODI2tJt2+YbYAu0MR8rEwz4NvnXcDcNAow46RjwKN7cDPBGaKMLd8gHw8MlOEN9I2gADL0BHyUaALGsY6AMwzVXlrBsjHE4qYp8AbMdQKmkZYKv9D8ZUEuSBy9QAzhCpfcyPV84xGzJDh79I6AAcDRFiCjlATscofUnJ1AH1DlT9sTNXME5rQN8NbYWgrGCbAUtU/E9ZJlrq3LcOgT6jy+8Jkqfd4RO7MF3hrtg7gFQaMVf928JGhBDlylVonVCnHBEWoLQt752lfh6GdIYQZNlfzc6FPntGM5WPtyF4BOAghwK7RNldDF9ygOcsX+M7sHcArBBGKgdR/EAvkFs/VAYY6hSAibKryPj5CXfCEEhSzeIZ3hqHeIIxQZRBOn9E23KJULM7SuXqi1wB8EEqEBcgxUkmqkoJlM/xgHDyAn40/PoD/Actou1/N1G7vAAAAAElFTkSuQmCC",
}
local ICON_FILES = {
    house = "tab_house.png",
    interface = "tab_interface.png",
    info = "tab_info.png",
}
local function loadNovaIcon(name)
    local b64 = ICON_DATA_B64[name]
    if not b64 then
        return nil
    end
    local ok, url = pcall(function()
        assert(type(writefile) == "function" and type(getcustomasset) == "function", "executor file API missing")
        local dir = "novaui/icons"
        if type(makefolder) == "function" then
            pcall(makefolder, "novaui")
            pcall(makefolder, dir)
        end
        local pathPath = dir .. "/" .. (ICON_FILES[name] or (name .. ".png"))
        if type(isfile) ~= "function" or not isfile(pathPath) then
            writefile(pathPath, decodeBase64(b64))
        end
        return getcustomasset(pathPath)
    end)
    if ok and type(url) == "string" and url ~= "" then
        return url
    end
    return nil
end
NovaUI.LoadIcon = loadNovaIcon

NovaUI.Icons = {
    house = loadNovaIcon("house"),
    interface = loadNovaIcon("interface"),
    info = loadNovaIcon("info"),
}

return NovaUI
