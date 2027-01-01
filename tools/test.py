"""Runs the mod in build/ together with the real yayoi-mcm in a simple model (needs lupa, and the yayoi-mcm repository beside this one, built).
The functions of the game are modelled from their documentation. Whether they really do this can only be seen in the game."""
import re
import sys
from pathlib import Path
from lupa.lua54 import LuaRuntime
sys.stdout.reconfigure(encoding="utf-8", errors="replace")
ROOT = Path(__file__).resolve().parent.parent
MCM = ROOT.parent / "yayoi-mcm"
GAME = r'''
HOOKS, BUSY, SHOWN, GONE, ASK = {}, false, {}, {}, true
local function hook(name) return function(when, fn) HOOKS[name] = HOOKS[name] or {} table.insert(HOOKS[name], { when, fn }) end end
-- A mod is not told of the calls it makes itself.
local function run(name, when, call)
    if BUSY then return end
    for _, h in ipairs(HOOKS[name] or {}) do if h[1] == when then BUSY = true h[2](call) BUSY = false end end
end
local function lib(t) for name, fn in pairs(t) do t[name] = setmetatable({ on = hook(name) }, { __call = function(_, a)
    local call = { ID = a, ReturnValue = fn(a) } run(name, "post", call) return call.ReturnValue end }) end return t end
-- The fonts lack what is in NOFONT. CHECKS = false: the function turns everything down. ASSETS = false: nothing can be loaded.
SOUNDS, NOFONT, CHECKS, ASSETS = {}, "", true, true
unreal.system.LoadAsset_Blocking = function(path) return ASSETS and path or nil end
local keyboard = { PlatformIsSupportedVirtualKeyboard = function() return false end, GetNameEntryMaxLength = function() return 4 end,
    CheckFontUnsupportedCharacter = function(text, fonts) assert(fonts.FontObject_5) local o = "" for _, c in utf8.codes(text) do local l = utf8.char(c) if CHECKS and not NOFONT:find(l, 1, true) then o = o .. l end end return o end }
local WORDS = { KBD_OK_1 = "決定", KBD_FINAL_CONFIRMATION_YES = "はい", KBD_FINAL_CONFIRMATION_NO = "いいえ", KBD_FINAL_CONFIRMATION = "「<c look_begin><pc_full_retain><c look_end>」\nこの名前でよろしいですか？", KBD_UNSUPPORTED_LETTER_DIALOG = "以下の文字を使うことはできません\n「<program 0>」" }
unreal.class = function(path)
    if path:find("SingleKeyboardAsyncFunction") then return keyboard end
    if path:find("ProjectSoundManager") then return { Get = function() return "/T.Sound" end } end
    return setmetatable({}, { __index = function(_, name) return { on = hook(path:match("[^.]+$") .. "." .. name) } end }) end
NAMES = { [59] = "ピクシー", [58] = "ハイピクシー", [121] = "オーガ", [900] = "ヨーコ" }
smtvv.devil_data = lib { GetDevilName = function(id) return NAMES[id] or "?" end }
smtvv.chara_name_data = lib { GetCharaName = function(id) return NAMES[id] or "?" end }
PARTY = { [3] = { m_Id = 59, m_Level = 12, m_GlobalEntryId = 101 }, [7] = { m_Id = 121, m_Level = 30, m_GlobalEntryId = 102 } }
smtvv.party_data = {
    GetNkmEntryListArray = function() local o = {} for i = 0, 29 do if PARTY[i] then o[#o + 1] = i end end for i = #o + 1, 30 do o[i] = 255 end return o end,
    GetNkmData = function(i) return assert(PARTY[i], "crash: an empty place") end, IsGuest = function(i) return assert(PARTY[i], "crash: an empty place").guest == true end,
    GetBtlNkmIndexArray = function() return ACTIVE end,
    GetNkmIndexByDevilID = function(k) for i, d in pairs(PARTY) do if d.m_Id == k then return i end end return -1 end }
ACTIVE, UNITS = { 3, 255, 255 }, {}
smtvv.unit = { get = function(who) return UNITS[who.place] end }
smtvv.battle = { start = { on = function(fn) START = fn end } }
local get, call = unreal.object.get, unreal.object.call
local call0 = call
call = function(path, name, a, ...)
    if name == "PlaySystemSE" then SOUNDS[#SOUNDS + 1] = a return end
    if name == "GetTextByLabel" then return WORDS[a] end
    return call0(path, name, a, ...) end
unreal.object.get = function(path, name) if name == "m_ActorIndex" then return ACTOR end if name == "m_CharaPanelData" then return { m_charatype = 1, m_PartyIndex = 1, m_StockIndex = 0 } end return get(path, name) end
unreal.object.call = function(path, name, ...) if name == "SetCharaNameText" then if GONE[path] then error("no such object") end SHOWN[path] = ... return end return call(path, name, ...) end
-- The text box: it is there a frame later, takes the keys when asked, and the viewport hears nothing of what it uses itself.
BOX, FOCUS, REFUSE, NOSTYLE, NOVEIL = nil, false, false, false, false
local make = getmetatable(unreal.widget).__call
getmetatable(unreal.widget).__call = function(self, d)
    if d.class ~= "/Script/UMG.EditableTextBox" then return make(self, d) end
    if NOSTYLE == "error" and d.set["WidgetStyle.BackgroundColor"] then error("no such property") end
    if NOSTYLE == true and d.set["WidgetStyle.Font.Size"] then return { remove = function() end } end
    if NOVEIL == "error" and d.set.RenderOpacity then error("no RenderOpacity") end
    BOX = { text = d.set.Text, width = d.set.MinimumDesiredWidth, seen = d.set.RenderOpacity or 1 }
    return { remove = function() BOX, FOCUS = nil, false end }
end
unreal.widget.SetFocusToGameViewport = function() FOCUS = false end
local get2, call2 = unreal.object.get, unreal.object.call
unreal.object.get = function(path, name) if name == "MinimumDesiredWidth" then if path == "/T.Box" then return BOX.width end error("no such property") end return get2(path, name) end
unreal.object.call = function(path, name, ...)
    if name == "GetAllChildren" then local out = call2(path, name, ...) if BOX then out[#out + 1] = "/T.Box" end return out end
    if path ~= "/T.Box" then return call2(path, name, ...) end
    assert(BOX, "the box is gone")
    if name == "SetRenderOpacity" then if NOVEIL == "call" then error("no such function") end BOX.seen = ... return end
    if name == "GetText" then return BOX.text elseif name == "HasKeyboardFocus" then return FOCUS elseif name == "HasFocusedDescendants" then return false
    elseif name == "SetKeyboardFocus" or name == "SetUserFocus" then FOCUS = not REFUSE else error(name) end end
unreal.system.IsValid = function(path) return not GONE[path] end
-- What the game does.
local function face(class, path, kind) if kind then run(class .. ".SetCharaTexture", "pre", { self = path, InCharaID = kind }) end end
function panel(path, text, kind)
    run("BP_CharaPanel_C.SetCharaNameText", "pre", { self = "/T.Actor", InText = text })
    local c = { self = path, InName = text } run("WB_CharaPanel_C.SetCharaNameText", "pre", c) SHOWN[path] = c.InName face("WB_CharaPanel_C", path, kind) return SHOWN[path] end
function inside(n, path, text, kind) run(n, "pre", {}) local t = panel(path, text, kind) run(n, "post", {}) return t end
function list(path, text, kind) return inside("BP_BattleCharaPanelCtrl_C.UpdateBattleStatusCharaPanel", path, text, kind) end
function aim(kind, side, lookup)
    local W, text = "WB_BtlTargetDevil_Info_C.", nil
    run(W .. "SetInfoParam", "pre", { self = "/T.Info", m_DevilID = kind, IsPlayerSide = side })
    run(W .. "ApplyDevilName", "pre", { self = "/T.Info" })
    text = ASK and (lookup or smtvv.devil_data.GetDevilName)(kind) or NAMES[kind]
    run(W .. "ApplyDevilName", "post", { self = "/T.Info" })
    run(W .. "SetInfoParam", "post", { self = "/T.Info" })
    return text end
function page(kind, source, book, fn)
    run("UIStatusCtrlDataObjBase.GetLeftData", "post", { self = "/Engine/Transient." .. source .. "_12", ReturnValue = { m_DevilID = kind, m_Level = LEFT_LEVEL or 12, m_DevilBook = book or "E_UI_STATUS_BOOK_INVISIBLE" } })
    run("WB_CharaStatus_C." .. (fn or "SetName"), "pre", { self = "/T.Page", DevilID = kind })
    local text = smtvv.devil_data.GetDevilName(kind)
    run("WB_CharaStatus_C." .. (fn or "SetName"), "post", { self = "/T.Page", DevilID = kind })
    return text end
-- What the status window says of itself in the World of Shadows.
USE, ORDER, ESSENCE, LEFT_LEVEL = "E_UI_STATUS_CTRL_TYPE_UNITE_PARTY", "E_UI_STATUS_FUSION_ORDER_INVISIBLE", false, nil
do local call = unreal.object.call
    unreal.object.call = function(path, name, ...)
        if path:find("DataObjUnite") then
            if name == "GetCtrlType" then return USE elseif name == "GetFaceIconOrder" then return ORDER elseif name == "IsUtsusemiInherit" then return ESSENCE end
        end
        return call(path, name, ...) end end
function told(name, type) run(name, "pre", { self = "/T.Ctrl", StatusUIDataObj = "/T.Data", SStatusDevilType = type }) end
function result(path, text, kind) local c = { self = path, InName = text } run("WB_ResultCharaPanel_C.SetCharaNameText", "pre", c) SHOWN[path] = c.InName face("WB_ResultCharaPanel_C", path, kind) return SHOWN[path] end
function fighter(place) local c = { index = place, retValue = NAMES[UNITS[place].demon] } run("BattlePartySystem_C.BI_GetName", "post", c) return c.retValue end
function reserve(text) local c = { self = "/T.Main", Index = 0, String = text } run("BattleMain_C.BI_CommonInfoMessReserveTagParam", "pre", c) return c.String end
function guard(place)
    ACTOR = place
    run("BattleCharAction_C.SetWaitFunc", "pre", { self = "/T.Action" })
    local text = reserve(NAMES[UNITS[place].demon])
    run("BattleCharAction_C.SetWaitFunc", "post", { self = "/T.Action" })
    return text end
function lost() run("WB_ResultTop_C.AnimationProcess", "pre", { self = "/T.Lost" }) end
function levelup(name, kind)
    run(name, "pre", { self = "/T.Result" })
    local text = smtvv.devil_data.GetDevilName(kind)
    run(name, "post", { self = "/T.Result" })
    return text end
-- Lines and sentences. TWINS = false: they do not go into the files of the game.
TWINS, WORDSOF = {}, {}
smtvv.script_message = setmetatable({ on = function(fn) LOADED = fn end }, { __call = function(_, d)
    assert(d.from and d.label ~= d.from and not d.asset:find("%."))
    local pages = {}
    for i, page in ipairs(d.set.MessageTextPages) do assert(page["$type"] == "text" and page.value.default) pages[i] = page.value.ja end
    TWINS[#TWINS + 1] = { asset = d.asset, label = d.label, pages = pages } end })
function load_file(path, why)
    if not why then for _, t in ipairs(TWINS) do if t.asset == path:match("^[^.]+") then WORDSOF[t.label] = t.pages end end end
    BUSY = true LOADED { asset = path, error = why } BUSY = false end
SYS, GDN = "/Game/Blueprints/Gamedata/BinTable/Common/SystemMess.SystemMess", "/Game/Blueprints/Gamedata/BinTable/Garden/GardenMsg_System.GardenMsg_System"
PROGRAM, PANELKIND, GARDEN = {}, 59, { SpawnActor = "/T.Dev", m_DevilID = 59 }
do  local get, call = unreal.object.get, unreal.object.call
    unreal.object.get = function(path, name) if path == "/T.Garden" then return GARDEN[name] end if name == "movesrccursorindex" then return 4 end return get(path, name) end
    unreal.object.call = function(path, name, a, b)
        if name == "GetDevilIdByIndex" then assert(a == 4) return PANELKIND end
        if name:find("RichTextProgramValue") then PROGRAM[path] = PROGRAM[path] or {} PROGRAM[path][a] = b return end
        return call(path, name, a, b) end end
-- What a window shows in the end: the name, or the twin with the text filled in.
local function build(window, label, kind)
    if not WORDSOF[label] then return label .. ":" .. NAMES[kind] end
    return (table.concat(WORDSOF[label], "/"):gsub("<program 0>", PROGRAM[window][0]):gsub("<c look_%w+>", "")) end
function sentence(class, fn, set, asset, label, number, kind, field)
    local w = "/T." .. class
    run(class .. "." .. set, "pre", { self = w, InIndex = number, InValueParam = kind, InValeParam = kind })
    local c = { self = w, argScriptMessageAsset = asset, InScriptMessageAsset = asset, InLabel = label } run(class .. "." .. fn, "pre", c)
    return build(w, c.InLabel, kind) end
function part_with(class, fn, label, kind)
    PANELKIND = kind
    run(class .. "." .. fn, "pre", { self = "/T.Panels" })
    local c = { self = "/T.Dialog", InScriptMessageAsset = SYS, InLabel = label } run("WB_DialogWindow_C.SetMessageText", "pre", c)
    run(class .. "." .. fn, "post", { self = "/T.Panels" })
    return build("/T.Dialog", c.InLabel, kind) end
function plate(text, window) local c = { self = window or "/T.Talk", ReturnValue = text } run("WB_MsgWindow_C.GetText_0", "post", c) return c.ReturnValue end
function line(asset, label, window) run("WB_MsgWindow_C.SetMessageText", "pre", { self = window or "/T.Talk", argScriptMessageAsset = asset, InLabel = label }) end
function line_no(asset, index) run("WB_MsgWindow_C.SetMessageTextByIndex", "pre", { self = "/T.Talk", InScriptMessageAsset = asset, InIndex = index }) end
function after_battle(asset, kind, label) run("BP_LvUpEvent_C.OpenMessage", "pre", { self = "/T.Event", argScriptMessageAsset = asset, DevilID = kind, argLabel = label }) end
function haunt(asset, index, actor) run("BP_GardenTalk_C.EvtDrawCommonMsgTextIndex", "pre", { self = "/T.Garden", ScriptMessageAsset = asset, Index = index, SpeakingActor = actor }) end
function battle() UNITS = { [1] = { demon = 59, side = "E_BTL_SIDE_PLAYER" }, [2] = { demon = 121, side = "E_BTL_SIDE_PLAYER" }, [5] = { demon = 59, side = "E_BTL_SIDE_ENEMY" } } START {} end
'''
# Two other mods, as in docs/API.md. HEARD = what came on the channel.
FRIENDS = {
    "author.friend": '''local menu = infinifusion.mod("makiyayoi.yayoi-mcm")
        rawset(getmetatable(_ENV).__index, "HEARD", {})
        menu.message.on("post", function(call) if call.arguments[2].answer then HEARD[#HEARD + 1] = call.arguments[2] end end)
        rawset(getmetatable(_ENV).__index, "ask", function(channel, message) menu.send(channel, message) end)''',
    "author.needs-it": '''rawset(getmetatable(_ENV).__index, "name_of", function(kind) return infinifusion.mod("makiyayoi.demon-nicknames").name_of(kind) end)''',
}
bad = 0


