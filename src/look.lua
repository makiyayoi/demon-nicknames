-- The look, the sounds and the words of the game's own screen for the player's name (WB_NameEntry), taken from its assets.
-- That screen itself is not used: it writes the name of the player. Whatever cannot be had is done without.
local screen = require("screen")
local texts = require("text")
local look = { GOLD = { R = 1, G = 0.807, B = 0.3325, A = 1 }, RED = { R = 1, G = 0.2016, B = 0.1144, A = 1 },
               NAME = { R = 1, G = 0.17, B = 0.09, A = 1 }, MESSAGE = { R = 0.47, G = 0.9, B = 0.68, A = 1 } }      -- the colors in the message window
local FONTS = "/Game/Design/Font/"
local KLEE, RODIN, BUTTON = "FOT-KleePro-DB_Font", "FOT-RodinCattleyaPro-DB_Font", "FOT-RodinCamillePro-DB_Font"
local CHECKED = { KLEE, RODIN, "FOT-RodinCattleyaPro-B_Font", BUTTON, "FOT-RodinCamillePro-B_Font" }
local PICTURE = "/Game/Design/UI/NameEntry/entry/entry_01.entry_01"     -- 1024 x 256
local WORDS = "/Game/Blueprints/Gamedata/BinTable/CommonWindow/Keyboard/KeyboardMessage.KeyboardMessage"
local KEYBOARD = "/Script/Project.SingleKeyboardAsyncFunction"
local LAYER = 96

local language = "en"
local fonts, picture, words, checks = {}, nil, {}, false
local told = false

local OWN = {                       -- what the game has no words for, and what stands in when its own cannot be read
    ja = { ok = "決定", yes = "はい", no = "いいえ", sure = "この名前でよろしいですか？", letters = "以下の文字を使うことはできません\n「<program 0>」", sample = "あ" },
    en = { ok = "Confirm", yes = "Yes", no = "No", sure = "Is this name okay?", letters = "The following letter cannot be used: \"<program 0>\"", sample = "A" },
    ko = { sample = "가" },
    hans = { sample = "中" },
    hant = { sample = "中" },
}
local LABELS = { ok = "KBD_OK_1", yes = "KBD_FINAL_CONFIRMATION_YES", no = "KBD_FINAL_CONFIRMATION_NO", sure = "KBD_FINAL_CONFIRMATION", letters = "KBD_UNSUPPORTED_LETTER_DIALOG" }

local function load(path)
    local ok, got = pcall(unreal.system.LoadAsset_Blocking, path)
    if ok and got then return got end
    infinifusion.log("cannot load " .. path .. (ok and "" or ": " .. tostring(got)))
end
local function font_path(name) return FONTS .. name .. "." .. name end

-- What a table like OWN has for the language of the game: ja, en, ko, hans (simplified Chinese) or hant (traditional). en for any other.
function look.pick(from)
    local now = tostring(smtvv.system_data.GetL10NName())
    if now:find("^zh") then return (now:find("Hant") or now:find("TW") or now:find("HK")) and from.hant or from.hans end
    return from[now:sub(1, 2)] or from.en
end
local function own() return look.pick(OWN) end

---------------------------------------------------------------- letters

