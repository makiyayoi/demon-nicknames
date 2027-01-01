-- For other mods: the nickname of a demon of the party, for whoever asks. Nothing is ever changed from there. How to ask: docs/API.md
local names = require("names")
local tell = require("tell")
local menu = infinifusion.mod("makiyayoi.yayoi-mcm")
local CHANNEL = "makiyayoi.demon-nicknames"

local function name_of(kind)
    local number = type(kind) == "number" and math.tointeger(kind)
    return number and number > 0 and names.of(number) or nil
end

-- For a mod that names this one in needs.
infinifusion.offer("name_of", function(kind)
    if type(kind) ~= "number" then error("name_of takes the number of a demon", 0) end
    return name_of(kind)
end)

-- For a mod that can do without this one. The answer comes the same way, through the menu.
menu.message.on("post", function(call)
    local channel, message = table.unpack(call.arguments, 1, 2)
    if channel ~= CHANNEL or type(message) ~= "table" or message.ask ~= "name" then return end
    tell.try(function()
        local name = name_of(message.demon)
        menu.send(CHANNEL, { answer = "name", demon = message.demon, name = name, to = message.from })
        tell.once("asked by " .. tostring(message.from), ("%s asked for the name of %s: %s"):format(tostring(message.from), tostring(message.demon), name or "none"))
    end)
end)