def ok(name, value):
    global bad
    print(("OK " if value else "NG ") + name)
    bad += not value


class World:
    def __init__(self, lacks=("open",)):
        self.lua = LuaRuntime()
        self.g = self.lua.globals()
        self.lua.execute((MCM / "tools" / "host.lua").read_text(encoding="utf-8"))
        self.lua.execute(GAME)
        self.lacks = lacks           # functions that the menu does not have. The released 1.1.0 has no open
        self.start("makiyayoi.yayoi-mcm", MCM / "build" / "yayoi-mcm")
        self.start("makiyayoi.demon-nicknames", ROOT / "build" / "demon-nicknames", "makiyayoi.yayoi-mcm")
        for id, needs in ("author.friend", ["makiyayoi.yayoi-mcm"]), ("author.needs-it", ["makiyayoi.yayoi-mcm", "makiyayoi.demon-nicknames"]):
            assert self.g.start(id, lambda name, id=id: FRIENDS[id] if name == "main.lua" else None, self.lua.table(*needs))
        self.wait()
        self.load(self.lua.table())

    def start(self, id, folder, *needs):
        def file(name):
            path = folder / name
            text = path.read_text(encoding="utf-8") if path.is_file() else None
            if text and id == "makiyayoi.yayoi-mcm":
                for one in self.lacks:
                    text = text.replace(f'infinifusion.offer("{one}"', f'type("{one}"')
            return text
        assert self.g.start(id, file, self.lua.table(*needs))

    def load(self, state):
        self.g.load_state(state)
        self.wait()

    def wait(self, n=30):
        for _ in range(n):
            self.g.frame(0.1, False)

    def key(self, *names):
        for name in names:
            self.g.KEY, self.g.HOLD = name, name
            self.g.frame(0.016, False)
            self.g.KEY, self.g.HOLD, self.g.UP = None, None, name
            self.g.frame(0.016, False)
            self.g.UP = None

    def at(self, title):
        for _ in range(40):
            if re.search(rf"^> {re.escape(title)}(?! Nicknames)", self.g.screen_text(), re.M):
                return
            self.key("Down")
        raise AssertionError(f"no row {title}\n{self.g.screen_text()}")

    def menu(self, row):
        if "Demon Nicknames  v" not in self.g.screen_text():
            self.key("F8")
        for _ in range(8):
            if "Demon Nicknames  v" in self.g.screen_text():
                break
            self.key("Down")
        self.key("Enter")
        self.at(row)

    def edit(self, row):
        """Opens the screen for the name of a demon."""
        self.menu(row)
        self.key("Enter")
        self.wait(5)

    def type(self, text):
        """The player types into the box and presses Enter, which the box keeps for itself."""
        assert self.g.BOX and self.g.FOCUS, self.g.screen_text()
        self.g.BOX.text = text
        self.wait(2)
        self.g.FOCUS = False
        self.wait(4)

    def name(self, row, text):
        self.edit(row)
        self.type(text)
        if "よろしい" in self.g.screen_text():
            self.key("Enter")
        self.wait()

    def errors(self):
        return [line for line in self.g.LOG.values() if "error" in line or "cannot" in line]


