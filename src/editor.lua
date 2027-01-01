-- A screen to type a name into, for any use: it knows nothing of demons. Only editor.open, editor.close and editor.tick are for others.
-- It needs look.lua, text.lua, screen.lua and game.lua, and editor.tick in every frame. It follows the game's own screen for the player's name: type, Enter, then Yes or No.
-- The name is typed into a text box of Unreal, with the input method of Windows. As in the game, the gamepad has only OK and Cancel here.
-- States: "type" (the box has the keys), "left" (it has just let go of them), "sure" (Yes or No) and "none" (no text box: only Cancel).
local game = require("game")
local screen = require("screen")
local texts = require("text")
local look = require("look")
local get, call = unreal.object.get, unreal.object.call
local editor = {}

local MAP_UI = "/Game/Blueprints/UI/Map/WB_MapUI"
local MIDDLE = { Minimum = { X = 0.5, Y = 0.5 }, Maximum = { X = 0.5, Y = 0.5 } }
-- Places count from the middle of the screen. Those for typing are the game's.
local HEADER_Y, MISTAKE_Y, ENTRY_Y, CONFIRM_Y, HINTS_Y = -280, -152, 40, 250, 430
local NAME_Y, QUESTION_Y, YES_Y, NO_Y = 367, 432, 90, 182
local SURE_HINTS_Y = 306            -- above the name: the game has its own buttons at the bottom, from 475 on
local MARK = 777                    -- the least width of our text box, to find it among the parts of the window
local LAYER = 96
local NEVER = "<"                   -- begins a tag in the texts of the game, and the rest of the sentence would be lost

local wanted                        -- what editor.open got, until the controls of the game are free
local open                          -- { player, about, text, state, box, had, wait, click, mistake, yes, glow, band, typed, alt }
local escape                        -- Esc went down here. Without that it belongs to the input method

local told = false                  -- whether the log says how the box was made

local KEYS = {
    up = { "Up", "Gamepad_DPad_Up" }, down = { "Down", "Gamepad_DPad_Down" }, use = { "Enter", "Gamepad_FaceButton_Bottom" }, ok = { "Gamepad_FaceButton_Bottom" },
    away = { "Tab", "Gamepad_DPad_Up", "Gamepad_DPad_Down", "Gamepad_DPad_Left", "Gamepad_DPad_Right" },     -- may take the keys from the box
}

local function ask(state, key) return call(open.player, state, key) end
local function pressed(name)
    for _, key in ipairs(KEYS[name]) do if ask("WasInputKeyJustPressed", key) then return true end end
    return false
end
---------------------------------------------------------------- the text box

local function drop_box()
    local box = open.box
    open.box = nil
    if not box then return end
    pcall(box.widget.remove, box.widget)
    pcall(unreal.widget.SetFocusToGameViewport)      -- so that the keys reach the game again
end

-- A new box draws its text at its left end for a frame or two, before it is centered. So it starts almost unseen, with the same text
-- as a plain one in its place, and is shown once it has settled. Not 0, as parts that cannot be seen at all may not be laid out.
local UNSEEN, SETTLED = 0.01, { frames = 4, seconds = 0.05 }
local veils = true                  -- false when the game does not take that

-- level: how much of the look it gets, in case the game does not take all of it
local function make_box(level)
    drop_box()
    local at = level
    while at <= 4 do
        local set = look.box(at, open.text, open.about.hint)
        set.MinimumDesiredWidth = MARK
        if veils then set.RenderOpacity = UNSEEN end
        local ok, widget = pcall(unreal.widget, { class = "/Script/UMG.EditableTextBox", parent = { class = MAP_UI }, set = set,
            slot = { Anchors = MIDDLE, Alignment = { X = 0.5, Y = 0.5 }, Position = { X = 0, Y = ENTRY_Y }, Size = { X = 1198, Y = 64 }, ZOrder = LAYER } })
        if ok then open.box = { widget = widget, level = at, tries = 0, wait = 0, veiled = veils, frames = 0, seconds = 0 }; return true end
        infinifusion.log("text box, level " .. at .. ": " .. tostring(widget))
        if veils then veils = false else at = at + 1 end        -- once more without it, before giving up some of the look
    end
    return false
end

-- Shows the box when it has settled. When that fails, it is made again without hiding it.
local function unveil(seconds)
    local box = open.box
    if not box.veiled then return end
    box.frames, box.seconds = box.frames + 1, box.seconds + seconds
    if box.frames < SETTLED.frames or box.seconds < SETTLED.seconds then return end
    local ok, why = pcall(call, box.path, "SetRenderOpacity", 1)
    if ok then box.veiled = false; return end
    infinifusion.log("the text box stays hidden: " .. tostring(why))
    veils, open.had = false, false
    make_box(box.level)
end

