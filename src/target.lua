-- Windows that look the name of a demon up by its kind: while one of them does that for a demon of the player, the game gets the nickname.
-- Also the names in the texts of a battle and of its result.
local names = require("names")
local texts = require("text")
local tell = require("tell")
local target = {}
local ours = {}                     -- [window at a fighter] = the kind it shows, if that is one of the player's side
local now                           -- { kind = or any = true, by = the window, swapped = whether it got the nickname } while a window asks

function target.begin(window, kind)
    if not now and names.of(kind) then now = { kind = kind, by = window } end
end

-- what: for the log, where the name must have been asked for by now
function target.finish(window, what)
    if not now or now.by ~= window then return end
    if what and not now.swapped then tell.once(what, what .. ": the name was not asked for where expected, " .. tostring(window)) end
    now = nil
end

function target.lookup(call)
    if not now or not now.any and call.ID ~= now.kind then return end
    local nick = names.of(call.ID)
    if nick then call.ReturnValue, now.swapped = nick, true end
end

function target.info(call)
    ours[call.self] = call.IsPlayerSide and call.m_DevilID or nil
    target.open(call)
end
function target.open(call) if ours[call.self] then target.begin(call.self, ours[call.self]) end end
function target.close(call, what) target.finish(call.self, what) end

-- The result of a battle: these functions write one text for a demon they only find on their way, and only ever one of the player's.
-- So any kind with a nickname counts while one of them runs.
function target.result(call) if not now then now = { any = true, by = call.self } end end
function target.written(call) if now and now.by == call.self then now = nil end end

-- The texts of a battle. Both sides come this way, so the place says whose demon it is.
local function nick_at(place, shown)
    if not names.instead(shown) then return end
    local unit = smtvv.unit.get { place = place }
    return unit and unit.side == "E_BTL_SIDE_PLAYER" and names.of(unit.demon) or nil
end
function target.fighter(call)
    local nick = nick_at(call.index, texts.read(call.retValue))
    if nick then call.retValue = nick end
end

-- Guarding reads the name of the fighter directly, and hands it on for the text.
local guard                         -- { by = the action, place = } while it does
function target.guard(call) guard = { by = call.self, place = unreal.object.get(call.self, "m_ActorIndex") } end
function target.guarded(call) if guard and guard.by == call.self then guard = nil end end
function target.word(call)
    local nick = guard and nick_at(guard.place, texts.read(call.String))
    if nick then call.String = nick end
end

-- Between two frames none of these functions runs, so nothing may be left open.
function target.idle() now, guard = nil, nil end
function target.fresh() ours, now, guard = {}, nil, nil end

return target
