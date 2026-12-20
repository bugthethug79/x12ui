--[[

v1 x11 ui lib
@nulare on discord

UILib.new(<string> identity, <Vector2> size) -> UILib

UILib:Tab(<string> name) -> tabName
UILib:Section(<tabName>, <string> name) -> sectionName
UILib:CreateSettingsTab(<string> customName) -> tabName, settingsSection, themingSection, controlsSection, configsSection

Every control returns a handle (see "Handles" below):
UILib:Checkbox(<tabName>, <sectionName>, <string> label, <boolean> defaultValue, <function> callback) -> handle
UILib:Slider(<tabName>, <sectionName>, <string> label, <number> defaultValue, <function> callback, <number> min, <number> max, <number> step, <string> appendix) -> handle
UILib:Choice(<tabName>, <sectionName>, <string> label, <table> defaultValue, <function | nil> callback, <table> choices, <boolean> multi) -> handle
UILib:Colorpicker(<tabName>, <sectionName>, <string> label, <table[3]> defaultValue, <function | nil> callback) -> handle
UILib:Keybind(<tabName>, <sectionName>, <string> label, <string(Keycode)> defaultValue, <function | nil> callback, <string: 'Hold', 'Toggle', 'Always'> mode) -> handle
UILib:Button(<tabName>, <sectionName>, <string> label, <function> callback) -> handle
UILib:Label(<tabName>, <sectionName>, <string> text) -> handle

Handles
  handle:Get()                       -> checkbox boolean, slider number, choice {choices} (a copy),
                                        colorpicker Color3, keybind key name, label text
  handle:Set(value, silent)          -> true if accepted. Checked like a default; calls the callback
                                        if the value changed, unless silent is true. Colorpickers take
                                        a Color3 or {r, g, b}; keybinds a key name ('f', 'unbound');
                                        labels text. A choice also takes a single string.
  handle:SetVisible(bool) / IsVisible()      hidden controls take no space; hidden keybinds still fire
  handle:SetDisabled(bool) / IsDisabled()    dimmed, ignores the mouse, keybinds stop firing
  handle:SetCallback(fn)
  handle:Remove()                            deletes the control (safe from its own callback)
  handle:GetFlag() / SetFlag(name)           the control's name in configs, see below
  handle:SetSaved(bool)                      false leaves the control out of configs
  Choice:   handle:SetChoices({choices}, keepSelection)   e.g. a live player list. Selected choices
                                                          that still exist stay selected unless
                                                          keepSelection is false. GetChoices()
  Slider:   handle:SetRange(min, max, step)  value is clamped and snapped to fit
  Keybind:  handle:SetMode(mode) / GetMode() / GetState()  GetState: held / toggled on right now
  Button:   handle:Press() / SetText(text)
A control that couldn't be created (missing section) returns a handle that does nothing.

Flags: every control but labels is registered as "Tab/Section/Label" (duplicates get " #2").
UILib:GetControl(<string> flag) -> handle or nil
UILib:GetValue(<string> flag) -> value (as handle:Get) or nil
UILib:GetFlags() -> {flag}, in menu order

Configs: JSON files in the Matcha workspace, under 'x11 configs/<identity>/' by default.
The settings tab has a Configs section (create, save, load, delete, load on start).
UILib:SaveConfig(<string> name) -> ok, err
UILib:LoadConfig(<string> name) -> ok, err      changed controls get their callback
UILib:DeleteConfig(<string> name) -> ok
UILib:ListConfigs() -> {name}
UILib:SetAutoloadConfig(<string | nil> name) / GetAutoloadConfig() -> name or nil
UILib:LoadAutoloadConfig() -> ok               call once, after every control is created
UILib:GetConfig() -> {flag = value}             ApplyConfig(values) -> applied, skipped
UILib:SetConfigFolder(<string> folder) / GetConfigFolder()
Saved: checkboxes, sliders, choices, colorpickers, keybinds (key and mode). Not saved: buttons,
labels, controls with SetSaved(false). Flags come from names, so renaming a tab, section or
control makes configs forget that control's value (it is skipped with a warning).

UILib:ToggleMenu(boolean)
UILib:IsMouseOverUI() -> boolean       -- cursor is over the window, an open dropdown or the colorpicker
UILib:ForceInput(<number> seconds)     -- ignore menu clicks for a moment
UILib:SetInputBlocking(boolean)        -- no effect: Matcha cannot block physical input to Roblox (kept for compatibility)

Game input is never blocked: clicks, keys and camera all keep working in game
while the menu is open, including clicks made on the menu itself.

The window can be resized by dragging the grip in its bottom-right corner.
Minimum size is set by myGui._min_w / myGui._min_h (default 200 x 150).

Tabs scroll when their content is taller than the window: drag the scrollbar on the right,
click its track to jump, or use PageUp / PageDown while the cursor is over the content.
UILib:Step()
UILib:Destroy()

Example usage:
-- Matcha's require can't see the readfile workspace and loadstring drops return values,
-- so run the file and use the global UILib it defines:
loadstring(readfile('x11-colorpicker-fixed.lua'))()
local myGui = UILib.new('chatgpthaxx', Vector2.new(320, 380))

local visualsTab = myGui:Tab('Visuals')
local espSection = myGui:Section(visualsTab, 'General')
myGui:Checkbox(visualsTab, espSection, 'Master', false, function(state)
    printl('ESP:', state)
end)
myGui:Slider(visualsTab, espSection, 'Distance', 2500, function(value)
    printl('ESP distance:', value)
end, 100, 2500, 100, ' studs')

local playerEspSection = myGui:Section(visualsTab, 'Players')
myGui:Checkbox(visualsTab, playerEspSection, 'BBox', false, function(state)
    printl('BBox:', state)
end)
myGui:Checkbox(visualsTab, playerEspSection, 'Name', false, function(state)
    printl('Name:', state)
end)
myGui:Checkbox(visualsTab, playerEspSection, 'Distance', false, function(state)
    printl('Distance:', state)
end)
myGui:Choice(visualsTab, playerEspSection, 'Flags', {}, function(values)
    printl('Flags:', table.concat(values, ', '))
end, {'Health', 'Humanoid state'}, true)
myGui:Colorpicker(visualsTab, playerEspSection, 'Box color', {255, 0, 0}, nil)
myGui:Keybind(visualsTab, playerEspSection, 'Toggle', 'mb', nil, 'Toggle')

-- handles: change a control from code, refresh a list
local masterToggle = myGui:Checkbox(visualsTab, espSection, 'Master (via handle)', false, nil)
masterToggle:Set(true)
local targets = myGui:Choice(visualsTab, espSection, 'Target', {}, nil, {}, false)
targets:SetChoices({'player1', 'player2'})

myGui:CreateSettingsTab()
local running = true
myGui:Button(visualsTab, playerEspSection, 'Unload', function()
    running = false
end)
myGui:LoadAutoloadConfig() -- after every control exists
while running do
    myGui:Step()
    wait(0.0015)
end
myGui:Destroy()

]]

UILib = {}
UILib.__index = UILib

ESP_FONTSIZE = 7 -- works great with ProggyClean

BLACK = Color3.new(0, 0, 0)

local myPlayer = game:GetService('Players').LocalPlayer
local myMouse = myPlayer:GetMouse()

local function clamp(x, a, b)
    if x > b then
        return b
    elseif x < a then
        return a
    else
        return x
    end
end

local function color3fromHSV(h, s, v)
    local i = math.floor(h * 6)
    local f = h * 6 - i
    local p = v * (1 - s)
    local q = v * (1 - f * s)
    local t = v * (1 - (1 - f) * s)
    i = i % 6

    local r, g, b
    if i == 0 then r, g, b = v, t, p
    elseif i == 1 then r, g, b = q, v, p
    elseif i == 2 then r, g, b = p, v, t
    elseif i == 3 then r, g, b = p, q, v
    elseif i == 4 then r, g, b = t, p, v
    else r, g, b = v, p, q end

    return {r * 255, g * 255, b * 255}
end

-- inverse of color3fromHSV: {r, g, b} in 0-255 -> h, s, v in 0-1
local function hsvFromRGB(rgb)
    local r, g, b = (rgb[1] or 0) / 255, (rgb[2] or 0) / 255, (rgb[3] or 0) / 255
    local maxC = math.max(r, g, b)
    local minC = math.min(r, g, b)
    local d = maxC - minC

    local h = 0
    if d > 0 then
        if maxC == r then
            h = ((g - b) / d) % 6
        elseif maxC == g then
            h = (b - r) / d + 2
        else
            h = (r - g) / d + 4
        end
        h = h / 6
    end

    local s = maxC > 0 and d / maxC or 0
    return h, s, maxC
end

local function unit(x)
    return math.max(0, math.min(1, x))
end

local DROPDOWN_ROW_H = 20

-- Layering. Matcha does NOT keep creation order between drawings that share a ZIndex, so every
-- drawing gets an explicit layer: without this, tab buttons and controls can end up hidden
-- behind the window background. Menu drawings use 11-19, which leaves 0-10 free for your own
-- script's drawings (ESP boxes, outlines, text) to stack in layers below the menu. Popups
-- (dropdown lists, the colour picker) start at 100 so they always draw on top of the window.
-- Each list follows the order of that element's drawings.
local LAYERS = {
    window = { 12, 12, 11, 12, 13, 13, 13, 13, 13, 13, 13, 12, 13 }, -- crust, border, base, navbar, title, 6 grip dots, scroll track, thumb
    tab = { 13, 14, 15, 16 },                                         -- backdrop, shadow, cursor, text
    section = { 13, 14, 14, 16 },                                     -- backdrop, crust, border, title
    checkbox = { 16, 17, 18, 19 },                                    -- outline, check, shadow, label
    slider = { 16, 17, 18, 19, 19 },                                  -- outline, fill, fill shadow, value, label
    choice = { 17, 16, 19, 19, 19 },                                  -- outline, fill, values, arrow, label
    colorpicker = { 17, 16, 18, 19 },                                 -- outline, fill, shadow, label
    button = { 17, 16, 19 },                                          -- outline, fill, text
    key = { 19, 17, 16, 19 },                                         -- label, outline, fill, text
    label = { 19 },                                                   -- text
}
local POPUP_ZINDEX = 100        -- popup background
local POPUP_FRAME_ZINDEX = 101  -- popup strokes, title bar, hover row, scroll track
local POPUP_TOP_ZINDEX = 103    -- popup text and scroll thumb
local GRADIENT_ZINDEX = 110     -- colour picker gradients: 110 + segment index (stacked)
local GRADIENT_SHADE_ZINDEX = 200 -- black value overlay on top of the saturation gradient
local CURSOR_ZINDEX = 300       -- colour picker cursors

-- sets drawings[i].ZIndex = layers[i] (or fallback where the list is shorter)
local function applyLayers(drawings, layers, fallback)
    for i, drawing in ipairs(drawings) do
        drawing.ZIndex = (layers and layers[i]) or fallback or 0
    end
end

local KEY_MODES = { Hold = true, Toggle = true, Always = true }
local GENERIC_MODIFIERS = { shift = true, ctrl = true, alt = true }

-- theme presets for the settings tab, shown in THEME_PRESET_ORDER. Colours are {r, g, b}.
-- innerStroke = window / title bar strokes, outerStroke = section borders, crust = outlines and fills.
local THEME_PRESETS = {
    X11 = { accent = {255, 128, 0}, base = {38, 38, 38}, innerStroke = {26, 26, 26}, outerStroke = {77, 77, 77}, crust = {0, 0, 0} },
    X12 = { accent = {255, 179, 234}, base = {38, 38, 38}, innerStroke = {26, 26, 26}, outerStroke = {255, 255, 255}, crust = {23, 23, 23} },
    Nord = { accent = {135, 206, 235}, base = {49, 54, 60}, innerStroke = {72, 80, 90}, outerStroke = {61, 66, 73}, crust = {88, 96, 106} },
    Dracula = { accent = {243, 67, 54}, base = {40, 44, 59}, innerStroke = {64, 71, 89}, outerStroke = {29, 31, 45}, crust = {72, 73, 95} },
    Catppuccin = { accent = {240, 160, 200}, base = {48, 47, 63}, innerStroke = {72, 71, 89}, outerStroke = {63, 62, 80}, crust = {33, 32, 44} },
}
local THEME_PRESET_ORDER = { 'X11', 'X12', 'Nord', 'Dracula', 'Catppuccin' }

