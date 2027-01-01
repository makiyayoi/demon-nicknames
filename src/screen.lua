-- Puts parts on the screen of the field (WB_MapUI). From yayoi-mcm.
-- Positions count from the middle of the screen, so other aspect ratios stay centered. A whole 16:9 screen is 1920 x 1080.
local screen = {
    WHITE = { R = 0.85, G = 0.85, B = 0.85, A = 1 },
    KEY = { R = 0.8, G = 0.6, B = 0.25, A = 1 },         -- the keys in the key hints
    GRAY = { R = 0.55, G = 0.55, B = 0.55, A = 1 },
}
local MIDDLE = { Minimum = { X = 0.5, Y = 0.5 }, Maximum = { X = 0.5, Y = 0.5 } }
local MAP_UI = { class = "/Game/Blueprints/UI/Map/WB_MapUI" }

local widgets, shown = {}, {}
local font                          -- a font of the game that has Japanese. nil before looking for it

-- Looks for a Japanese text on the screen and borrows its font. The standard one if there is none.
local function find_font()
    font = false
    local ok, texts = pcall(unreal.object.find, { class = "/Script/UMG.TextBlock" })
    if not ok then return end
    for i = 1, math.min(#texts, 300) do
        local got, text = pcall(unreal.object.get, texts[i], "Text")
        if got and type(text) == "table" then text = text.value or text.source end
        if got and type(text) == "string" and text:find("[\227-\237]") then
            local a, object = pcall(unreal.object.get, texts[i], "Font.FontObject")
            local b, face = pcall(unreal.object.get, texts[i], "Font.TypefaceFontName")
            if a and object then font = { object = object, face = b and face or nil }; return end
        end
    end
end

-- The font to write with, { object =, face = } or false for the standard one. Looks again if the game has thrown it away.
function screen.font()
    if font then
        local ok, there = pcall(unreal.system.IsValid, font.object)
        if ok and not there then font = nil end
    end
    if font == nil then find_font() end
    return font
end

local function put(key, description, stamp)
    if shown[key] == stamp then return end
    if widgets[key] then widgets[key]:replace(description) else widgets[key] = unreal.widget(description) end
    shown[key] = stamp
end

-- A part, placed by its middle. Gives false when the game does not take the description.
function screen.part(key, class, x, y, width, height, set, layer, stamp)
    local slot = { Anchors = MIDDLE, Position = { X = x, Y = y }, Alignment = { X = 0.5, Y = 0.5 }, ZOrder = layer }
    if width then slot.Size = { X = width, Y = height } else slot.AutoSize = true end
    local ok, why = pcall(put, key, { class = class, parent = MAP_UI, set = set, slot = slot }, stamp .. "|" .. x .. "|" .. y .. "|" .. tostring(width))
    if not ok then infinifusion.log("part " .. key .. ": " .. tostring(why)) end
    return ok
end

-- Removes what has a name that matches pattern.
function screen.remove(pattern)
    for key, widget in pairs(widgets) do
        if key:find(pattern) then widget:remove(); widgets[key], shown[key] = nil, nil end
    end
end

function screen.clear()
    local old = widgets
    widgets, shown = {}, {}
    for _, widget in pairs(old) do pcall(widget.remove, widget) end
end

-- Where the mouse is, counted from the middle of the screen.
function screen.mouse(player)
    local ok, x, y = unreal.widget_layout.GetMousePositionScaledByDPI(player)
    if not ok then return nil end
    local size, scale = unreal.widget_layout.GetViewportSize(), unreal.widget_layout.GetViewportScale()
    return x - size.X / scale / 2, y - size.Y / scale / 2
end

return screen