part = {name: (ROOT / "src" / f"{name}.lua").read_text(encoding="utf-8") for name in ("editor", "look", "text", "screen", "game")}
ok("the parts of the screen for a name know nothing of demons", all(set(re.findall(r'require\("(\w+)"\)', code)) <= set(part) for code in part.values()))
w = World()
g = w.g
text = g.screen_text
ok("it registers", any("registered makiyayoi.demon-nicknames" in x for x in g.LOG.values()) and not w.errors())
ok("nothing changes without a nickname", g.panel("/T.Map_1", "ピクシー") == "ピクシー" and g.panel("/T.Map_2", "オーガ") == "オーガ" and g.aim(59, True) == "ピクシー")
w.edit("ピクシー")
ok("choosing a demon opens the text box and stops the controls", g.BOX and g.FOCUS and g.STOP is True and "ピクシーの名前を入力してください" in text() and "決定" in text() and any("has the keys" in x for x in g.LOG.values()))
g.UP = "Escape"
g.frame(0.016, False)
g.UP = None
ok("the Esc that the input method used does not close it", g.BOX)
before = len(list(g.SOUNDS.values()))
g.BOX.text = "ポチ"
w.wait(2)
ok("typing makes a sound", list(g.SOUNDS.values())[before:] == ["Cursor"])
g.FOCUS = False
w.wait(4)
ok("after Enter it asks Yes or No", "「ポチ」\nこの名前でよろしいですか？" in text() and "はい" in text() and g.SHOWN["/T.Map_1"] != "ポチ" and g.BOX is None)
w.key("Down", "Enter")
w.wait(5)
ok("No goes back to typing, with the name still there", g.BOX and g.BOX.text == "ポチ")
g.MX, g.MY, g.FOCUS, g.HOLD = 960, 540, False, "LeftMouseButton"
w.wait(1)
g.HOLD = None
w.wait(6)
ok("a click beside the box goes back to typing and decides nothing", g.BOX and g.FOCUS and "よろしい" not in text())
g.MX, g.MY, g.FOCUS, g.HOLD = 960, 790, False, "LeftMouseButton"
w.wait(1)
g.HOLD = None
w.wait(3)
ok("a click on Confirm asks", "よろしいですか" in text())
g.MY = 722
w.key("LeftMouseButton")
w.wait(5)
ok("No with the mouse", g.BOX)
g.BOX.text = "ころ"
w.wait(2)
g.MX, g.MY, g.FOCUS, g.HOLD = 960, 540, False, "LeftMouseButton"
g.frame(0.016, False)
g.HOLD = None
frames = []
for _ in range(40):
    g.frame(0.016, False)
    frames.append((bool(g.BOX and g.BOX.seen == 1), bool(re.search(r"^ころ$", text(), re.M))))