-- shortens text to fit maxWidth pixels, ending it with '...'
local fitCache, fitCacheSize = {}, 0
local function fitText(str, maxWidth)
    str = tostring(str)
    local key = str .. '\0' .. maxWidth
    local fitted = fitCache[key]
    if fitted then
        return fitted
    end

    fitted = str
    if UILib._GetTextBounds(str) > maxWidth then
        -- start from the 7px-per-character estimate, then trim until the measured text fits
        local keep = math.min(#str, math.floor(maxWidth / ESP_FONTSIZE))
        while keep > 0 and UILib._GetTextBounds(str:sub(1, keep) .. '...') > maxWidth do
            keep = keep - 1
        end
        fitted = keep > 0 and (str:sub(1, keep) .. '...') or '...'
    end

    fitCacheSize = fitCacheSize + 1
    if fitCacheSize > 2000 then -- resizing the window makes a new width every frame
        fitCache, fitCacheSize = {}, 0
    end
    fitCache[key] = fitted
    return fitted
end

-- decimal places needed to write x exactly (0.05 -> 2), capped at 6
local function decimalPlaces(x)
    local text = (string.format('%.6f', math.abs(x)):gsub('0+$', ''))
    local dot = text:find('.', 1, true)
    return dot and (#text - dot) or 0
end

-- rounds value to min + n * step and trims float noise, so 0.1 steps show 0.3, not 0.30000000000000004
local function snapToStep(value, min, max, step)
    local snapped = min + math.floor((value - min) / step + 0.5) * step
    snapped = math.max(min, math.min(max, snapped))
    local places = math.max(decimalPlaces(step), decimalPlaces(min))
    return tonumber(string.format('%.' .. places .. 'f', snapped))
end

local function getViewportSize()
    local ok, size = pcall(function()
        return workspace.CurrentCamera.ViewportSize
    end)
    if ok and size then
        return size
    end
end

local function libWarn(...)
    if warn then warn('[x11]', ...) else print('[x11]', ...) end
end

-- run a user callback without letting an error in it kill the caller's Step loop
local function safeCall(callback, ...)
    if type(callback) ~= 'function' then
        return
    end
    local ok, err = pcall(callback, ...)
    if not ok then
        libWarn('callback error:', tostring(err))
    end
end

local function isRGB(value)
    return type(value) == 'table' and type(value[1]) == 'number' and type(value[2]) == 'number' and type(value[3]) == 'number'
end

local function getMousePos()
    return Vector2.new(myMouse.X, myMouse.Y) 
end

-- drawn height of each control, used to decide whether it fits inside the scroll viewport
local ITEM_HEIGHTS = {
    checkbox = 14,
    slider = 37,
    choice = 37,
    colorpicker = 14,
    key = 20,
    button = 20,
    label = 7,
}

local function lerp(a, b, t)
    return a + (b - a) * t
end

local function undrawAll(drawingsTable)
    for _, drawing in pairs(drawingsTable) do
        drawing.Visible = false
    end
end

local function destroyAllDrawings(drawingsTable)
    for _, drawing in ipairs(drawingsTable) do
        drawing:Remove()
    end
end

function UILib.new(name, size)
    repeat -- iskeypressed is halting our matcha menu button
        wait(1/9999)
    until isrbxactive()

    local self = setmetatable({}, UILib)

    -- input
    self._inputs = {
        ['m1'] = { id = 0x01, held = false, click = false },
        ['m2'] = { id = 0x02, held = false, click = false },
        ['mb'] = { id = 0x04, held = false, click = false },
        ['unbound'] = { id = 0x08, held = false, click = false },
        ['tab'] = { id = 0x09, held = false, click = false },
        ['enter'] = { id = 0x0D, held = false, click = false },
        ['shift'] = { id = 0x10, held = false, click = false },
        ['ctrl'] = { id = 0x11, held = false, click = false },
        ['alt'] = { id = 0x12, held = false, click = false },
        ['pause'] = { id = 0x13, held = false, click = false },
        ['capslock'] = { id = 0x14, held = false, click = false },
        ['esc'] = { id = 0x1B, held = false, click = false },
        ['space'] = { id = 0x20, held = false, click = false },
        ['pageup'] = { id = 0x21, held = false, click = false },
        ['pagedown'] = { id = 0x22, held = false, click = false },
        ['end'] = { id = 0x23, held = false, click = false },
        ['home'] = { id = 0x24, held = false, click = false },
        ['left'] = { id = 0x25, held = false, click = false },
        ['up'] = { id = 0x26, held = false, click = false },
        ['right'] = { id = 0x27, held = false, click = false },
        ['down'] = { id = 0x28, held = false, click = false },
        ['insert'] = { id = 0x2D, held = false, click = false },
        ['delete'] = { id = 0x2E, held = false, click = false },
        ['0'] = { id = 0x30, held = false, click = false },
        ['1'] = { id = 0x31, held = false, click = false },
        ['2'] = { id = 0x32, held = false, click = false },
        ['3'] = { id = 0x33, held = false, click = false },
        ['4'] = { id = 0x34, held = false, click = false },
        ['5'] = { id = 0x35, held = false, click = false },
        ['6'] = { id = 0x36, held = false, click = false },
        ['7'] = { id = 0x37, held = false, click = false },
        ['8'] = { id = 0x38, held = false, click = false },
        ['9'] = { id = 0x39, held = false, click = false },
        ['a'] = { id = 0x41, held = false, click = false },
        ['b'] = { id = 0x42, held = false, click = false },
        ['c'] = { id = 0x43, held = false, click = false },
        ['d'] = { id = 0x44, held = false, click = false },
        ['e'] = { id = 0x45, held = false, click = false },
        ['f'] = { id = 0x46, held = false, click = false },
        ['g'] = { id = 0x47, held = false, click = false },
        ['h'] = { id = 0x48, held = false, click = false },
        ['i'] = { id = 0x49, held = false, click = false },
        ['j'] = { id = 0x4A, held = false, click = false },
        ['k'] = { id = 0x4B, held = false, click = false },
        ['l'] = { id = 0x4C, held = false, click = false },
        ['m'] = { id = 0x4D, held = false, click = false },
        ['n'] = { id = 0x4E, held = false, click = false },
        ['o'] = { id = 0x4F, held = false, click = false },
        ['p'] = { id = 0x50, held = false, click = false },
        ['q'] = { id = 0x51, held = false, click = false },
        ['r'] = { id = 0x52, held = false, click = false },
        ['s'] = { id = 0x53, held = false, click = false },
        ['t'] = { id = 0x54, held = false, click = false },
        ['u'] = { id = 0x55, held = false, click = false },
        ['v'] = { id = 0x56, held = false, click = false },
        ['w'] = { id = 0x57, held = false, click = false },
        ['x'] = { id = 0x58, held = false, click = false },
        ['y'] = { id = 0x59, held = false, click = false },
        ['z'] = { id = 0x5A, held = false, click = false },
        -- ['lwin'] = { id = 0x5B, held = false, click = false },
        -- ['rwin'] = { id = 0x5C, held = false, click = false },
        ['numpad0'] = { id = 0x60, held = false, click = false },
        ['numpad1'] = { id = 0x61, held = false, click = false },
        ['numpad2'] = { id = 0x62, held = false, click = false },
        ['numpad3'] = { id = 0x63, held = false, click = false },
        ['numpad4'] = { id = 0x64, held = false, click = false },
        ['numpad5'] = { id = 0x65, held = false, click = false },
        ['numpad6'] = { id = 0x66, held = false, click = false },
        ['numpad7'] = { id = 0x67, held = false, click = false },
        ['numpad8'] = { id = 0x68, held = false, click = false },
        ['numpad9'] = { id = 0x69, held = false, click = false },
        ['multiply'] = { id = 0x6A, held = false, click = false },
        ['add'] = { id = 0x6B, held = false, click = false },
        ['separator'] = { id = 0x6C, held = false, click = false },
        ['subtract'] = { id = 0x6D, held = false, click = false },
        ['decimal'] = { id = 0x6E, held = false, click = false },
        ['divide'] = { id = 0x6F, held = false, click = false },
        ['f1'] = { id = 0x70, held = false, click = false },
        ['f2'] = { id = 0x71, held = false, click = false },
        ['f3'] = { id = 0x72, held = false, click = false },
        ['f4'] = { id = 0x73, held = false, click = false },
        ['f5'] = { id = 0x74, held = false, click = false },
        ['f6'] = { id = 0x75, held = false, click = false },
        ['f7'] = { id = 0x76, held = false, click = false },
        ['f8'] = { id = 0x77, held = false, click = false },
        ['f9'] = { id = 0x78, held = false, click = false },
        ['f10'] = { id = 0x79, held = false, click = false },
        ['f11'] = { id = 0x7A, held = false, click = false },
        ['f12'] = { id = 0x7B, held = false, click = false },
        ['numlock'] = { id = 0x90, held = false, click = false },
        ['scrolllock'] = { id = 0x91, held = false, click = false },
        ['lshift'] = { id = 0xA0, held = false, click = false },
        ['rshift'] = { id = 0xA1, held = false, click = false },
        ['lctrl'] = { id = 0xA2, held = false, click = false },
        ['rctrl'] = { id = 0xA3, held = false, click = false },
        ['lalt'] = { id = 0xA4, held = false, click = false },
        ['ralt'] = { id = 0xA5, held = false, click = false },
        ['semicolon'] = { id = 0xBA, held = false, click = false },
        ['plus'] = { id = 0xBB, held = false, click = false },
        ['comma'] = { id = 0xBC, held = false, click = false },
        ['minus'] = { id = 0xBD, held = false, click = false },
        ['period'] = { id = 0xBE, held = false, click = false },
        ['slash'] = { id = 0xBF, held = false, click = false },
        ['tilde'] = { id = 0xC0, held = false, click = false },
        ['lbracket'] = { id = 0xDB, held = false, click = false },
        ['backslash'] = { id = 0xDC, held = false, click = false },
        ['rbracket'] = { id = 0xDD, held = false, click = false },
        ['quote'] = { id = 0xDE, held = false, click = false },
    }

    self._active_tab = nil
    self._open = true
    self._base_opacity = 0
    self._dragging = false
    self._drag_offset = Vector2.new(0, 0)
    self._resizing = false
    self._resize_offset = Vector2.new(0, 0)
    self._min_w = 200
    self._min_h = 150
    self._grip_size = 14
    self._scrollbar_w = 4       -- width of the scrollbar track
    self._scroll_step = 30      -- unused: Matcha has no mouse wheel input (kept for compatibility)
    self._scroll_dragging = false
    self._scroll_drag_offset = 0
    self._active_dropdown = nil
    self._dropdown_max_rows = 8 -- longer lists scroll (scrollbar, PageUp / PageDown)
    self._active_colorpicker = nil
    self._clipboard_color = nil
    self._tick = os.clock()
    self._listening_item = nil -- the keybind waiting for a key, if any
    self._flags = {} -- flag -> control, see GetControl and the config functions
    self._config_folder = nil -- set by SetConfigFolder; defaults to 'x11 configs/<menu title>'
    self._destroyed = false
    self._in_step = false

    -- user
    self.identity = name
    self.x = 20
    self.y = 60
    self.w = size and size.x or 300
    self.h = size and size.y or 400

    -- theme
    self._color_accent = Color3.fromRGB(255, 127, 0)
    self._color_text = Color3.fromRGB(255, 255, 255)
    self._color_crust = Color3.fromRGB(0, 0, 0)
    self._color_border = Color3.fromRGB(25, 25, 25)
    self._color_surface = Color3.fromRGB(38, 38, 38)
    self._color_overlay = Color3.fromRGB(76, 76, 76)

    -- styling
    self._title_h = 25
    self._tab_h = 20
    self._padding = 6
    self._gradient_detail = 80

    -- menu base
    local base = Drawing.new('Square')
    base.Filled = true
    base.Color = self._color_surface

    local crust = Drawing.new('Square')
    crust.Filled = false
    crust.Thickness = 1
    crust.Color = self._color_crust

    local border = Drawing.new('Square')
    border.Filled = false
    border.Thickness = 1
    border.Color = self._color_border

    local navbar = Drawing.new('Square')
    navbar.Filled = true
    navbar.Color = self._color_border

    local title = Drawing.new('Text')
    title.Text = self.identity
    title.Outline = true
    title.Color = self._color_text

    self._tree = {
        ['_tabs'] = {},
        ['_drawings'] = { crust, border, base, navbar, title }
    }

    -- resize grip: six 2x2 dots in a staircase at the bottom-right corner (drawings 6-11)
    for _ = 1, 6 do
        local dot = Drawing.new('Square')
        dot.Filled = true
        dot.Color = self._color_overlay
        table.insert(self._tree['_drawings'], dot)
    end

    -- scrollbar: track (drawing 12) and thumb (drawing 13)
    local scrollTrack = Drawing.new('Square')
    scrollTrack.Filled = true
    scrollTrack.Color = self._color_crust
    table.insert(self._tree['_drawings'], scrollTrack)

    local scrollThumb = Drawing.new('Square')
    scrollThumb.Filled = true
    scrollThumb.Color = self._color_overlay
    table.insert(self._tree['_drawings'], scrollThumb)

    applyLayers(self._tree['_drawings'], LAYERS.window, 13)

    return self
end

-- Text width comes from Matcha's own TextBounds, measured on one hidden Text drawing and cached.
-- The height stays ESP_FONTSIZE: the layout is spaced around that value, and the real glyph
-- height (13 for the default font) would move every control.
local measureDrawing
local widthCache, widthCacheSize = {}, 0

function UILib._GetTextBounds(str)
    str = tostring(str)
    local width = widthCache[str]
    if not width then
        local ok, bounds = pcall(function()
            if not measureDrawing then
                measureDrawing = Drawing.new('Text')
                measureDrawing.Visible = false
            end
            measureDrawing.Text = str
            return measureDrawing.TextBounds
        end)
        width = (ok and bounds and bounds.X) or #str * ESP_FONTSIZE
        if widthCacheSize < 1000 then -- slider readouts produce many strings; don't grow forever
            widthCache[str] = width
            widthCacheSize = widthCacheSize + 1
        end
    end
    return width, ESP_FONTSIZE
end

function UILib._ReleaseTextMeasure()
    if measureDrawing then
        pcall(function() measureDrawing:Remove() end)
        measureDrawing = nil
    end
end

function UILib._IsMouseWithinBounds(origin, size)
    local mousePos = getMousePos()
    return mousePos.x >= origin.x and mousePos.x <= origin.x + size.x and mousePos.y >= origin.y and mousePos.y <= origin.y + size.y
end

function UILib:_RemoveDropdown()
    if self._active_dropdown then
        local dropdownDraws = self._active_dropdown['_drawings']

        destroyAllDrawings(dropdownDraws)
        self._active_dropdown = nil
    end
end

function UILib:_RemoveColorpicker()
    if self._active_colorpicker then
        local colorpickerDraws = self._active_colorpicker['_drawings']

        destroyAllDrawings(colorpickerDraws)
        self._active_colorpicker = nil
    end
end

-- Opens the dropdown list.
--   anchorPos / anchorH: the box it hangs from (top-left and height). Context menus pass the
--   mouse position and 0.
--   owner: the Choice item that owns the list. An owned list follows its box when the window
--   moves or scrolls, and closes when the box is no longer drawn (tab switch, scrolled away).
function UILib:_SpawnDropdown(default, choices, multi, callback, anchorPos, width, anchorH, owner)
    if self._active_dropdown then
        self:_RemoveDropdown()
    end

    local function square(filled, color)
        local d = Drawing.new('Square')
        d.Filled = filled
        d.Thickness = 1
        d.Color = color
        return d
    end

    local base = square(true, self._color_surface)
    local crust = square(false, self._color_crust)
    local border = square(false, self._color_border)
    local hover = square(true, self._color_border)
    local track = square(true, self._color_crust)
    local thumb = square(true, self._color_overlay)

    -- one text drawing per visible row; long lists reuse them while scrolling
    local visibleRows = math.max(1, math.min(#choices, self._dropdown_max_rows or 8))
    local drawings = { base, crust, border, hover, track, thumb }
    for _ = 1, visibleRows do
        local entry = Drawing.new('Text')
        entry.Outline = true
        entry.Color = self._color_text
        table.insert(drawings, entry)
    end

    local selected = {}
    for _, value in ipairs(default or {}) do
        selected[value] = true
    end

    local dropdown = {
        ['choices'] = choices, -- ordered list, shown and returned in this order
        ['selected'] = selected,
        ['multi'] = multi == true,
        ['callback'] = callback,
        ['anchor'] = anchorPos,
        ['anchorH'] = anchorH or 0,
        ['anchorSize'] = owner and Vector2.new(width, anchorH or 0) or nil,
        ['owner'] = owner,
        ['w'] = width,
        ['visibleRows'] = visibleRows,
        ['scroll'] = 0,
        ['_seen'] = true,
        ['_drawings'] = drawings
    }

    -- start scrolled so the first selected choice is in view
    for index, choice in ipairs(choices) do
        if selected[choice] then
            dropdown['scroll'] = math.max(0, math.min(#choices - visibleRows, index - 1))
            break
        end
    end

    -- base, crust, border, hover row, scroll track, scroll thumb, then one text per row
    applyLayers(drawings, {
        POPUP_ZINDEX, POPUP_FRAME_ZINDEX, POPUP_FRAME_ZINDEX, POPUP_FRAME_ZINDEX, POPUP_FRAME_ZINDEX, POPUP_TOP_ZINDEX,
    }, POPUP_TOP_ZINDEX)

    self._active_dropdown = dropdown
    self:_LayoutDropdown(dropdown)
end

-- Places the list under its anchor, or above it when there isn't room below, and keeps it on screen.
function UILib:_LayoutDropdown(dropdown)
    local w = dropdown['w']
    local h = dropdown['visibleRows'] * DROPDOWN_ROW_H + 4
    local anchor = dropdown['anchor']
    local pos = anchor + Vector2.new(0, dropdown['anchorH'])

    local viewport = getViewportSize()
    if viewport then
        if pos.y + h > viewport.y and anchor.y - h >= 0 then
            pos = Vector2.new(pos.x, anchor.y - h)
        end
        pos = Vector2.new(math.max(0, math.min(pos.x, viewport.x - w)), math.max(0, math.min(pos.y, viewport.y - h)))
    end

    dropdown['position'] = pos
    dropdown['h'] = h
end

function UILib:_SpawnColorpicker(default, colorLabel, callback, owner)
    if self._active_colorpicker then
        self:_RemoveColorpicker()
    end

    -- base
    local base = Drawing.new('Square')
    base.Filled = true
    base.Color = self._color_surface

    local crust = Drawing.new('Square')
    crust.Filled = false
    crust.Thickness = 1
    crust.Color = self._color_crust

    local border = Drawing.new('Square')
    border.Filled = false
    border.Thickness = 1
    border.Color = self._color_border

    local titleBar = Drawing.new('Square')
    titleBar.Filled = true
    titleBar.Color = self._color_border

    local label = Drawing.new('Text')
    label.Outline = true
    label.Color = self._color_text
    label.Text = colorLabel

    local preview = Drawing.new('Square')
    preview.Filled = true
    preview.Color = self._color_surface

    local drawings = { base, crust, border, titleBar, label, preview }

    -- gradients
    for _ = 1, self._gradient_detail * 3 do
        local segment = Drawing.new('Square')
        segment.Filled = true

        table.insert(drawings, segment)
    end

    -- cursors
    local cursorCrustPrimary = Drawing.new('Circle')
    cursorCrustPrimary.Filled = false
    cursorCrustPrimary.Thickness = 3
    cursorCrustPrimary.Radius = 6
    cursorCrustPrimary.NumSides = 20
    cursorCrustPrimary.Color = self._color_crust

    local cursorBasePrimary = Drawing.new('Circle')
    cursorBasePrimary.Filled = false
    cursorBasePrimary.Thickness = 1
    cursorBasePrimary.Radius = 6
    cursorBasePrimary.NumSides = 20
    cursorBasePrimary.Color = self._color_border

    local cursorBaseSecondary = Drawing.new('Square')
    cursorBaseSecondary.Filled = true
    cursorBaseSecondary.Color = self._color_border

    local cursorBorderSecondary = Drawing.new('Square')
    cursorBorderSecondary.Filled = false
    cursorBorderSecondary.Thickness = 1
    cursorBorderSecondary.Color = self._color_surface

    local cursorCrustSecondary = Drawing.new('Square')
    cursorCrustSecondary.Filled = false
    cursorCrustSecondary.Thickness = 1
    cursorCrustSecondary.Color = self._color_crust

    for _, cursor in ipairs{cursorBasePrimary, cursorCrustPrimary, cursorBaseSecondary, cursorCrustSecondary, cursorBorderSecondary} do
        table.insert(drawings, cursor)
    end

    -- start from the item's current colour. The picker keeps hue / saturation / value as 0-1
    -- fractions rather than screen positions, so moving or resizing the window can't shift them.
    local h, s, v = hsvFromRGB(default or {255, 255, 255})

    -- frame: base, crust, border, title bar, label, preview
    applyLayers(drawings, {
        POPUP_ZINDEX, POPUP_FRAME_ZINDEX, POPUP_FRAME_ZINDEX, POPUP_FRAME_ZINDEX, POPUP_TOP_ZINDEX, POPUP_FRAME_ZINDEX,
    })
    -- gradients: each segment covers part of the one before it, so they stack upward.
    -- Saturation (palette) and hue (slider) sit in different spots and share the same range;
    -- the black value overlay goes above the whole palette.
    local detail = self._gradient_detail
    for i = 1, detail do
        drawings[6 + i].ZIndex = GRADIENT_ZINDEX + i
        drawings[6 + detail + i].ZIndex = GRADIENT_SHADE_ZINDEX
        drawings[6 + detail * 2 + i].ZIndex = GRADIENT_ZINDEX + i
    end
    -- cursors, in table order: base primary, crust primary, base secondary, crust secondary,
    -- border secondary. Thick crust ring under the thin ring; square fill, then its two strokes.
    local cursorOffset = 6 + detail * 3
    drawings[cursorOffset + 1].ZIndex = CURSOR_ZINDEX + 1
    drawings[cursorOffset + 2].ZIndex = CURSOR_ZINDEX
    drawings[cursorOffset + 3].ZIndex = CURSOR_ZINDEX
    drawings[cursorOffset + 4].ZIndex = CURSOR_ZINDEX + 2
    drawings[cursorOffset + 5].ZIndex = CURSOR_ZINDEX + 1

    self._active_colorpicker = {
        ['callback'] = callback,
        ['_h'] = h,
        ['_s'] = s,
        ['_v'] = v,
        ['_drag'] = nil, -- 'palette' or 'hue' while a drag that started inside the picker is held
        ['owner'] = owner, -- the Colorpicker item; its value is watched for outside changes
        ['_value_ref'] = owner and owner['value'],
        ['_drawings'] = drawings
    }
end

function UILib:ToggleMenu(state)
    self._open = state == true
    -- keep the open-key keybind in step, so its next press toggles from the real state
    if self._open_key_item then
        self._open_key_item['state'] = self._open
    end
end

function UILib:IsMenuOpen()
    return self._open
end

function UILib:IsMouseOverUI()
    if not self._open then return false end
    if self._IsMouseWithinBounds(Vector2.new(self.x, self.y), Vector2.new(self.w, self.h)) then
        return true
    end
    if self._active_colorpicker and self._IsMouseWithinBounds(
        Vector2.new(self.x + self.w + self._padding * 2, self.y), Vector2.new(200, 170 + self._title_h)) then
        return true
    end
    local dropdown = self._active_dropdown
    if dropdown and dropdown['h'] and self._IsMouseWithinBounds(dropdown['position'], Vector2.new(dropdown['w'], dropdown['h'])) then
        return true
    end
    return false
end

-- Kept so existing scripts don't break, but it does nothing: Matcha's setrobloxinput only
-- controls input that Matcha itself sends, so there is no way to stop your own clicks and keys
-- reaching Roblox. (Calling setrobloxinput here would only interfere with other scripts.)
function UILib:SetInputBlocking(state)
    if state and not self._warned_input_blocking then
        self._warned_input_blocking = true
        libWarn('SetInputBlocking has no effect: Matcha cannot block physical input to Roblox')
    end
end

function UILib:ForceInput(seconds)
    self._passthrough_until = os.clock() + (seconds or 0.25)
end

-- returns name, or name #2, name #3... if one of the given entries already uses it
local function uniqueName(entries, name)
    local taken = {}
    for _, entry in ipairs(entries) do
        taken[entry['name']] = true
    end
    if not taken[name] then
        return name
    end
    local n = 2
    while taken[name .. ' #' .. n] do
        n = n + 1
    end
    return name .. ' #' .. n
end

function UILib:Tab(name)
    name = tostring(name or '')
    -- tabs are looked up by name, so a duplicate gets its own key (it still shows the name you
    -- gave). Use the returned value for its sections.
    local displayName = name
    name = uniqueName(self._tree['_tabs'], name)
    if name ~= displayName then
        libWarn('Tab "' .. displayName .. '" already exists; this one is "' .. name .. '" (use the returned value)')
    end

    local backdrop = Drawing.new('Square')
    backdrop.Color = self._color_border
    backdrop.Filled = true

    local shadow = Drawing.new('Square')
    shadow.Color = BLACK
    shadow.Filled = true

    local cursor = Drawing.new('Square')
    cursor.Color = self._color_accent
    cursor.Filled = true

    local text = Drawing.new('Text')
    text.Color = self._color_text
    text.Outline = true
    text.Text = displayName

    local tabDrawings = { backdrop, shadow, cursor, text }
    applyLayers(tabDrawings, LAYERS.tab, 16)

    table.insert(self._tree['_tabs'], {
        ['name'] = name,
        ['_sections'] = {},
        ['_drawings'] = tabDrawings
    })

    if self._active_tab == nil then
        self._active_tab = name
    end

    return name
end

function UILib:Section(tabName, name, fullWidth)
    name = tostring(name or '')
    for _, tab in ipairs(self._tree['_tabs']) do
        if tab['name'] == tabName then
            -- same idea as tabs: a duplicate section name in one tab gets its own key
            local displayName = name
            name = uniqueName(tab._sections, name)
            if name ~= displayName then
                libWarn('Section "' .. displayName .. '" already exists in tab "' .. tostring(tabName) .. '"; this one is "' .. name .. '" (use the returned value)')
            end

            local base = Drawing.new('Square')
            base.Filled = true
            base.Color = self._color_surface

            local crust = Drawing.new('Square')
            crust.Filled = false
            crust.Thickness = 1
            crust.Color = self._color_crust

            local border = Drawing.new('Square')
            border.Filled = false
            border.Thickness = 1
            border.Color = self._color_overlay

            local title = Drawing.new('Text')
            title.Text = displayName
            title.Outline = true
            title.Color = self._color_text

            local sectionDrawings = { base, crust, border, title }
            applyLayers(sectionDrawings, LAYERS.section, 16)

            local section = {
                ['name'] = name,
                ['fullWidth'] = fullWidth == true,
                ['_items'] = {},
                ['_drawings'] = sectionDrawings
            }

            table.insert(tab._sections, section)
            return name
        end
    end
    libWarn('Section "' .. name .. '": no tab named "' .. tostring(tabName) .. '"')
end

function UILib:_AddToSection(tabName, sectionName, itemType, value, callback, drawings, meta)
    applyLayers(drawings, LAYERS[itemType], 19)
    for _, tab in pairs(self._tree._tabs) do
        if tab.name == tabName then
            for _, section in pairs(tab._sections) do
                if section.name == sectionName then
                    local item = {
                        ['type'] = itemType,
                        ['value'] = value,
                        ['callback'] = callback,
                        ['_drawings'] = drawings
                    }

                    if meta then
                        for key, val in pairs(meta) do
                            item[key] = val
                        end
                    end

                    item['_section'] = section
                    table.insert(section._items, item)

                    -- every control except labels gets a flag: "tab/section/label", unique per menu.
                    -- Flags name the control in configs and in gui:GetControl(flag).
                    if itemType ~= 'label' then
                        local flag = tostring(tab.name) .. '/' .. tostring(section.name) .. '/' .. tostring(item['label'] or itemType)
                        if self._flags[flag] then
                            local n = 2
                            while self._flags[flag .. ' #' .. n] do
                                n = n + 1
                            end
                            flag = flag .. ' #' .. n
                        end
                        item['flag'] = flag
                        self._flags[flag] = item
                    end

                    item['handle'] = self:_MakeHandle(item)
                    return item
                end
            end
        end
    end

    -- nowhere to put it: say so, and remove its drawings (nothing else would ever clean them up)
    libWarn(itemType .. ' "' .. tostring(meta and meta['label'] or '') .. '": no section "' .. tostring(sectionName) .. '" in tab "' .. tostring(tabName) .. '"')
    destroyAllDrawings(drawings)
end

---------------------------------------------------------------------------------------------
-- Handles: every control constructor returns one. See the header for the full list.
---------------------------------------------------------------------------------------------

local SAVED_TYPES = { checkbox = true, slider = true, choice = true, colorpicker = true, key = true }

-- a handle for a control that couldn't be created: every method is a harmless no-op
local deadHandle = setmetatable({}, {
    __index = function()
        return function() end
    end,
})

local function toRGB(value)
    if typeof and typeof(value) == 'Color3' then
        return { math.floor(value.R * 255 + 0.5), math.floor(value.G * 255 + 0.5), math.floor(value.B * 255 + 0.5) }
    end
    if isRGB(value) then
        local rgb = {}
        for c = 1, 3 do
            rgb[c] = math.max(0, math.min(255, math.floor(value[c] + 0.5)))
        end
        return rgb
    end
end

-- the value a control's callback receives
local function callbackValue(item)
    if item['type'] == 'colorpicker' then
        return Color3.fromRGB(unpack(item['value']))
    end
    return item['value']
end

-- Validates value for the control and stores it. Returns true if it was accepted.
-- fire: 'changed' calls the callback only when the value changed, 'always' calls it regardless,
-- anything else (nil) never calls it.
function UILib:_SetItemValue(item, value, fire)
    local itemType = item['type']
    local old = item['value']
    local new

    if itemType == 'checkbox' then
        new = value == true
    elseif itemType == 'slider' then
        local number = tonumber(value)
        if not number then
            return false
        end
        new = snapToStep(number, item['min'], item['max'], item['step'])
    elseif itemType == 'choice' then
        if type(value) == 'string' or type(value) == 'number' then
            value = { value }
        end
        if type(value) ~= 'table' then
            return false
        end
        local wanted = {}
        for _, v in ipairs(value) do
            wanted[v] = true
        end
        new = {}
        for _, choice in ipairs(item['choices']) do
            if wanted[choice] and (item['multi'] or #new == 0) then
                table.insert(new, choice)
            end
        end
    elseif itemType == 'colorpicker' then
        new = toRGB(value)
        if not new then
            return false
        end
    elseif itemType == 'key' then
        local key = type(value) == 'string' and value:lower() or nil
        if not key or not self._inputs[key] then
            return false
        end
        new = key
    elseif itemType == 'label' then
        item['label'] = tostring(value)
        return true
    else
        return false
    end

    local changed
    if type(new) == 'table' then
        changed = type(old) ~= 'table' or #old ~= #new
        if not changed then
            for i = 1, #new do
                if old[i] ~= new[i] then
                    changed = true
                    break
                end
            end
        end
    else
        changed = old ~= new
    end

    item['value'] = new
    if itemType == 'choice' then
        -- an open list for this control shows the new selection
        local dropdown = self._active_dropdown
        if dropdown and dropdown['owner'] == item then
            local selected = {}
            for _, choice in ipairs(new) do
                selected[choice] = true
            end
            dropdown['selected'] = selected
        end
    end
    -- keybinds have no value callback: theirs reports the key's state, not the bound key
    if itemType ~= 'key' and (fire == 'always' or (fire == 'changed' and changed)) then
        safeCall(item['callback'], callbackValue(item))
    end
    return true
end

-- takes a removed control out of its section and deletes its drawings
function UILib:_FinishRemove(item)
    local section = item['_section']
    for index, other in ipairs(section and section['_items'] or {}) do
        if other == item then
            table.remove(section['_items'], index)
            break
        end
    end
    destroyAllDrawings(item['_drawings'])
    item['_drawings'] = {}
end

-- closes anything that belongs to item: its dropdown list, colour picker, slider drag, rebinding
function UILib:_ReleaseItem(item)
    local dropdown = self._active_dropdown
    if dropdown and dropdown['owner'] == item then
        self:_RemoveDropdown()
    end
    local picker = self._active_colorpicker
    if picker and picker['owner'] == item then
        self:_RemoveColorpicker()
    end
    if self._slider_drag == item then
        self._slider_drag = nil
    end
    if self._listening_item == item then
        item['_listening'] = false
        self._listening_item = nil
    end
end

function UILib:_MakeHandle(item)
    local gui = self
    local handle = {}

    -- current value: checkbox boolean, slider number, choice list of choices (a copy),
    -- colorpicker Color3, keybind key name, label text. Buttons return nil.
    function handle:Get()
        local value = item['value']
        if item['type'] == 'choice' then
            return { unpack(value) }
        elseif item['type'] == 'colorpicker' then
            return Color3.fromRGB(unpack(value))
        elseif item['type'] == 'label' then
            return item['label']
        end
        return value
    end

    -- Sets the value, checked like a default. Fires the callback if the value changed, unless
    -- silent is true. Keybinds take a key name ('f', 'rshift', 'unbound'); labels take text;
    -- colorpickers take a Color3 or {r, g, b}. Returns true if the value was accepted.
    function handle:Set(value, silent)
        if item['_removed'] then
            return false
        end
        local ok = gui:_SetItemValue(item, value, not silent and 'changed' or nil)
        if not ok then
            libWarn('Set on "' .. tostring(item['flag'] or item['label']) .. '": invalid value ' .. tostring(value))
        end
        return ok
    end

    function handle:SetVisible(visible)
        item['hidden'] = visible == false
        if item['hidden'] then
            gui:_ReleaseItem(item)
        end
    end

    function handle:IsVisible()
        return not item['hidden']
    end

    -- a disabled control is drawn dimmed, ignores the mouse, and (for keybinds) doesn't fire
    function handle:SetDisabled(disabled)
        item['disabled'] = disabled == true
        if item['disabled'] then
            gui:_ReleaseItem(item)
        end
    end

    function handle:IsDisabled()
        return item['disabled'] == true
    end

    function handle:SetCallback(callback)
        item['callback'] = callback
    end

    -- the flag names this control in configs and in gui:GetControl(flag)
    function handle:GetFlag()
        return item['flag']
    end

    -- renames the flag; returns false if another control already uses newFlag
    function handle:SetFlag(newFlag)
        newFlag = tostring(newFlag)
        if not item['flag'] or gui._flags[newFlag] then
            return false
        end
        gui._flags[item['flag']] = nil
        item['flag'] = newFlag
        gui._flags[newFlag] = item
        return true
    end

    -- leave this control out of saved configs (or put it back in)
    function handle:SetSaved(saved)
        item['_no_save'] = saved == false
    end

    function handle:Remove()
        if item['_removed'] then
            return
        end
        item['_removed'] = true
        gui:_ReleaseItem(item)
        if item['flag'] then
            gui._flags[item['flag']] = nil
        end
        if gui._in_step then
            -- removed from a callback while Step is drawing: hide it now, take it out after the frame
            item['hidden'] = true
            gui._remove_queue = gui._remove_queue or {}
            table.insert(gui._remove_queue, item)
            return
        end
        gui:_FinishRemove(item)
    end

    if item['type'] == 'choice' then
        -- Replaces the list of choices (a live player list, for example). Selected choices that
        -- still exist stay selected, unless keepSelection is false. Fires the callback if the
        -- selection changed.
        function handle:SetChoices(choices, keepSelection)
            if item['_removed'] or type(choices) ~= 'table' then
                return
            end
            local clean, known = {}, {}
            for _, choice in ipairs(choices) do
                if not known[choice] then
                    known[choice] = true
                    table.insert(clean, choice)
                end
            end
            item['choices'] = clean
            local dropdown = gui._active_dropdown
            if dropdown and dropdown['owner'] == item then
                gui:_RemoveDropdown() -- its rows were built for the old list
            end
            gui:_SetItemValue(item, keepSelection == false and {} or item['value'], 'changed')
        end

        function handle:GetChoices()
            return { unpack(item['choices']) }
        end
    elseif item['type'] == 'slider' then
        -- changes the range (and optionally step); the value is clamped and snapped to fit
        function handle:SetRange(min, max, step)
            min, max = tonumber(min), tonumber(max)
            if not min or not max or item['_removed'] then
                return
            end
            if min > max then
                min, max = max, min
            end
            step = tonumber(step) or item['step']
            if step <= 0 then
                step = item['step']
            end
            if max == min then
                max = min + step
            end
            item['min'], item['max'], item['step'] = min, max, step
            item['places'] = math.max(decimalPlaces(step), decimalPlaces(min))
            gui:_SetItemValue(item, item['value'], 'changed')
        end
    elseif item['type'] == 'key' then
        function handle:SetMode(mode)
            if not KEY_MODES[mode] then
                return false
            end
            item['mode'] = mode
            -- restart the state the same way a new keybind starts (see UILib:Keybind)
            if mode == 'Always' then
                item['state'] = nil
            else
                item['state'] = false
            end
            return true
        end

        function handle:GetMode()
            return item['mode']
        end

        -- whether the bind is currently active (held for Hold, on for Toggle, true for Always)
        function handle:GetState()
            return item['state'] == true
        end
    elseif item['type'] == 'button' then
        function handle:Press()
            if not item['disabled'] and not item['_removed'] then
                safeCall(item['callback'])
            end
        end

        function handle:SetText(text)
            item['label'] = tostring(text)
            if item['_drawings'][3] then
                item['_drawings'][3].Text = item['label']
            end
        end
    end

    return handle
end

-- what a constructor returns: the control's handle, or a do-nothing handle if it couldn't be made
local function handleOf(item)
    return item and item['handle'] or deadHandle
end

-- the control registered under flag, or nil
function UILib:GetControl(flag)
    local item = self._flags[flag]
    return item and item['handle'] or nil
end

-- the value of the control registered under flag (see handle:Get), or nil
function UILib:GetValue(flag)
    local item = self._flags[flag]
    if not item then
        return nil
    end
    return item['handle']:Get()
end

-- every flag, in the order the controls appear in the menu
function UILib:GetFlags()
    local flags = {}
    if not self._tree then
        return flags -- destroyed
    end
    for _, tab in ipairs(self._tree['_tabs']) do
        for _, section in ipairs(tab['_sections']) do
            for _, item in ipairs(section['_items']) do
                if item['flag'] then
                    table.insert(flags, item['flag'])
                end
            end
        end
    end
    return flags
end

function UILib:Checkbox(tabName, sectionName, label, defaultValue, callback)
    label = tostring(label or '')
    defaultValue = defaultValue == true

    local outline = Drawing.new('Square')
    outline.Color = self._color_crust
    outline.Thickness = 1
    outline.Filled = false

    local check = Drawing.new('Square')
    check.Color = self._color_accent
    check.Filled = true

    local checkShadow = Drawing.new('Square')
    checkShadow.Color = BLACK
    checkShadow.Filled = true

    local text = Drawing.new('Text')
    text.Color = self._color_text
    text.Outline = true
    text.Text = label

    local item = self:_AddToSection(tabName, sectionName, 'checkbox', defaultValue, callback, {
        outline,
        check,
        checkShadow,
        text
    }, {
        ['label'] = label
    })
    return handleOf(item)
end

function UILib:Slider(tabName, sectionName, label, defaultValue, callback, min, max, step, appendix)
    label = tostring(label or '')
    min = tonumber(min) or 0
    max = tonumber(max) or 100
    if min > max then
        min, max = max, min
    end
    step = tonumber(step)
    if not step or step <= 0 then
        libWarn('Slider "' .. label .. '": step must be a number above 0, using 1')
        step = 1
    end
    if max == min then
        libWarn('Slider "' .. label .. '": min equals max, widening the range by one step')
        max = min + step
    end
    defaultValue = math.max(min, math.min(max, tonumber(defaultValue) or min))

    local outline = Drawing.new('Square')
    outline.Color = self._color_crust
    outline.Filled = true

    local fill = Drawing.new('Square')
    fill.Color = self._color_accent
    fill.Filled = true

    local fillShadow = Drawing.new('Square')
    fillShadow.Color = BLACK
    fillShadow.Filled = true

    local value = Drawing.new('Text')
    value.Color = self._color_text
    value.Outline = true
    value.Text = label

    local text = Drawing.new('Text')
    text.Color = self._color_text
    text.Outline = true
    text.Text = label

    local item = self:_AddToSection(tabName, sectionName, 'slider', defaultValue, callback, {
        outline,
        fill,
        fillShadow,
        value,
        text
    }, {
        ['label'] = label,
        ['min'] = min,
        ['max'] = max,
        ['step'] = step,
        ['appendix'] = appendix,
        ['places'] = math.max(decimalPlaces(step), decimalPlaces(min)),
    })
    return handleOf(item)
end

function UILib:Choice(tabName, sectionName, label, defaultValue, callback, choices, multi)
    label = tostring(label or '')
    if type(choices) ~= 'table' then
        libWarn('Choice "' .. label .. '": choices must be a table, using an empty list')
        choices = {}
    end
    if type(defaultValue) == 'string' then
        defaultValue = { defaultValue }
    elseif type(defaultValue) ~= 'table' then
        defaultValue = {}
    end
    multi = multi == true

    -- drop duplicate choices (they would share one selected state)
    local cleanChoices, known = {}, {}
    for _, choice in ipairs(choices) do
        if known[choice] then
            libWarn('Choice "' .. label .. '": duplicate choice "' .. tostring(choice) .. '" removed')
        else
            known[choice] = true
            table.insert(cleanChoices, choice)
        end
    end
    choices = cleanChoices

    -- keep only defaults that are real choices, in choice order; single select keeps one
    local wanted = {}
    for _, value in ipairs(defaultValue) do
        if known[value] then
            wanted[value] = true
        else
            libWarn('Choice "' .. label .. '": default "' .. tostring(value) .. '" is not one of the choices')
        end
    end
    defaultValue = {}
    for _, choice in ipairs(choices) do
        if wanted[choice] and (multi or #defaultValue == 0) then
            table.insert(defaultValue, choice)
        end
    end

    local outline = Drawing.new('Square')
    outline.Color = self._color_crust
    outline.Thickness = 1
    outline.Filled = false

    local fill = Drawing.new('Square')
    fill.Color = self._color_crust
    fill.Filled = true

    local values = Drawing.new('Text')
    values.Color = self._color_text
    values.Outline = true
    values.Text = label

    local expand = Drawing.new('Text')
    expand.Color = self._color_text
    expand.Outline = true
    expand.Text = label

    local text = Drawing.new('Text')
    text.Color = self._color_text
    text.Outline = true
    text.Text = label

    local item = self:_AddToSection(tabName, sectionName, 'choice', defaultValue, callback, {
        outline,
        fill,
        values,
        expand,
        text
    }, {
        ['label'] = label,
        ['choices'] = choices,
        ['multi'] = multi
    })
    return handleOf(item)
end

function UILib:Colorpicker(tabName, sectionName, label, defaultValue, callback)
    label = tostring(label or '')
    if not isRGB(defaultValue) then
        libWarn('Colorpicker "' .. label .. '": default must be {r, g, b}, using white')
        defaultValue = { 255, 255, 255 }
    end
    defaultValue = { defaultValue[1], defaultValue[2], defaultValue[3] }

    local outline = Drawing.new('Square')
    outline.Color = self._color_crust
    outline.Thickness = 1
    outline.Filled = false

    local fill = Drawing.new('Square')
    fill.Color = self._color_crust
    fill.Filled = true

    local shadow = Drawing.new('Square')
    shadow.Color = BLACK
    shadow.Filled = true

    local text = Drawing.new('Text')
    text.Color = self._color_text
    text.Outline = true
    text.Text = label

    local item = self:_AddToSection(tabName, sectionName, 'colorpicker', defaultValue, callback, {
        outline,
        fill,
        shadow,
        text
    }, {
        ['label'] = label
    })
    return handleOf(item)
end

function UILib:Button(tabName, sectionName, label, callback)
    label = tostring(label or '')

    local outline = Drawing.new('Square')
    outline.Color = self._color_crust
    outline.Thickness = 1
    outline.Filled = false

    local fill = Drawing.new('Square')
    fill.Color = self._color_crust
    fill.Filled = true

    local text = Drawing.new('Text')
    text.Color = self._color_text
    text.Outline = true
    text.Text = label

    local item = self:_AddToSection(tabName, sectionName, 'button', nil, callback, {
        outline,
        fill,
        text
    }, {
        ['label'] = label
    })
    return handleOf(item)
end

-- Plain text line. Returns a handle: handle:Set(text) updates it live.
function UILib:Label(tabName, sectionName, text)
    local label = Drawing.new('Text')
    label.Color = self._color_text
    label.Outline = true
    label.Text = tostring(text)

    local item = self:_AddToSection(tabName, sectionName, 'label', nil, nil, { label }, {
        ['label'] = tostring(text)
    })
    return handleOf(item)
end


function UILib:Keybind(tabName, sectionName, label, defaultValue, callback, mode)
    label = tostring(label or '')
    local bindKey = type(defaultValue) == 'string' and defaultValue:lower() or 'unbound'
    if not self._inputs[bindKey] then
        libWarn('Keybind "' .. label .. '": unknown key "' .. tostring(defaultValue) .. '", leaving it unbound')
        bindKey = 'unbound'
    end
    if mode ~= nil and not KEY_MODES[mode] then
        libWarn('Keybind "' .. label .. '": unknown mode "' .. tostring(mode) .. '", using Hold')
        mode = nil
    end
    defaultValue = bindKey

    local text = Drawing.new('Text')
    text.Color = self._color_text
    text.Outline = true
    text.Text = label

    local outline = Drawing.new('Square')
    outline.Color = self._color_crust
    outline.Thickness = 1
    outline.Filled = false

    local fill = Drawing.new('Square')
    fill.Color = self._color_crust
    fill.Filled = true

    local key = Drawing.new('Text')
    key.Color = self._color_text
    key.Outline = true

    -- start Hold / Toggle as off so their first frame doesn't report a change; Always starts
    -- unset so its callback(true) fires once. (Not 'x and false or nil': that is always nil.)
    local initialState = false
    if mode == 'Always' then
        initialState = nil
    end

    local item = self:_AddToSection(tabName, sectionName, 'key', defaultValue, callback, {
        text,
        outline,
        fill,
        key
    }, {
        ['label'] = label,
        ['mode'] = mode or 'Hold',
        ['_listening'] = false,
        ['state'] = initialState
    })
    return handleOf(item)
end

---------------------------------------------------------------------------------------------
-- Configs: saved as JSON in the Matcha workspace, in 'x11 configs/<menu title>/<name>.json'
-- unless SetConfigFolder picks another folder. See the header for the full list.
---------------------------------------------------------------------------------------------

local CONFIG_VERSION = 1

-- minimal JSON for configs: nil, booleans, numbers, strings, arrays and string-keyed objects
local function jsonEncode(value, indent)
    indent = indent or ''
    local kind = type(value)
    if kind == 'nil' then
        return 'null'
    elseif kind == 'boolean' then
        return value and 'true' or 'false'
    elseif kind == 'number' then
        if value ~= value or value == math.huge or value == -math.huge then
            return 'null'
        end
        -- %.14g: Matcha's tostring rounds to 2 decimals
        return string.format('%.14g', value)
    elseif kind == 'string' then
        return '"' .. value:gsub('[%c"\\]', function(c)
            local named = { ['"'] = '\\"', ['\\'] = '\\\\', ['\n'] = '\\n', ['\r'] = '\\r', ['\t'] = '\\t' }
            return named[c] or string.format('\\u%04x', c:byte())
        end) .. '"'
    elseif kind == 'table' then
        if #value > 0 or next(value) == nil then
            local parts = {}
            for i = 1, #value do
                parts[i] = jsonEncode(value[i], indent)
            end
            return '[' .. table.concat(parts, ',') .. ']'
        end
        local keys = {}
        for key in pairs(value) do
            table.insert(keys, tostring(key))
        end
        table.sort(keys) -- stable output, so saved files diff cleanly
        local parts = {}
        for _, key in ipairs(keys) do
            table.insert(parts, '\n' .. indent .. '  ' .. jsonEncode(key) .. ': ' .. jsonEncode(value[key], indent .. '  '))
        end
        return '{' .. table.concat(parts, ',') .. '\n' .. indent .. '}'
    end
    return 'null'
end

-- returns the decoded value, or nil and a message
local function jsonDecode(text)
    local pos = 1

    local function fail(message)
        assert(false, message .. ' at character ' .. pos)
    end

    local function skip()
        pos = text:find('[^ \t\r\n]', pos) or #text + 1
    end

    local parseValue

    local function parseString()
        pos = pos + 1 -- opening quote
        local parts = {}
        while true do
            local char = text:sub(pos, pos)
            if char == '' then
                fail('unfinished string')
            elseif char == '"' then
                pos = pos + 1
                return table.concat(parts)
            elseif char == '\\' then
                local escape = text:sub(pos + 1, pos + 1)
                local simple = { ['"'] = '"', ['\\'] = '\\', ['/'] = '/', b = '\b', f = '\f', n = '\n', r = '\r', t = '\t' }
                if simple[escape] then
                    table.insert(parts, simple[escape])
                    pos = pos + 2
                elseif escape == 'u' then
                    local code = tonumber(text:sub(pos + 2, pos + 5), 16)
                    if not code then
                        fail('bad \\u escape')
                    end
                    table.insert(parts, code < 128 and string.char(code) or '?')
                    pos = pos + 6
                else
                    fail('bad escape')
                end
            else
                table.insert(parts, char)
                pos = pos + 1
            end
        end
    end

    function parseValue()
        skip()
        local char = text:sub(pos, pos)
        if char == '{' then
            local object = {}
            pos = pos + 1
            skip()
            if text:sub(pos, pos) == '}' then
                pos = pos + 1
                return object
            end
            while true do
                skip()
                if text:sub(pos, pos) ~= '"' then
                    fail('expected a key')
                end
                local key = parseString()
                skip()
                if text:sub(pos, pos) ~= ':' then
                    fail('expected ":"')
                end
                pos = pos + 1
                object[key] = parseValue()
                skip()
                local sep = text:sub(pos, pos)
                pos = pos + 1
                if sep == '}' then
                    return object
                elseif sep ~= ',' then
                    fail('expected "," or "}"')
                end
            end
        elseif char == '[' then
            local array = {}
            pos = pos + 1
            skip()
            if text:sub(pos, pos) == ']' then
                pos = pos + 1
                return array
            end
            while true do
                table.insert(array, parseValue())
                skip()
                local sep = text:sub(pos, pos)
                pos = pos + 1
                if sep == ']' then
                    return array
                elseif sep ~= ',' then
                    fail('expected "," or "]"')
                end
            end
        elseif char == '"' then
            return parseString()
        elseif text:sub(pos, pos + 3) == 'true' then
            pos = pos + 4
            return true
        elseif text:sub(pos, pos + 4) == 'false' then
            pos = pos + 5
            return false
        elseif text:sub(pos, pos + 3) == 'null' then
            pos = pos + 4
            return nil
        end
        local number = text:match('^-?%d+%.?%d*[eE]?[-+]?%d*', pos)
        if not number or number == '' or not tonumber(number) then
            fail('unexpected "' .. char .. '"')
        end
        pos = pos + #number
        return tonumber(number)
    end

    local ok, result = pcall(function()
        local value = parseValue()
        skip()
        if pos <= #text then
            fail('extra text')
        end
        return value
    end)
    if not ok then
        -- drop the "file:line:" prefix the error picks up
        return nil, (tostring(result):gsub('^.-:%d+: ', ''))
    end
    return result
end

UILib._JSONEncode = jsonEncode
UILib._JSONDecode = jsonDecode

-- names become file names: drop the characters Windows refuses, trim, cap the length
local function cleanFileName(name)
    name = tostring(name or ''):gsub('[\\/:%*%?"<>|%c]', ''):gsub('^%s+', ''):gsub('%s+$', '')
    if #name > 64 then
        name = name:sub(1, 64)
    end
    if name == '' or name == '.' or name == '..' then
        return nil
    end
    return name
end

local function fileApi()
    return type(readfile) == 'function' and type(writefile) == 'function' and type(isfile) == 'function'
end

-- Sets the folder configs are kept in (relative to the Matcha workspace)
function UILib:SetConfigFolder(folder)
    folder = tostring(folder or ''):gsub('\\', '/'):gsub('/+$', '')
    self._config_folder = folder ~= '' and folder or nil
end

function UILib:GetConfigFolder()
    if self._config_folder then
        return self._config_folder
    end
    return 'x11 configs/' .. (cleanFileName(self.identity) or 'menu')
end

function UILib:_ConfigPath(name)
    local clean = cleanFileName(name)
    if not clean then
        return nil
    end
    return self:GetConfigFolder() .. '/' .. clean .. '.json', clean
end

-- every saved control's value, keyed by flag. Keybinds save { key = ..., mode = ... }.
function UILib:GetConfig()
    local values = {}
    if not self._tree then
        return values -- destroyed
    end
    for _, tab in ipairs(self._tree['_tabs']) do
        for _, section in ipairs(tab['_sections']) do
            for _, item in ipairs(section['_items']) do
                if item['flag'] and SAVED_TYPES[item['type']] and not item['_no_save'] then
                    local value = item['value']
                    if item['type'] == 'key' then
                        value = { key = value, mode = item['mode'] }
                    elseif type(value) == 'table' then
                        value = { unpack(value) }
                    end
                    values[item['flag']] = value
                end
            end
        end
    end
    return values
end

-- Applies values from GetConfig (or a loaded file). Controls whose value changes get their
-- callback, in menu order. Unknown flags and invalid values are skipped. Returns how many
-- values were applied and how many were skipped.
function UILib:ApplyConfig(values)
    if type(values) ~= 'table' then
        return 0, 0
    end
    local applied, skipped = 0, 0
    local used = {}
    for _, flag in ipairs(self:GetFlags()) do
        local item = self._flags[flag]
        local value = values[flag]
        if item and value ~= nil and SAVED_TYPES[item['type']] and not item['_no_save'] then
            used[flag] = true
            local ok = true
            if item['type'] == 'key' then
                local key, mode = value, nil
                if type(value) == 'table' then
                    key, mode = value.key, value.mode
                end
                if mode ~= nil and mode ~= item['mode'] then
                    ok = item['handle']:SetMode(mode) and ok
                end
                if key ~= nil then
                    ok = self:_SetItemValue(item, key, 'changed') and ok
                end
            else
                ok = self:_SetItemValue(item, value, 'changed')
            end
            if ok then
                applied = applied + 1
            else
                skipped = skipped + 1
            end
        end
    end
    for flag in pairs(values) do
        if not used[flag] then
            skipped = skipped + 1
        end
    end
    return applied, skipped
end

-- Saves every saved control to <config folder>/<name>.json. Returns true, or false and a message.
function UILib:SaveConfig(name)
    if not fileApi() then
        return false, 'this executor has no file functions'
    end
    local path, clean = self:_ConfigPath(name)
    if not path then
        return false, 'invalid config name "' .. tostring(name) .. '"'
    end
    local ok, err = pcall(function()
        if type(makefolder) == 'function' then
            makefolder(self:GetConfigFolder())
        end
        writefile(path, jsonEncode({ version = CONFIG_VERSION, values = self:GetConfig() }))
    end)
    if not ok then
        libWarn('could not save config "' .. clean .. '": ' .. tostring(err))
        return false, tostring(err)
    end
    return true
end

-- Loads <config folder>/<name>.json and applies it. Returns true, or false and a message.
function UILib:LoadConfig(name)
    if not fileApi() then
        return false, 'this executor has no file functions'
    end
    local path, clean = self:_ConfigPath(name)
    if not path or not isfile(path) then
        return false, 'no config named "' .. tostring(name) .. '"'
    end
    local okRead, text = pcall(readfile, path)
    if not okRead then
        libWarn('could not read config "' .. clean .. '": ' .. tostring(text))
        return false, tostring(text)
    end
    local data, err = jsonDecode(text)
    if type(data) ~= 'table' or type(data.values) ~= 'table' then
        local message = err or 'not a config file'
        libWarn('config "' .. clean .. '" is damaged (' .. message .. '), nothing was loaded')
        return false, message
    end
    local _, skipped = self:ApplyConfig(data.values)
    if skipped > 0 then
        libWarn('config "' .. clean .. '": ' .. skipped .. ' saved value(s) no longer match a control and were skipped')
    end
    return true
end

function UILib:DeleteConfig(name)
    local path = self:_ConfigPath(name)
    if not path or not fileApi() or not isfile(path) or type(delfile) ~= 'function' then
        return false
    end
    local ok = pcall(delfile, path)
    if ok and self:GetAutoloadConfig() == cleanFileName(name) then
        self:SetAutoloadConfig(nil)
    end
    return ok
end

-- names of the saved configs, sorted
function UILib:ListConfigs()
    local names = {}
    local folder = self:GetConfigFolder()
    if not fileApi() or type(listfiles) ~= 'function' or type(isfolder) ~= 'function' or not isfolder(folder) then
        return names
    end
    local ok, files = pcall(listfiles, folder)
    if not ok or type(files) ~= 'table' then
        return names
    end
    for _, file in ipairs(files) do
        local base = tostring(file):gsub('\\', '/'):match('([^/]+)%.[jJ][sS][oO][nN]$')
        if base and isfile(file) then
            table.insert(names, base)
        end
    end
    table.sort(names, function(a, b)
        return a:lower() < b:lower()
    end)
    return names
end

-- The autoload config is loaded by LoadAutoloadConfig. Pass nil to clear it.
function UILib:SetAutoloadConfig(name)
    if not fileApi() then
        return false
    end
    local path = self:GetConfigFolder() .. '/autoload.txt'
    local ok = pcall(function()
        if name == nil then
            if isfile(path) and type(delfile) == 'function' then
                delfile(path)
            end
        else
            local clean = cleanFileName(name)
            assert(clean, 'invalid config name')
            writefile(path, clean)
        end
    end)
    return ok
end

function UILib:GetAutoloadConfig()
    local path = self:GetConfigFolder() .. '/autoload.txt'
    if not fileApi() or not isfile(path) then
        return nil
    end
    local ok, name = pcall(readfile, path)
    return ok and cleanFileName(name) or nil
end

-- Call once, after every control is created: loads the autoload config, if one is set.
function UILib:LoadAutoloadConfig()
    local name = self:GetAutoloadConfig()
    if not name then
        return false
    end
    return self:LoadConfig(name)
end

function UILib:CreateSettingsTab(customName)
    local menuTab = self:Tab(customName or 'Menu')
    -- hold on to the tab's own table: looking it up later by position breaks as soon as the
    -- script adds another tab after this one
    local menuTabData = self._tree._tabs[#self._tree._tabs]
    local themeItems -- filled in once the theme colorpickers below exist
    local menuSettings = self:Section(menuTab, 'Settings')
    self:Keybind(menuTab, menuSettings, 'Open key', 'rshift', function (state)
        self:ToggleMenu(state)
    end, 'Toggle')
    self:Checkbox(menuTab, menuSettings, 'Debug', false, nil)

    local menuTheme = self:Section(menuTab, 'Theming')
    local presetThemes = THEME_PRESET_ORDER
    self:Choice(menuTab, menuTheme, 'Preset theme', {presetThemes[1]}, function (values)
        if not themeItems then
            return
        end
        local colorAccent = themeItems.accent
        local colorBase = themeItems.base
        local colorInnerStroke = themeItems.innerStroke
        local colorOuterStroke = themeItems.outerStroke
        local colorCrust = themeItems.crust

        local theme = values[1]
        if theme == nil then
            return -- selection was cleared: keep the current colours
        end
        local preset = THEME_PRESETS[theme]
        if not preset then
            return
        end
        colorAccent.value = { unpack(preset.accent) }
        colorBase.value = { unpack(preset.base) }
        colorInnerStroke.value = { unpack(preset.innerStroke) }
        colorOuterStroke.value = { unpack(preset.outerStroke) }
        colorCrust.value = { unpack(preset.crust) }

        safeCall(colorAccent.callback, Color3.fromRGB(unpack(colorAccent.value)))
        safeCall(colorBase.callback, Color3.fromRGB(unpack(colorBase.value)))
        safeCall(colorInnerStroke.callback, Color3.fromRGB(unpack(colorInnerStroke.value)))
        safeCall(colorOuterStroke.callback, Color3.fromRGB(unpack(colorOuterStroke.value)))
        safeCall(colorCrust.callback, Color3.fromRGB(unpack(colorCrust.value)))
    end, presetThemes, false)
    self:Colorpicker(menuTab, menuTheme, 'Accent', {255, 128, 0}, function (newColor)
        self._color_accent = newColor
    end)
    self:Colorpicker(menuTab, menuTheme, 'Base', {38, 38, 38}, function (newColor)
        self._color_surface = newColor
    end)
    self:Colorpicker(menuTab, menuTheme, 'Inner stroke', {25, 25, 25}, function (newColor)
        self._color_border = newColor
    end)
    self:Colorpicker(menuTab, menuTheme, 'Outer stroke', {76, 76, 76}, function (newColor)
        self._color_overlay = newColor
    end)
    self:Colorpicker(menuTab, menuTheme, 'Crust', {0, 0, 0}, function (newColor)
        self._color_crust = newColor
    end)

    local themeSectionItems = menuTabData._sections[2]._items
    themeItems = {
        accent = themeSectionItems[2],
        base = themeSectionItems[3],
        innerStroke = themeSectionItems[4],
        outerStroke = themeSectionItems[5],
        crust = themeSectionItems[6],
    }

    -- saved configs (see SaveConfig / LoadConfig). Files live in GetConfigFolder().
    local menuConfigs = self:Section(menuTab, 'Configs')
    local configList = self:Choice(menuTab, menuConfigs, 'Config', {}, nil, self:ListConfigs(), false)
    configList:SetSaved(false) -- which file is picked isn't part of a config
    local configStatus

    local function status(text)
        configStatus:Set(text)
    end

    local function selectedConfig()
        return configList:Get()[1]
    end

    local function refreshList(select)
        configList:SetChoices(self:ListConfigs())
        if select then
            configList:Set({ select }, true)
        end
    end

    self:Button(menuTab, menuConfigs, 'Create new', function()
        local names = {}
        for _, name in ipairs(self:ListConfigs()) do
            names[name:lower()] = true
        end
        local n = 1
        while names['config ' .. n] do
            n = n + 1
        end
        local name = 'config ' .. n
        local ok, err = self:SaveConfig(name)
        if ok then
            refreshList(name)
            status('Created ' .. name)
        else
            status('Save failed: ' .. tostring(err))
        end
    end)
    self:Button(menuTab, menuConfigs, 'Save', function()
        local name = selectedConfig()
        if not name then
            status('Pick a config to save over')
            return
        end
        local ok, err = self:SaveConfig(name)
        status(ok and ('Saved ' .. name) or ('Save failed: ' .. tostring(err)))
    end)
    self:Button(menuTab, menuConfigs, 'Load', function()
        local name = selectedConfig()
        if not name then
            status('Pick a config to load')
            return
        end
        local ok, err = self:LoadConfig(name)
        status(ok and ('Loaded ' .. name) or ('Load failed: ' .. tostring(err)))
    end)
    -- deleting needs a second click within 3 seconds
    local deleteArmed, deleteButton = nil, nil
    deleteButton = self:Button(menuTab, menuConfigs, 'Delete', function()
        local name = selectedConfig()
        if not name then
            status('Pick a config to delete')
            return
        end
        if deleteArmed and deleteArmed.name == name and os.clock() - deleteArmed.at < 3 then
            deleteArmed = nil
            deleteButton:SetText('Delete')
            if self:DeleteConfig(name) then
                refreshList()
                status('Deleted ' .. name)
            else
                status('Could not delete ' .. name)
            end
        else
            deleteArmed = { name = name, at = os.clock() }
            deleteButton:SetText('Click again to delete')
            task.spawn(function()
                wait(3)
                if deleteArmed and os.clock() - deleteArmed.at >= 3 then
                    deleteArmed = nil
                    deleteButton:SetText('Delete')
                end
            end)
        end
    end)
    self:Button(menuTab, menuConfigs, 'Load on start', function()
        local name = selectedConfig()
        if not name then
            self:SetAutoloadConfig(nil)
            status('Nothing loads on start')
            return
        end
        if self:SetAutoloadConfig(name) then
            status(name .. ' loads on start')
        else
            status('Could not set ' .. name)
        end
    end)
    self:Button(menuTab, menuConfigs, 'Refresh list', function()
        refreshList(selectedConfig())
        status(#configList:GetChoices() .. ' config(s)')
    end)
    local autoload = self:GetAutoloadConfig()
    configStatus = self:Label(menuTab, menuConfigs, autoload and (autoload .. ' loads on start') or 'No config loads on start')

    -- full-width cheat sheet of how to use the menu
    local menuControls = self:Section(menuTab, 'Controls', true)
    self._open_key_item = menuTabData._sections[1]._items[1]
    -- the menu starts open, so the open key's toggle starts "on": its first press closes the menu
    self._open_key_item['state'] = self._open
    self._open_key_label = self:Label(menuTab, menuControls, 'RSHIFT: show / hide menu')
    for _, line in ipairs({
        'Drag title bar: move window',
        'Drag bottom-right corner: resize',
        'Drag scrollbar or PageUp/Down: scroll',
        'Click keybind, then press a key: rebind',
        'Backspace while rebinding: unbind',
        'Right-click a color: copy / paste',
        'Right-click a dropdown: clear',
    }) do
        self:Label(menuTab, menuControls, line)
    end

    return menuTab, menuSettings, menuTheme, menuControls, menuConfigs
end

function UILib:_StepFrame()
    -- our input stuff
    local deltaTime = math.max(os.clock() - self._tick, 0.0035)
    local mousePos = getMousePos()

    -- edge detection: 'click' is true only on the frame a key goes down, and is recomputed every
    -- frame, so a press that lasts a single frame can't leave it stuck on
    local rbxActive = isrbxactive()
    for _, inputData in pairs(self._inputs) do
        local down = rbxActive and iskeypressed(inputData['id']) == true
        inputData['click'] = down and not inputData['held']
        inputData['held'] = down
    end
    -- keep the Controls cheat sheet in step with the current open key
    if self._open_key_item and self._open_key_label then
        local openKey = self._open_key_item['value']
        if openKey == 'unbound' or openKey == nil then
            self._open_key_label:Set('Open key unbound (set it in Settings)')
        else
            self._open_key_label:Set(openKey:upper() .. ': show / hide menu')
        end
    end

    local menuOpen = self._open
    local passthrough = os.clock() < (self._passthrough_until or 0)
    local clickFrame = menuOpen and not passthrough and self._inputs['m1'].click
    local ctxFrame = menuOpen and not passthrough and self._inputs['m2'].click
    local m1Held = menuOpen and self._inputs['m1'].held

    local baseOpacity = self._base_opacity
    local childrenVisible = baseOpacity > 0.22
    self._base_opacity = clamp(lerp(baseOpacity, menuOpen == true and 1 or 0, deltaTime * 11), 0, 1)

    -- while a keybind waits for a key, no keybind fires: the key pressed to rebind must not also
    -- trigger whatever is already bound to it
    local suppressBinds = self._listening_item ~= nil

    -- draw colorpicker
    if self._active_colorpicker then
        local colorpickerDraws = self._active_colorpicker['_drawings']
        local colorpickerBase = colorpickerDraws[1]
        local colorpickerCrust = colorpickerDraws[2]
        local colorpickerBorder = colorpickerDraws[3]
        local colorpickerTitleBar = colorpickerDraws[4]
        local colorpickerLabel = colorpickerDraws[5]
        local colorpickerPreview = colorpickerDraws[6]

        colorpickerPreview.Visible = false

        local colorpickerPosition = Vector2.new(self.x + self.w + self._padding * 2, self.y)
        local colorpickerSize = Vector2.new(200, 170 + self._title_h)

        colorpickerBase.Position = colorpickerPosition
        colorpickerBase.Size = colorpickerSize
        colorpickerBase.Transparency = baseOpacity
        colorpickerBase.Visible = childrenVisible
        colorpickerBase.Color = self._color_surface

        colorpickerCrust.Position = colorpickerPosition
        colorpickerCrust.Size = colorpickerSize
        colorpickerCrust.Transparency = baseOpacity
        colorpickerCrust.Visible = childrenVisible
        colorpickerCrust.Color = self._color_crust

        colorpickerBorder.Position = colorpickerPosition + Vector2.new(1, 1)
        colorpickerBorder.Size = colorpickerSize - Vector2.new(2, 2)
        colorpickerBorder.Transparency = baseOpacity
        colorpickerBorder.Visible = childrenVisible
        colorpickerBorder.Color = self._color_border

        colorpickerTitleBar.Position = colorpickerPosition + Vector2.new(1, 1)
        colorpickerTitleBar.Size = Vector2.new(colorpickerSize.x - 2, self._title_h - 3)
        colorpickerTitleBar.Transparency = baseOpacity
        colorpickerTitleBar.Visible = childrenVisible
        colorpickerTitleBar.Color = self._color_border

        colorpickerLabel.Position = colorpickerPosition + Vector2.new(self._padding, self._padding)
        colorpickerLabel.Transparency = baseOpacity
        colorpickerLabel.Visible = childrenVisible
        colorpickerLabel.Color = self._color_text

        local palletePosition = colorpickerPosition + Vector2.new(self._padding, self._title_h + self._padding)
        local palleteSize = colorpickerSize.y - self._title_h - self._padding * 2

        local pickerHue = self._active_colorpicker['_h']
        for i = 1, self._gradient_detail do
            local segment = colorpickerDraws[6 + i]
            local step = 1 - (i - 1) / (self._gradient_detail - 1)
            segment.Size = Vector2.new(palleteSize * step, palleteSize)
            segment.Position = palletePosition
            segment.Color = Color3.fromHSV(pickerHue, step, 1)
            segment.Transparency = baseOpacity
            segment.Visible = childrenVisible
        end

        for i = 1, self._gradient_detail do
            local segment = colorpickerDraws[6 + self._gradient_detail + i]
            local step = 1 - i / self._gradient_detail
            segment.Size = Vector2.new(palleteSize, palleteSize * step)
            segment.Position = palletePosition + Vector2.new(0, palleteSize * (1 - step))
            segment.Color = BLACK
            segment.Transparency = baseOpacity * 1 / (self._gradient_detail / 3)
            segment.Visible = childrenVisible
        end

        local hueSliderWidth = colorpickerSize.x - palleteSize - self._padding * 4
        local hueSliderPos = palletePosition + Vector2.new(colorpickerSize.x - hueSliderWidth - self._padding * 2.5, 0)
        for i = 1, self._gradient_detail do
            local segment = colorpickerDraws[6 + self._gradient_detail * 2 + i]
            local step = 1 - (i - 1) / self._gradient_detail
            segment.Size = Vector2.new(hueSliderWidth, palleteSize * step)
            segment.Position = hueSliderPos
            segment.Color = Color3.fromHSV(step, 1, 1)
            segment.Transparency = baseOpacity
            segment.Visible = childrenVisible
        end

        local drawsOffset = 6 + self._gradient_detail * 3
        local colorpickerCursorBasePrimary = colorpickerDraws[drawsOffset + 1]
        local colorpickerCursorCrustPrimary = colorpickerDraws[drawsOffset + 2]
        local colorpickerCursorBaseSecondary = colorpickerDraws[drawsOffset + 3]
        local colorpickerCursorCrustSecondary = colorpickerDraws[drawsOffset + 4]
        local colorpickerCursorBorderSecondary = colorpickerDraws[drawsOffset + 5]

        local picker = self._active_colorpicker

        -- the colour was changed from outside (theme preset, Paste): show the new colour
        local owner = picker['owner']
        if owner and owner['value'] ~= picker['_value_ref'] and isRGB(owner['value']) then
            picker['_h'], picker['_s'], picker['_v'] = hsvFromRGB(owner['value'])
            picker['_value_ref'] = owner['value']
        end

        -- a drag only starts with a fresh click inside the palette or the hue bar, and only that
        -- drag edits the colour: holding the mouse anywhere else (sliders, window drag, in game)
        -- leaves it alone
        if clickFrame then
            if self._IsMouseWithinBounds(palletePosition, Vector2.new(palleteSize, palleteSize)) then
                picker['_drag'] = 'palette'
            elseif self._IsMouseWithinBounds(hueSliderPos, Vector2.new(hueSliderWidth, palleteSize)) then
                picker['_drag'] = 'hue'
            end
        end
        if not m1Held then
            picker['_drag'] = nil
        end

        local changed = false
        if picker['_drag'] == 'palette' then
            local s = unit((mousePos.x - palletePosition.x) / palleteSize)
            local v = 1 - unit((mousePos.y - palletePosition.y) / palleteSize)
            changed = s ~= picker['_s'] or v ~= picker['_v']
            picker['_s'], picker['_v'] = s, v
        elseif picker['_drag'] == 'hue' then
            local h = unit((mousePos.y - palletePosition.y) / palleteSize)
            changed = h ~= picker['_h']
            picker['_h'] = h
        end

        if changed and picker['callback'] then
            local rgb = color3fromHSV(picker['_h'], picker['_s'], picker['_v'])
            for c = 1, 3 do
                rgb[c] = math.floor(rgb[c] + 0.5)
            end
            safeCall(picker['callback'], rgb)
            if owner then
                picker['_value_ref'] = owner['value'] -- our own change, not an outside one
            end
        end

        local palletePos = palletePosition + Vector2.new(picker['_s'] * palleteSize, (1 - picker['_v']) * palleteSize)
        local sliderPos = hueSliderPos + Vector2.new(-2, picker['_h'] * palleteSize)

        colorpickerCursorBasePrimary.Position = palletePos
        colorpickerCursorBasePrimary.Color = self._color_text
        colorpickerCursorBasePrimary.Visible = childrenVisible

        colorpickerCursorCrustPrimary.Position = palletePos
        colorpickerCursorCrustPrimary.Color = self._color_crust
        colorpickerCursorCrustPrimary.Visible = childrenVisible

        local sliderCursorSize = Vector2.new(hueSliderWidth + 4, 4)
        colorpickerCursorBaseSecondary.Size = sliderCursorSize
        colorpickerCursorBaseSecondary.Position = sliderPos
        colorpickerCursorBaseSecondary.Color = self._color_surface
        colorpickerCursorBaseSecondary.Visible = childrenVisible

        colorpickerCursorCrustSecondary.Size = sliderCursorSize
        colorpickerCursorCrustSecondary.Position = sliderPos
        colorpickerCursorCrustSecondary.Color = self._color_crust
        colorpickerCursorCrustSecondary.Visible = childrenVisible

        colorpickerCursorBorderSecondary.Size = sliderCursorSize + Vector2.new(-2, -2)
        colorpickerCursorBorderSecondary.Position = sliderPos + Vector2.new(1, 1)
        colorpickerCursorBorderSecondary.Color = self._color_border
        colorpickerCursorBorderSecondary.Visible = childrenVisible

        if clickFrame and not self._IsMouseWithinBounds(colorpickerPosition, colorpickerSize) then
            self:_RemoveColorpicker()
        end

        clickFrame = false
    end

    -- draw dropdown
    local overPopup = false -- cursor is over the open list: controls underneath ignore hover and holds
    local dropdown = self._active_dropdown
    if dropdown then
        self:_LayoutDropdown(dropdown)

        local pos = dropdown['position']
        local w, h = dropdown['w'], dropdown['h']
        local choices = dropdown['choices']
        local rows = dropdown['visibleRows']
        local draws = dropdown['_drawings']
        local ddBase, ddCrust, ddBorder, ddHover, ddTrack, ddThumb = draws[1], draws[2], draws[3], draws[4], draws[5], draws[6]

        local overDropdown = self._IsMouseWithinBounds(pos, Vector2.new(w, h))
        local close = not menuOpen or (menuOpen and self._inputs['esc'].click)

        -- scrolling for lists longer than _dropdown_max_rows
        local maxScroll = math.max(0, #choices - rows)
        local scrollable = maxScroll > 0
        local trackPos = Vector2.new(pos.x + w - 6, pos.y + 2)
        local trackH = h - 4
        local thumbH = scrollable and math.max(10, trackH * rows / #choices) or trackH
        local thumbTravel = trackH - thumbH

        if scrollable and overDropdown and not passthrough then
            if self._inputs['pagedown'].click then dropdown['scroll'] = dropdown['scroll'] + rows end
            if self._inputs['pageup'].click then dropdown['scroll'] = dropdown['scroll'] - rows end
        end

        if scrollable and clickFrame and self._IsMouseWithinBounds(trackPos - Vector2.new(3, 0), Vector2.new(10, trackH)) then
            local thumbY = trackPos.y + thumbTravel * dropdown['scroll'] / maxScroll
            if mousePos.y >= thumbY and mousePos.y <= thumbY + thumbH then
                dropdown['_drag_offset'] = mousePos.y - thumbY
            else
                dropdown['_drag_offset'] = thumbH / 2
            end
            dropdown['_dragging'] = true
            clickFrame = false
        end
        if dropdown['_dragging'] then
            if m1Held and thumbTravel > 0 then
                dropdown['scroll'] = unit((mousePos.y - dropdown['_drag_offset'] - trackPos.y) / thumbTravel) * maxScroll
            else
                dropdown['_dragging'] = false
            end
        end
        dropdown['scroll'] = math.max(0, math.min(maxScroll, math.floor(dropdown['scroll'] + 0.5)))

        local function fire()
            local list = {}
            for _, choice in ipairs(choices) do
                if dropdown['selected'][choice] then
                    table.insert(list, choice)
                end
            end
            safeCall(dropdown['callback'], list)
        end

        -- rows: the whole row is clickable, with no gaps between rows
        local rowW = w - 4 - (scrollable and 8 or 0)
        local hoveredRow
        for r = 1, rows do
            local choice = choices[dropdown['scroll'] + r]
            local rowPos = Vector2.new(pos.x + 2, pos.y + 2 + (r - 1) * DROPDOWN_ROW_H)
            local text = draws[6 + r]

            text.Text = fitText(choice, rowW - self._padding * 2)
            text.Position = rowPos + Vector2.new(self._padding, 6)
            text.Color = dropdown['selected'][choice] and self._color_accent or self._color_text
            text.Transparency = baseOpacity
            text.Visible = childrenVisible and choice ~= nil

            local inRow = mousePos.x >= rowPos.x and mousePos.x <= rowPos.x + rowW
                and mousePos.y >= rowPos.y and mousePos.y < rowPos.y + DROPDOWN_ROW_H
            if choice ~= nil and not hoveredRow and not dropdown['_dragging'] and inRow then
                hoveredRow = rowPos
                if clickFrame then
                    clickFrame = false
                    if dropdown['multi'] then
                        dropdown['selected'][choice] = not dropdown['selected'][choice]
                        fire()
                    else
                        -- single select: picking the current choice again just closes the list
                        if not dropdown['selected'][choice] then
                            dropdown['selected'] = { [choice] = true }
                            fire()
                        end
                        close = true
                    end
                end
            end
        end

        if clickFrame then
            if overDropdown then
                clickFrame = false -- padding inside the list: ignore it
            else
                -- a click outside closes the list. On the list's own box it does only that;
                -- anywhere else it also reaches the menu, so one click can open the next control
                close = true
                if dropdown['anchorSize'] and self._IsMouseWithinBounds(dropdown['anchor'], dropdown['anchorSize']) then
                    clickFrame = false
                end
            end
        end
        if ctxFrame then
            if overDropdown then
                ctxFrame = false
            else
                close = true
            end
        end

        if self._active_dropdown ~= dropdown then
            -- a callback replaced or removed the list: nothing left to draw
        elseif close then
            self:_RemoveDropdown()
        else
            local size = Vector2.new(w, h)
            ddBase.Position = pos
            ddBase.Size = size
            ddBase.Transparency = baseOpacity
            ddBase.Visible = childrenVisible
            ddBase.Color = self._color_surface

            ddCrust.Position = pos
            ddCrust.Size = size
            ddCrust.Transparency = baseOpacity
            ddCrust.Visible = childrenVisible
            ddCrust.Color = self._color_crust

            ddBorder.Position = pos + Vector2.new(1, 1)
            ddBorder.Size = size - Vector2.new(2, 2)
            ddBorder.Transparency = baseOpacity
            ddBorder.Visible = childrenVisible
            ddBorder.Color = self._color_border

            ddHover.Position = hoveredRow or pos
            ddHover.Size = Vector2.new(rowW, DROPDOWN_ROW_H)
            ddHover.Transparency = baseOpacity
            ddHover.Visible = hoveredRow ~= nil and childrenVisible
            ddHover.Color = self._color_border

            ddTrack.Position = trackPos
            ddTrack.Size = Vector2.new(4, trackH)
            ddTrack.Transparency = baseOpacity
            ddTrack.Visible = scrollable and childrenVisible
            ddTrack.Color = self._color_crust

            ddThumb.Position = Vector2.new(trackPos.x, trackPos.y + (scrollable and thumbTravel * dropdown['scroll'] / maxScroll or 0))
            ddThumb.Size = Vector2.new(4, thumbH)
            ddThumb.Transparency = baseOpacity
            ddThumb.Visible = scrollable and childrenVisible
            ddThumb.Color = dropdown['_dragging'] and self._color_accent or self._color_overlay

            -- the owning Choice sets this back to true each frame it is drawn
            dropdown['_seen'] = false
            overPopup = overDropdown or dropdown['_dragging'] == true
        end
    end

    -- draw menu base
    local uiCrust = self._tree['_drawings'][1]
    local uiBorder = self._tree['_drawings'][2]
    local uiBase = self._tree['_drawings'][3]
    local uiNavbar = self._tree['_drawings'][4]
    local uiTitle = self._tree['_drawings'][5]

    uiBase.Position = Vector2.new(self.x, self.y)
    uiBase.Size = Vector2.new(self.w, self.h)
    uiBase.Transparency = baseOpacity
    uiBase.Visible = childrenVisible
    uiBase.Color = self._color_surface

    uiBorder.Position = Vector2.new(self.x + 1, self.y + 1)
    uiBorder.Size = Vector2.new(self.w - 2, self.h - 2)
    uiBorder.Transparency = baseOpacity
    uiBorder.Visible = childrenVisible
    uiBorder.Color = self._color_border

    uiCrust.Position = Vector2.new(self.x, self.y)
    uiCrust.Size = Vector2.new(self.w, self.h)
    uiCrust.Transparency = baseOpacity
    uiCrust.Visible = childrenVisible
    uiCrust.Color = self._color_crust

    uiNavbar.Position = Vector2.new(self.x + 2, self.y + 2)
    uiNavbar.Size = Vector2.new(self.w - 4, self._title_h - 4)
    uiNavbar.Transparency = baseOpacity
    uiNavbar.Visible = childrenVisible
    uiNavbar.Color = self._color_border

    local _titleW, titleH = self._GetTextBounds('')
    uiTitle.Position = Vector2.new(self.x + 7, self.y + self._title_h / 2 - titleH + 2)
    uiTitle.Transparency = baseOpacity
    uiTitle.Visible = childrenVisible
    uiTitle.Color = self._color_text

    -- resize grip (bottom-right corner)
    local gripSize = self._grip_size
    local gripOrigin = Vector2.new(self.x + self.w - gripSize, self.y + self.h - gripSize)
    local gripHovered = self._IsMouseWithinBounds(gripOrigin, Vector2.new(gripSize, gripSize))

    if gripHovered and clickFrame then
        self._resizing = true
        self._resize_offset = Vector2.new(self.x + self.w, self.y + self.h) - mousePos
        clickFrame = false
    end

    if self._resizing then
        if m1Held then
            self.w = math.max(self._min_w, mousePos.x + self._resize_offset.x - self.x)
            self.h = math.max(self._min_h, mousePos.y + self._resize_offset.y - self.y)
        else
            self._resizing = false
        end

        clickFrame = false
    end

    local gripDots = { {4, 4}, {8, 4}, {4, 8}, {12, 4}, {8, 8}, {4, 12} }
    local gripColor = (gripHovered or self._resizing) and self._color_accent or self._color_overlay
    for i, offset in ipairs(gripDots) do
        local dot = self._tree['_drawings'][5 + i]
        dot.Position = Vector2.new(self.x + self.w - offset[1] - 2, self.y + self.h - offset[2] - 2)
        dot.Size = Vector2.new(2, 2)
        dot.Color = gripColor
        dot.Transparency = baseOpacity
        dot.Visible = childrenVisible
    end

    -- input handling for menu dragging
    local titleOrigin = Vector2.new(self.x, self.y)
    local titleSize = Vector2.new(self.w, self._title_h)

    if self._IsMouseWithinBounds(titleOrigin, titleSize) then
        if clickFrame then
            self._dragging = true
            self._drag_offset = mousePos - titleOrigin
        end
    end

    if self._dragging then
        if m1Held then
            self.x = mousePos.x - self._drag_offset.x
            self.y = mousePos.y - self._drag_offset.y
        else
            self._dragging = false
        end

        clickFrame = false
    end

    -- scrolling: the content area under the tab bar is a viewport onto the active tab
    local viewTop = self.y + self._title_h + self._tab_h + self._padding * 2
    local viewBottom = self.y + self.h - self._padding
    local viewH = math.max(viewBottom - viewTop, 1)

    local activeTab
    for _, tab in ipairs(self._tree['_tabs']) do
        if tab['name'] == self._active_tab then
            activeTab = tab
        end
    end

    local contentH = activeTab and activeTab['_contentH'] or 0
    local maxScroll = math.max(0, contentH - viewH)
    local scrollable = maxScroll > 0
    -- when the tab scrolls, sections give up a gutter on the right for the scrollbar
    local contentW = scrollable and (self.w - self._scrollbar_w - self._padding) or self.w

    local scrollTrack = self._tree['_drawings'][12]
    local scrollThumb = self._tree['_drawings'][13]
    local trackPos = Vector2.new(self.x + self.w - self._padding - self._scrollbar_w, viewTop)
    local trackH = math.max(self.y + self.h - self._grip_size - 2 - viewTop, 1) -- stops above the resize grip
    local thumbH = math.min(trackH, math.max(16, trackH * viewH / math.max(contentH, 1)))
    local thumbTravel = trackH - thumbH

    if activeTab then
        local target = activeTab['_scroll_target'] or 0
        local current = activeTab['_scroll'] or 0

        -- PageUp / PageDown while the cursor is over the content area (Matcha has no mouse wheel input)
        if menuOpen and not passthrough and not overPopup and self._IsMouseWithinBounds(Vector2.new(self.x, viewTop), Vector2.new(self.w, viewH)) then
            if self._inputs['pagedown'].click then target = target + viewH * 0.8 end
            if self._inputs['pageup'].click then target = target - viewH * 0.8 end
        end

        -- scrollbar: grab the thumb, or click the track to jump there
        if scrollable then
            local hitPos = trackPos - Vector2.new(4, 0)
            local hitSize = Vector2.new(self._scrollbar_w + 8, trackH)
            if clickFrame and self._IsMouseWithinBounds(hitPos, hitSize) then
                local thumbY = viewTop + thumbTravel * current / maxScroll
                if mousePos.y >= thumbY and mousePos.y <= thumbY + thumbH then
                    self._scroll_drag_offset = mousePos.y - thumbY
                else
                    self._scroll_drag_offset = thumbH / 2
                end
                self._scroll_dragging = true
                clickFrame = false
            end
        end

        if self._scroll_dragging then
            if m1Held and scrollable and thumbTravel > 0 then
                local t = (mousePos.y - self._scroll_drag_offset - viewTop) / thumbTravel
                target = math.max(0, math.min(1, t)) * maxScroll
                current = target -- the content follows the thumb directly
            else
                self._scroll_dragging = false
            end
            clickFrame = false
        end

        -- clamp, then ease toward the target
        target = math.max(0, math.min(maxScroll, target))
        current = math.max(0, math.min(maxScroll, lerp(current, target, math.min(1, deltaTime * 18))))
        if math.abs(current - target) < 0.5 then
            current = target
        end

        -- a Choice's list follows its box, but a right-click menu is pinned where it opened,
        -- so close that one once the content moves
        if current ~= (activeTab['_scroll'] or 0) and self._active_dropdown and not self._active_dropdown['owner'] then
            self:_RemoveDropdown()
        end

        activeTab['_scroll_target'] = target
        activeTab['_scroll'] = current
    end

    local thumbHovered = scrollable and self._IsMouseWithinBounds(trackPos - Vector2.new(4, 0), Vector2.new(self._scrollbar_w + 8, trackH))
    local currentScroll = activeTab and activeTab['_scroll'] or 0

    scrollTrack.Position = trackPos
    scrollTrack.Size = Vector2.new(self._scrollbar_w, trackH)
    scrollTrack.Color = self._color_crust
    scrollTrack.Transparency = baseOpacity
    scrollTrack.Visible = scrollable and childrenVisible

    scrollThumb.Position = Vector2.new(trackPos.x, viewTop + (scrollable and thumbTravel * currentScroll / maxScroll or 0))
    scrollThumb.Size = Vector2.new(self._scrollbar_w, thumbH)
    scrollThumb.Color = (thumbHovered or self._scroll_dragging) and self._color_accent or self._color_overlay
    scrollThumb.Transparency = baseOpacity
    scrollThumb.Visible = scrollable and childrenVisible

    -- hover test for controls: nothing under an open dropdown list counts as hovered
    local hoverBlocked = false -- set per control: disabled controls show no hover
    local function hoverAt(origin, size)
        return not overPopup and not hoverBlocked and self._IsMouseWithinBounds(origin, size)
    end

    -- draw tabs
    local numTabs = #self._tree['_tabs']
    for tabIndex, tab in ipairs(self._tree['_tabs']) do
        local tabName = tab['name']
        local tabDraws = tab['_drawings']
        local tabOpen = self._active_tab == tabName

        local tabBackdrop = tabDraws[1]
        local tabShadow = tabDraws[2]
        local tabCursor = tabDraws[3]
        local tabText = tabDraws[4]

        local tabW = (self.w - self._padding * 2 - (numTabs - 1) * 2) / numTabs
        local tabH = self._tab_h

        local tabPosition = Vector2.new(self.x + self._padding + (tabIndex - 1) * (tabW + 2), self.y + self._title_h + self._padding)
        local tabSize = Vector2.new(tabW, tabH)

        tabBackdrop.Position = tabPosition
        tabBackdrop.Size = tabSize
        tabBackdrop.Transparency = baseOpacity
        tabBackdrop.Visible = childrenVisible
        tabBackdrop.Color = self._color_border

        tabShadow.Position = tabPosition + Vector2.new(0, tabH - 8)
        tabShadow.Size = Vector2.new(tabW, 8)
        tabShadow.Transparency = 0.05 * baseOpacity
        tabShadow.Visible = childrenVisible

        tabCursor.Position = tabPosition
        tabCursor.Size = Vector2.new(tabW, 1)
        tabCursor.Transparency = baseOpacity
        tabCursor.Visible = tabOpen and childrenVisible
        tabCursor.Color = self._color_accent

        tabText.Position = tabPosition + Vector2.new(4, tabH / 2 - ESP_FONTSIZE / 2)
        tabText.Transparency = baseOpacity
        tabText.Visible = childrenVisible
        tabText.Color = self._color_text

        -- input handling for tabs
        if clickFrame and self._IsMouseWithinBounds(tabPosition, tabSize) then
            self._active_tab = tabName
        end

        -- draw sections
        local totalSectionH_0 = self._padding
        local totalSectionH_1 = self._padding
        -- half-width sections alternate left / right; a full-width section restarts the pattern,
        -- so the next half-width section goes back to the left column
        local halfIndex = 0
        for sectionIndex, section in ipairs(tab['_sections']) do
            local sectionDraws = section['_drawings']
            local sectionItems = section['_items']

            -- keybind processing
            for _, keybind in ipairs(sectionItems) do
                local itemType = keybind['type']
                local itemValue = keybind['value']
                local itemCallback = keybind['callback']

                if itemType == 'key' then
                    -- self._inputs[itemValue] guards against a value set to an unknown key after creation
                    if not suppressBinds and not keybind['disabled'] and itemValue and itemValue ~= 'unbound' and itemCallback and self._inputs[itemValue] then
                        local keyMode = keybind['mode']
                        local keyState = keybind['state']
                        if keyMode == 'Hold' then
                            keyState = self._inputs[itemValue]['held']
                        elseif keyMode == 'Toggle' and self._inputs[itemValue]['click'] then
                            keyState = not keyState
                        elseif keyMode == 'Always' then
                            keyState = true
                        end

                        if keyState ~= keybind['state'] then
                            safeCall(itemCallback, keyState)

                            keybind['state'] = keyState
                        end
                    end
                end
            end

            if tabOpen then
                local sectionY = self._padding * 2
                local opposite = section['fullWidth'] and 0 or halfIndex % 2

                local scroll = tab['_scroll'] or 0
                local sectionW, sectionPos
                if section['fullWidth'] then
                    sectionW = contentW - self._padding * 2
                    sectionPos = Vector2.new(
                        self.x + self._padding,
                        viewTop - scroll + math.max(totalSectionH_0, totalSectionH_1)
                    )
                else
                    sectionW = contentW / 2 - self._padding * 1.5
                    sectionPos = Vector2.new(
                        self.x + self._padding + self._padding * opposite + sectionW * opposite,
                        viewTop - scroll + (opposite==1 and totalSectionH_0 or totalSectionH_1)
                    )
                end

                -- draw items
                for _, sectionItem in ipairs(sectionItems) do
                    if sectionItem['hidden'] then
                        -- hidden controls take no space and aren't drawn
                        undrawAll(sectionItem['_drawings'])
                    else
                        -- disabled controls are drawn dimmed and ignore the mouse
                        local disabled = sectionItem['disabled'] == true
                        local itemOpacity = disabled and baseOpacity * 0.4 or baseOpacity
                        hoverBlocked = disabled

                        local itemType = sectionItem['type']
                        local itemDraws = sectionItem['_drawings']
                        local itemValue = sectionItem['value']
                        local itemCallback = sectionItem['callback']

                        local itemPosition = sectionPos + Vector2.new(10, sectionY)

                        -- an item is only drawn and interactive while it fits entirely inside the viewport
                        local itemVisible = itemPosition.y >= viewTop and itemPosition.y + (ITEM_HEIGHTS[itemType] or 0) <= viewBottom
                        local clickFrame = itemVisible and not disabled and clickFrame
                        local ctxFrame = itemVisible and not disabled and ctxFrame
                        local m1Held = itemVisible and not disabled and m1Held and not overPopup

                        if itemType == 'checkbox' then
                            local checkboxOutline = itemDraws[1]
                            local checkboxCheck = itemDraws[2]
                            local checkboxShadow = itemDraws[3]
                            local checkboxLabel = itemDraws[4]

                            local boxSize = Vector2.new(14, 14)
                            checkboxOutline.Position = itemPosition
                            checkboxOutline.Size = boxSize
                            checkboxOutline.Transparency = itemOpacity
                            checkboxOutline.Visible = childrenVisible

                            checkboxCheck.Position = itemPosition + Vector2.new(1, 1)
                            checkboxCheck.Size = boxSize - Vector2.new(2, 2)
                            checkboxCheck.Transparency = itemOpacity
                            checkboxCheck.Visible = itemValue == true and childrenVisible
                            checkboxCheck.Color = self._color_accent

                            checkboxShadow.Position = itemPosition + Vector2.new(1, boxSize.y - 2)
                            checkboxShadow.Size = Vector2.new(boxSize.x - 2, 1)
                            checkboxShadow.Transparency = 0.3 * itemOpacity
                            checkboxShadow.Visible = itemValue == true and childrenVisible
                            checkboxShadow.Color = self._color_border

                            checkboxLabel.Position = itemPosition + Vector2.new(boxSize.x + 8, 0)
                            checkboxLabel.Transparency = itemOpacity
                            checkboxLabel.Visible = childrenVisible
                            checkboxLabel.Color = self._color_text

                            -- handle input
                            if hoverAt(itemPosition, boxSize) then
                                checkboxOutline.Color = self._color_accent

                                if clickFrame then
                                    sectionItem['value'] = not sectionItem['value']

                                    if itemCallback then
                                        safeCall(itemCallback, sectionItem['value'])
                                    end
                                end
                            else
                                checkboxOutline.Color = self._color_crust
                            end

                            sectionY = sectionY + boxSize.y + 8
                        elseif itemType == 'slider' then
                            local sliderOutline = itemDraws[1]
                            local sliderFill = itemDraws[2]
                            local sliderFillShadow = itemDraws[3]
                            local sliderValue = itemDraws[4]
                            local sliderLabel = itemDraws[5]

                            local min = sectionItem['min']
                            local max = sectionItem['max']
                            local step = sectionItem['step']
                            local appendix = sectionItem['appendix']

                            local sliderW = sectionW - self._padding * 3
                            local sliderH = 20
                            local sliderBoxSize = Vector2.new(sliderW, sliderH)

                            local _labelW, labelH = self._GetTextBounds('')
                            sliderLabel.Position = itemPosition
                            sliderLabel.Transparency = itemOpacity
                            sliderLabel.Visible = childrenVisible
                            sliderLabel.Color = self._color_text

                            sliderOutline.Position = itemPosition + Vector2.new(0, labelH + 10)
                            sliderOutline.Size = sliderBoxSize
                            sliderOutline.Transparency = itemOpacity
                            sliderOutline.Visible = childrenVisible
                            sliderOutline.Color = self._color_crust

                            local fillVisible = itemValue ~= min and childrenVisible
                            local fillPercent = (itemValue - (sectionItem.min or 0)) / ((sectionItem.max or 1) - (sectionItem.min or 0))
                            fillPercent = clamp(fillPercent, 0, 1)
                            sliderFill.Position = itemPosition + Vector2.new(1, labelH + 11)
                            sliderFill.Size = Vector2.new(math.max(sliderW * fillPercent - 2, 0), sliderH - 2)
                            sliderFill.Transparency = itemOpacity
                            sliderFill.Visible = fillVisible
                            sliderFill.Color = self._color_accent

                            sliderFillShadow.Position = itemPosition + Vector2.new(1, labelH + sliderH + 7)
                            sliderFillShadow.Size = Vector2.new(math.max(sliderW * fillPercent - 2, 0), 2)
                            sliderFillShadow.Transparency = 0.15 * itemOpacity
                            sliderFillShadow.Visible = fillVisible

                            -- Matcha's tostring always shows two decimals (0.30, 0.00 for 0.001), so format with
                            -- the decimals the step and min actually use
                            local places = math.max(sectionItem['places'] or 0, decimalPlaces(itemValue)) -- a default like 2.5 keeps its .5
                            local displayedValue = string.format('%.' .. places .. 'f', itemValue) .. (appendix or '')
                            local sliderValueW, sliderValueH = self._GetTextBounds(displayedValue)
                            sliderValue.Position = itemPosition + Vector2.new(sliderW - sliderValueW - 6, sliderValueH / 2 + sliderH - 2)
                            sliderValue.Text = displayedValue
                            sliderValue.Transparency = itemOpacity
                            sliderValue.Visible = childrenVisible

                            -- handle input: a drag starts with a click on the bar and keeps following
                            -- the mouse (even past the ends) until the button is released
                            local sliderHovered = hoverAt(itemPosition + Vector2.new(0, labelH + 10), sliderBoxSize)
                            if clickFrame and sliderHovered then
                                self._slider_drag = sectionItem
                            end
                            local sliderDragging = menuOpen and not disabled and self._slider_drag == sectionItem and self._inputs['m1'].held
                            if self._slider_drag == sectionItem and not sliderDragging then
                                self._slider_drag = nil
                            end

                            if sliderDragging and itemVisible then
                                local percent = clamp((mousePos.x - itemPosition.x) / sliderW, 0, 1)
                                -- snap to min + n * step; the far right always reaches max, even when
                                -- the range isn't a whole number of steps
                                local newValue = percent >= 1 and max or snapToStep(min + (max - min) * percent, min, max, step)
                                if newValue ~= sectionItem['value'] then
                                    sectionItem['value'] = newValue
                                    safeCall(itemCallback, newValue)
                                end
                            end

                            sliderValue.Color = (sliderHovered or sliderDragging) and self._color_accent or self._color_text

                            sectionY = sectionY + sliderH + 18 + labelH
                        elseif itemType == 'choice' then
                            local choiceOutline = itemDraws[1]
                            local choiceFill = itemDraws[2]
                            local choiceValues = itemDraws[3]
                            local choiceExpand = itemDraws[4]
                            local choiceLabel = itemDraws[5]

                            local choices = sectionItem['choices']
                            local multi = sectionItem['multi']

                            local _labelW, labelH = self._GetTextBounds('')
                            local choiceW = sectionW - self._padding * 3
                            local choiceH = 20
                            local choiceBoxSize = Vector2.new(choiceW, choiceH)
                            local choiceBoxPosition = itemPosition + Vector2.new(0, labelH + 10)

                            choiceLabel.Position = itemPosition
                            choiceLabel.Transparency = itemOpacity
                            choiceLabel.Visible = childrenVisible
                            choiceLabel.Color = self._color_text

                            -- this Choice's list is open: keep it hanging from the box as the window moves
                            local openList = self._active_dropdown
                            local listOpen = openList ~= nil and openList['owner'] == sectionItem
                            if listOpen and itemVisible then
                                openList['_seen'] = true
                                openList['anchor'] = choiceBoxPosition
                                openList['anchorH'] = choiceH
                                openList['anchorSize'] = choiceBoxSize
                                openList['w'] = choiceW
                            end

                            local shownValues = {}
                            for index, value in ipairs(itemValue) do
                                shownValues[index] = tostring(value)
                            end
                            choiceValues.Position = itemPosition + Vector2.new(4, labelH / 2 + choiceH - 2)
                            choiceValues.Text = fitText(table.concat(shownValues, ', '), choiceW - 24)
                            choiceValues.Transparency = itemOpacity
                            choiceValues.Visible = childrenVisible
                            choiceValues.Color = self._color_text

                            choiceOutline.Position = choiceBoxPosition
                            choiceOutline.Size = choiceBoxSize
                            choiceOutline.Transparency = itemOpacity
                            choiceOutline.Visible = childrenVisible

                            choiceFill.Position = choiceBoxPosition + Vector2.new(2, 2)
                            choiceFill.Size = choiceBoxSize - Vector2.new(4, 4)
                            choiceFill.Transparency = itemOpacity
                            choiceFill.Visible = childrenVisible
                            choiceFill.Color = self._color_crust

                            local expandSymbol = listOpen and 'v' or '<'
                            local choiceExpandW, choiceExpandH = self._GetTextBounds(expandSymbol)
                            choiceExpand.Position = itemPosition + Vector2.new(choiceW - choiceExpandW - 4, choiceExpandH / 2 + choiceH - 2)
                            choiceExpand.Text = expandSymbol
                            choiceExpand.Transparency = itemOpacity
                            choiceExpand.Visible = childrenVisible
                            choiceExpand.Color = self._color_text

                            -- handle input
                            if hoverAt(choiceBoxPosition, choiceBoxSize) then
                                choiceOutline.Color = self._color_accent

                                if clickFrame then
                                    local dropdownCallback = function(newValues)
                                        sectionItem['value'] = newValues

                                        if itemCallback then
                                            safeCall(itemCallback, sectionItem['value'])
                                        end
                                    end

                                    self:_SpawnDropdown(itemValue, choices, multi, dropdownCallback, choiceBoxPosition, choiceW, choiceH, sectionItem)
                                elseif ctxFrame then
                                    local dropdownCallback = function(_newValues)
                                        sectionItem['value'] = {}
                                        safeCall(itemCallback, sectionItem['value'])
                                    end

                                    self:_SpawnDropdown({}, {'Clear'}, false, dropdownCallback, mousePos, 60, 0, nil)

                                end
                            else
                                choiceOutline.Color = self._color_crust
                            end

                            sectionY = sectionY + choiceH + 18 + labelH
                        elseif itemType == 'button' then
                            local buttonOutline = itemDraws[1]
                            local buttonFill = itemDraws[2]
                            local buttonLabel = itemDraws[3]

                            local buttonText = sectionItem['label']

                            local buttonTextW, buttonTextH = self._GetTextBounds(buttonText)
                            local buttonBoxSize = Vector2.new(buttonTextW + self._padding * 2, 20)
                            buttonLabel.Position = itemPosition + Vector2.new(self._padding, 4)
                            buttonLabel.Transparency = itemOpacity
                            buttonLabel.Visible = childrenVisible
                            buttonLabel.Color = self._color_text

                            buttonOutline.Position = itemPosition
                            buttonOutline.Size = buttonBoxSize
                            buttonOutline.Transparency = itemOpacity
                            buttonOutline.Visible = childrenVisible

                            buttonFill.Position = itemPosition + Vector2.new(2, 2)
                            buttonFill.Size = buttonBoxSize - Vector2.new(4, 4)
                            buttonFill.Transparency = itemOpacity
                            buttonFill.Visible = childrenVisible
                            buttonFill.Color = self._color_crust

                            -- handle input
                            if hoverAt(itemPosition, buttonBoxSize) then
                                if clickFrame and itemCallback then
                                    safeCall(itemCallback, sectionItem['value'])
                                end

                                buttonOutline.Color = self._color_accent
                            else
                                buttonOutline.Color = self._color_crust
                            end

                            sectionY = sectionY + 22 + buttonTextH
                        elseif itemType == 'label' then
                            local labelDraw = itemDraws[1]
                            local labelText = sectionItem['label']
                            local _labelW, labelH = self._GetTextBounds(labelText)

                            labelDraw.Text = labelText
                            labelDraw.Position = itemPosition
                            labelDraw.Transparency = itemOpacity
                            labelDraw.Visible = childrenVisible
                            labelDraw.Color = self._color_text

                            sectionY = sectionY + labelH + 8
                        elseif itemType == 'colorpicker' then
                            local colorpickerOutline = itemDraws[1]
                            local colorpickerFill = itemDraws[2]
                            local colorpickerShadow = itemDraws[3]
                            local colorpickerLabel = itemDraws[4]

                            local boxSize = Vector2.new(30, 14)
                            local boxPosition = itemPosition + Vector2.new(sectionW - boxSize.x - self._padding * 3, 0)
                            colorpickerOutline.Position = boxPosition
                            colorpickerOutline.Size = boxSize
                            colorpickerOutline.Transparency = itemOpacity
                            colorpickerOutline.Visible = childrenVisible
                            colorpickerOutline.Color = self._color_crust

                            colorpickerFill.Position = boxPosition + Vector2.new(1, 1)
                            colorpickerFill.Size = boxSize - Vector2.new(2, 2)
                            colorpickerFill.Transparency = itemOpacity
                            colorpickerFill.Color = Color3.fromRGB(unpack(sectionItem['value']))
                            colorpickerFill.Visible = childrenVisible

                            colorpickerShadow.Position = boxPosition + Vector2.new(4, 4)
                            colorpickerShadow.Size = boxSize - Vector2.new(8, 8)
                            colorpickerShadow.Transparency = itemOpacity * 0.25
                            colorpickerShadow.Visible = childrenVisible

                            colorpickerLabel.Position = itemPosition
                            colorpickerLabel.Transparency = itemOpacity
                            colorpickerLabel.Visible = childrenVisible
                            colorpickerLabel.Color = self._color_text

                            -- handle input
                            if hoverAt(boxPosition, boxSize) then
                                if clickFrame then
                                    local colorpickerCallback = function(newColor)
                                        sectionItem['value'] = newColor

                                        if itemCallback then
                                            safeCall(itemCallback, Color3.fromRGB(unpack(sectionItem['value'])) )
                                        end
                                    end

                                    self:_SpawnColorpicker(sectionItem['value'], sectionItem['label'], colorpickerCallback, sectionItem)
                                elseif ctxFrame then
                                    self:_SpawnDropdown({}, {'Copy', 'Paste'}, false, function (values)
                                        local action = values[1]
                                        if action == 'Copy' then
                                            self._clipboard_color = itemValue
                                        elseif action == 'Paste' then
                                            sectionItem['value'] = self._clipboard_color or itemValue
                                            if itemCallback then
                                                safeCall(itemCallback, Color3.fromRGB(unpack(sectionItem['value'])))
                                            end
                                        end
                                    end, mousePos, 60)
                                end
                            end

                            sectionY = sectionY + boxSize.y + 10
                        elseif itemType == 'key' then
                            local keyLabel = itemDraws[1]
                            local keyOutline = itemDraws[2]
                            local keyFill = itemDraws[3]
                            local keyText = itemDraws[4]

                            local buttonText = sectionItem['_listening'] == true and '...' or tostring(itemValue):upper()
                            local buttonTextW, buttonTextH = self._GetTextBounds(buttonText)
                            local buttonBoxSize = Vector2.new(buttonTextW + self._padding * 2, 20)
                            local buttonPosition = itemPosition + Vector2.new(sectionW - buttonBoxSize.x - self._padding * 3, 0)
                            keyText.Position = buttonPosition + Vector2.new(self._padding, 4)
                            keyText.Transparency = itemOpacity
                            keyText.Text = buttonText
                            keyText.Visible = childrenVisible
                            keyText.Color = self._color_text

                            keyOutline.Position = buttonPosition
                            keyOutline.Size = buttonBoxSize
                            keyOutline.Transparency = itemOpacity
                            keyOutline.Visible = childrenVisible

                            keyFill.Position = buttonPosition + Vector2.new(2, 2)
                            keyFill.Size = buttonBoxSize - Vector2.new(4, 4)
                            keyFill.Transparency = itemOpacity
                            keyFill.Visible = childrenVisible
                            keyFill.Color = self._color_crust

                            keyLabel.Position = itemPosition + Vector2.new(0, buttonTextH / 2 + 1)
                            keyLabel.Transparency = itemOpacity
                            keyLabel.Visible = childrenVisible
                            keyLabel.Color = self._color_text

                            -- handle input
                            if hoverAt(buttonPosition, buttonBoxSize) then
                                if clickFrame then
                                    -- only one keybind listens at a time
                                    local previous = self._listening_item
                                    if previous and previous ~= sectionItem then
                                        previous['_listening'] = false
                                    end
                                    sectionItem['_listening'] = true
                                    self._listening_item = sectionItem
                                    self._inputs['m1']['click'] = false -- the click that started listening isn't a key
                                end

                                keyOutline.Color = self._color_accent
                            else
                                keyOutline.Color = self._color_crust
                            end

                            if sectionItem['_listening'] then
                                if itemVisible then
                                    sectionItem['_listen_seen'] = true
                                end

                                local stopListening = false
                                if self._inputs['esc'].click or self._inputs['m1'].click then
                                    -- Esc or a left click cancels and keeps the current key
                                    stopListening = true
                                else
                                    for keycode, inputData in pairs(self._inputs) do
                                        -- 'shift' / 'ctrl' / 'alt' fire together with their left / right
                                        -- versions; skip them so the side-specific name is always chosen
                                        if inputData['click'] and not GENERIC_MODIFIERS[keycode] then
                                            sectionItem['value'] = keycode
                                            stopListening = true
                                            break
                                        end
                                    end
                                end

                                if stopListening then
                                    sectionItem['_listening'] = false
                                    if self._listening_item == sectionItem then
                                        self._listening_item = nil
                                    end
                                end
                            end

                            sectionY = sectionY + 22 + buttonTextH
                        end

                        if not itemVisible then
                            undrawAll(itemDraws)
                        end
                    end
                end

                -- section core
                local sectionBackdrop = sectionDraws[1]
                local sectionCrust = sectionDraws[2]
                local sectionBorder = sectionDraws[3]
                local sectionTitle = sectionDraws[4]

                -- clip the frame to the viewport: a section cut off by scrolling keeps its strokes at the cut
                local frameTop = math.max(sectionPos.y, viewTop)
                local frameBottom = math.min(sectionPos.y + sectionY, viewBottom)
                local frameVisible = frameBottom - frameTop > 2 and childrenVisible

                sectionCrust.Position = Vector2.new(sectionPos.x, frameTop)
                sectionCrust.Size = Vector2.new(sectionW, frameBottom - frameTop)
                sectionCrust.Transparency = baseOpacity
                sectionCrust.Visible = frameVisible
                sectionCrust.Color = self._color_crust

                sectionBorder.Position = Vector2.new(sectionPos.x + 1, frameTop + 1)
                sectionBorder.Size = Vector2.new(sectionW - 2, frameBottom - frameTop - 2)
                sectionBorder.Transparency = baseOpacity
                sectionBorder.Visible = frameVisible
                sectionBorder.Color = self._color_overlay

                local _sectionTitleW, sectionTitleH = self._GetTextBounds('')
                sectionTitle.Position = sectionPos + Vector2.new(10, - sectionTitleH / 2)
                sectionTitle.Transparency = baseOpacity
                sectionTitle.Visible = childrenVisible and sectionPos.y - sectionTitleH / 2 >= viewTop - 3 and sectionPos.y <= viewBottom
                sectionTitle.Color = self._color_text

                sectionBackdrop.Visible = false

                sectionY = sectionY + self._padding
                if section['fullWidth'] then
                    local bottom = math.max(totalSectionH_0, totalSectionH_1) + sectionY
                    totalSectionH_0, totalSectionH_1 = bottom, bottom
                    halfIndex = 0
                elseif opposite == 1 then
                    totalSectionH_0 = totalSectionH_0 + sectionY
                    halfIndex = halfIndex + 1
                else
                    totalSectionH_1 = totalSectionH_1 + sectionY
                    halfIndex = halfIndex + 1
                end
                tab['_contentH'] = math.max(totalSectionH_0, totalSectionH_1)
            else
                -- tab is not active
                undrawAll(sectionDraws)

                -- and its items
                for _, sectionItem in ipairs(sectionItems) do
                    undrawAll(sectionItem['_drawings'])
                end
            end
        end
    end

    -- a slider drag ends on release, even if the slider wasn't drawn this frame
    if self._slider_drag and not self._inputs['m1'].held then
        self._slider_drag = nil
    end

    -- a keybind stops listening once it's no longer on screen (tab switched, scrolled away, menu
    -- closed), so it can't stay stuck waiting for a key
    local listening = self._listening_item
    if listening then
        if not menuOpen or not listening['_listen_seen'] then
            listening['_listening'] = false
            self._listening_item = nil
        else
            listening['_listen_seen'] = false
        end
    end

    -- a Choice's list closes once its box is no longer on screen (tab switched, scrolled away)
    local openDropdown = self._active_dropdown
    if openDropdown and openDropdown['owner'] and not openDropdown['_seen'] then
        self:_RemoveDropdown()
    end

    -- finalize all input
    self._tick = os.clock()
end

-- Draws one frame and handles input. Safe to keep calling after Destroy (it does nothing).
-- An error inside the library is reported once and the frame is skipped, instead of the error
-- ending the caller's loop.
function UILib:Step()
    if self._destroyed then
        return
    end

    self._in_step = true
    local ok, err = pcall(self._StepFrame, self)
    self._in_step = false

    if not ok then
        local message = tostring(err)
        self._reported_errors = self._reported_errors or {}
        if not self._reported_errors[message] then
            self._reported_errors[message] = true
            libWarn('error during Step (reported once): ' .. message)
        end
        self._tick = os.clock()
    end

    local removals = self._remove_queue
    if removals then
        self._remove_queue = nil
        for _, item in ipairs(removals) do
            self:_FinishRemove(item)
        end
    end

    if self._destroy_pending then
        self._destroy_pending = false
        self:Destroy()
    end
end

function UILib:Destroy()
    if self._destroyed then
        return -- already destroyed: calling it again is harmless
    end
    if self._in_step then
        -- called from a callback while Step is running: finish this frame first, then destroy
        self._destroy_pending = true
        return
    end
    self._destroyed = true

    -- remove core
    for _, drawing in pairs(self._tree['_drawings']) do
        drawing:Remove()
    end

    -- remove dropdown
    self:_RemoveDropdown()
    self:_RemoveColorpicker()

    -- remove tree
    for _, tab in pairs(self._tree['_tabs']) do
        if tab['_drawings'] then
            for _, drawing in pairs(tab['_drawings']) do
                drawing:Remove()
            end
        end

        if tab._sections then
            for _, section in pairs(tab['_sections']) do
                for _, drawing in pairs(section['_drawings']) do
                    drawing:Remove()
                end

                if section._items then
                    for _, item in pairs(section._items) do
                        for _, drawing in pairs(item['_drawings']) do
                            drawing:Remove()
                        end
                    end
                end
            end
        end
    end

    UILib._ReleaseTextMeasure()
    self._tree = nil
end

return UILib
-- x11 lib end
