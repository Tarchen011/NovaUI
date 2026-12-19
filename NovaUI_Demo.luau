--[[
    NovaUI Demo — an example panel built with the NovaUI library.
    ------------------------------------------------------------------------------
    Put NovaUI.luau in your executor workspace (or keep the LIB_PATH below pointing
    at it) and execute this script.  Everything below shows the common features:
    tabs with Lucide icons, sections, sliders, toggles, dropdowns (search / multi),
    segmented control, password input, keybind recorder, progress bar, tooltips,
    confirm modal, typed toasts, themes, config saving and custom icons.
--]]

-- Path to the library: a file in your executor workspace ("NovaUI.luau") or a raw GitHub URL.
-- If nothing is found locally, the demo falls back to the raw GitHub URL below.
local LIB_PATH = "NovaUI.luau"
local RAW_URL = "https://raw.githubusercontent.com/Tarchen011/NovaUI/main/NovaUI.luau"

local function loadNovaUI()
    local src
    local candidates = { LIB_PATH, "NovaUI.luau", "novaui/NovaUI.luau", RAW_URL }
    for _, path in ipairs(candidates) do
        if string.match(path, "^https?://") then
            local ok, body = pcall(function()
                return game:HttpGet(path)
            end)
            if ok and type(body) == "string" and #body > 1000 then
                src = body
                break
            end
        else
            local ok, content = pcall(readfile, path)
            if ok and type(content) == "string" and #content > 1000 then
                src = content
                break
            end
        end
    end
    if not src then
        error("[NovaUI Demo] NovaUI.luau not found — put NovaUI.luau in your executor workspace or set LIB_PATH to a raw GitHub URL")
    end
    local fn, err = loadstring(src, "NovaUI.luau")
    if not fn then
        error("[NovaUI Demo] NovaUI.luau compile error: " .. tostring(err))
    end
    local lib = fn()
    if type(lib) ~= "table" or type(lib.CreateWindow) ~= "function" then
        error("[NovaUI Demo] NovaUI.luau did not return the library table")
    end
    return lib
end

local NovaUI = loadNovaUI()
local genv = (typeof(getgenv) == "function" and getgenv()) or _G
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")

local function tabIcon(kind, fallbackGlyph)
    local url = NovaUI.Icons and NovaUI.Icons[kind]
    if url then
        return { Image = url }
    end
    return { Icon = fallbackGlyph }
end

local LocalPlayer = Players.LocalPlayer

local function getHumanoid()
    local char = LocalPlayer.Character
    if not char then
        return nil
    end
    return char:FindFirstChildOfClass("Humanoid")
end

local Window = NovaUI:CreateWindow({
    Title = "Nova Panel",
    Subtitle = "custom UI library  ·  icons + themes",
    ToggleKey = Enum.KeyCode.RightShift,
    Config = "novaui/demo_config.json",
    MaxToasts = 4,
})

local infJump = false
UserInputService.JumpRequest:Connect(function()
    if infJump then
        local h = getHumanoid()
        if h then
            h:ChangeState(Enum.HumanoidStateType.Jumping)
        end
    end
end)

-- Main tab ---------------------------------------------------------
local mainTab = Window:AddTab("Main", tabIcon("house", "★"))
local quick = mainTab:AddSection("Quick Actions")
quick:AddButton({
    Name = "Send test notification",
    Description = "Shows a toast in the bottom-right corner",
    Callback = function()
        Window:Notify({ Title = "NovaUI", Text = "Hello! This panel was drawn with Instance.new only." })
    end,
})
quick:AddButton({
    Name = "Print my position",
    Description = "Reads your character position and shows it as a toast",
    Callback = function()
        local char = LocalPlayer.Character
        local pos = char and char:GetPivot().Position
        if pos then
            Window:Notify({ Type = "info", Title = "Position", Text = string.format("X %.1f   Y %.1f   Z %.1f", pos.X, pos.Y, pos.Z) })
        else
            Window:Notify({ Type = "warning", Title = "Position", Text = "No character found" })
        end
    end,
})

