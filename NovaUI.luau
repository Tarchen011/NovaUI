--[[
    NovaUI · lightweight Roblox UI library (written from scratch, Instance.new only)
    ------------------------------------------------------------------------------
    This file is the standalone library module — it ends with `return NovaUI`.

    Loading:
        -- executor (file in your workspace)
        local NovaUI = loadstring(readfile("NovaUI.luau"))()
        -- or from a URL:  local NovaUI = loadstring(game:HttpGet("https://.../NovaUI.luau"))()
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
              SetTheme, GetTheme, SetOpacity, SaveConfig, LoadConfig, ResetConfig, Toggle, Open,
              Close, SetMinimized, Destroy
    Options:  Title, Subtitle, Icon/Image (logo), ToggleKey, Width, Height, Opacity (extra
              see-through 0..0.85, default 0.10), MaxToasts (default 4), Config (true / path /
              { File = path }), Theme (name from NovaUI.Themes / NovaUI.ThemeOrder)
    Themes:   midnight, daylight, contrast-yellow, contrast-cyan, contrast-red, contrast-green,
              contrast-white  (built-in palettes: normal, light, and high-contrast pairs)
    Icons:    NovaUI.LoadIcon(name) / NovaUI.Icons = { house, interface, info } (Lucide, ISC)
    Config:   control values, theme, accent, opacity, panel + mini-pill positions (writefile)
    Font:     Espial Regular 15 (embedded; loaded via executor workspace), BuilderSans fallback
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
NovaUI.Version = "1.3.0"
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
-- Espial Regular 15 is loaded as a FontFace; BuilderSans is the fallback.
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
    self.Width = opts.Width or 720
    self.Height = opts.Height or 480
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

    local card = makeCard(tab, 62, false)
    hoverCard(card)
    attachTip(window, card, opts)
    local sliderIcon = iconFromOpts(opts)
    local sliderNameX = 14
    if sliderIcon then
        makeIcon(card, sliderIcon, 14, Theme.Muted, UDim2.fromOffset(14, 12), 6)
        sliderNameX = 36
    end
    new("TextLabel", {
        Parent = card,
        Position = UDim2.fromOffset(sliderNameX, 11),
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

    -- value pill (top-right) -- click to type an exact number
    local valuePill = new("TextButton", {
        Parent = card,
        Name = "ValuePill",
        AnchorPoint = Vector2.new(1, 0),
        Position = UDim2.new(1, -12, 0, 7),
        Size = UDim2.fromOffset(44, 22),
        BackgroundColor3 = Theme.Accent,
        BackgroundTransparency = 0.86,
        BorderSizePixel = 0,
        Text = "",
        AutoButtonColor = false,
        ZIndex = 6,
    })
    round(valuePill, 7)
    local pillStroke = edge(valuePill, Theme.Accent, 1, 1)
    local valuePop = new("UIScale", { Parent = valuePill, Scale = 1 })
    local valueLabel = new("TextLabel", {
        Parent = valuePill,
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        Text = "",
        FontFace = F_BOLD,
        TextSize = 11,
        TextColor3 = Theme.Accent,
        TextXAlignment = Enum.TextXAlignment.Center,
        ZIndex = 7,
    })
    local valueInput = new("TextBox", {
        Parent = valuePill,
        Name = "ValueInput",
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        Text = "",
        FontFace = F_BOLD,
        TextSize = 11,
        TextColor3 = Theme.Accent,
        TextXAlignment = Enum.TextXAlignment.Center,
        TextEditable = true,
        ClearTextOnFocus = false,
        Visible = false,
        ZIndex = 8,
    })

    -- rail: invisible lane that the bar, fill, halo and knob live in
    local rail = new("Frame", {
        Parent = card,
        Position = UDim2.fromOffset(16, 33),
        Size = UDim2.new(1, -32, 0, 24),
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
        Position = UDim2.fromOffset(4, 28),
        Size = UDim2.new(1, -8, 0, 34),
        BackgroundTransparency = 1,
        Active = true,
        ZIndex = 10,
    })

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

    -- grow / shrink the pill so the text always fits (also while typing)
    local function fitPill(text)
        local ok, size = pcall(function()
            local params = Instance.new("GetTextBoundsParams")
            params.Text = text
            params.Font = F_BOLD
            params.Size = 11
            params.Width = 1000
            return TextService:GetTextBoundsAsync(params)
        end)
        if not ok then
            ok, size = pcall(function()
                return TextService:GetTextSize(text, 11, F_ENUM_BOLD, Vector2.new(1000, 100))
            end)
        end
        local w = ok and math.ceil(size.X) + 20 or 48
        valuePill.Size = UDim2.fromOffset(math.max(w, 38), 22)
    end

    local function setLabel()
        local text = format(value)
        valueLabel.Text = text
        fitPill(text)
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

    local control = { Instance = card }

    -- click the pill to type an exact value ----------------------------------
    local editing = false
    local editConn = nil
    local PILL_TI = TweenInfo.new(0.16, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)

    local function paintPill(active, animated)
        local props = {
            BackgroundTransparency = active and 0.78 or 0.86,
        }
        local strokeProps = {
            Transparency = active and 0.1 or 1,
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
--  Custom font: Espial Regular 15 (embedded TTF -> executor workspace)
--==================================================================
local FONT_DATA_B64 = table.concat({
    "AAEAAAAPAIAAAwBwRkZUTZoRhd8AAbNkAAAAHEdERUYAJQAAAADS4AAAABhHUE9TWAleCgAA0ygAAOA8R1NVQrj/uP4AANL4AAAAME9TLzJq1ibzAAABeAAAAGBjbWFwMB4bbQAABwgAAAOWZ2FzcP//AAMAANLYAAAACGdseWY0hzPhAAANPAAAvIxoZWFkI54vOAAAAPwAAAA2aGhlYQgNBTwAAAE0AAAAJGhtdHgMYTzEAAAB2AAABTBsb2NhjChcxAAACqAAAAKabWF4cAGVAHgAAAFYAAAAIG5hbWXOo5K3AADJyAAAAsFwb3N0s1gUyQAAzIwAAAZMAAEAAAABAACc/Hs+Xw889QALA+gAAAAA39719wAAAADf3vX3/5P+vwUuA6YAAAAIAAIAAAAAAAAAAQAAA0n/GwAABWv/k/9pBS4AAQAAAAAAAAAAAAAAAAAAAUwAAQAAAUwAdQAHAAAAAAACAAAAAQABAAAAQAAAAAAAAAAEAmIBkAAFAAACigK7AAAAjAKKArsAAAHfADEBAgAAAAAAAAAAAAAAAKAAAC8AAABKAAAAAAAAAABYWFhYAAAAACISA0n/GwAAA6MBQAAAAAMAAAAAAh0C4AAAACAAAgIPADIAAAAAAU0AAAAAAAAAAAAAATIAAAEyAEsBkAA2AiIAQgLKAEUDvQA2AuAASQD9ADYBWABKAVoAPgIEADwBsAA6AQQAMwGiADIBBAA0AhUAMQOFAEUBXwBBAssASALMAD4C4gA7AscASALfAEsCygA5AuYASQLfAEUBGAA5ARgAOQFEADcBtAA8AUQAOwKuADQEIwBGAvEADQLMAE8C7AArAvQATwKUAE4CcgBPAuwAKwLyAE8BHABPAnwADwJ8AE8CUwBPA1oATwLyAE8DUwAsArAATwNTACwC1QBPAqAALgKEABACzgBDAvEADQQqABICogAZAp8ABwKiACABXgBQAhUAMQFeAEIBfwA1AeMAMgEDACsCpgAtAqYASAJGACwCpgAtAnoALQFyACgCpgAtAmEASAEOADkBD/+tAhsASAEOAEgDpgBIAngARwKLAC0CpwBJAqcALAHLAEgCIgAwAbcAJQJ4AD4COgAVAzgAFwIoAB8CMgAVAioAKAGKAEIBHgBQAYoAQwGMADQBMgAAATIASwJxAEIC4ABGAcMANgL3ADMC0ABIAbIANALrADYCVQA4AAAAAALrADYBJQA1AcAAQQEDADMCswA+APT/1gJVAD0CrgA9AvEADQLxAA0C8QAMAvEADALxAA0C8QANBA8ADQLmACgClABPApQATwKUAE8ClABPARwAKAEcAEgBHQAfARz/6QMyABwC8gBPA1YAKANTACwDUwAsA1MAHANTACwBjAA7A1cAJALOAEQCzgBEAs4ARALOAEQCoQAIArEATwJpAEcCpgAsAqYALQKmAC0CpgAtAqYALQKmAC0ELAAtAkYAJAJ6AC0CegAtAnoALAJ6AC0BEAAiARAAQgEQABgBEP/jAqcALAJ4AEgCiwAtAosALQKLAC0CiwAtAosALAINADkCkQAvAngAPQJ4AD0CeAA9AngAPQIyABUCpABJAjIAFQLxAAwCpgAtAvEADAKmACwC8QAMAqYALQLsACsCRgAsAu0AKwJGACwC7AArAkYALAL0AE4CpgAtAqYALQKUAE8CegAtApQATwJ6AC0ClABPAnoALQKUAE8CegAtAu0AKwKmAC0C7AArAqYALQLsACsCpgAtAysAKgJiACEBHv/8ARD//AEc//ABEP/qATEAJgElACIBHABAAQ4ASAJ8AE8CGwBIAlMASAEOAEECUwBPARAANQJTAE8BDgBIAlMATwG2AEgCnwAVAbkAGgLyAE8CeABIAvIATwJ4AEgC8gBPAngASAJ5/5QC6gBLAnkASANTACkCiwAtA1UAKQKLAC0E7gAeBC0ALQLVAE8BywBIAtUATwHKAEgC1QBPAcoASAKgADECIgAw",
    "ApgALAIiADACoAAwAiIAMAKCAA8BtwAoAoQADwG5ACUChAAQAccALwLOAEQCeAA9As4ARAJ4AD4CzgBEAngAPQLOAEQCeAA9AsgAQAJ4AD4EKgARAzgAFwKhAAgCMgAVAqEACAKZACACIwAoApkAIAIjACgCmQAgAiMAKANQACoCjAAZBBAADAQsAC0DVwAeApEALAKgADECIgAwAoQAEAG3ACUBDv+uAUUANAFFADQBigAyBCoAEQM4ABcEKgARAzgAFwQqABEDOAAXAqEACAIyABUCmQAIAiwAFQIaADMCmwAzAQIALgEJADIBBAAzAQkAMwG6AC4BwQA2Aa4AMQHiAD0B8gBFAScANgJ9ADQFawA2AZAAOAGQAD0CyAAtA0kAQwKIADYBoAAyAAAAAwAAAAMAAAAcAAEAAAAAAYwAAwABAAAAHAAEAXAAAABIAEAABQAIAAAADQB+AKUAuwEHAQ8BEwEbASMBKwExATcBTQFbAWsBfgHrAf8CGwI3AscC3B6FHvMe+SAUIB4gJiAwIDogRCCsISIiEv//AAAAAAAKACAAoACnAL8BCgERARYBHgEmAS4BNgE5AVABXgFuAeoB/AIYAjcCxgLcHoAe8h74IBMgGCAgIDAgOSBEIKwhIiIS//8AAQAA/+X/xAAA/7f/tf+0/7L/sP+u/6z/qP+n/6X/o/+h/zb/Jv8O/vP+Zf5R4q7iQuI+4SXhIgAA4RXhDeEE4J3gKN85AAEAAABGAAAAAABIAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAABCAAAAAAAAAAAAAAAAAAAAAwAAAAAABABqAGsAbAAAAG0AAABuAG8AAABwAHEAAAAAAHIAAABzAAAAdAAAAAAAdQFBAUIBQwAAAAAAAAFEAAYCCgAAAAABAAABAAAAAAAAAAAAAAAAAAAAAQACAAMAAAAAAAQAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAQAAAAAABQAGAAcACAAJAAoACwAMAA0ADgAPABAAEQASABMAFAAVABYAFwAYABkAGgAbABwAHQAeAB8AIAAhACIAIwAkACUAJgAnACgAKQAqACsALAAtAC4ALwAwADEAMgAzADQANQA2ADcAOAA5ADoAOwA8AD0APgA/AEAAQQBCAEMARABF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AaoARQBzAHAAaQBhAGwAIABSAGUAZwB1AGwAYQByACAAMQA1AABFc3BpYWwgUmVndWxhciAxNQAAUgBlAGcAdQBsAGEAcgAAUmVndWxhcgAAMQAuADAAMAAxADsARQBzAHAAaQBhAGwAUgBlAGcAdQBsAGEAcgAxADUAADEuMDAxO0VzcGlhbFJlZ3VsYXIxNQAARQBzAHAAaQBhAGwAIABSAGUAZwB1AGwAYQByACAAMQA1AABFc3BpYWwgUmVndWxhciAxNQAAVgBlAHIAcwBpAG8AbgAgADEALgAwADAAMQA7AEYAbwBuAHQAcwBlAGwAZgAgAE0AYQBrAGUAcgAgADMALgA1AC4AOAAAVmVyc2lvbiAxLjAwMTtGb250c2VsZiBNYWtlciAzLjUuOAAARQBzAHAAaQBhAGwAUgBlAGcAdQBsAGEAcgAxADUAAEVzcGlhbFJlZ3VsYXIxNQAARQBzAHAAaQBhAGwAAEVzcGlhbAAAUgBlAGcAdQBsAGEAcgAgADEANQAAUmVndWxhciAxNQAARQBzAHAAaQBhAGwAAEVzcGlhbAAAUgBlAGcAdQBsAGEAcgAgADEANQAAUmVndWxhciAxNQAAAAAAAgAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAFMAAAAAQACAQIBAwADAAQABQAGAAcACAAJAAoACwAMAA0ADgAPABAAEQASABMAFAAVABYAFwAYABkAGgAbABwAHQAeAB8AIAAhACIAIwAkACUAJgAnACgAKQAqACsALAAtAC4ALwAw",
    "ADEAMgAzADQANQA2ADcAOAA5ADoAOwA8AD0APgA/AEAAQQBCAEMARABFAEYARwBIAEkASgBLAEwATQBOAE8AUABRAFIAUwBUAFUAVgBXAFgAWQBaAFsAXABdAF4BBABgAGEArACjAIQAhQC9AJYAhgCOAIsAqQEFAIoAgwCTAI0AiADeAKoAogCtAMkAxwCuAGIAYwCQAGQAywBlAMgAygDPAMwAzQDOAOkAZgDTANAA0QCvAGcA8ACRANYA1ADVAGgA6wDtAIkAagBpAGsAbQBsAG4AoABvAHEAcAByAHMAdQB0AHYAdwDqAHgAegB5AHsAfQB8ALgAoQB/AH4AgACBAOwA7gC6AQYBBwEIAQkBCgELAP0A/gEMAQ0A/wEAAQ4BDwEQAREBEgETARQBFQEWARcBGAD4APkBGQEaARsBHAEdAR4BHwEgASEBIgEjASQBJQDXASYBJwEoASkBKgErASwBLQEuAS8A4gDjATABMQEyATMBNAE1ATYBNwE4ATkBOgE7ATwAsACxAT0BPgE/AUABQQFCAUMBRAD7APwA5ADlAUUBRgFHAUgBSQFKAUsBTAFNAU4BTwFQAVEBUgFTAVQBVQFWAVcBWAC7AVkBWgFbAVwA5gDnAV0BXgFfAWABYQFiAWMBZAFlAWYBZwDYAOEBaAFpAWoBawFsAW0BbgFvAXABcQFyALIAswC2ALcAxAFzALQAtQDFAIIAwgCHAKsAxgC+AL8AvAF0AIwA7wJMRgljb250cm9sQ1ILdmVydGljYWxiYXIKc29mdGh5cGhlbgdBbWFjcm9uB2FtYWNyb24GQWJyZXZlBmFicmV2ZQdBb2dvbmVrB2FvZ29uZWsEQ2RvdARjZG90BkRjYXJvbgZkY2Fyb24HZG1hY3JvbgdFbWFjcm9uB2VtYWNyb24ERWRvdARlZG90B0VvZ29uZWsHZW9nb25lawZFY2Fyb24GZWNhcm9uBEdkb3QEZ2RvdAhHY2VkaWxsYQhnY2VkaWxsYQRIYmFyBGhiYXIGSXRpbGRlBml0aWxkZQdJbWFjcm9uB2ltYWNyb24HSW9nb25lawdpb2dvbmVrBElkb3QIS2NlZGlsbGEIa2NlZGlsbGEGTGFjdXRlBmxhY3V0ZQhMY2VkaWxsYQhsY2VkaWxsYQZMY2Fyb24GbGNhcm9uBExkb3QEbGRvdAZOYWN1dGUGbmFjdXRlCE5jZWRpbGxhCG5jZWRpbGxhBk5jYXJvbgZuY2Fyb24LcXVvdGVyaWdodG4DRW5nA2VuZwdPbWFjcm9uB29tYWNyb24NT2h1bmdhcnVtbGF1dA1vaHVuZ2FydW1sYXV0BlJhY3V0ZQZyYWN1dGUIUmNlZGlsbGEIcmNlZGlsbGEGUmNhcm9uBnJjYXJvbgZTYWN1dGUGc2FjdXRlCFRjZWRpbGxhCHRjZWRpbGxhBlRjYXJvbgZ0Y2Fyb24EVGJhcgR0YmFyBlV0aWxkZQZ1dGlsZGUHVW1hY3Jvbgd1bWFjcm9uBVVyaW5nBXVyaW5nDVVodW5nYXJ1bWxhdXQNdWh1bmdhcnVtbGF1dAdVb2dvbmVrB3VvZ29uZWsLV2NpcmN1bWZsZXgLd2NpcmN1bWZsZXgLWWNpcmN1bWZsZXgLeWNpcmN1bWZsZXgGWmFjdXRlBnphY3V0ZQRaZG90BHpkb3QHT29nb25lawdvb2dvbmVrB0FFYWN1dGUHYWVhY3V0ZQtPc2xhc2hhY3V0ZQxvc3Ryb2tlYWN1dGUMU2NvbW1hYWNjZW50DHNjb21tYWFjY2VudAd1bmkwMjFhB3VuaTAyMWIHdW5pMDIzNwRpbGRlBldncmF2ZQZ3Z3JhdmUGV2FjdXRlBndhY3V0ZQlXZGllcmVzaXMJd2RpZXJlc2lzBllncmF2ZQZ5Z3JhdmUGWXRpbGRlBnl0aWxkZRFxdW90ZWxlZnRyZXZlcnNlZARFdXJvAAAAAf//AAIAAQAAAAwAAAAQAAAAAgAA",
    "AAQAAAACAAAAAQAAAAoALAAuAAJERkxUAA5sYXRuABgABAAAAAD//wAAAAQAAAAA//8AAAAAAAAAAQAAAAoAMAA+AAJERkxUAA5sYXRuABoABAAAAAD//wABAAAABAAAAAD//wABAAAAAWtlcm4ACAAAAAEAAAABAAQAAgAAAAIACjmCAAE4ngAEAAAAawDgAQYBLAFSAXgBngHEAeoCUAOWBIQFIgZcB0YHwAg6CLAJQgncCn4L8A1iDtQPLg+AD9oQPBCeEPQRchHwEm4S7BNOE8AUChRgFMoVRBW+FjgWshcsF4oX7BhKGJwZHhmsGioadBr2G3Qb9hw8HJIdEB2OHgwe4h9YIMohFCKCIswjugOWJPwl6iaMJ3YnwCiqKSApiin4Km4quCs2K7AsOizALQItVC2WLnwvai/oMRYx9DJSD4AymDL2M0gzyjRMNMY1QDW+EPQ2GDaWNxg2ljeaOBwACQAW/9YAF//aABj/1gAZ/9MAGv/cABv/7AAc/9MAHf/bAB7/3gAJABX/2AAW/9cAGP/YABn/0AAa/9wAG//gABz/1gAd/94AHv/hAAkAFf/XABb/1QAX/+IAGP/WABr/2gAb/+IAHP/TAB3/4gAe/9cACQAV/94AFv/YABf/4gAY/9gAGf/hABv/5wAc/9YAHf/iAB7/2gAJABX/3gAW/9cAF//iABj/2AAZ/+IAGv/cABz/1QAd/+MAHv/aAAkAFf/MABb/5wAX/84AGP/NABn/xQAa/9AAG//PAB3/zwAe/84ACQAV/+wAFv/ZABf/4gAY/9kAGf/hABr/5QAb//IAHP/XAB3/6QAZAAb/8gAN//sAD//xABT/2QAk/9cAO//pAD3/8wBB/9QAQv/cAGD/6gBl//cAc//hAIP/7QCF/+gAhv/qANb/6gDY/+0A2v/wANv/9gEA//sBCf/tAT3/6QFB/+EBQv/vAUX/3QBRAAb/+gAN/94AFP/KAC//lwBL/+gAUv/LAFP/ywBV/8oAV//LAF3/xwBf/80AYP/VAHP/7QB2/84Afv/aAIP/+QCF//gAhv/5AIf/5wCW/+sAl//QAJr/0gCb/9UAn//RAKL/1wCo/80Aqf/RAKz/0gCt/9UAr//RALD/1QCx/9UAs//aALT/4QC2/+oAuv/RAMD/0ADJ/9AAz//RANH/zwDT/9AA1v/4ANj/+QDa/+4A3f/LAOj/0gDp/80A6//MAO3/ywDv/80A8v/LAPb/zwD6/88A/P/LAP7/1QEA/88BAf/bAQT/0wEG/9QBCP/vAQr/4QEM/9cBDv/YARL/1QEW/+MBGP/kARv/1QEd/9UBH//YASD/4gEj/88BJf/MASr/ywEv/+ABMf/gATP/4AE1/+EBN//jAUH/4AFC/9oBQ//vADsADf/qAA//vgAk/78AO/+MAEH/wQBC/+wAS//tAGD/ywBl//UAc//CAHb/8gB+/+cAh//FAJf/7wCa/+8Am//vAJ//7wCi/+8Aqf/wAKz/8ACt//AAsP/sALH/7ACz/+wAtP+iALb/ogC6/+8AwP/wAMn/7wDP/+8A0f/vANP/7wDU/+UA6P/kAOn/3wD2//ABBf+LAQb/7gEI/+MBCf+MAQr/2QEM/+wBDv/sARL/7AET/94BFv+wARj/oQEg/9QBI//vASX/9AEv/7EBMf+xATP/sQE1/6IBN/+jAT3/vwFB/8gBQ/+/AUX/xwAnABT/zgAk//UAL/+hAD3/8ABB/98AQv/YAGD/4gBl//kAdv/SAIP/9QCF//EAhv/yAJf/9ACa//UAm//2AJ//9ACi//YAqf/0AKz/9QCt//YAr//5ALr/9QDA//QAyf/zAM//9QDR//MA0//zANb/8gDY//UA2v/yANv/9QDo/+AA6f/bAPAAGgD2//MBI//zASX/8AFC//oBRf/6AE4ABv/6AA3/3QAU/8sAJP/7AC//mgBL//AAUv/MAFP/zABV/8sAV//MAF3/3gBf/90AYP/V",
    "AHP/7gB2/84Afv/MAIf/1wCW/+0Al/+7AJr/vgCb/8EAn/+7AKL/wwCo/84Aqf+7AKz/vgCt/8AAr/+5ALD/1ACx/9MAs//aALT/7AC2//MAuv+7AMD/uQDJ/7gAz/+5ANH/uADT/7gA2v/uANv/+wDd/8oA6P+/AOn/ugDr/8wA7f/MAO//zgDy/8wA9v+4APr/zwD8/8wA/v/WAQD/xAEB/+QBBP/KAQb/0wEI//YBCv/jAQz/1gEO/9gBEv/UARb/7gEY/+8BG//gAR3/4AEf/+MBIP/ZASP/uAEl/7YBKv/KAS//6wEx/+sBM//rATX/7AE3/+wBQf/lAUL/4AFD/9wAOgAN/+gAD//3ACT/6gBL/+8AYP/ZAHP/2wB2/+AAfv/gAIP/9QCF//EAhv/wAIf/0gCX/+MAmv/lAJv/5gCf/+QAov/mAKn/5ACs/+UArf/mAK//7ACw/+QAsf/jALP/5gC0/9MAtv/fALr/5ADA/+MAyf/jAM//5ADR/+MA0//jANT/9wDW//MA2P/0AOj/3wDp/9oA9v/jAQb/5AEI/+sBCv/gAQz/5QEO/+YBEv/kARb/1wEY/9YBIP/UASP/4gEl/+oBL//UATH/1AEz/9QBNf/UATf/1wFB/9cBQv/zAUP/1QFF//MAHgAG//MAD//bABT/0wAk/84AQf/PAEL/1wBL//EAXf/wAF//9QBg//QAZf/2AHP/0wC0//AAtv/xANv/7wEI//QBFv/zARj/7wEb/+sBHf/rAR//6gEv//QBMf/0ATP/9AE1//EBN//xAT3/zwFB/9UBQv/bAUX/0wAeABT/1ABS//sAU//7AFX/+gBX//sAdv/VAJf/9gCa//oAn//2AKn/9gCs//oAr//hALr/9ADA//YAyf/1AM//9ADR//UA0//zANkADwDd//sA6f/yAO3/+wDwABQA8v/7APb/9QD8//sBI//0ASX/8gEq//sBQ//1AB0ABv/yAA3/9gAP/9kAFP/pACT/zwBB/88AQv/YAEv/7QBg/+sAZf/yAHP/0wB2//YAtP/rALb/7AEI/+4BFv/uARj/6gEb//sBHf/7AR//+gEv/+4BMf/uATP/7gE1/+wBN//sAT3/zwFB/9UBQv/qAUX/1AAkACT/1QBB/88AQv/dAE7/9wBP//gAYP/eAHP/9gB2/+cAl//wAJr/8ACb//AAn//wAKL/8ACj//cApf/0AKb/8gCp//AArP/wAK3/8ACv//QAuv/wAMD/8ADJ//AAz//wANH/8ADT//AA1f/vANf/9ADZ//UA6f/dAPD/7QD2//ABI//wASX/9AFB//YBRf/mACYADf/7ACT/0ABB/88AQv/dAE7/+ABP//gAYP/eAHP/7QB2//AAl//1AJr/9QCb//UAn//1AKL/9QCj//cApf/0AKb/8gCp//UArP/1AK3/9QCv//kAuv/1AMD/9QDJ//UAz//1ANH/9QDT//UA1f/vANf/9ADZ//YA6f/jAPD/7QD2//UBI//1ASX/+QFB/+wBQ//7AUX/3QAoAA3/+gAU//UAJP/vADv/8ABB/9IAQv/aAGD/3ABz//sAdv/wAIP/8QCF/+0Ahv/sAIf/6wCX//YAmv/2AJv/9wCf//YAov/3AKn/9gCs//cArf/3AK//+wC6//cAwP/2AMn/9gDP//cA0f/2ANP/9gDW/+sA2P/vAOj/8QDp/+wA8AAbAPb/9gEJ/+sBI//2ASX/9gE9//sBQ//bAUX/9QBcAAb/5AAN/+QAD//jABT/1wAk/9cAPf/1AEH/1wBC/9UAS//uAE7/7wBP/+8AUv/eAFP/3gBV/94AV//eAF3/6wBf/+sAYP/XAGX/5ABz/9kAdv/bAH7/8wCH//UAlv/tAJf/6wCa/+0Am//sAJ//6wCi/+0Ao//wAKX/+QCo/+gAqf/rAKz/7QCt/+0Ar//lALD/6wCx/+oAs//rALT/9QC2//UAuv/qAMD/6wDJ/+sAz//q",
    "ANH/6wDT/+oA1P/sANX/+gDa/+IA2//mAN3/3gDo//oA6f/1AOv/5wDt/94A7//pAPH/6wDy/94A9v/rAPr/5wD8/94A/v/qAQD/6QEB/+4BBP/sAQb/6AEI//EBCv/wAQz/7AEO/+kBEv/rARP/8AEW//MBGP/1ARv/7AEd/+wBH//vASD/9QEj/+sBJf/pASr/3gEv//MBMf/zATP/8wE1//UBN//1AT3/2gFB/9cBQv/fAUP/2wFF/9oAXAAG/+AADf/gAA//3gAU/9cAJP/XAD3/8QBB/9YAQv/PAEv/6gBO/+oAT//qAFL/2gBT/9oAVf/ZAFf/2gBd/+gAX//nAGD/0gBl/+AAc//WAHb/1wB+/+wAh//yAJb/6QCX/+cAmv/oAJv/6ACf/+gAov/oAKP/7QCl//YAqP/kAKn/6ACs/+gArf/oAK//3wCw/+YAsf/mALP/5wC0//QAtv/0ALr/5wDA/+cAyf/nAM//5wDR/+cA0//pANT/6ADV//YA2v/fANv/5ADd/9kA6P/5AOn/9ADr/+MA7f/aAO//5QDx/+YA8v/aAPb/5wD6/+MA/P/aAP7/5QEA/+UBAf/pAQT/5wEG/+cBCP/tAQr/6gEM/+cBDv/kARL/5gET/+oBFv/yARj/9AEb/+kBHf/pAR//6wEg/+8BI//nASX/5QEq/9kBL//yATH/8gEz//IBNf/0ATf/9AE9/9kBQf/SAUL/2wFD/9kBRf/bAFwABv/dAA3/3QAP/9oAFP/XACT/1wA9//AAQf/XAEL/zQBL/+kATv/rAE//6gBS/9sAU//bAFX/2gBX/9sAXf/pAF//6ABg/8wAZf/dAHP/0gB2/9MAfv/tAIf/8wCW/+YAl//oAJr/6QCb/+kAn//oAKL/6QCj/+0Apf/2AKj/5ACp/+gArP/pAK3/6QCv/+AAsP/nALH/5wCz/+gAtP/1ALb/9QC6/+cAwP/oAMn/6ADP/+cA0f/oANP/6gDU/+cA1f/3ANr/4ADb/+UA3f/aAOj/+gDp//UA6//jAO3/2wDv/+QA8f/nAPL/2wD2/+gA+v/kAPz/2wD+/+UBAP/lAQH/6QEE/+gBBv/oAQj/7AEK/+oBDP/oAQ7/5QES/+cBE//qARb/8wEY//UBG//oAR3/6AEf/+sBIP/wASP/5wEl/+UBKv/aAS//8wEx//MBM//zATX/9QE3//UBPf/aAUH/0gFC/9cBQ//aAUX/4wAWABT/0gAk/9IAL//nADv/2QA9/8oAQf/SAEL/2QBz/+wAdv/sAIP/9gCF//EAhv/yANb/8wDY//UA2v/0ANv/+gEF//MBCf/NAT3/2QFB/+ABQv/eAUX/1wAUAAb/8wAP//IAFP/aACT/2ABB/9QAQv/cAGD/6wBl//gAc//iANv/8wEA//kBBP/5AQb/+wEb//oBHf/6AR//+gE9/+oBQf/iAUL/8AFF/94AFgAG//AADf/1AA//8QAU/+IAJP/SAEH/0gBC/9oAYP/oAGX/7wBz/90Adv/vAJb/+wCo//sA2//6AOv/+wDv//oA+v/7AP7/+wE9/9YBQf/aAUL/7AFF/9cAGAAG//EADf/1AA//8gAU/+MAJP/SAEH/0gBC/9oAYP/pAGX/8ABz/90Adv/vAJb/+gCl//sAqP/7ANX/+gDb//oA6//7AO//+wD6//sA/v/7AT3/1gFB/9oBQv/sAUX/1wAYAAb/8QAN//YAD//zABT/5AAk/9IAQf/SAEL/2gBg/+kAZf/wAHP/3gB2/+8Alv/7AKX/+gCo//sA1f/5ANv/+wDr//sA7//7APr/+wD+//sBPf/XAUH/2gFC/+wBRf/XABUABv/wAA3/9QAP//EAFP/iACT/0gBB/9IAQv/aAGD/6ABl/+8Ac//eAHb/7wCo//sA2//6AOv/+wDv//oA+v/7AP7/+wE9/9YBQf/bAUL/7AFF/9cAHwAG//YAD//iABT/1AAk/84AQf/PAEL/1wBL",
    "//UAXf/zAF//+ABg//gAZf/2AHP/0wB2//YAtP/0ALb/9QDb//ABCP/3ARb/+AEY//QBG//uAR3/7gEf/+4BL//4ATH/+AEz//gBNf/1ATf/9gE9/88BQf/VAUL/2QFF/9MAHwAG//cAD//kABT/1AAk/88AQf/QAEL/2ABL//UAXf/zAF//+ABg//kAZf/3AHP/0wB2//cAtP/1ALb/9gDb//EBCP/4ARb/+AEY//UBG//uAR3/7gEf/+8BL//4ATH/+AEz//gBNf/1ATf/9wE9/9MBQf/VAUL/2gFF/9QAHwAG//YAD//jABT/1AAk/88AQf/QAEL/2ABL//UAXf/zAF//+ABg//gAZf/3AHP/1AB2//cAtP/1ALb/9gDb//ABCP/3ARb/+AEY//QBG//uAR3/7wEf/+4BL//4ATH/+AEz//gBNf/1ATf/9gE9/9MBQf/VAUL/2gFF/9QAHwAG//kAD//nABT/1QAk/9EAQf/RAEL/2gBL//cAXf/yAF//+ABg//oAZf/5AHP/1QB2//cAtP/2ALb/9wDb//MBCP/5ARb/+gEY//YBG//wAR3/8AEf//ABL//6ATH/+gEz//oBNf/3ATf/+AE9/9oBQf/WAUL/2wFF/9YAGAAN//oAFP/oACT/5gBC//sAUv/vAFP/7wBV/+0AV//vAF3/+ABf//gAYP/vAHP/6gB2//IAr//0AN3/7wDt/+8A8v/vAPz/7wEG//IBKv/vAUH/4wFC//IBQ//hAUX/8gAcAA3/+wAU/+YAQf/6AEL/+gBS/+cAU//nAFX/5gBX/+cAXf/zAF//8wBg/+8Ac//5AHb/6gCo//sAr//vAN3/5wDr//kA7f/nAPAADADy/+cA+v/6APz/5wEG/+8BDv/7ASr/5wFB//UBQv/6AUP/3wASABT/6QBS/+QAU//kAFX/5ABX/+QAXf/yAF//8gB2//AAr//vANkACADd/+QA7f/kAPAATADy/+QA/P/kAQb/7AEq/+UBQ//gABUAFP/lAFL/6wBT/+sAVf/qAFf/6wBd//AAX//wAGD/+AB2/+cAr//tAN3/6ADr//oA7f/rAPAAJwDy/+sA+v/7APz/6wEG//MBDv/6ASr/6AFD/+AAGgAG//UADf/5AA//3AAU/+wAJP/QAEH/0QBC/9oAS//vAGD/7gBl//UAc//UAHb/+AC0/+0Atv/tAQj/8QEW/+8BGP/sAS//8AEx//ABM//wATX/7QE3/+4BPf/XAUH/1wFC/+0BRf/WAB4ABv/0AA//3AAU/9QAJP/NAEH/zwBC/9cAS//yAF3/8ABf//UAYP/2AGX/9gBz/9IAtP/wALb/8QDb/+8BCP/0ARb/9AEY//ABG//rAR3/6wEf/+sBL//0ATH/9AEz//QBNf/xATf/8gE9/84BQf/UAUL/3AFF/9MAHgAG//UAD//eABT/1QAk/84AQf/QAEL/2ABL//MAXf/wAF//9QBg//YAZf/3AHP/0wC0//EAtv/xANv/8AEI//UBFv/0ARj/8QEb/+sBHf/rAR//6wEv//QBMf/0ATP/9AE1//EBN//yAT3/0gFB/9UBQv/dAUX/1AAeAAb/9AAP/90AFP/UACT/zwBB/9AAQv/XAEv/8gBd//AAX//1AGD/9QBl//cAc//TALT/8QC2//EA2//wAQj/9AEW//QBGP/wARv/6wEd/+sBH//qAS//9AEx//QBM//0ATX/8QE3//IBPf/RAUH/1QFC/9wBRf/UAB4ABv/1AA//3wAU/9UAJP/PAEH/0ABC/9kAS//zAF3/8ABf//UAYP/3AGX/+ABz/9QAtP/xALb/8gDb//EBCP/2ARb/9QEY//EBG//sAR3/7AEf/+wBL//1ATH/9QEz//UBNf/yATf/8wE9/9UBQf/WAUL/3QFF/9QAHgAG//cAD//hABT/1QAk/9AAQf/RAEL/2QBL//QAXf/wAF//9QBg//gAZf/5AHP/1AC0//IAtv/z",
    "ANv/8gEI//YBFv/1ARj/8gEb/+wBHf/sAR//7QEv//UBMf/1ATP/9QE1//IBN//zAT3/2QFB/9YBQv/eAUX/1QAXAA//7gAU/9sAJP/PAEH/0ABC/9oATv/0AE//9ABd//QAX//5AHP/1QCj//MApf/wAKb/7wDV/+wA1//xANn/8gDb//YBG//4AR3/+AEf//gBQf/ZAUL/5wFF/9UAGAAG//EADf/2AA//8gAU/+QAJP/RAEH/0QBC/9oAYP/pAGX/8ABz/90Adv/vAJb/+gCl//oAqP/7ANX/9wDb//sA6//7AO//+wD6//sA/v/7AT3/1gFB/9kBQv/sAUX/1gAXAAb/8AAN//UAD//yABT/4wAk/9IAQf/SAEL/2gBg/+gAZf/wAHP/3QB2/+8Alv/6AKj/+wDV//sA2//6AOv/+wDv//oA+v/7AP7/+wE9/9YBQf/ZAUL/7AFF/9cAFAAG//IADf/2AA//9AAU/+UAJP/SAEH/0gBC/9sAYP/qAGX/8ABz/94Adv/wAJb/+wCl//sA1f/4AOv/+wDv//sBPf/aAUH/2gFC/+0BRf/XACAABv/6ABT/0AAk/+EAQf/SAEL/1wBg/+AAZf/5AHb/1ACX//EAmv/xAJv/8gCf//EAov/yAKn/8QCs//EArf/yAK//9wC6//EAwP/xAMn/8ADP//EA0f/wANP/8QDb//EA6f/dAPAAGQD2//ABI//wASX/7gE9/94BQv/7AUX/8AAjAAb/9QAP/9gAFP/iACT/zQBB/84AQv/XAEv/8ABd//YAX//zAGD/8wBl//sAc//SAKP/+ACm//gAtP/lALb/5QDX//cA2f/5ANv/9gDw//sBCP/yARb/6gEY/+QBG//tAR3/7QEf/+wBL//rATH/6wEz/+sBNf/lATf/5gE9/8wBQf/VAUL/6wFF/9MAHwAU/9EAJP/hAEH/0wBC/9kAYP/hAGX/+gB2/9UAl//xAJr/8gCb//MAn//xAKL/8wCp//EArP/yAK3/8wCv//cAuv/yAMD/8QDJ//EAz//yANH/8QDT//EA2//yAOn/3gDwABkA9v/xASP/8QEl/+4BPf/nAUL/+wFF//AAEgAG//EADf/2AA//8wAU/+UAJP/RAEH/0QBC/9oAYP/qAGX/8ABz/94Adv/wAJb/+wCl//cA1f/1AT3/1gFB/9oBQv/tAUX/1gAgAAb/+gAN//kAFP/sACT/0gBB/9IAQv/aAGD/3ABl//gAc//lAHb/6wCX//YAmv/3AJv/+ACf//YAov/4AKn/9wCs//cArf/4ALr/9wDA//YAyf/2AM//9wDR//YA0//2AOn/5wD2//YBI//2ASX/9AE9/9wBQf/bAUL/9gFF/9cAHwAG//kADf/3ABT/6wAk/9EAQf/RAEL/2QBg/9sAZf/3AHP/5AB2/+oAl//2AJr/9gCb//cAn//2AKL/9wCp//YArP/2AK3/9wC6//YAyf/1AM//9gDR//UA0//2AOn/5gD2//UBI//1ASX/8wE9/9YBQf/aAUL/9QFF/9YAIAAG//kADf/3ABT/6gAk/9IAQf/SAEL/2gBg/9sAZf/4AHP/5AB2/+sAl//2AJr/9gCb//cAn//2AKL/9wCp//YArP/3AK3/9wC6//cAwP/2AMn/9gDP//cA0f/2ANP/9gDp/+UA9v/2ASP/9gEl//QBPf/aAUH/2wFC//UBRf/XABEAFP/pAFL/5QBT/+UAVf/kAFf/5QBd/+0AX//tAHb/7wCmAC8Ar//rANkAUgDd/+UA7f/lAPL/5QD8/+UBKv/lAUP/4QAVABT/5QBS/+cAU//nAFX/5gBX/+cAXf/wAF//8ABg//MAdv/pAKj/+wCv/+0A3f/mAOv/+QDt/+cA8v/nAPr/+gD8/+cBBv/wAQ7/+gEq/+YBQ//hAB8ABv/6AA//6AAU/9YAJP/QAEH/0QBC/9oAS//3AF3/8wBf//gAZf/5AHP/1QB2//gAtP/3",
    "ALb/+ADV//sA2//zAQj/+gEW//oBGP/3ARv/8QEd//EBH//xAS//+gEx//oBM//6ATX/9wE3//kBPf/aAUH/1gFC/9sBRf/VAB8ABv/2AA//4wAU/9QAJP/OAEH/zwBC/9gAS//1AF3/8wBf//gAYP/5AGX/9wBz/9MAdv/2ALT/9QC2//UA2//wAQj/9wEW//gBGP/1ARv/7gEd/+4BH//uAS//+AEx//gBM//4ATX/9QE3//YBPf/QAUH/1QFC/9kBRf/TAB8ABv/2AA//4wAU/9QAJP/PAEH/0ABC/9gAS//1AF3/8wBf//gAYP/4AGX/9wBz/9QAdv/3ALT/9QC2//YA2//xAQj/9wEW//gBGP/1ARv/7wEd/+8BH//uAS//+QEx//kBM//5ATX/9gE3//cBPf/UAUH/1gFC/9oBRf/UADUABv/4AA3/8gAU/9MAJP/2AC//4gA9//YAQf/bAEL/2wBg/9wAZf/wAHP/+wB2/9cAfv/4AIP/7ACF/+gAhv/nAIf/8wCX/+YAmv/nAJv/6ACf/+YAov/pAKj/9gCp/+YArP/nAK3/6ACv/+4Asf/7ALr/5gDA/+YAyf/lAM//5gDR/+UA0//lANb/6ADY/+sA2v/xANv/8QDo/+wA6f/nAOv/9QDv//cA8AAZAPb/5QD6//cA/v/4AQD/7AEE/+4BI//lASX/5AFC//oBQ//vAUX/+AAdAAb/8gAN//YAD//ZABT/6QAk/88AQf/PAEL/2ABL/+0AYP/qAGX/8gBz/9MAdv/2ALT/6wC2/+wBCP/uARb/7QEY/+oBG//7AR3/+wEf//oBL//uATH/7gEz/+4BNf/sATf/7AE9/88BQf/VAUL/6gFF/9QAXAAG/94ADf/fAA//3QAU/9YAJP/WAD3/8wBB/9YAQv/MAEv/6gBO/+sAT//rAFL/2wBT/9sAVf/aAFf/2wBd/+gAX//nAGD/zgBl/94Ac//TAHb/1AB+/+wAh//yAJb/6QCX/+kAmv/qAJv/6gCf/+kAov/qAKP/7gCl//YAqP/mAKn/6QCs/+oArf/qAK//3wCw/+gAsf/oALP/6AC0//QAtv/0ALr/6ADA/+gAyf/oAM//6ADR/+gA0//qANT/6ADV//cA2v/nANv/7ADd/9oA6P/5AOn/9ADr/+UA7f/bAO//5gDx/+gA8v/bAPb/6AD6/+YA/P/bAP7/5wEA/+YBAf/pAQT/6QEG/+cBCP/tAQr/6QEM/+kBDv/mARL/6AET/+wBFv/yARj/9AEb/+gBHf/oAR//6wEg/+8BI//oASX/5gEq/9oBL//yATH/8gEz//IBNf/0ATf/9AE9/9kBQf/RAUL/2AFD/9kBRf/dABIAFP/pAFL/5gBT/+YAVf/lAFf/5gBd//QAX//0AHb/7gCv//EA2QAGAN3/5gDt/+YA8AAtAPL/5gD8/+YBBv/uASr/5gFD/+AAWwAG/+AADf/gAA//3wAU/9cAJP/XAD3/9ABB/9cAQv/NAEv/7QBO/+4AT//uAFL/3QBT/90AVf/cAFf/3QBd/+kAX//oAGD/zwBl/+AAc//VAHb/1gB+/+8Ah//zAJb/6gCX/+sAmv/sAJv/7ACf/+sAov/sAKP/8ACl//gAqP/nAKn/6wCs/+wArf/sAK//4ACw/+oAsf/qALP/6gC0//UAtv/1ALr/6gDA/+sAyf/rAM//6gDR/+sA0//tANT/6wDV//kA2v/fANv/5ADd/9wA6P/6AOn/9QDr/+cA7f/dAO//5wDx/+oA8v/dAPb/6wD6/+cA/P/dAP7/6AEA/+gBAf/rAQT/6wEG/+gBCP/wAQr/7QEM/+sBDv/oARL/6gET/+4BFv/zARj/9QEb/+sBHf/rAR//7gEg//IBI//qASX/6AEq/9wBL//zATH/8wEz//MBNf/1ATf/9QE9/9oBQf/SAUL/2gFD/9oAEgAU/+oAUv/oAFP/6ABV/+cAV//oAF3/9QBf//YAdv/0",
    "AKYACACv//IA3f/oAO3/6ADwAFgA8v/oAPz/6AEG/+8BKv/oAUP/4AA7AA3/6gAP/74AJP+/ADv/jABB/8EAQv/sAEv/7QBg/8sAZf/1AHP/wgB2//IAfv/nAIf/xQCX/+8Amv/vAJv/7wCf/+8Aov/vAKn/8ACs//AArf/wALD/7ACx/+wAs//sALT/ogC2/6IAuv/vAMD/8ADJ/+8Az//vANH/7wDT/+8A1P/lAOj/5ADp/98A9v/wAQX/iwEG/+4BCP/jAQn/jAEK/9kBDP/sAQ7/7AES/+wBE//eARb/sAEY/6EBIP/UASP/7wEl//QBL/+xATH/sQEz/7EBNf+iATf/owE9/78BQf/IAUP/vwFF/8YAUAAG/+oADf/qAA//6AAU/94AJP/eAEH/3gBC/9oAS//yAE7/8wBP//IAUv/iAFP/4gBV/+EAV//iAF3/8QBf//EAYP/dAGX/6gBz/+AAdv/hAJb/8QCX/+8Amv/wAJv/8QCf/+8Aov/xAKP/9ACo/+sAqf/vAKz/8QCt//EAr//rALD/7gCx/+4As//vALT/+QC2//kAuv/vAMD/7wDJ/+8Az//vANH/7wDT/+0A2//pAN3/4gDp//kA6//qAO3/4gDv/+wA8v/iAPb/7wD6/+sA/P/iAP7/7QEA/+wBBP/vAQb/7AEI//QBCv/0AQz/8AEO/+0BEv/vARb/9wEY//kBG//wAR3/8AEf//MBI//uASX/7AEq/+IBL//3ATH/9wEz//cBNf/5ATf/+QE9/+EBQf/dAUL/5QFD/+IBRf/hADsADf/wAA//zgAk/8oAO/+oAEH/ygBC/+wAS//0AGD/0gBl//sAc//LAHb/8wB+/+0Ah//NAJf/8gCa//MAm//zAJ//8gCi//MAqf/zAKz/9ACt//QAsP/wALH/8ACz//EAtP+vALb/sgC6//MAwP/zAMn/8gDP//MA0f/yANP/8gDU/+0A6P/qAOn/5QD2//MBBf+jAQb/8gEI/+cBCf+vAQr/4QEM//EBDv/yARL/8QET/+YBFv+6ARj/sAEg/9wBI//yASX/+AEv/7oBMf+6ATP/ugE1/7ABN/+wAT3/1wFB/88BQ//EAUX/zwAoABT/8ABLAA0ATgASAE8AEgBd/+0AX//tAHMACwB2//sAowAOAKUAFQCmAFkAsAADALEAAwCzAAMAtAAmALYAJgDXAAgA2QB8ANsACQDd/+UA8ACIAQgAEAEKAAUBDAAEARIAAwEWACYBGAAoARsAFAEdABQBHwAXASr/5QEvACQBMQAkATMAJAE1ACYBNwAiAUEADQFCAAUBQ//gAUUABQA6AA3/8QAP/8wAJP/JADv/owBB/8kAQv/sAEv/9QBg/9MAc//LAHb/9gB+//EAh//QAJf/9QCa//UAm//2AJ//9QCi//YAqf/2AKz/9gCt//YAsP/zALH/8wCz//QAtP+1ALb/tgC6//YAwP/2AMn/9QDP//YA0f/1ANP/9QDU/+0A6P/rAOn/5gD2//YBBf+hAQb/+AEI/+gBCf+hAQr/5QEM//MBDv/1ARL/8wET/+gBFv+9ARj/swEg/98BI//0ASX/+wEv/74BMf++ATP/vgE1/7UBN/+2AT3/xwFB/88BQ//VAUX/zgASAAb/9AAP//kAFP/NACT/zQBB/80AQv/TAF3/+QBg//sAZf/1AHP/2wB2/9kA2//sAOn/9QEf//sBPf/OAUH/0QFC/9MBRf/QADoADf/uAA//yAAk/8YAO/+bAEH/xwBC/+wAS//xAGD/0ABl//kAc//IAHb/8wB+/+wAh//LAJf/8QCa//EAm//yAJ//8QCi//IAqf/yAKz/8gCt//MAsP/vALH/7wCz/+8AtP+qALb/rAC6//IAwP/yAMn/8QDP//IA0f/xANP/8gDU/+oA6f/jAPb/8gEF/5oBBv/zAQj/5QEJ/5sBCv/fAQz/7wEO//EBEv/vARP/5AEW/7cBGP+qASD/2gEj",
    "//EBJf/3AS//uAEx/7gBM/+4ATX/qgE3/6wBPf/IAUH/zAFD/8kBRf/LAB0AFP/QACT/6wBB/9MAQv/YAGD/2QBl//oAdv/TAJf/5gCa/+cAm//oAJ//5gCi/+gAqf/mAKz/5wCt/+gAr//tALr/5wDA/+YAyf/mAM//5wDR/+YA0//mANv/8wDwABUA9v/mASP/5QEl/+MBPf/qAUX/9wAaAAb/9QAN//kAD//aABT/7AAk/88AQf/QAEL/2QBL/+8AYP/uAGX/9ABz/9MAdv/4ALT/7AC2/+0BCP/wARb/7wEY/+wBL//vATH/7wEz/+8BNf/sATf/7QE9/9MBQf/WAUL/7QFF/9UAGwAG//QADf/4AA//2gAU/+sAJP/PAEH/0ABC/9kAS//uAGD/7ABl//QAc//TAHb/+AC0/+wAtv/tAQj/7wEW/+4BGP/rAR//+wEv/+8BMf/vATP/7wE1/+wBN//tAT3/0wFB/9YBQv/sAUX/1QAdAAb/8wAN//YAD//YABT/6gAk/84AQf/PAEL/1wBL/+0AYP/qAGX/8wBz/9IAdv/3ALT/6wC2/+sBCP/uARb/7QEY/+oBG//7AR3/+wEf//oBL//uATH/7gEz/+4BNf/rATf/7AE9/84BQf/VAUL/6gFF/9QAEgAG//UADf/4ABT/5QAk/+YAQf/YAEL/4QBg/+wAZf/0AHP/6wB2//EAg//rAIX/5wCG/+cA1v/oANj/6gFB/+oBQv/zAUX/6wAfAAb/+AAP/+IAFP/WACT/zwBB/9EAQv/aAEv/9QBd//AAX//1AGD/+QBl//kAc//UALT/8wC2//MA1f/7ANv/8wEI//cBFv/2ARj/8wEb/+0BHf/tAR//7gEv//YBMf/2ATP/9gE1//MBN//0AT3/2QFB/9YBQv/fAUX/1QAeAAb/9wAP/+IAFP/VACT/0ABB/9IAQv/aAEv/9ABd//AAX//1AGD/+ABl//oAc//VALT/8gC2//MA2//zAQj/9wEW//YBGP/yARv/7QEd/+0BH//tAS//9gEx//YBM//2ATX/8wE3//QBPf/bAUH/1gFC/98BRf/WACIABv/2AA3/9gAU/8sAJP/kAEH/zwBC/9MAYP/UAGX/9AB2/80Al//iAJr/4wCb/+MAn//iAKL/4wCp/+IArP/jAK3/4wCv/+cAuv/iAMD/4QDJ/+EAz//iANH/4QDT/+EA2//rAOn/uwDwABUA9v/hAQD/+gEE//sBI//hASX/3gE9/+ABRf/0ACEABv/4AA3/9wAU/8wAJP/nAEH/1gBC/9UAYP/VAGX/9QB2/84Al//jAJr/4wCb/+QAn//jAKL/5ACp/+MArP/jAK3/5ACv/+cAuv/jAMD/4gDJ/+IAz//jANH/4gDT/+IA2//tAOn/vADwABUA9v/iAQD/+wEj/+EBJf/fAT3/+QFF//QAEAAG//MADf/5AA//+gAU/+QAJP/RAEH/0gBC/9oAYP/cAGX/9gBz/98Adv/3ANv/9wE9/9oBQf/YAUL/8QFF/9cAFAAG//oAFP/sACT/4gA7/+QAQf/TAEL/2wBg/94Ac//wAIP/7gCF/+kAhv/pAIf/7gDW/+kA2P/rAPAACQEJ/+EBPf/rAUH/8wFD/+EBRf/qABAABv/yAA3/+AAP//kAFP/iACT/0gBB/9IAQv/aAGD/3ABl//YAc//eAHb/9gDb//YBPf/YAUH/2AFC//ABRf/XADkADf/yABT/ywAv/5UAQv/zAFL/7QBT/+0AVf/sAFf/7QBg/9MAZf/yAHb/ywB+/+MAh//bAJf/uwCa/70Am//CAJ//uwCi/8QAqP/tAKn/uwCs/70Arf/CAK//twCw//cAsf/3ALP/9wC6/7oAwP+7AMn/uwDP/7oA0f+7ANP/ugDa//QA2//6AN3/7QDo/8IA6f+9AOv/7QDt/+0A7//uAPAALQDy/+0A9v+7APr/7QD8/+0A/v/vAQD/1AEE/9kBBv/n",
    "AQz/9wEO//cBEv/3ASD/9AEj/7sBJf+4ASr/7AFD/9QAOwAN//AAD//gACT/zwBB/80AQv/jAEv/+ABO//oAT//6AGD/2wBl//oAc//SAHb/6gCX/+0Amv/tAJv/7QCf/+0Aov/tAKP/+QCl//oApv/5AKn/7gCs/+0Arf/uAK//9wCw/+8Asf/vALP/7wC0/+kAtv/pALr/7QDA/+4Ayf/tAM//7QDR/+0A0//tANX/+QDX//kA2f/5AOn/1gD2/+4BCP/wAQr/6wEM/+8BDv/vARL/7wEW/+sBGP/pASP/7QEl//YBL//rATH/6wEz/+sBNf/pATf/6gE9/9MBQf/WAUL/+gFD//YBRf/UAB8AUv/1AFP/9QBV//QAV//1AHb/5ACX/+kAmv/0AJ//6gCp/+oArP/0AK3/+wCv/9sAsf/7ALr/5wDA/+gAyf/oAM//5wDR/+gA0//oANkAFgDd//UA7f/1APAAIgDy//UA9v/oAPz/9QEG//MBI//nASX/6gEq//UBQ/+yAEsADf/hABT/ywAv/5oAS//rAFL/uQBT/7kAVf+5AFf/uQBd/8gAX//HAGD/1QBz//MAdv/OAH7/wgCH/9UAlv/wAJf/uACa/7wAm//EAJ//uACi/8cAqP/FAKn/uACs/7wArf/CAK//tQCw/8YAsf/GALP/0wC0/98Atv/sALr/uADA/7YAyf+2AM//uADR/7YA0/+2ANr/9ADd/7gA6P/FAOn/wADr/78A7f+5AO//wwDy/7kA9v+2APr/yAD8/7kA/v/TAQD/uQEB/94BBP/BAQb/vQEI//MBCv/gAQz/zQEO/88BEv/HARb/4wEY/+QBG//QAR3/0AEf/9YBIP/SASP/tQEl/7UBKv+4AS//3gEx/94BM//eATX/3wE3/+MBQf/mAUL/4QFD/9oANwAN//AAD//eACT/0QBB/9AAQv/ZAEv/9QBg/9wAZf/4AHP/1AB2/+8Al//zAJr/8wCb//MAn//zAKL/9ACj//YApv/6AKn/8wCs//MArf/0AK//+gCw//EAsf/xALP/8QC0/+sAtv/rALr/8wDA//MAyf/zAM//8wDR//MA0//zANf/9wDZ//kA6f/qAPb/8wEG//MBCP/xAQz/8QEO//MBEv/xARb/6wEY/+oBI//zASX/9AEv/+wBMf/sATP/7AE1/+sBN//qAT3/2QFB/9gBQv/7AUP/7wFF/9YAFwAG//EADf/2AA//8wAU/+QAJP/SAEH/0gBC/9oAYP/pAGX/8ABz/90Adv/wAJb/+gCl//sAqP/7ANX/+QDb//sA6//7AO//+wD6//sBPf/YAUH/2QFC/+wBRf/XABEABv/yAA3/9wAP//UAFP/mACT/0QBB/9IAQv/bAGD/6wBl//EAc//eAHb/8QCl//cA1f/1AT3/2gFB/9oBQv/tAUX/1wAXAAb/8QAN//YAD//zABT/5AAk/9EAQf/SAEL/2gBg/+kAZf/wAHP/3QB2/+8Alv/6AKX/+gCo//sA1f/4ANv/+wDr//sA7//7APr/+wE9/9cBQf/ZAUL/7AFF/9cAFAAG//gAFP/WACT/7gAv//sAQf/hAEL/5ABg//IAZf/5AHP/9AB2//AAg//wAIX/6wCG/+oA1v/rANj/7gDa/+8A2//2AUH/8gFC//IBRf/zACAABv/7ABT/0QAk/+AAQf/SAEL/2ABg/+MAZf/5AHb/1gCX//QAmv/1AJv/9QCf//QAov/2AKn/9ACs//UArf/2AK//+wC6//UAwP/0AMn/9ADP//UA0f/0ANP/9ADb//IA6f/kAPAAHgD2//QBI//0ASX/8QE9/90BQv/4AUX/7gAgAAb/+gAU/9AAJP/iAEH/0gBC/9cAYP/gAGX/+AB2/9QAl//xAJr/8QCb//IAn//xAKL/8gCp//EArP/xAK3/8gCv//cAuv/xAMD/8QDJ//AAz//xANH/8ADT//EA2//xAOn/3ADwACAA9v/w",
    "ASP/8AEl/+4BPf/fAUL/+wFF//AAHgAN//UAJP/SAEH/0QBC/9sAYP/bAGX/+QBz/+kAdv/kAJf/6wCa/+sAm//sAJ//6wCi/+wAqf/rAKz/6wCt/+wAr//4ALr/6wDA/+oAyf/qAM//6wDR/+oA0//qAOn/2AD2/+oBI//qASX/7QE9/9sBQf/pAUX/2gAeAA3/9AAk/9IAQf/RAEL/2gBg/9sAZf/5AHP/6QB2/+QAl//qAJr/6wCb/+sAn//qAKL/7ACp/+oArP/rAK3/7ACv//gAuv/rAMD/6gDJ/+oAz//rANH/6gDT/+oA6f/YAPb/6gEj/+oBJf/tAT3/2QFB/+kBRf/ZAB8ADf/0ACT/0wBB/9IAQv/aAGD/2wBl//kAc//pAHb/5ACX/+sAmv/rAJv/7ACf/+sAov/sAKn/6wCs/+sArf/sAK//+AC6/+sAwP/qAMn/6gDP/+sA0f/qANP/6gDp/9cA8AAIAPb/6gEj/+oBJf/tAT3/3AFB/+kBRf/cABYAFP/VACT/0wAv//YAO//YAD3/1ABB/9MAQv/aAHP/6AB2//QAg//0AIX/7gCG/+8A1v/vANj/8QDa//MA2//5AQX/8wEJ/9EBPf/bAUH/3wFC/+EBRf/YAB8ABv/0AA//4gAU/9UAJP/QAEH/0QBC/9kAS//1AF3/9ABf//gAYP/1AGX/9gBz/9QAdv/6ALT/9QC2//YA2//vAQj/9wEW//gBGP/1ARv/7wEd/+8BH//vAS//+AEx//gBM//4ATX/9gE3//YBPf/WAUH/1wFC/98BRf/VACAABv/7ABT/0QAk/98AQf/SAEL/2ABg/+MAZf/5AHb/1gCX//QAmv/1AJv/9QCf//QAov/2AKn/9ACs//UArf/2AK//+wC6//UAwP/0AMn/9ADP//UA0f/0ANP/9ADb//IA6f/kAPAAFwD2//QBI//0ASX/8QE9/9wBQv/5AUX/7gAgAAb/+wAU/9EAJP/fAEH/0gBC/9gAYP/jAGX/+QB2/9YAl//0AJr/9QCb//YAn//0AKL/9gCp//QArP/1AK3/9gCv//sAuv/1AMD/9ADJ//QAz//1ANH/9ADT//QA2//yAOn/5ADwABcA9v/0ASP/9AEl//EBPf/cAUL/+QFF/+4AIAAG//oAFP/RACT/4QBB/9EAQv/XAGD/4ABl//kAdv/UAJf/8QCa//IAm//yAJ//8QCi//IAqf/xAKz/8gCt//IAr//3ALr/8QDA//EAyf/xAM//8QDR//EA0//xANv/8QDp/90A8AAZAPb/8QEj//ABJf/uAT3/3QFC//sBRf/wACAABv/6ABT/0QAk/90AQf/SAEL/2ABg/+EAZf/5AHb/1QCX//IAmv/zAJv/8wCf//IAov/0AKn/8gCs//MArf/zAK//+AC6//MAwP/yAMn/8gDP//MA0f/yANP/8gDb//EA6f/eAPAAGQD2//IBI//yASX/7wE9/+ABQv/6AUX/7wABAGsAFQAXABkAGgAbABwAHgAnACsAMQA1ADsAPQBHAEsATQBdAF8AfgCEAIUAhgCVAJYAmQCaAJsAnACfAKAAoQCiAKQApQCmAKcAqACpAKoAqwCsAK0ArwCxALIAswC0ALUAtgC4AL4AwADCAMQAxQDHAMkAzQDUANUA1gDXANgA2QDgAOEA4gDkAOUA5gDnAOgA6QDrAO8A8ADxAPQA9gD6AP4BAAEBAQQBBQEGAQgBCQEKAQwBDgEQARIBEwEWARgBGwEdAR8BIAEjASUBLwExATMBNQE3AAKl9gAEAACg5KNsAI0AkgAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA",
    "AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA/+wAAP/x/+j/4v/r//P/6P/u/+sAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA",
    "AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAP/b/9n/5QAA/+D/4f/p/9f/6P/fAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAP/N/+//5v/PAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAP/LAAAAAAAA/98AAP+g/+L/qv+zAAD/pAAA/8v/6f/1//IAAAAAAAAAAAAAAAAAAAAA/+oAAP/JAAAAAP/W//n/1f/N/93/9P/1AAAAAAAA/9f/5QAA//f/9//2//f/+P/1//f/+AAAAAAAAP/1AAD/9//3//gAAP/z//P/8v/0/77/v//5//j/9//3//j/9//3/+oAAAAAAAAAAAAAAAAAAAAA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AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA",
    "AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAD/4gAAAAD/2gAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAP/rAAAAAP/6AAD/5QAAAAAAAP/1AAAAAAAAAAAAAP/7AAAAAAAAAAAAAAAAAAAAAAAAAAD/2QAAAAAAAAAAAAAAAAAAAAAAAAAAAAD/9v/1AAAAAP/1AAAAAAAAAAAAAP/1AAAAAAAAAAAAAAAAAAAAAAAAAAAAAP/5AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAD/+AAAAAAAAAAAAAAAAAAAAAD/3QAA/9QAAP/c/90AAAAAAAAAAAAAAAAAAAAAAAAAAAAA/+IAAAAA/+oAAP/0/+8AAP/vAAD/+QAAAAD/9gAAAAD/7gAAAAAAAAAAAAD/6QAAAAD/5P/t/+P/9QAAAAAAAAAA/9oAAP/iAAAAAAAAAAAAAAAA//MAAAAA/+v/7QAAAAD/7gAAAAAAAAAAAAD/7gAAAAAAAAAAAAAAAAAA/+0AAAAAAAD/6wAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA/93/2wAAAAAAAAAAAAAAAAAA/9YAAP/PAAD/2//cAAAAAAAAAAAAAAAAAAAAAAAAAAAAAP/bAAAAAP/mAAD/7//qAAD/6wAA//gAAAAA//IAAAAA/+kAAAAAAAAAAAAA/+IAAAAA/97/6v/d//QAAAAAAAAAAP/VAAD/3QAAAAAAAAAAAAAAAP/tAAAAAP/n/+kAAAAA/+oAAAAAAAAAAAAA/+kAAAAAAAAAAAAAAAAAAP/oAAAAAAAA/+YAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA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AAAAAAAA/9T/1v/V/9n/7AAA/9YAAP/x/9j/9f/b//IAAAAA/+QAAAAAAAAAAAAAAAAAAAAAAAAAAAAA/9EAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAD/0f/aAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA/+n/7//6/90AAP/vAAAAAAAAAAAAAAAA//oAAAAAAAAAAAAAAAAAAAAAAAD/+gAAAAD/+wAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAP/4AAAAAAAAAAAAAP/6AAAAAAAA//sAAP/7AAAAAAAA//sAAP/7AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAP/V/9b/1f/Z/+wAAP/WAAAAAP/dAAD/2wAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAD/+QAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAD/1P/XAAAAAAAA",
    "AAAAAAAAAAD/2gAA/9sAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA//oAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA/9X/1wAAAAAAAAAAAAAAAAAA/9sAAP/cAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAP/6AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAP/X/9gAAAAAAAAAAAAAAAAAAP/gAAD/2wAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAD/+AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAD/1P/YAAAAAAAAAAAAAAAAAAD/0QAA/9gAAP/2AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAP/7AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA/8//0AAAAAAAAAAAAAAAAAAA/9QAAP/ZAAD/9gAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAD/+wAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAP/T/9MAAAAAAAAAAAAAAAAAAP/VAAD/2QAA//YAAAAAAAAAAAAAAAAAAAAAAAAAAAAA",
    "AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA//oAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAD/0//UAAAAAAAAAAAAAAAAAAD/2gAA/9sAAP/2AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA/9z/2wAAAAAAAAAAAAAAAAAAAAAAAP/5AAD/4//kAAAAAAAAAAAAAAAAAAAAAAAAAAAAAP/pAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA//cAAAAA//MAAP/1//kAAAAAAAAAAP/gAAD/5gAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAD/+AAA/+H/4gAAAAAAAAAAAAAAAAAAAAAAAAAAAAD/4AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAP/xAAAAAP/uAAD/7v/4AAAAAAAAAAD/2wAA/+IAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAP/i/+MAAAAAAAAAAAAAAAAAAAAAAAAAAAAA/9wAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAD/8QAAAAD/7gAA/+r/+AAAAAAAAAAA/9wAAP/bAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAD/4v/jAAAAAAAAAAAAAAAAAAAAAAAAAAAAAP/hAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA",
    "AAAAAAAA/+8AAAAA/+wAAP/s//kAAAAAAAAAAP/fAAD/+wAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAP/YAAD/2wAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA//MAAP/1AAAAAAAAAAD/+gAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAD/2P/YAAAAAAAAAAAAAAAAAAD/0AAA/9gAAP/5AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAP/4AAD/+QAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA/83/zgAAAAAAAAAAAAAAAAAA/9MAAP/ZAAD/+QAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAD/+AAA//kAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAP/S/9IAAAAAAAAAAAAAAAAAAP/TAAD/2QAA//kAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA//gAAP/5AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAD/0f/SAAAAAAAAAAAAAAAAAAD/1gAA/9oAAP/5AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAP/5AAD/+QAAAAAAAAAAAAAAAAAAAAAAAAAA",
    "AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA/9b/1gAAAAAAAAAAAAAAAAAA/9kAAP/aAAD/+QAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAD/+QAA//kAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAP/a/9kAAAAAAAAAAAAAAAAAAP/sAAD/3AAA//YAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAD/2AAA/9sAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA//sAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA/9b/1wAAAAAAAAAAAAAAAAAA/9oAAP/bAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAP/6AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAP/V/9gAAAAAAAAAAAAAAAAAAP/cAAD/3AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAD/+wAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA",
    "AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAD/2//bAAAAAAAAAAAAAAAAAAAAAAAA/9gAAP/W//gAAAAAAAAAAAAAAAAAAAAAAAAAAAAA/+0AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAD/8AAAAAAAAAAAAAD/+QAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA//D/8QAAAAD/8AAAAAAAAAAAAAD/8AAAAAAAAAAAAAAAAAAAAAAAAAAAAAD/8wAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA/93/6AAAAAAAAAAAAAAAAAAA/9AAAP/ZAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAD/8gAA/+kAAAAAAAAAAP/zAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAP/M/84AAAAAAAAAAAAAAAAAAAAAAAD/2gAA/9b/+AAAAAAAAAAAAAAAAAAAAAAAAAAAAAD/7QAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAP/xAAAAAAAAAAAAAP/5AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAD/8f/xAAAAAP/xAAAAAAAAAAAAAP/xAAAAAAAAAAAAAAAAAAAAAAAAAAAAAP/0AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAD/6v/yAAAAAAAAAAAAAAAAAAD/2wAA/9wAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA//oAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA/9b/1gAAAAAAAAAAAAAAAAAA/90AAP/cAAAAAP/jAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA//YAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAP/5AAD/+QAAAAAAAAAAAAAAAAAAAAAAAP/2//YAAAAA//YAAAAAAAAAAAAA//YAAAAAAAAAAAAAAAAAAAAAAAAAAAAA//kAAAAAAAAAAAAAAAAAAAAAAAAAAAAA",
    "AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAP/d/90AAAAAAAAAAAAAAAAAAP/YAAD/2gAAAAD/4wAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAP/1AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAD/+QAA//kAAAAAAAAAAAAAAAAAAAAAAAD/9f/2AAAAAP/1AAAAAAAAAAAAAP/1AAAAAAAAAAAAAAAAAAAAAAAAAAAAAP/4AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAD/1v/XAAAAAAAAAAAAAAAAAAD/3AAA/9sAAAAA/+MAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAD/9QAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA//cAAP/4AAAAAAAAAAAAAAAAAAAAAAAA//b/9QAAAAD/9QAAAAAAAAAAAAD/9QAAAAAAAAAAAAAAAAAAAAAAAAAAAAD/+QAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA/9v/2wAAAAAAAAAAAAAAAAAAAAAAAAAAAAD/4//kAAAAAAAAAAAAAAAAAAAAAAAAAAAAAP/ZAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA/+0AAAAA/+oAAP/q//kAAAAAAAAAAP/fAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAADAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA/+P/5AAAAAAAAAAAAAAAAAAAAAAAAAAAAAD/3wAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAP/vAAAAAP/sAAD/7f/5AAAAAAAAAAD/3gAA/+YAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAD/2gAA/9sAAP/2AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA",
    "AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA/9v/2gAAAAAAAAAAAAAAAAAA/9IAAP/ZAAD/9gAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAD/+wAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAP/Q/9EAAAAAAAAAAAAAAAAAAP/VAAD/2QAA//YAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA//oAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAD/1P/VAAAAAAAAAAAAAAAAAAAAAAAA/94AAP/x//UAAAAAAAAAAAAAAAAAAAAAAAAAAAAA/+cAAP/oAAAAAAAAAAAAAAAAAAAAAAAA//r/+wAAAAD/5gAAAAAAAAAAAAD/7gAAAAD/9AAAAAAAAAAAAAAAAAAA/94AAAAAAAAAAAAAAAAAAAAAAAAAAAAA/+X/5gAAAAD/5gAAAAAAAAAAAAD/5gAAAAAAAAAAAAAAAAAAAAAAAAAAAAD/6QAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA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AAD/8gAA//UAAAAAAAAAAP/5AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAP/T/9QAAAAAAAAAAAAAAAAAAP/RAAD/2QAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA//IAAP/1AAAAAAAAAAD/+AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAD/zf/PAAAAAAAAAAAAAAAAAAAAAAAA/+AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA",
    "//YAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA/9gAAP/bAAD/+QAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAD/+gAA//kAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAP/Z/9kAAAAAAAAAAAAAAAAAAP/bAAD/2wAA//kAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA//kAAP/5AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAD/3f/cAAAAAAAAAAAAAAAAAAAAAAAA/9QAAP/N/9EAAAAAAAAAAAAAAAAAAAAAAAAAAAAA/9MAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAD/4QAAAAAAAAAAAAD/6QAAAAAAAAAAAAAAAAAAAAAAAAAA//MAAAAAAAAAAAAAAAAAAAAAAAAAAAAA/+H/4gAAAAD/4QAAAAAAAAAAAAD/4QAAAAAAAAAAAAAAAAAAAAAAAAAAAAD/5AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA/+D/7gAAAAAAAAAAAAAAAAAAAAAAAP/XAAD/zf/RAAAAAAAAAAAAAAAAAAAAAAAAAAAAAP/TAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA/+EAAAAAAAAAAAAA/+kAAAAAAAAAAAAAAAAAAAAAAAAAAP/zAAAAAAAAAAAAAAAAAAAAAAAAAAAAAP/h/+IAAAAA/+IAAAAAAAAAAAAA/+EAAAAAAAAAAAAAAAAAAAAAAAAAAAAA/+UAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAP/bAAD/2wAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAD/9wAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA",
    "AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAD/2//bAAAAAAAAAAAAAAAAAAAAAAAA/90AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAD/3QAAAAD/7gAA/9kAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA/90AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA/+sAAAAAAAAAAAAAAAAAAAAA/9sAAP/bAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAP/1AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAP/Z/9oAAAAAAAAAAAAAAAAAAAAAAAD/7AAA/83/zQAAAAAAAAAAAAAAAAAAAAAAAAAAAAD/zAAA/6kAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAP++AAAAAAAAAAAAAP+6AAAAAP/RAAD/9wAAAAAAAAAAAAD/0gAAAAAAAAAAAAAAAAAAAAAAAAAAAAD/u/+9AAAAAP++AAAAAAAAAAAAAP++AAAAAAAAAAAAAAAAAAD/9wAAAAAAAP+/AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAD/2wAA/+cAAAAA/90AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAD/7AAAAAAAAAAAAAD/7gAAAAAAAP/w//D/6QAAAAAAAAAA/9kAAP/bAAAAAAAAAAAAAAAAAAAAAAAA/+3/7AAAAAD/7AAAAAAAAAAAAAD/7AAAAAAAAAAAAAAAAAAA/+8AAAAAAAD/7QAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAD/2AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAP+nAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA/+4AAAAAAAAAAAAA/9sAAAAAAAAAAP/mAAAAAAAAAAAAAP+zAAAAAAAAAAAAAAAAAAAAAAAAAAAAAP/n/+4AAAAA/+8AAAAAAAAAAAAA/+4AAAAAAAAAAAAAAAAAAAAAAAAAAAAA//cAAAAAAAAAAAAA",
    "AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA/83/2QAAAAAAAAAAAAAAAAAAAAAAAAAAAAD/0gAA/6oAAAAA/90AAAAAAAAAAAAAAAAAAAAAAAAAAP+2AAAAAAAAAAAAAP+1AAAAAP+2/+v/uf/UAAAAAAAAAAD/0wAA/9YAAAAAAAAAAAAAAAD/3AAAAAD/tf+4AAAAAP+4AAAAAAAAAAAAAP+2AAAAAAAAAAAAAAAAAAD/ygAAAAAAAP/DAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAD/3gAA/98AAAAA//kAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAD/8QAAAAAAAAAAAAD/+QAAAAAAAP/x//f/7wAAAAAAAAAA/9sAAP/fAAAAAAAAAAAAAAAAAAAAAAAA//P/8gAAAAD/8QAAAAAAAAAAAAD/8QAAAAAAAAAAAAAAAAAA//AAAAAAAAD/9QAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA/9n/3AAAAAAAAAAAAAAAAAAA/9oAAP/cAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAP/7AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAP/Y/9kAAAAAAAAAAAAAAAAAAP/bAAD/3AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAD/+wAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAD/2v/aAAAAAAAAAAAAAAAAAAD/3QAA/9sAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA//kAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA",
    "AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA/9X/2AAAAAAAAAAAAAAAAAAA/9kAAP/cAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAP/7AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAP/X/9gAAAAAAAAAAAAAAAAAAAAAAAD/4wAA/+cAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA/+sAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA/9kAAP/ZAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA//QAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAD/8wAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA//T/9AAAAAD/8wAAAAAAAAAAAAD/8wAAAAAAAAAAAAAAAAAAAAAAAAAAAAD/9gAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA/9v/8gAAAAAAAAAAAAAAAAAAAAAAAP/ZAAD/1v/4AAAAAAAAAAAAAAAAAAAAAAAAAAAAAP/tAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA/+8AAAAAAAAAAAAA//kAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAP/w//AAAAAA//AAAAAAAAAAAAAA/+8AAAAAAAAAAAAAAAAAAAAAAAAAAAAA//MAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAP/c//QAAAAAAAAAAAAAAAAAAP/mAAD/4QAAAAD/3AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAP/qAAAAAAAAAAAAAP/0AAAAAAAAAAAAAAAAAAAAAAAAAAD/5QAAAAAAAAAAAAAAAAAAAAAAAAAAAAD/6v/rAAAAAP/qAAAAAAAAAAAAAP/qAAAAAAAAAAAAAAAAAAAAAAAAAAAAAP/tAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA",
    "AAAAAAAAAAAAAAAAAAD/2//cAAAAAAAAAAAAAAAAAAD/4wAA/+EAAAAA/9wAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAD/6gAAAAAAAAAAAAD/9AAAAAAAAAAAAAAAAAAAAAAAAAAA/+UAAAAAAAAAAAAAAAAAAAAAAAAAAAAA/+r/6gAAAAD/6gAAAAAAAAAAAAD/6gAAAAAAAAAAAAAAAAAAAAAAAAAAAAD/7QAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA/9n/2gAAAAAAAAAAAAAAAAAA/+4AAP/hAAAAAP/cAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA/+kAAAAAAAAAAAAA//QAAAAAAAAAAAAAAAAAAAAAAAAAAP/kAAAAAAAAAAAAAAAAAAAAAAAAAAAAAP/q/+oAAAAA/+kAAAAAAAAAAAAA/+kAAAAAAAAAAAAAAAAAAAAAAAAAAAAA/+0AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAP/b/+EAAAAAAAAAAAAAAAAAAP/pAAD/2wAA/94AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA/+YAAAAAAAAAAP/IAAAAAP/kAAD/yv/UAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAD/2//eAAAAAAAAAAAAAAAAAAD/0QAA/9gAAP/2AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAP/7AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA/8//zwAAAAAAAAAAAAAAAAAA/9gAAP/aAAD/9gAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAD/+wAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAP/W/9cAAAAAAAAAAAAAAAAAAAAAAAD/2QAA",
    "/9kAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAD/9AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAP/0AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAD/9P/0AAAAAP/0AAAAAAAAAAAAAP/0AAAAAAAAAAAAAAAAAAAAAAAAAAAAAP/2AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAD/2//kAAAAAAAAAAAAAAAAAAAAAAAA/9kAAP/ZAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA//QAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAD/9AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA//T/9AAAAAD/9AAAAAAAAAAAAAD/9AAAAAAAAAAAAAAAAAAAAAAAAAAAAAD/9gAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA/9v/5AAAAAAAAAAAAAAAAAAAAAAAAP/ZAAD/2QAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAP/0AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA//QAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAP/0//QAAAAA//QAAAAAAAAAAAAA//QAAAAAAAAAAAAAAAAAAAAAAAAAAAAA//YAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAP/b/+QAAAAAAAAAAAAAAAAAAAAAAAD/2AAA/9b/+AAAAAAAAAAAAAAAAAAAAAAAAAAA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",
})

local function decodeFontBase64(data)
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
        local dir = "novaui"
        local ttfPath = dir .. "/Espial-Regular15.ttf"
        if not isfile(ttfPath) then
            local bytes = decodeFontBase64(FONT_DATA_B64)
            assert(type(bytes) == "string" and #bytes > 1000, "font data decode failed")
            writefile(ttfPath, bytes)
        end
        local ttfUrl = getcustomasset(ttfPath)
        local faces = {}
        for _, item in ipairs(weights) do
            faces[#faces + 1] = { name = item[1], weight = item[2], style = "normal", assetId = ttfUrl }
        end
        local json = game:GetService("HttpService"):JSONEncode({ name = "Espial", faces = faces })
        writefile(dir .. "/Espial.json", json)
        local familyUrl = getcustomasset(dir .. "/Espial.json")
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
        warn("[NovaUI] Espial font failed to load, using BuilderSans: " .. tostring(fonts))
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
    info = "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",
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
            writefile(pathPath, decodeFontBase64(b64))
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