ok("while the box is made again, the text is always in exactly one place", all(a != b for a, b in frames) and not frames[0][0] and frames[-1][0])
g.NOFONT = "龘"
w.type("ポ龘")
ok("a letter no font has gives a notice and goes back to typing", "使うことはできません\n「龘」" in text() and g.BOX and g.BOX.text == "ポ龘" and "Error" in g.SOUNDS.values())
g.NOFONT = ""
w.wait(3)
w.type("ポチ")
w.key("Enter")
w.wait()
ok("after Yes the panels change at once and the controls are back", g.SHOWN["/T.Map_1"] == "ポチ" and g.SHOWN["/T.Map_2"] == "オーガ" and not g.STOP and g.MOUSE == 0 and g.ROWS == 130 and "よろしい" not in text())
w.name("オーガ", "もふもふ大王さまですよ")
ok("another name for a second demon, and what is too long is cut", g.SHOWN["/T.Map_1"] == "ポチ" and g.SHOWN["/T.Map_2"] == "もふもふ大王さま")
ok("a demon with a similar name stays as it is", g.panel("/T.Map_3", "ハイピクシー") == "ハイピクシー")
w.menu("ピクシー")
ok("the list in the settings shows the nicknames", "ポチ" in text() and "もふもふ大王さま" in text())
w.key("F8")
w.wait()
g.battle()
ok("at the target: only the player's side changes, not the same kind of an enemy", g.aim(59, True) == "ポチ" and g.aim(59, False) == "ピクシー" and g.aim(121, True) == "もふもふ大王さま")
ok("the same with the other function for names", g.aim(59, True, w.lua.eval("smtvv.chara_name_data.GetCharaName")) == "ポチ")
ok("a question after that gets the name of the kind", w.lua.eval("smtvv.devil_data.GetDevilName(59)") == "ピクシー")
ok("texts of a battle: only the player's side changes", (g.fighter(1), g.fighter(2), g.fighter(5)) == ("ポチ", "もふもふ大王さま", "ピクシー"))
ok("status list and page: left alone while an enemy of the same kind is there", g.list("/T.List_1", "ピクシー") == "ピクシー" and g.page(59, "UIStatusCtrlDataObjBtl") == "ピクシー")
ok("text for guarding: only the player's side changes", (g.guard(1), g.guard(2), g.guard(5)) == ("ポチ", "もふもふ大王さま", "ピクシー"))
ok("words from elsewhere than guarding stay", g.reserve("ピクシー") == "ピクシー")
ok("texts for a level-up", [g.levelup(n, k) for n in ("WB_ResultTop_C.AnimationProcess", "BP_LvUpEvent_C.HW_SetLvUpMessage", "BP_LvUpEvent_C.HW_SetGardenStartMessage") for k in (59, 58)] == ["ポチ", "ハイピクシー"] * 3)
ok("a question after that gets the name of the kind", w.lua.eval("smtvv.devil_data.GetDevilName(59)") == "ピクシー")
g.lost()
w.wait(1)
ok("when the end of a function is missed, the next frame is right again", w.lua.eval("smtvv.devil_data.GetDevilName(59)") == "ピクシー")
w.lua.execute("UNITS[5] = nil")
ok("without such an enemy they change", g.list("/T.List_1", "ピクシー") == "ポチ" and g.page(59, "UIStatusCtrlDataObjBtl") == "ポチ")
ok("the left of the party menu and the status screen", g.page(59, "UIStatusCtrlDataObjCampParty") == "ポチ" and g.page(121, "UIStatusCtrlDataObjSimple", None, "SetName_Simple") == "もふもふ大王さま" and g.page(58, "UIStatusCtrlDataObjCampParty") == "ハイピクシー")
ok("an entry of the Compendium keeps the name of the kind", g.page(59, "UIStatusCtrlDataObjUnite", "E_UI_STATUS_BOOK_BOOK") == "ピクシー" and g.page(59, "UIStatusCtrlDataObjCampParty") == "ポチ")
ok("result of a battle", g.result("/T.Res_1", "ピクシー") == "ポチ")

def asked(demon, channel="makiyayoi.demon-nicknames", **more):
    """What another mod hears after asking: the answers."""
    before = len(g.HEARD)
    g.ask(channel, w.lua.table_from({"ask": "name", "demon": demon, "from": "author.friend", **more}))
    w.wait(3)
    return [(x.demon, x.name, x.to) for x in list(g.HEARD.values())[before:]]