-- The letters of text that the fonts of the game do not have, each once.
local function missing(text)
    local set = {}
    for i, name in ipairs(CHECKED) do set["FontObject_" .. i] = font_path(name) end
    local left = unreal.class(KEYBOARD).CheckFontUnsupportedCharacter(text, set)
    local there, out = {}, {}
    for _, code in utf8.codes(left, true) do there[code] = true end
    for _, code in utf8.codes(text, true) do
        if not there[code] and code ~= 0x20 and code ~= 0x3000 then there[code] = true; out[#out + 1] = utf8.char(code) end
    end
    return table.concat(out)
end

function look.missing(text)
    if not checks or text == "" then return "" end
    local ok, out = pcall(missing, text)
    return ok and out or ""
end

---------------------------------------------------------------- getting it all

-- Before the screen opens. Gives the language.
function look.prepare()
    language = tostring(smtvv.system_data.GetL10NName())
    local borrowed = screen.font()
    fonts = {}
    -- The Japanese fonts of that screen have no Korean or Chinese letters for sure, so those languages borrow one that is on the screen now.
    if not language:find("^ko") and not language:find("^zh") then
        for _, name in ipairs { KLEE, RODIN, BUTTON } do fonts[name] = load(font_path(name)) end
    end
    picture = load(PICTURE)
    words = {}
    local messages = load(WORDS)
    for name, label in pairs(LABELS) do
        local ok, text = pcall(function() return texts.read(unreal.object.call(messages, "GetTextByLabel", label)) end)
        if messages and ok and text and text ~= "" then
            text = text:gsub("<program 0>", "\1"):gsub("<[^<>]*>", ""):gsub("\1", "<program 0>"):gsub("\r", "")
            if name == "sure" then text = text:match("\n%s*([^\n]+)%s*$") end         -- the line before it has the name of the player
            if text and (name ~= "letters" or text:find("<program 0>", 1, true)) then words[name] = text end
        end
        words[name] = words[name] or own()[name] or OWN.en[name]
    end
    for _, name in ipairs(CHECKED) do load(font_path(name)) end
    local ok, bad = pcall(missing, own().sample)
    -- No help when it turns down a plain letter. The fonts asked are Japanese ones, which would turn down many Korean and simplified letters.
    checks = ok and bad == "" and not language:find("^ko") and not language:find("^zh")
    if not told then
        told = true
        infinifusion.log(("language %s, letters can be checked: %s, font on the screen: %s"):format(language, tostring(checks) .. (ok and "" or " " .. tostring(bad)), borrowed and tostring(borrowed.object) or "none"))
    end
    return language
end

function look.word(name, value) return (words[name]:gsub("<program 0>", function() return value or "" end)) end
function look.quoted(name) return language:find("^ja") and "「" .. name .. "」" or name end

-- which: "Cursor", "Decide", "Cancel" or "Error"
function look.sound(which)
    pcall(function() unreal.object.call(unreal.class("/Script/Project.ProjectSoundManager").Get(), "PlaySystemSE", which) end)
end

---------------------------------------------------------------- drawing

-- Puts a font into the properties of a part, below prefix.
local function use_font(set, prefix, name, size)
    local font = fonts[name]
    set[prefix .. "Size"] = size
    set[prefix .. "OutlineSettings.OutlineSize"] = 2
    if font then
        set[prefix .. "FontObject"], set[prefix .. "TypefaceFontName"] = font, "Default"
    else
        local other = screen.font()
        if other then set[prefix .. "FontObject"], set[prefix .. "TypefaceFontName"] = other.object, other.face end
    end
    return set
end

-- What the text box gets, from all of the look (1) down to nothing of it (4).
function look.box(level, text, hint)
    local set = { Text = text }
    if level <= 3 then
        use_font(set, "WidgetStyle.Font.", KLEE, 36)
        if level == 3 then set["WidgetStyle.Font.OutlineSettings.OutlineSize"] = nil end
    end
    if level <= 2 then set["WidgetStyle.ForegroundColor"], set.Justification = { SpecifiedColor = look.GOLD }, "Center" end
    if level == 1 then set["WidgetStyle.BackgroundColor"], set.HintText = { SpecifiedColor = { R = 1, G = 1, B = 1, A = 0 } }, hint end
    return set
end

local STYLES = { entry = { KLEE, 36 }, header = { RODIN, 30 }, button = { BUTTON, 30 }, small = { RODIN, 16 } }
function look.text(key, x, y, text, style, color)
    if text == "" then screen.remove("^" .. key .. "$"); return end
    local font, size = STYLES[style][1], STYLES[style][2]
    local set = use_font({ Text = text, Justification = "Center", ColorAndOpacity = { SpecifiedColor = color or screen.WHITE } }, "Font.", font, size)
    screen.part(key, "/Script/UMG.TextBlock", x, y, nil, nil, set, LAYER, text .. "|" .. style .. (color and color.R .. color.G or ""))
end

local function cut(key, x, y, width, height, cell, color, layer, flipped)
    local done = picture and screen.part(key, "/Script/UMG.Image", x, y, width, height, {
        ["Brush.ResourceObject"] = picture, ["Brush.ImageSize"] = { X = cell[3], Y = cell[4] }, ColorAndOpacity = color,
        ["Brush.UVRegion"] = { Min = { X = cell[1] / 1024, Y = cell[2] / 256 }, Max = { X = (cell[1] + cell[3]) / 1024, Y = (cell[2] + cell[4]) / 256 }, bIsValid = 1 },
        ["RenderTransform.Scale"] = { X = 1, Y = flipped and -1 or 1 } }, layer, "cut" .. color.R .. color.A)
    return done
end

function look.plate(key, x, y, width, height, color, layer) screen.part(key, "/Script/UMG.Image", x, y, width, height, { ColorAndOpacity = color }, layer, color.R .. "," .. color.A) end

-- The dark band with a golden line above and below. glow: 0 to 1. The game adds the same line once more with it; here its color is as bright as both.
function look.frame(y, glow)
    local dark, line = { R = 0, G = 0, B = 0, A = 0.25 }, { R = 0.413 + 0.587 * glow, G = 0.314 + 0.686 * glow, B = 0.098 + 0.336 * glow, A = 1 }
    if not cut("frame_band", 0, y, 920, 128, { 10, 210, 920, 1 }, dark, 93) then look.plate("frame_band", 0, y, 920, 128, dark, 93) end
    for i, side in ipairs { 1, -1 } do
        if not cut("frame_line" .. i, 0, y + 50 * side, 920, 80, { 10, 156, 920, 80 }, line, 94, side < 0) then look.plate("frame_line" .. i, 0, y + 64 * side, 920, 2, line, 94) end
    end
end

-- Something like the message window at the bottom, where the game asks. Its upper edge fades in: plates one over the other, each
-- beginning a little lower, and so many that no step can be seen. They all reach the bottom, so that no gap can show between them.
local FADE = { top = 225, step = 3, count = 40, dark = 0.76, bottom = 700 }
local function darkness(i) local part = i / FADE.count; return FADE.dark * part * part * (3 - 2 * part) end
-- Adds some of the plates after the first done ones, not all in one frame. Gives how many there are now.
function look.message(key, done)
    local last = math.min(done + 8, FADE.count)
    for i = done + 1, last do
        local top = FADE.top + FADE.step * (i - 1)
        look.plate(key .. i, 0, (top + FADE.bottom) / 2, 4000, FADE.bottom - top, { R = 0, G = 0, B = 0, A = 1 - (1 - darkness(i)) / (1 - darkness(i - 1)) }, 93)
    end
    return last
end

look.BUTTON = { width = 536, height = 72 }
function look.button(key, x, y, text, chosen)
    local color = chosen and { R = 1, G = 0.807, B = 0.333, A = 1 } or { R = 0.25, G = 0.2, B = 0.083, A = 1 }
    if not cut(key .. "_plate", x, y, look.BUTTON.width, look.BUTTON.height, { 10, 10, 536, 72 }, color, 94) then
        look.plate(key .. "_plate", x, y, look.BUTTON.width, look.BUTTON.height, { R = color.R * 0.3, G = color.G * 0.3, B = color.B * 0.3, A = 1 }, 94)
    end
    look.text(key .. "_text", x, y - 2, text, "button", chosen and look.GOLD or screen.GRAY)
end

return look
