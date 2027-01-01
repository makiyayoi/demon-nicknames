-- The status screen, and the page at the left of the menus: one window for both, that looks its name up by the kind.
-- The game shows many things in it, so here is found out whether it is the player's own demon.
local names = require("names")
local panels = require("panels")
local stock = require("stock")
local tell = require("tell")
local target = require("target")
local status = {}
local page                          -- { source = the object with the data, left = the data } of what the window writes next
local camp                          -- "own" or "kind": what the lists of the menu and of a healer are about. One object serves them all
local place                         -- the same for the page at the left in the World of Shadows
local ENTRY = { E_UI_STATUS_BOOK_BOOK = true, E_UI_STATUS_BOOK_OLD = true, E_UI_STATUS_BOOK_CUSTOM = true, E_UI_STATUS_BOOK_ORIGINAL = true }

-- An enum value can come as its name or as its number. prefix: what the names here leave out
local function one_of(value, prefix, list) return list[type(value) == "string" and value:gsub("^.*::", ""):gsub("^" .. prefix, "") or value] or false end
-- The uses of the status screen in the World of Shadows. All others show kinds, not demons of the party.
local FUSION = { UNITE_FIRST = true, UNITE_SECOND = true, UNITE_SEARCH_SECOND = true, UNITE_SEARCH_BIBLE_SECOND = true, UNITE_SPECIAL_SECOND = true,
    [9] = true, [10] = true, [12] = true, [14] = true, [16] = true }
local INHERIT = { UNITE_USTUSEMI_SECOND = true, UNITE_INHERIT_RESULT = true, UNITE_SKILL_INHERIT = true, UNITE_RESISTANCES_INHERIT_RESULT = true,
    [23] = true, [25] = true, [26] = true, [27] = true }

function status.camp(what) camp = what end
function status.place(call) place = one_of(call.SStatusDevilType, "E_DEVILDATATYPE_", { NAKAMA = true, [2] = true }) and "own" or "kind" end

-- What the page is about, told before its name is written.
function status.data(call)
    local left = call.ReturnValue
    page = type(left) == "table" and { source = tostring(call.self), left = left } or nil
end

local function fused()
    local ask = function(name) return unreal.object.call(page.source, name) end
    local use = ask("GetCtrlType")
    if one_of(use, "E_UI_STATUS_CTRL_TYPE_", INHERIT) then return ask("IsUtsusemiInherit") == true end      -- with an Essence it is a demon of the party that gets it
    if one_of(use, "E_UI_STATUS_CTRL_TYPE_", { UNITE_PARTY = true, [24] = true }) then return true end
    local order = ask("GetFaceIconOrder")
    tell.once("use " .. tostring(use) .. tostring(order), "status screen: " .. tostring(use) .. ", " .. tostring(order))
    if not one_of(use, "E_UI_STATUS_CTRL_TYPE_", FUSION) or one_of(order, "E_UI_STATUS_FUSION_ORDER_", { RESULT = true, [4] = true }) then return false end
    local demon = stock.find(page.left.m_DevilID)
    return demon ~= nil and demon.level == page.left.m_Level          -- what goes into a fusion can also come from the Compendium
end

-- simple: the page at the left, not the whole screen
local function own(simple)
    local source = page.source:match("([^/.:]+)$") or "?"
    if ENTRY[page.left.m_DevilBook] then return false end
    if source:find("CampParty") then return camp ~= "kind" end
    if source:find("Unite") then
        if simple then return place ~= "kind" end
        local ok, yes = pcall(fused)
        if not ok then tell.once("fused", "the status screen does not say what it shows: " .. tostring(yes)) end
        return ok and yes
    end
    return not panels.enemy(page.left.m_DevilID)
end

function status.open(call, simple)
    local kind = call.DevilID
    if not names.of(kind) then return end
    if not page or page.left.m_DevilID ~= kind or own(simple) then target.begin(call.self, kind) end
end

function status.close(call) target.finish(call.self, "page"); page = nil end

return status