ok("another mod asks and gets the nickname", asked(59) == [(59, "ポチ", "author.friend")] and asked(121) == [(121, "もふもふ大王さま", "author.friend")])
ok("nothing for a demon without a nickname, one that is not there, or a strange number", all(asked(x) == [(x, None, "author.friend")] for x in (58, 999, -1, 0, 1.5, "59")))
ok("no answer to another channel or another question", asked(59, channel="author.other") == [] and asked(59, ask="level") == [])
ok("a mod that needs this one gets the answer at once", g.name_of(59) == "ポチ" and g.name_of(58) is None and g.name_of(-1) is None and not w.errors())
DEV, OTHER = "/Game/M/DevilMsg_Pixie.DevilMsg_Pixie", "/Engine/Transient.ScriptMessageAsset_3"
g.after_battle(DEV, 59, "SKILL_LEARN_01")
w.wait(3)
g.line(DEV, "skill_learn_01")
ok("name over a line after a battle, however often it is asked and however long it takes", [g.plate("ピクシー"), g.plate("ピクシー"), w.wait(200), g.plate("ピクシー")] == ["ポチ", "ポチ", None, "ポチ"])
ok("somebody else in the same line, and another window, stay", g.plate("主人公") == "主人公" and g.plate("ピクシー", "/T.Other") == "ピクシー")
g.line(OTHER, "SKILL_LEARN_01")
ok("the next line in the same window, from a story or another mod, stays", g.plate("ピクシー") == "ピクシー")
g.line(DEV, "SKILL_LEARN_01")
ok("the same line stays when the game did not show it after a battle", g.plate("ピクシー") == "ピクシー")
g.after_battle(DEV, 59, "SKILL_LEARN_01")
g.line(OTHER, "talk_1")
g.line(DEV, "SKILL_LEARN_01")
ok("another talk in between is not mixed up", g.plate("ピクシー") == "ピクシー")
g.after_battle(DEV, 59, "SKILL_LEARN_01")
w.wait(120)
g.line(DEV, "SKILL_LEARN_01")
ok("a line that never reached the window is forgotten", g.plate("ピクシー") == "ピクシー")
g.after_battle(DEV, 58, "X")
g.line(DEV, "X")
ok("a demon without a nickname stays", g.plate("ハイピクシー") == "ハイピクシー")
g.after_battle(DEV, -1, "X")
g.line(DEV, "X")
ok("a text of the system does no harm", g.plate("") == "" and not w.errors())
g.haunt(DEV, 7, "/T.Dev")
g.line_no(DEV, 7)
ok("name over a talk in the Haunt", g.plate("ピクシー") == "ポチ")
g.haunt(DEV, 8, "/T.Guide")
g.line_no(DEV, 8)
ok("the guide of the Haunt stays", g.plate("ピクシー") == "ピクシー")
NOTE = ("WB_InfoWindow_C", "SetInfoText", "SetInfoRichTextValueParam", g.SYS, "SYS_MESS_GDN_TALK_NOTICE", 1)
GIFT = ("WB_MsgWindow_C", "SetMessageText", "SetRichTextValueParam", g.GDN)
ok("before the sentences are ready, the game's own stay", g.sentence(*NOTE, 59) == "SYS_MESS_GDN_TALK_NOTICE:ピクシー")
g.load_file(g.GDN, "refused")
ok("also when they could not be added", g.sentence(*GIFT, "GDN_SYS_POWER", 1, 59) == "GDN_SYS_POWER:ピクシー")
g.load_file("/Game/Other/File.File")
g.load_file(g.SYS)
g.load_file(g.GDN)
ok("the notice that a demon wants to talk in the Haunt", g.sentence(*NOTE, 59) == "ポチが裏庭で会話をしたいようだ" and g.sentence(*NOTE, 58) == "SYS_MESS_GDN_TALK_NOTICE:ハイピクシー" and g.sentence(*NOTE, 121) == "もふもふ大王さまが裏庭で会話をしたいようだ")
ok("sentences of the Haunt, with two pages and with other numbers", g.sentence(*GIFT, "GDN_SYS_POWER", 1, 59) == "ポチは\nやる気を見せている…/ポチの能力が上がった！" and g.sentence(*GIFT, "GDN_SYS_REWARD_STATS", 0, 59).startswith("ポチの<program 1>が"))
ok("all other sentences stay", g.sentence(*GIFT, "GDN_SYS_DEVOTE_ASK", 1, 59) == "GDN_SYS_DEVOTE_ASK:ピクシー" and g.sentence(*GIFT[:3], OTHER, "GDN_SYS_POWER", 1, 59) == "GDN_SYS_POWER:ピクシー")
CAMP, UNITE = "BP_CampCharaPanelCtrl_C", "BP_UniteCharaPanelCtrl_C"
ASKS = [(CAMP, "Gstatus_SelectDialogOn", "SYS_MESS_CAMP_CHARADELETE"), (CAMP, "Gstatus_SetDialogError", "SYS_MESS_CAMP_CHARADELETE_NG"), (UNITE, "Gstauts_SelectDialogOn", "SYS_MESS_CAMP_CHARADELETE"), (UNITE, "Gstatus_SetDialogError", "SYS_MESS_CAMP_CHARADELETE_NG")]
ok("parting: the nickname of the very demon", all(g.part_with(*a, 59).startswith("ポチと別れ") and g.part_with(*a, 121).startswith("もふもふ大王さまと別れ") and g.part_with(*a, 58) == a[2] + ":ハイピクシー" for a in ASKS))
ok("the same question from elsewhere stays", g.sentence("WB_DialogWindow_C", "SetMessageText", "SetRichTextValueParam", g.SYS, "SYS_MESS_CAMP_CHARADELETE", 0, 59) == "SYS_MESS_CAMP_CHARADELETE:ピクシー")
twins = [(t.asset, t.label) for t in g.TWINS.values()]
ok("the sentences of the game are not written over, only own ones are added", len(twins) == 10 and all(x[1].startswith("DemonNicknames_") for x in twins) and not w.errors())
state = g.save_state()

def escape():
    g.KEY = "Escape"
    g.frame(0.016, False)
    g.KEY, g.UP = None, "Escape"
    g.frame(0.016, False)
    g.UP = None
    w.wait(5)
w.edit("ピクシー")
g.BOX.text = "ちがう名前"
w.wait(1)
escape()
ok("Esc gives up and changes nothing", g.panel("/T.Map_1", "ピクシー") == "ポチ" and not g.STOP)
w.edit("ピクシー")
g.BOX.text = "コロ"
w.key("Gamepad_FaceButton_Bottom")
ok("OK on the gamepad asks", "「コロ」" in text() and g.BOX is None)
w.key("Gamepad_FaceButton_Right")
w.wait(3)
ok("Back on the gamepad goes back to typing", g.BOX and g.BOX.text == "コロ")
w.key("Gamepad_FaceButton_Bottom", "Gamepad_FaceButton_Bottom")
w.wait()
ok("the gamepad alone can decide", g.SHOWN["/T.Map_1"] == "コロ" and not g.STOP)
w.edit("ピクシー")
g.KEY, g.FOCUS = "Gamepad_DPad_Down", False
g.frame(0.016, False)
g.KEY = None
w.wait(6)
ok("leaving the box with the D-pad goes back to it and decides nothing", g.BOX and g.FOCUS)
w.key("F9")
ok("F9 does nothing", g.BOX and "Delete" not in text())
w.key("Gamepad_FaceButton_Right")
w.wait()
ok("Cancel on the gamepad closes it", g.BOX is None and not g.STOP)
g.REFUSE = True
w.edit("ピクシー")
w.wait(60)
ok("when the box cannot be used, it says so and only Cancel works", "Typing is not available" in text() and any("does not get the keys" in x for x in g.LOG.values()))
g.load_state(state)
ok("loading in between closes it and gives the controls back", not g.STOP and "Typing" not in text())
g.REFUSE, g.NOSTYLE = False, True
w.wait()
w.edit("ピクシー")
w.wait(70)
ok("without a font for the box, it comes without", g.BOX and g.FOCUS)
g.PC = "pc2"
w.wait(3)
ok("another map closes it", g.BOX is None and "入力してください" not in text())
g.PC, g.NOSTYLE = "pc", False
w.wait()
w.name("ピクシー", "　 ")
ok("an empty name brings the original back", g.SHOWN["/T.Map_1"] == "ピクシー" and g.panel("/T.Map_2", "オーガ") == "もふもふ大王さま")