local function find_box()
    local out = {}
    for _, window in ipairs(unreal.widget.GetAllWidgetsOfClass(MAP_UI .. ".WB_MapUI_C", false)) do
        for _, part in ipairs(call(get(get(window, "WidgetTree"), "RootWidget"), "GetAllChildren")) do
            local ok, width = pcall(get, part, "MinimumDesiredWidth")
            if ok and width == MARK then out[#out + 1] = part end
        end
    end
    return out
end

local function focused(path) return call(path, "HasKeyboardFocus") or call(path, "HasFocusedDescendants") end

local function to_type(mistake)
    open.state, open.mistake, open.had = "type", mistake, false
    if not make_box(1) then open.state, open.mistake = "none", "Typing is not available here" end
end

-- The name is written. Gives true when there is nothing to ask. Before a name is taken away it asks too, with the hint as what comes back.
local function decide()
    drop_box()
    open.text = texts.clean(open.text, open.about.longest)
    if open.text == "" and not open.about.text then look.sound("Decide"); return true end
    local bad = open.text:match("[" .. NEVER .. "]") or look.missing(open.text)
    if bad ~= "" then
        look.sound("Error")
        infinifusion.log("letters turned down: " .. bad)
        to_type(look.word("letters", bad))
        return false
    end
    look.sound("Decide")
    open.state, open.yes, open.mistake = "sure", true, nil
end

-- What is in the box now. The input method shows what it has not finished there too.
local function read_box()
    local path = open.box and open.box.path
    local ok, text = pcall(function() return texts.read(call(path, "GetText")) end)
    if not (path and ok and text) then return end
    if open.had and text ~= open.text then look.sound("Cursor") end
    open.text = text
end

local function over(y)              -- whether the mouse is on the button at this height
    local mouse_x, mouse_y = screen.mouse(open.player)
    return mouse_x and math.abs(mouse_x) <= look.BUTTON.width / 2 and math.abs(mouse_y - y) <= look.BUTTON.height / 2
end

local function note_click()
    if open.click then return end
    if ask("WasInputKeyJustPressed", "LeftMouseButton") or ask("IsInputKeyDown", "LeftMouseButton") then open.click = over(CONFIRM_Y) and "button" or "beside"
    elseif pressed("away") then open.click = "beside" end
end

-- Gives the box the keys, and notices when it lets go of them: Enter, or a click beside it.
local function tick_type(seconds)
    local box = open.box
    if box.path then
        if focused(box.path) then
            read_box()
            if not told then told = true; infinifusion.log(("the text box has the keys, after %d tries, level %d"):format(box.tries, box.level)) end
            open.had, open.typed = true, true
            open.alt = ask("WasInputKeyJustPressed", "LeftAlt") and 1 or math.max(0, (open.alt or 0) - seconds)
            unveil(seconds)
            return
        end
        if open.had then
            read_box()
            open.state, open.wait, open.click = "left", 0.15, nil
            note_click()
            if open.alt > 0 then open.click = open.click or "beside" end      -- Alt+Tab: another window, not Enter
            drop_box()
            return
        end
    end
    box.wait = box.wait - seconds
    if box.wait > 0 then return end
    box.wait, box.tries = 0.05, box.tries + 1
    if box.tries > 12 and not open.typed then       -- once it worked, it does again when the window of the game is back
        infinifusion.log(("the text box, level %d, %s"):format(box.level, box.path and "does not get the keys" or "is not there"))
        if box.path or box.level == 4 or not make_box(box.level + 1) then drop_box(); open.state, open.mistake = "none", "Typing is not available here" end
        return
    end
    local found = find_box()
    box.path = found[(box.tries - 1) % math.max(1, #found) + 1]
    if not box.path then return end
    if box.tries % 2 == 1 then call(box.path, "SetKeyboardFocus") else call(box.path, "SetUserFocus", open.player) end
end

---------------------------------------------------------------- drawing

local function hints()
    local pad, b = smtvv.pad.CheckGamePadUI(), game.button_names()
    local cancel = open.state == "sure" and "Back" or "Cancel"
    if open.state == "none" then return (pad and b.b or "Esc") .. ": Cancel" end
    return pad and ("%s: OK     %s: %s"):format(b.a, b.b, cancel) or ("Enter: OK     Esc: %s"):format(cancel)
end

local drawn                         -- what is on the screen, to write it again only after a change
local function draw(seconds)
    local sure = open.state == "sure"
    if sure then open.band = look.message("sure_band", open.band or 0)
    else                            -- the lines glow up and down in 2 seconds, as in the game
        open.glow = (open.glow + seconds) % 2
        look.frame(ENTRY_Y, 1 - math.abs(1 - open.glow // 0.1 * 0.1))
    end
    local stand_in = open.state == "left" or open.state == "type" and open.box and open.box.veiled
    local now = table.concat({ open.state, tostring(stand_in), open.text, tostring(open.yes), open.mistake or "", hints() }, "|")
    if now == drawn then return end
    drawn = now
    look.plate("back", 0, 0, 4000, 2200, { R = 0, G = 0, B = 0, A = sure and 0.2 or 0.5 }, 92)
    look.text("hints", 0, sure and SURE_HINTS_Y or HINTS_Y, hints(), "small", screen.KEY)
    look.text("header", 0, HEADER_Y, sure and "" or open.about.header, "header")
    look.text("mistake", 0, MISTAKE_Y, not sure and open.mistake or "", "header", look.RED)
    look.text("entry", 0, ENTRY_Y, stand_in and open.text or "", "entry", look.GOLD)           -- otherwise it is in the box
    if sure then
        screen.remove("^frame"); screen.remove("^ok")
        look.text("sure_name", 0, NAME_Y, look.quoted(open.text ~= "" and open.text or open.about.hint), "entry", look.NAME)
        look.text("sure", 0, QUESTION_Y, look.word("sure"), "entry", look.MESSAGE)
        look.button("sure_yes", 0, YES_Y, look.word("yes"), open.yes)
        look.button("sure_no", 0, NO_Y, look.word("no"), not open.yes)
    else
        screen.remove("^sure")
        open.band = nil
        look.button("ok", 0, CONFIRM_Y, look.word("ok"), true)
    end
end

---------------------------------------------------------------- opening and closing

-- text: what was decided, or nil. cut: closed by something else than the player
local function close(text, cut)
    if not open then return end
    local done = open.about.done
    pcall(drop_box)
    open, escape, drawn = nil, nil, nil
    screen.clear()
    game.resume()
    done(text, cut)
end

-- It did not even open.
local function drop()
    local about = wanted
    wanted = nil
    if about then about.done(nil, true) end
end

-- about: { header = the line above, text = what is there at first, hint = what an empty box shows, longest = narrow letters count as 1 and wide ones as 2, done = function }
-- done is called once, when the controls are free again: with the text ("" when it was emptied), or with nil when it was given up. Then also with true if
-- that was not the player but a battle, another map, loading or a mistake.
function editor.open(about) drop(); wanted = about end
function editor.close() drop(); close(nil, true) end

local function start(player)
    look.prepare()
    open = { player = player, about = wanted, text = wanted.text or "", glow = 0 }
    escape = nil
    wanted = nil
    game.stop(player)
    to_type()
    draw(0)
end

---------------------------------------------------------------- Enter, and Yes or No

-- The box has let go of the keys. A click that was not on the button only goes back to typing.
local function tick_left(seconds)
    note_click()
    open.wait = open.wait - seconds
    if open.wait > 0 then return end
    if open.click == "beside" then to_type() else return decide() end
end

local function tick_sure()
    if ask("WasInputKeyJustPressed", "LeftMouseButton") then
        if over(YES_Y) then open.yes = true elseif over(NO_Y) then open.yes = false else return end
    elseif pressed("up") or pressed("down") then open.yes = not open.yes; look.sound("Cursor"); return
    elseif not pressed("use") then return end
    if open.yes then look.sound("Decide"); return true end
    look.sound("Cancel")
    to_type()
end

local function tick(seconds)
    -- Esc and B also do something in the game, so they work when let go
    if ask("WasInputKeyJustPressed", "Escape") then escape = true end
    if escape and ask("WasInputKeyJustReleased", "Escape") or ask("WasInputKeyJustReleased", "Gamepad_FaceButton_Right") then
        escape = nil
        look.sound("Cancel")
        if open.state == "sure" then to_type() else close(); return end
    end
    local done
    if open.state == "type" then
        if pressed("ok") then read_box(); done = decide() else tick_type(seconds) end
    elseif open.state == "left" then done = tick_left(seconds)
    elseif open.state == "sure" then done = tick_sure() end
    if done then close(open.text); return end
    draw(seconds)
end

function editor.tick(seconds)
    game.check(seconds)
    if not open and not wanted then return end
    local player = unreal.gameplay_statics.GetPlayerController(0)
    if open and (player ~= open.player or not game.on_field()) then close(nil, true) end      -- another map, or a battle
    if not player then drop(); return end
    if wanted then
        if open or game.restoring() then return end
        if game.on_field() then
            local ok, why = pcall(start, player)
            if not ok then infinifusion.log("error, name: " .. tostring(why)); close(nil, true) end
        end
        drop()
        return
    end
    if not open then return end
    game.keep_stopped(player)
    local ok, why = pcall(tick, seconds)
    if not ok then infinifusion.log("error, name: " .. tostring(why)); close(nil, true) end      -- never leaves the controls stopped
end

return editor
