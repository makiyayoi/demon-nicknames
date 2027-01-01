-- Sentences of the game about one demon of the player: it wants to talk in the Haunt, it likes a gift, you part with it.
-- The game fills the name in by the kind, where a mod cannot reach. So each of these has a twin with a place for any text instead, under a label
-- of its own. Only when the demon has a nickname, the window gets the label of the twin.
local names = require("names")
local tell = require("tell")
local sentences = require("sentences")
local notice = {}
local OWN = "DemonNicknames_"
local PLACE = 0                     -- the place for any text. None of these sentences uses it otherwise
local labels = {}                   -- [label] = { file =, value = the number under which the window gets the kind }
local ready = {}                    -- [name of a file] = true when the twins are in it
local values = {}                   -- [window] = { [number] = value }
local asked                         -- the panels, while the game asks whether you part with a demon

local function file(path) return tostring(path):match("^/Game/.-([^/.]+)[^/]*$") end

function notice.start()
    for path, list in pairs(sentences) do
        for label, one in pairs(list) do
            local pages = {}
            for language, text in pairs(one.pages) do
                for i, page in ipairs(text) do
                    pages[i] = pages[i] or { ["$type"] = "text", value = {} }
                    pages[i].value[language] = page
                    if language == "en" then pages[i].value.default = page end
                end
            end
            labels[label] = { file = file(path), value = one.value }
            smtvv.script_message { asset = path, label = OWN .. label, from = label, set = { MessageTextPages = pages } }
        end
    end
end

-- The game has loaded a file, and the twins went in or not.
function notice.loaded(result)
    local name = file(result.asset)
    for _, one in pairs(labels) do
        if one.file == name then
            ready[name] = not result.error
            if result.error then tell.once(name, ("the sentences in %s stay as they are: %s"):format(name, tostring(result.error))) end
            return
        end
    end
end

function notice.value(call, value)
    values[call.self] = values[call.self] or {}
    values[call.self][call.InIndex] = value
end

-- Here the window gets the kind only after the sentence, so it is asked for in the way of the game.
function notice.ask(call) asked = call.self end
function notice.asked(call) if asked == call.self then asked = nil end end
function notice.question(call)
    if not asked or not labels[tostring(call.InLabel)] then return end
    local kind = unreal.object.call(asked, "GetDevilIdByIndex", unreal.object.get(asked, "movesrccursorindex"))
    notice.text(call, call.InScriptMessageAsset, "SetRichTextProgramValue", kind)
end

-- fill: the function of this window that fills a place with a text
function notice.text(call, asset, fill, kind)
    local label = tostring(call.InLabel)
    local one = labels[label]
    if not one or file(asset) ~= one.file then return end
    kind = kind or (values[call.self] or {})[one.value]
    local nick = type(kind) == "number" and kind > 0 and names.of(kind)
    if not nick then return end
    if not ready[one.file] or nick:find("<", 1, true) then        -- "<" begins a command in a text of the game
        return tell.once(label, label .. ": left as it is, " .. (ready[one.file] and nick or "no twin"))
    end
    unreal.object.call(call.self, fill, PLACE, nick)
    call.InLabel = OWN .. label
end

-- The question is over within a frame.
function notice.idle() asked = nil end
function notice.fresh() values, asked = {}, nil end

return notice
