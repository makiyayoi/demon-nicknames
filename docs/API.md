# Asking for a nickname

For authors of other mods. You ask for a demon in the party and get its nickname, or nothing. Demon Nicknames only answers. It never changes anything in your mod.

There is no nickname when the player gave none, when **Enabled** is off, when the demon is a guest, and when the party has no such demon. Then show the name you would show anyway.

You name a demon by its number in the game (`m_Id`, 59 is Pixie). The party never has two of a kind.

## If your mod also works without Demon Nicknames

Ask through [Yayoi MCM](https://github.com/makiyayoi/yayoi-mcm), which your mod then has to name in `needs`. Without Demon Nicknames there is simply no answer.

```lua
local menu = infinifusion.mod("makiyayoi.yayoi-mcm")
local CHANNEL, ME = "makiyayoi.demon-nicknames", "author.my-mod"

menu.message.on("post", function(call)
    local channel, message = table.unpack(call.arguments, 1, 2)
    if channel ~= CHANNEL or message.answer ~= "name" or message.to ~= ME then return end
    infinifusion.log(message.demon, "is called", message.name)      -- name is nil if there is none
end)

-- Somewhere inside a callback:
menu.send(CHANNEL, { ask = "name", demon = 59, from = ME })
```

- The answer comes a few frames later. Ask when you need the name, not in every frame
- Ask again the next time you need it, because the player may have changed it
- I may add more fields to the messages later. Ignore the ones you don't know

## If your mod needs Demon Nicknames

Name `makiyayoi.demon-nicknames` in `needs`, and you get the answer at once:

```lua
local name = infinifusion.mod("makiyayoi.demon-nicknames").name_of(59)      -- nil if there is none
```