local move = mainTab:AddSection("Movement")
move:AddSlider({
    Name = "Walk Speed",
    Min = 16, Max = 200, Step = 1, Default = 16,
    Tooltip = "Drag the bar, or click the number to type an exact value",
    Callback = function(v)
        local h = getHumanoid()
        if h then
            h.WalkSpeed = v
        end
    end,
})
move:AddSlider({
    Name = "Jump Power",
    Min = 50, Max = 300, Step = 5, Default = 50,
    Tooltip = "Jump power (5 per step)",
    Callback = function(v)
        local h = getHumanoid()
        if h then
            h.UseJumpPower = true
            h.JumpPower = v
        end
    end,
})
move:AddToggle({
    Name = "Infinite Jump",
    Default = false,
    Tooltip = "Keep jumping while holding Space",
    Callback = function(v)
        infJump = v
    end,
})

local hud = mainTab:AddSection("Progress & Modal")
local progress = hud:AddProgressBar({
    Name = "Demo Progress",
    Default = 65,
    Min = 0, Max = 100,
    Tooltip = "Animated progress bar — AddProgressBar",
})
hud:AddButton({
    Name = "Progress +10%",
    Description = "Animates the bar to its next value (wraps at 100)",
    Callback = function()
        local v = progress:Get() + 10
        if v > 100 then
            v = 0
        end
        progress:Set(v)
    end,
})
hud:AddButton({
    Name = "Open confirm dialog",
    Description = "Animated modal with Confirm / Cancel",
    Tooltip = "Window:Confirm({ Title, Text, OnYes, OnNo, Danger })",
    Callback = function()
        Window:Confirm({
            Title = "Reset demo settings?",
            Text = "This restores every control to its default value and clears the saved config file.",
            ConfirmText = "Reset",
            CancelText = "Cancel",
            Danger = true,
            OnYes = function()
                Window:ResetConfig()
                Window:Notify({ Type = "success", Title = "Reset complete", Text = "Every control is back to its default." })
            end,
            OnNo = function()
                Window:Notify({ Type = "info", Title = "Cancelled", Text = "Nothing was changed." })
            end,
        })
    end,
})

-- Interface tab ----------------------------------------------------
local uiTab = Window:AddTab("Interface", tabIcon("interface", "⚙"))
local appearance = uiTab:AddSection("Appearance")

