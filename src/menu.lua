-- The settings, in yayoi-mcm: a row for each demon of the party. Choosing one opens the screen for its name.
local names = require("names")
local stock = require("stock")
local editor = require("editor")
local look = require("look")
local game = require("game")
local tell = require("tell")
local menu = infinifusion.mod("makiyayoi.yayoi-mcm")
local ID = "makiyayoi.demon-nicknames"
local screen = {}
local back                          -- the row to go back to in the menu, once the controls of the game are all there again
-- What is written below the settings, in the 5 languages of the menu. A line has up to 72 narrow characters, to fit the window.
local HELP = {
    enabled = { ja = "ニックネームを表示する", en = "Shows the nicknames", ko = "닉네임을 표시합니다",
                ["zh-Hans"] = "显示昵称", ["zh-Hant"] = "顯示暱稱" },
    guests = { ja = "ニックネームを表示する\nゲストには、名前を付けられない", en = "Shows the nicknames\nGuests cannot be given one",
               ko = "닉네임을 표시합니다\n게스트에게는 이름을 붙일 수 없습니다",
               ["zh-Hans"] = "显示昵称\n无法给临时同伴取名", ["zh-Hant"] = "顯示暱稱\n無法為客座角色取名" },
    demon = { ja = "選ぶと、名前を入力する画面が開く\n空にすると、元の名前に戻る", en = "Opens the screen for its name\nAn empty name brings the original back",
              ko = "선택하면 이름을 입력하는 화면이 열립니다\n비워 두면 원래 이름으로 돌아갑니다",
              ["zh-Hans"] = "选择后打开输入名字的画面\n留空则恢复原来的名字", ["zh-Hant"] = "選擇後開啟輸入名字的畫面\n留空則恢復原本的名字" },
    clear = { ja = "すべてのニックネームを消す", en = "Takes every nickname away", ko = "모든 닉네임을 지웁니다",
              ["zh-Hans"] = "清除所有昵称", ["zh-Hant"] = "清除所有暱稱" },
}
local HEADER = { ja = "%sの名前を入力してください（全角8文字まで）", en = "Enter a name for %s. (Up to 16 characters.)", ko = "%s의 이름을 입력하세요. (최대 8자)",
                 hans = "请输入%s的名字（最多8个字）", hant = "請輸入%s的名字（最多8個字）" }

-- The menu before 1.1.0 cannot tell its version, and cannot keep the rows of guests from being chosen. In mod.json 1.0.0 is enough, so that
-- it can say what is missing. They are headings, so that nothing looks like a button.
local too_old
local function check()
    too_old = not pcall(function() return menu.version() end)
    if not too_old then return end
    names.enabled = false
    menu.register(ID, { title = "Demon Nicknames", version = "{VERSION}", author = "makiyayoi", items = {
        { type = "header", title = "Needs Yayoi MCM 1.1.0 (you have 1.0.0)" }, { type = "header", title = "Please update Yayoi MCM." } } })
    infinifusion.log("this needs Yayoi MCM 1.1.0 or newer, but the one here is 1.0.0")
end

-- before: at the title, where the game has no party yet
function screen.refresh(before)
    if too_old == nil then check() end
    if too_old then return end
    local items = { { name = "enabled", type = "toggle", title = "Enabled", default = true, help = HELP.enabled } }
    local any, guests = false, false
    local function add(title, demons)
        if #demons > 0 then items[#items + 1] = { type = "header", title = title } end
        for _, demon in ipairs(demons) do
            local key, line = ("demon_%d_%d"):format(demon.kind, demon.number), ("%s  Lv %d"):format(names.kind_name(demon.kind), demon.level)
            if demon.guest then     -- shown, so that nobody takes it for a mistake. Needs Enabled to be both on and off, so it can never be selected
                guests = true
                items[#items + 1] = { name = key, type = "screen", title = line, value = "Guest", enabled_by = "enabled", disabled_by = "enabled" }
            else
                local name = names.get(demon.kind, demon.number)
                any = any or name ~= nil
                items[#items + 1] = { name = key, type = "screen", title = line, value = name or "-", enabled_by = "enabled",
                    help = HELP.demon }
            end
        end
    end
    if not before then
        local active, rest = stock.all()
        add("Active", active)
        add("Stock", rest)
    end
    if guests then items[1].help = HELP.guests end
    if any then
        items[#items + 1] = { type = "header", title = "All" }
        items[#items + 1] = { name = "clear", type = "button", title = "Clear All Nicknames", enabled_by = "enabled", confirm = true,
                              help = HELP.clear }
    end
    local now = menu.register(ID, { title = "Demon Nicknames", version = "{VERSION}", author = "makiyayoi", items = items })
    if type(now) == "table" and now.enabled ~= nil then names.enabled = now.enabled end
end

menu.changed.on("post", function(call)
    if call.arguments[1] == ID and call.arguments[2] == "enabled" then names.enabled = call.arguments[3] end
end)
menu.pressed.on("post", function(call)
    if call.arguments[1] == ID and call.arguments[2] == "clear" then tell.try(function() names.clear(); screen.refresh() end) end
end)
menu.open_screen.on("post", function(call)
    local id, item = table.unpack(call.arguments, 1, 2)
    if id ~= ID then return end
    local kind, number = tostring(item):match("^demon_(%d+)_(%-?%d+)$")
    kind, number = tonumber(kind), tonumber(number)
    local demon = kind and stock.find(kind)
    if not demon or demon.number ~= number or demon.guest then return end
    local own = names.kind_name(kind)
    editor.open { header = (look.pick(HEADER):gsub("%%s", function() return own end)), text = names.get(kind, number), hint = own, longest = names.LONGEST, done = function(name, cut)
        if not cut then back = item end
        if not name then return end
        if name == own then name = "" end
        names.give(kind, number, name)
        screen.refresh()
    end }
end)

-- The menu 1.1.0 cannot be opened from here yet. Then the player is back on the field.
function screen.tick()
    if not back or game.restoring() then return end
    local item = back
    back = nil
    pcall(function() menu.open(ID, item) end)
end
function screen.fresh() back = nil end

local open = false
menu.viewing.on("post", function(call)
    local mine = call.arguments[1] == ID
    if mine and not open then names.forget(); tell.try(screen.refresh) end
    open = mine
end)

return screen