w.name("ピクシー", "むダ一\t")
ok("letters with the byte 0x80 stay whole", g.SHOWN["/T.Map_1"] == "むダ一")

g.NOFONT = "们픽"
for code, header, name in ("zh-Hans", "请输入", "我们"), ("zh-Hant", "請輸入", "我們"), ("ko", "이름을", "픽시"), ("fr", "Enter a name for", "Éloïse"):
    g.LG = code
    w.edit("ピクシー")
    shown = text()
    w.type(name)
    ok(f"{code}: words of the heading, and letters the Japanese fonts lack are fine", header in shown and name in text() and g.BOX is None)
    w.key("Enter")
    w.wait(5)
g.NOFONT = ""
g.LG, g.CHECKS, g.ASSETS = "ja", False, False
w.name("ピクシー", "ココ")
ok("a name can be given without the assets of the game and without its check of letters", g.SHOWN["/T.Map_1"] == "ココ")
g.CHECKS, g.ASSETS, g.NOSTYLE = True, True, "error"
w.edit("ピクシー")
ok("a box that refuses part of its look comes with less of it", g.BOX and g.FOCUS and any("text box, level 1" in x for x in g.LOG.values()))
g.NOSTYLE = False
g.LOG = w.lua.table()
g.PC = "pc2"
w.wait(3)
g.PC = "pc"
w.wait()

w.load(state)
ok("loading a save brings the nicknames back", g.SHOWN["/T.Map_1"] == "ポチ")
w.load(g.save_state())
ok("loading once more keeps them", g.SHOWN["/T.Map_1"] == "ポチ")
w.menu("Enabled")
w.key("Enter", "F8")
w.wait()
g.haunt(DEV, 7, "/T.Dev")
g.line_no(DEV, 7)
ok("turned off, other mods get nothing either", asked(59) == [(59, None, "author.friend")] and g.name_of(59) is None)
ok("turned off, lines, notices and questions are the game's", g.plate("ピクシー") == "ピクシー" and g.sentence(*NOTE, 59).endswith(":ピクシー") and g.part_with(*ASKS[0], 59).endswith(":ピクシー"))
ok("turned off, the names of the kinds are back", g.SHOWN["/T.Map_1"] == "ピクシー" and g.aim(59, True) == "ピクシー" and g.page(59, "UIStatusCtrlDataObjCampParty") == "ピクシー")
w.load(w.lua.table())
ok("a save without nicknames shows none", g.panel("/T.Map_1", "ピクシー") == "ピクシー")
w.load(state)
w.lua.execute("PARTY[9], PARTY[3] = PARTY[3], nil")
w.wait()
ok("the same demon in another place keeps its nickname", g.panel("/T.Map_1", "ピクシー") == "ポチ")
w.lua.execute("PARTY[9] = { m_Id = 59, m_Level = 2, m_GlobalEntryId = 150 }")
w.wait()
ok("a new demon of a kind that left does not get it", g.SHOWN["/T.Map_1"] == "ピクシー")
w.menu("Clear All Nicknames")
w.key("Enter")
w.key("Up", "Enter") if re.search(r"^> Cancel", text(), re.M) else w.key("Enter")
w.key("F8")
w.wait()
ok("all can be taken away at once", g.panel("/T.Map_2", "オーガ") == "オーガ")
w.lua.execute("PARTY = { [0] = { m_Id = 900, m_Level = 40, m_GlobalEntryId = 160, guest = true }, [4] = { m_Id = 121, m_Level = 30, m_GlobalEntryId = 102 } }")
w.wait()
w.menu("オーガ")
ok("guests are in the list too", re.search(r"ヨーコ  Lv 40", text()) and "Guest" in text())
seen = set()
for _ in range(6):
    seen |= set(re.findall(r"^> (.*)$", text(), re.M))
    w.key("Down")
ok("the row of a guest cannot be chosen, the others can", any("オーガ" in x for x in seen) and not any("ヨーコ" in x for x in seen))
w.at("Enabled")
ok("the help says that guests cannot be given one", "ゲストには、名前を付けられない" in text())
w.key("F8")
for code, guests, demon, clear in (("en", "Guests cannot be given one", "An empty name", "Takes every"), ("ko", "게스트에게는", "비워 두면", "모든 닉네임을"),
                                   ("zh-Hans", "无法给临时同伴取名", "留空则恢复", "清除所有昵称"), ("zh-Hant", "無法為客座角色取名", "留空則恢復", "清除所有暱稱")):
    g.LG = code
    w.name("オーガ", "もふ")
    for row, words in ("Enabled", guests), ("オーガ", demon), ("Clear All Nicknames", clear):
        w.menu(row)
        ok(f"{code}: the help of {row}", words in text())
        w.key("F8")
    w.name("オーガ", "")
g.LG = "ja"
w.menu("オーガ")
w.at("Enabled")
w.key("Enter")
for _ in range(4):
    w.key("Down")
    seen |= set(re.findall(r"^> (.*)$", text(), re.M))
ok("not when turned off either", not any("ヨーコ" in x for x in seen))
w.at("Enabled")
w.key("Enter", "F8")
w.name("オーガ", "もふ")
ok("with a guest there, a demon can be named and the guest keeps its name", g.panel("/T.Map_2", "オーガ") == "もふ" and g.panel("/T.Map_1", "ヨーコ") == "ヨーコ")
w.lua.execute("""PARTY = {} for i = 0, 29 do PARTY[i] = { m_Id = 1000 + i, m_Level = i + 1, m_GlobalEntryId = 300 + i } NAMES[1000 + i] = ("D%02d"):format(i) end
PARTY[5].guest, PARTY[12].guest = true, true ACTIVE = { 20, 5, 9 }""")
w.wait()
w.menu("D20")
first = text()
places = [first.find(x) for x in ("\nActive", "D20 ", "D05 ", "D09 ", "\nStock", "D00 ", "D01 ")]
ok("Active in the order of battle, Stock in the order of the stock, guests in their places", -1 not in places and places == sorted(places))
seen, lines = [], 0
for _ in range(40):
    now = text()
    seen += [x for x in re.findall(r"^> (D\d\d)", now, re.M) if x not in seen]
    lines = max(lines, len(set(re.findall(r"D\d\d  Lv", now))), len(re.findall(r"D\d\d  Lv", now)))
    w.key("Down")
