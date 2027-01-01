-- The nicknames of the demons. Each belongs to one very demon: its kind and the number it got when it joined.
local stock = require("stock")
local text = require("text")
local save = infinifusion.save
local names = { enabled = true, LONGEST = 16 }     -- narrow letters count as 1 and wide ones as 2, so 8 wide ones

local all                           -- { [number as text] = { kind =, name = } }, from the save
local by_text                       -- { [name of the kind] = its kinds }, for those with a nickname. A few kinds share a name
local function read() all = all or save.get("names") or {}; return all end

function names.restart() all, by_text = nil, nil end
function names.forget() by_text = nil end          -- the language of the game may be another one now

function names.kind_name(kind) return text.read(smtvv.devil_data.GetDevilName(kind)) or tostring(kind) end

function names.get(kind, number)
    local own = read()[tostring(number)]
    return own and own.kind == kind and own.name or nil
end

-- name: "" takes it away
function names.give(kind, number, name)
    read()[tostring(number)] = name ~= "" and { kind = kind, name = name } or nil
    save.set("names", all)
    by_text = nil
end

function names.clear() all, by_text = {}, nil; save.set("names", nil) end

-- The nickname of the player's demon of this kind, or nil. The party has one of a kind at most.
function names.of(kind)
    if not names.enabled or not next(read()) then return end
    local demon = stock.find(kind)
    return demon and names.get(kind, demon.number)
end

-- The same when there is only the name of the kind: the nickname and the kind.
function names.instead(shown)
    if not names.enabled or not next(read()) then return end
    if not by_text then
        by_text = {}
        for _, own in pairs(all) do
            local name = names.kind_name(own.kind)
            by_text[name] = by_text[name] or {}
            by_text[name][own.kind] = true
        end
    end
    for kind in pairs(by_text[shown] or {}) do
        local nick = names.of(kind)
        if nick then return nick, kind end
    end
end

-- Says what counts now. When it is another text, the panels are written again.
function names.state()
    local out = {}
    if names.enabled then
        for number, own in pairs(read()) do
            local demon = stock.find(own.kind)
            if demon and tostring(demon.number) == number then out[#out + 1] = number .. ":" .. own.name end
        end
    end
    table.sort(out)
    return table.concat(out, "\n")
end

return names
