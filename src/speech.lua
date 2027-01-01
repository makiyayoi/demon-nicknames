-- The name over what a demon of the player says: after a battle and in the Haunt.
-- The window for it is the one of every talk in the game, and other mods borrow it too. So the two places that let a demon of the player
-- speak say which line comes next, and only that very line gets the nickname.
local names = require("names")
local texts = require("text")
local tell = require("tell")
local get = unreal.object.get
local speech = {}
local due                           -- { asset =, line = its label or number, name = of the kind, nick =, left = seconds } until the window gets it
local speaker                       -- { window =, name =, nick = } while the window shows it

local function same(line) return tostring(line):lower() end      -- labels do not tell capitals apart

local function announce(asset, line, kind)
    due = nil
    local nick = type(kind) == "number" and kind > 0 and names.of(kind)
    if nick then due = { asset = asset, line = same(line), name = names.kind_name(kind), nick = nick, left = 10 } end
end

-- Lines of the system come this way too, with -1 for the kind.
function speech.after_battle(call) announce(call.argScriptMessageAsset, call.argLabel, call.DevilID) end

-- Others speak here too, such as the one who explains the Haunt.
function speech.haunt(call)
    due = nil
    if call.SpeakingActor and call.SpeakingActor == get(call.self, "SpawnActor") then announce(call.ScriptMessageAsset, call.Index, get(call.self, "m_DevilID")) end
end

-- The window gets a line, from whomever.
function speech.line(call, asset, line)
    speaker = due and asset and due.asset == asset and due.line == same(line) and { window = call.self, name = due.name, nick = due.nick } or nil
    due = nil
end

-- The window asks for the name, again and again while it shows the line. On some pages it can be somebody else's.
function speech.plate(call)
    if not speaker or speaker.window ~= call.self then return end
    if texts.read(call.ReturnValue) == speaker.name then call.ReturnValue = speaker.nick end
end

function speech.tick(seconds)
    if not due then return end
    due.left = due.left - seconds
    if due.left < 0 then due = nil; tell.once("unseen", "name over a line: the window did not get the line") end
end
function speech.fresh() due, speaker = nil, nil end

return speech