ok("30 demons fit into the 15 rows and all can be reached", lines <= 15 and seen == ["D20", "D09"] + [f"D{i:02}" for i in range(30) if i not in (5, 9, 12, 20)])
w.key("F8")
w.lua.execute("PARTY, ACTIVE = {}, { 255, 255, 255 }")
w.wait()
for i in range(400):
    g.panel(f"/T.Many_{i}", "オーガ")
    g.GONE[f"/T.Many_{i}"] = True
w.wait()
ok("an empty party does no harm, and there are no errors", not w.errors())
for line in w.errors():
    print("  ", line)
for how in "call", "error":
    w = World()
    g, text = w.g, w.g.screen_text
    g.NOVEIL = how
    w.edit("ピクシー")
    w.wait(10)
    ok(f"when the box cannot be hidden ({how}), it is seen and works", g.BOX and g.BOX.seen == 1 and g.FOCUS and any("level 1" in x for x in g.LOG.values() if "has the keys" in x))

w = World(lacks=("version", "open"))         # 1.0.0 cannot tell its version
g, text = w.g, w.g.screen_text
def copy(value): return w.lua.table_from({k: copy(v) for k, v in value.items()}) if hasattr(value, "items") else value
w.load(copy(state))
ok("with a menu that is too old nothing changes, and another mod gets no nickname", g.panel("/T.Map_1", "ピクシー") == "ピクシー" and asked(59) == [(59, None, "author.friend")])
w.key("F8")
for _ in range(8):
    if "Needs Yayoi MCM" in text():
        break
    w.key("Down")
ok("and the menu says what is missing", "Needs Yayoi MCM 1.1.0 (you have 1.0.0)" in text() and "Enabled" not in text().split("Needs")[1] and not w.errors())

if 'infinifusion.offer("open"' in (MCM / "build" / "yayoi-mcm" / "main.lua").read_text(encoding="utf-8"):
    w = World(lacks=())
    g, text = w.g, w.g.screen_text
    def at_row(name): return bool(re.search(rf"^> {name}  Lv", text(), re.M))
    w.name("オーガ", "もふ")
    ok("after Yes the menu is back at that demon, with its name", at_row("オーガ") and "もふ" in text() and g.BOX is None and g.STOP is True)
    w.key("Enter")
    w.wait(5)
    ok("and the next name can be given at once", g.BOX and g.BOX.text == "もふ")
    escape()
    w.wait()
    ok("Esc goes back there too", at_row("オーガ") and g.BOX is None)
    w.key("F8")
    w.wait()
    ok("closing the menu gives the controls back", not g.STOP and g.ROWS == 130 and g.MOUSE == 0)
    w.edit("オーガ")
    w.load(g.save_state())
    ok("loading in between does not open the menu", not g.STOP and not at_row("オーガ") and not w.errors())
else:
    print("skipped going back to the menu: this yayoi-mcm has no open")

# Whose panel it is
w = World()
g = w.g
text = g.screen_text
w.lua.execute("""NAMES[240], NAMES[264], NAMES[365], NAMES[1155] = "アブディエル", "アブディエル", "タオ", "タオ"
PARTY[9] = { m_Id = 264, m_Level = 90, m_GlobalEntryId = 103 } PARTY[10] = { m_Id = 1155, m_Level = 5, m_GlobalEntryId = 104, guest = true }""")
w.wait()
w.name("ピクシー", "ポチ")
w.name("アブディエル", "アビー")
ok("every place that shows the party has the nickname", all(g.panel("/T.Own", "ピクシー", 59) == "ポチ" for _ in range(3)) and g.result("/T.Res", "ピクシー", 59) == "ポチ" and g.list("/T.L", "ピクシー", 59) == "ポチ"
   and g.inside("BP_BattleCharaPanelCtrl_C.CreateFadeInStatusPanel", "/T.L", "ピクシー", 59) == "ポチ" and g.inside("BP_UniteCharaPanelCtrl_C.SetPanelParamFromNkm", "/T.U", "ピクシー", 59) == "ポチ")
OTHERS = ["BP_UniteCharaPanelCtrl_C." + x for x in ("SetPanelParamFromDevilId", "SetPanelParamFromDevilBook", "IUniteCharaPanelCreateDevilBook", "UpdateUniteCharaPanelDevilBook", "UpdateUniteCharaPanelDevilBookCategory", "UpdateUniteCharaPanelDevilBookForStatus", "IUniteCharaPanelCreateUtsusemiPanel", "UniteCharaPanelCreateUtsusemiPanel", "UpdateUniteCharaPanelUtsusemi")] + \
    ["BP_CampCharaPanelCtrl_C." + x for x in ("ICampCharaPanelCreateAnalyzePanel", "UpdateCampCharaPanelAnalyze", "UpdateCampCharaPanelAnalyzeCategory", "RebuildAnalyzePanel", "ICampCharaPanelCreateUtsusemiPanel", "UpdateCampCharaPanelUtsusemi")]
ok("results of a fusion, the Compendium, the analysis and the Essences keep the name of the kind", all(g.inside(x, "/T.Kind", "ピクシー", 59) == "ピクシー" for x in OTHERS))
w.name("ピクシー", "ころ")
ok("also after another nickname, while the party changes", g.SHOWN["/T.Kind"] == "ピクシー" and g.SHOWN["/T.Own"] == "ころ" and g.SHOWN["/T.U"] == "ころ")
ok("the same panel for the party again", g.panel("/T.Kind", "ピクシー", 59) == "ころ")
ok("kinds with the same name: only the right one", g.panel("/T.A", "アブディエル", 264) == "アビー" and g.panel("/T.B", "アブディエル", 240) == "アブディエル")
w.lua.execute('PARTY[11] = { m_Id = 240, m_Level = 90, m_GlobalEntryId = 105 }')
ok("and nothing is missing when both are there", g.panel("/T.A", "アブディエル", 264) == "アビー" and g.panel("/T.B", "アブディエル", 240) == "アブディエル")
w.lua.execute('UNITS = { [1] = { demon = 264, side = "E_BTL_SIDE_PLAYER" }, [2] = { demon = 240, side = "E_BTL_SIDE_PLAYER" } }')
ok("the same in the texts of a battle", (g.fighter(1), g.fighter(2)) == ("アビー", "アブディエル"))
w.lua.execute('local s = PARTY[9] PARTY[9] = nil GONE_ONE = s')
w.wait()
ok("one that left does not give its nickname to the other", g.panel("/T.B", "アブディエル", 240) == "アブディエル" and g.fighter(2) == "アブディエル")
w.lua.execute('PARTY[9] = GONE_ONE')
w.wait()
ok("the player with the name of a demon keeps it", g.panel("/T.Hero", "ピクシー", 0) == "ピクシー" and g.result("/T.HeroR", "ピクシー", 0) == "ピクシー")
w.name("ピクシー", "ポチ")
ok("also after another nickname", g.SHOWN["/T.Hero"] == "ピクシー" and g.SHOWN["/T.A"] == "アビー" and g.SHOWN["/T.B"] == "アブディエル")
g.panel("/T.Own", "ピクシー", 59)
g.battle()
ok("the status list, when it opens and later: left alone while an enemy of the same kind is there", g.inside("BP_BattleCharaPanelCtrl_C.CreateFadeInStatusPanel", "/T.L", "ピクシー", 59) == "ピクシー" and g.list("/T.L", "ピクシー", 59) == "ピクシー" and g.panel("/T.Own", "ピクシー", 59) == "ポチ")
w.wait()
ok("and no errors", not w.errors())