local themeLabels = {}
local themeLabelToKey = {}
for _, key in ipairs(NovaUI.ThemeOrder) do
    local pal = NovaUI.Themes[key]
    local label = (pal and pal.Label) or key
    themeLabels[#themeLabels + 1] = label
    themeLabelToKey[label] = key
end
local startPalette = NovaUI.Themes[Window.ThemeName or NovaUI.DefaultTheme] or NovaUI.Themes.midnight
local themeDrop = appearance:AddDropdown({
    Name = "UI Theme",
    Flag = "Interface/Appearance/UI Theme",
    Items = themeLabels,
    Default = startPalette.Label or "Midnight",
    Tooltip = "Switch the UI palette: Midnight, Daylight, or high-contrast pairs like Black × Yellow",
    Callback = function(label)
        if Window.LoadingConfig then
            return
        end
        local key = themeLabelToKey[label]
        if key then
            Window:SetTheme(key)
            Window:Notify({ Type = "info", Title = "Theme changed", Text = "Palette: " .. tostring(label) })
        end
    end,
})
appearance:AddColorPicker({
    Name = "Accent Color",
    Tooltip = "Pick the accent colour used across the whole panel",
    Callback = function(color)
        Window:SetAccent(color)
    end,
})
local seeThrough = appearance:AddSlider({
    Name = "See-through",
    Suffix = "%",
    Min = 0, Max = 80, Step = 5, Default = 10,
    Tooltip = "How see-through the panel is — click the number to type",
    Callback = function(v)
        Window:SetOpacity(v / 100, true)
    end,
})
appearance:AddKeybind({
    Name = "Toggle Panel",
    Default = Enum.KeyCode.RightShift,
    Tooltip = "Click, then press any key to record a new toggle key",
    Callback = function(key)
        Window.ToggleKey = key
        if not Window.LoadingConfig then
            Window:Notify({ Type = "info", Title = "Toggle key updated", Text = "Press " .. key.Name .. " to show or hide the panel." })
        end
    end,
})

local examples = uiTab:AddSection("Elements")
local quality = examples:AddDropdown({
    Name = "Quality Preset",
    Items = { "Ultra", "High", "Medium", "Low", "Potato", "Cinematic" },
    Default = "High",
    Searchable = true,
    SearchPlaceholder = "Search presets...",
    Tooltip = "Searchable dropdown — type to filter the list",
    Callback = function(v)
        if not Window.LoadingConfig then
            Window:Notify({ Type = "info", Title = "Dropdown", Text = "Selected: " .. tostring(v) })
        end
    end,
})
local modules = examples:AddDropdown({
    Name = "Modules",
    Items = { "Speed", "Jump", "ESP", "Fly", "Godmode", "Auto Farm" },
    Default = { "Speed", "Jump" },
    Multi = true,
    Searchable = true,
    Placeholder = "Select modules...",
    SearchPlaceholder = "Search modules...",
    Tooltip = "Multi-select + search — pick as many as you like",
    Callback = function(list)
        if not Window.LoadingConfig then
            Window:Notify({
                Type = "info",
                Title = "Modules",
                Text = #list > 0 and ("Selected: " .. table.concat(list, ", ")) or "Nothing selected",
            })
        end
    end,
})
local shadowSeg = examples:AddSegmented({
    Name = "Shadow Quality",
    Items = { "Off", "Mid", "High" },
    Default = "High",
    Tooltip = "Segmented control — one tap to switch",
    Callback = function(v)
        if not Window.LoadingConfig then
            Window:Notify({ Type = "info", Title = "Segment", Text = "Shadow quality: " .. tostring(v) })
        end
    end,
})
local nickname = examples:AddInput({
    Name = "Nickname",
    Placeholder = "Type a name...",
    Tooltip = "Regular text input (saved to config)",
})
local password = examples:AddInput({
    Name = "Password",
    Password = true,
    Placeholder = "Enter password...",
    Tooltip = "Masked input — press Show to reveal what you typed",
})
examples:AddToggle({
    Name = "Show FPS (demo)",
    Default = false,
    Tooltip = "Toggle with a success / warning toast demo",
    Callback = function(v)
        if not Window.LoadingConfig then
            Window:Notify({
                Type = v and "success" or "warning",
                Title = "Toggle",
                Text = v and "Enabled" or "Disabled",
            })
        end
    end,
})

-- About tab --------------------------------------------------------
local aboutTab = Window:AddTab("About", tabIcon("info", "◆"))
local about = aboutTab:AddSection("NovaUI")
about:AddParagraph({
    Title = "A small UI library written from scratch",
    Text = "Every element is created with Instance.new — no external library. Add icons with Icon = \"★\" or Image = \"rbxassetid://...\", switch colour palettes with Window:SetTheme(\"contrast-yellow\") (normal, light, and high-contrast themes built in). Tab icons: house, sliders-horizontal and info from Lucide (lucide.dev, ISC License). Drag the title bar (mouse or touch) to move the panel, drag any edge or corner to resize it, hover controls for tooltips, click the number on a slider to type, use the search box to filter tabs, press the toggle key to hide/show, or hit the minus button to minimize. The minimized pill can be dragged too. Settings, colours, theme, size and positions are saved automatically.",
})
about:AddDivider()
about:AddButton({
    Name = "Reset saved settings",
    Description = "Restores defaults and clears novaui/demo_config.json",
    Callback = function()
        Window:Confirm({
            Title = "Reset saved settings?",
            Text = "All controls, colours, theme and positions will go back to their defaults.",
            ConfirmText = "Reset",
            CancelText = "Cancel",
            Danger = true,
            OnYes = function()
                Window:ResetConfig()
                Window:Notify({ Type = "success", Title = "Config reset", Text = "Defaults restored and saved." })
            end,
        })
    end,
})
about:AddButton({
    Name = "Close panel",
    Description = "Hide the window (reopen with your toggle key)",
    Callback = function()
        Window:Close()
    end,
})

-- Expose + cleanup -------------------------------------------------
genv.NovaUI = NovaUI
genv.__NovaDemoWindow = Window
genv.__NovaDemoSliders = { seeThrough = seeThrough }
genv.__NovaDemoControls = {
    theme = themeDrop,
    progress = progress,
    quality = quality,
    modules = modules,
    shadowSeg = shadowSeg,
    nickname = nickname,
    password = password,
    seeThrough = seeThrough,
}
genv.__NovaUI_Destroy = function()
    pcall(function()
        Window:Destroy()
    end)
    genv.__NovaDemoWindow = nil
    genv.__NovaDemoSliders = nil
    genv.__NovaDemoControls = nil
end
if type(STATE) == "table" and type(STATE.onCleanup) == "function" then
    STATE.onCleanup(function()
        pcall(genv.__NovaUI_Destroy)
    end)
end
