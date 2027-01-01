-- The panels with a face, a name and HP: on the map, in battles and in the menus. All of them get their name from one function.
local names = require("names")
local texts = require("text")
local tell = require("tell")
local panels = {}
local seen, count = {}, 0           -- [panel] = { text = the name the game gave it, kind = of its demon, 0 for the player, nil until the game sets the face,
                                    --             own = false when it does not show a demon of the party }
local listing = 0                   -- above 0 while the status list of a battle is made. It has the enemies too
local others = 0                    -- above 0 while lists of kinds are made: the Compendium, results of a fusion, the Essences

local function set(panel, text) return pcall(unreal.object.call, panel, "SetCharaNameText", text) end

-- Whether an enemy of the same kind is in the battle. Where the two cannot be told apart, the name stays as it is.
function panels.enemy(kind)
    for place = 5, 12 do
        local unit = smtvv.unit.get { place = place }
        if unit and unit.demon == kind and unit.side == "E_BTL_SIDE_ENEMY" then return true end
    end
    return false
end

-- What a panel has to show, and the kind if that is a nickname.
local function wanted(one)
    if not one.own then return one.text end
    if not one.kind then
        local nick, kind = names.instead(one.text)
        return nick or one.text, kind
    end
    local nick = one.kind > 0 and names.of(one.kind)
    return nick or one.text, nick and one.kind
end

-- Takes the nickname away again from a panel that may be of an enemy.
local function checked(one)
    local text, kind = wanted(one)
    if kind and one.listed and panels.enemy(kind) then one.own = false; return one.text end
    return text
end

-- First a panel gets its name, and right after that the face. Kinds can share a name, and the player can have the name of a demon,
-- so the text alone only gives a first guess. The face has the number of the kind.
function panels.name(call)
    local text = texts.read(call.InName)
    if not text then tell.once("panel", "a panel got a name that cannot be read: " .. type(call.InName)); return end
    if seen[call.self] == nil then count = count + 1 end
    local one = { text = text, own = others == 0, listed = listing > 0 }
    seen[call.self] = one
    one.shown = checked(one)
    if one.shown ~= text then call.InName = one.shown end
end

function panels.face(call)
    local one = seen[call.self]
    if not one or one.kind or type(call.InCharaID) ~= "number" then return end       -- without a new name it is only cleared
    one.kind = call.InCharaID
    if one.listed and not one.own and others == 0 then one.own = true end     -- the guess may have been another kind
    local text = checked(one)
    if text ~= one.shown and set(call.self, text) then one.shown = text end
end

function panels.list(step) listing = math.max(0, listing + step) end
function panels.other(step) others = math.max(0, others + step) end
function panels.idle() listing, others = 0, 0 end       -- between two frames none of these functions runs

-- Writes the names again, after another choice or a load. A panel that is gone is forgotten.
function panels.again()
    for panel, one in pairs(seen) do
        if one.own then
            one.shown = wanted(one)
            if not set(panel, one.shown) then seen[panel] = nil; count = count - 1 end
        end
    end
end

-- Each battle makes new panels.
function panels.tidy()
    if count < 150 then return end
    for panel in pairs(seen) do
        local ok, there = pcall(unreal.system.IsValid, panel)
        if not ok or not there then seen[panel] = nil; count = count - 1 end
    end
    if count >= 150 then seen, count = {}, 0 end
end

return panels