# The status window. The menu has one object for the party, the analysis and the Essences, as the game's Blueprints show
g.battle()
w.lua.execute("UNITS = {}")
CAMP_DATA, UNITE_DATA, LISTS = "UIStatusCtrlDataObjCampParty", "UIStatusCtrlDataObjUnite", "CampCharaPanelCtrlBase."
both = lambda data: (g.page(59, data, None, "SetName_Simple"), g.page(59, data))
ok("status: the party of the menu, before anything was told", both(CAMP_DATA) == ("ポチ", "ポチ"))
for name in LISTS + "RebuildStatusCharaList_Analyze", CAMP_DATA + ".SetCurrentAnalyze", LISTS + "RebuildStatusCharaList_Utsusemi", CAMP_DATA + ".SetCurrentUtsusemi":
    g.told(name)
    ok(f"status: {name} is about kinds, also while turning the pages", both(CAMP_DATA) == ("ピクシー", "ピクシー") and both(CAMP_DATA) == ("ピクシー", "ピクシー"))
    back = {"Analyze": LISTS + "RebuildStatusCharaList", "Utsusemi": "HealCharaPanelCtrlBase.RebuildStatusCharaList"}["Analyze" if "Analyze" in name else "Utsusemi"]
    g.told(back if name.startswith(LISTS) else CAMP_DATA + ".SetCurrentFromNkmIndex")
    ok("status: and the party after it has the nickname again", both(CAMP_DATA) == ("ポチ", "ポチ"))
SHADOWS = "BP_UniteCharaPanelCtrl_C."
for fn in "StartSStatus", "UpdateSStatusTarget":
    for kind, number, shown in ("BASE", 1, "ピクシー"), ("NAKAMA", 2, "ポチ"), ("BOOK", 3, "ピクシー"), ("UTSUSEMI", 4, "ピクシー"):
        g.told(SHADOWS + fn, "E_DEVILDATATYPE_" + kind)
        one = g.page(59, UNITE_DATA, None, "SetName_Simple")
        g.told(SHADOWS + fn, number)
        ok(f"status: left page in the World of Shadows, {fn} {kind}", one == shown and g.page(59, UNITE_DATA, None, "SetName_Simple") == shown)


def whole(use, order="INVISIBLE", level=12, essence=False):
    g.USE, g.ORDER, g.LEFT_LEVEL, g.ESSENCE = "E_UI_STATUS_CTRL_TYPE_" + use, "E_UI_STATUS_FUSION_ORDER_" + order, level, essence
    return g.page(59, UNITE_DATA)
ok("status: the party and what goes into a fusion", all(whole(u, o) == "ポチ" for u, o in (("UNITE_PARTY", "INVISIBLE"), ("UNITE_FIRST", "INVISIBLE"), ("UNITE_SECOND", "FIRST"), ("UNITE_SECOND", "SECOND"), ("UNITE_SEARCH_SECOND", "FIRST"), ("UNITE_SPECIAL_SECOND", "FOURTH"))))
ok("status: results, and one from the Compendium", all(whole(u, "RESULT") == "ピクシー" for u in ("UNITE_SECOND", "UNITE_SEARCH_SECOND", "UNITE_SPECIAL_SECOND")) and whole("UNITE_SECOND", "FIRST", 2) == "ピクシー")
ok("status: lists of kinds", all(whole(u) == "ピクシー" for u in ("UNITE_SEARCH_FIRST", "UNITE_SPECIAL_FIRST", "BIBLE_LOOK", "BIBLE_LOOK_ALL", "BIBLE_OLD", "UNITE_USTUSEMI_FIRST")))
ok("status: the one who gets an Essence, but not a new demon", whole("UNITE_SKILL_INHERIT", essence=True) == "ポチ" and whole("UNITE_INHERIT_RESULT") == "ピクシー")
g.USE, g.ORDER = 10, 4
ok("status: numbers instead of names", g.page(59, UNITE_DATA) == "ピクシー")
g.USE = 24
g.ORDER = 5
ok("status: numbers instead of names, the party", g.page(59, UNITE_DATA) == "ポチ" and g.page(59, "UICtrlData") == "ポチ" and g.page(59, "UIStatusCtrlDataObjBtl_C") == "ポチ" and not w.errors())

# What ends the typing
w.edit("ピクシー")
w.type("a<b")
ok("a < is turned down", "使うことはできません\n「<」" in text() and g.BOX and g.BOX.text == "a<b")
w.wait(3)
g.BOX.text = ""
g.FOCUS = False
w.wait(4)
ok("before a name is taken away it asks, with the one that comes back", "「ピクシー」\nこの名前でよろしいですか？" in text() and g.SHOWN["/T.Own"] == "ポチ")
w.key("Down", "Enter")
w.wait(5)
ok("No goes back to typing", g.BOX and g.BOX.text == "" and g.SHOWN["/T.Own"] == "ポチ")
g.BOX.text = "こ"
w.wait(2)
g.KEY = "LeftAlt"
g.frame(0.016, False)
g.KEY, g.FOCUS, g.REFUSE = None, False, True
w.wait(60)
ok("Alt+Tab decides nothing, however long it takes", "よろしい" not in text() and g.SHOWN["/T.Own"] == "ポチ" and "not available" not in text())
g.REFUSE = False
w.wait(20)
ok("and back in the game the text is still there", g.BOX and g.FOCUS and g.BOX.text == "こ")
w.type("")
w.key("Enter")
w.wait()
ok("Yes takes the name away", g.SHOWN["/T.Own"] == "ピクシー" and not g.STOP)
w.edit("ピクシー")
w.type("")
ok("nothing to ask where there was no name", "よろしい" not in text() and not g.STOP and not w.errors())

print(f"Failed {bad}")
sys.exit(bool(bad))
