-- Nicknames for the demons of the party, shown in place of the names of their kinds. Only what is on the screen changes.
local tell = require("tell")
local names = require("names")
local panels = require("panels")
local target = require("target")
local status = require("status")
local speech = require("speech")
local notice = require("notice")
require("answer")
local editor = require("editor")
local screen = require("menu")
local try = tell.try

for _, path in ipairs { "UI/PartyPanel/WB_CharaPanel.WB_CharaPanel_C", "Result/WB_ResultCharaPanel.WB_ResultCharaPanel_C" } do
    local panel = unreal.class("/Game/Blueprints/" .. path)
    panel.SetCharaNameText.on("pre", function(call) try(panels.name, call) end)
    panel.SetCharaTexture.on("pre", function(call) try(panels.face, call) end)
end
local PANELS = "/Game/Blueprints/UI/PartyPanel/"
local function around(path, functions, step)
    for _, name in ipairs(functions) do
        local fn = unreal.class(PANELS .. path)[name]
        fn.on("pre", function() step(1) end)
        fn.on("post", function() step(-1) end)
    end
end
around("BP_BattleCharaPanelCtrl.BP_BattleCharaPanelCtrl_C", { "UpdateBattleStatusCharaPanel", "CreateFadeInStatusPanel" }, panels.list)
-- These show kinds, not the demons of the party: what can be fused, the Compendium, the analysis of enemies and the Essences.
around("BP_UniteCharaPanelCtrl.BP_UniteCharaPanelCtrl_C", { "SetPanelParamFromDevilId", "SetPanelParamFromDevilBook", "IUniteCharaPanelCreateDevilBook",
    "UpdateUniteCharaPanelDevilBook", "UpdateUniteCharaPanelDevilBookCategory", "UpdateUniteCharaPanelDevilBookForStatus",
    "IUniteCharaPanelCreateUtsusemiPanel", "UniteCharaPanelCreateUtsusemiPanel", "UpdateUniteCharaPanelUtsusemi" }, panels.other)
around("BP_CampCharaPanelCtrl.BP_CampCharaPanelCtrl_C", { "ICampCharaPanelCreateAnalyzePanel", "UpdateCampCharaPanelAnalyze", "UpdateCampCharaPanelAnalyzeCategory",
    "RebuildAnalyzePanel", "ICampCharaPanelCreateUtsusemiPanel", "UpdateCampCharaPanelUtsusemi" }, panels.other)

local info = unreal.class("/Game/Blueprints/UI/Battle/BtlTargetDevil/WB_BtlTargetDevil_Info.WB_BtlTargetDevil_Info_C")
info.SetInfoParam.on("pre", function(call) try(target.info, call) end)
info.SetInfoParam.on("post", function(call) try(target.close, call) end)
info.ApplyDevilName.on("pre", function(call) try(target.open, call) end)
info.ApplyDevilName.on("post", function(call) try(target.close, call, "name at the target") end)
local page = unreal.class("/Game/Blueprints/Camp/Status/WB_CharaStatus.WB_CharaStatus_C")
for _, name in ipairs { "SetName", "SetName_Simple" } do
    page[name].on("pre", function(call) try(status.open, call, name == "SetName_Simple") end)
    page[name].on("post", function(call) try(status.close, call) end)
end
local data, lists = unreal.class("/Script/Project.UIStatusCtrlDataObjCampParty"), unreal.class("/Script/Project.CampCharaPanelCtrlBase")
for _, fn in ipairs { data.SetCurrentFromNkmIndex, lists.RebuildStatusCharaList, unreal.class("/Script/Project.HealCharaPanelCtrlBase").RebuildStatusCharaList } do
    fn.on("pre", function() status.camp("own") end)
end
for _, fn in ipairs { data.SetCurrentAnalyze, data.SetCurrentUtsusemi, lists.RebuildStatusCharaList_Analyze, lists.RebuildStatusCharaList_Utsusemi } do
    fn.on("pre", function() status.camp("kind") end)
end
local shadows = unreal.class(PANELS .. "BP_UniteCharaPanelCtrl.BP_UniteCharaPanelCtrl_C")
for _, name in ipairs { "StartSStatus", "UpdateSStatusTarget" } do shadows[name].on("pre", function(call) try(status.place, call) end) end
unreal.class("/Script/Project.UIStatusCtrlDataObjBase").GetLeftData.on("post", function(call) try(status.data, call) end)
smtvv.devil_data.GetDevilName.on("post", function(call) try(target.lookup, call) end)
smtvv.chara_name_data.GetCharaName.on("post", function(call) try(target.lookup, call) end)
local FIGHT = "/Game/Blueprints/Battle/FrameWork/Actors/"
unreal.class(FIGHT .. "BattlePartySystem.BattlePartySystem_C").BI_GetName.on("post", function(call) try(target.fighter, call) end)
local guard = unreal.class(FIGHT .. "BattleCharAction.BattleCharAction_C").SetWaitFunc
guard.on("pre", function(call) try(target.guard, call) end)
guard.on("post", function(call) try(target.guarded, call) end)
unreal.class(FIGHT .. "BattleMain.BattleMain_C").BI_CommonInfoMessReserveTagParam.on("pre", function(call) try(target.word, call) end)
local top, event = unreal.class("/Game/Blueprints/Result/WB_ResultTop.WB_ResultTop_C"), unreal.class("/Game/Blueprints/Result/BP_LvUpEvent.BP_LvUpEvent_C")
for _, text in ipairs { top.AnimationProcess, event.HW_SetLvUpMessage, event.HW_SetGardenStartMessage } do
    text.on("pre", function(call) try(target.result, call) end)
    text.on("post", function(call) try(target.written, call) end)
end

event.OpenMessage.on("pre", function(call) try(speech.after_battle, call) end)
unreal.class("/Game/Blueprints/Map/Garden/BP_GardenTalk.BP_GardenTalk_C").EvtDrawCommonMsgTextIndex.on("pre", function(call) try(speech.haunt, call) end)
local talk = unreal.class("/Game/Blueprints/UI/Message/WB_MsgWindow.WB_MsgWindow_C")
talk.GetText_0.on("post", function(call) try(speech.plate, call) end)
talk.SetRichTextValueParam.on("pre", function(call) try(notice.value, call, call.InValueParam) end)
for name, asset in pairs { SetMessageText = "argScriptMessageAsset", SetMessageRichTextByLabel = "InScriptMessageAsset" } do
    talk[name].on("pre", function(call)
        try(speech.line, call, call[asset], call.InLabel)
        try(notice.text, call, call[asset], "SetRichTextProgramValue")
    end)
end
for name, asset in pairs { SetMessageTextByIndex = "InScriptMessageAsset", SetMessageRickTextByIndex = "InScriptMessageAset" } do      -- as the game spells them
    talk[name].on("pre", function(call) try(speech.line, call, call[asset], call.InIndex) end)
end
local bar = unreal.class("/Game/Blueprints/UI/CommonWindow/InfoWindow/WB_InfoWindow.WB_InfoWindow_C")
bar.SetInfoRichTextValueParam.on("pre", function(call) try(notice.value, call, call.InValeParam) end)
bar.SetInfoText.on("pre", function(call) try(notice.text, call, call.InScriptMessageAsset, "SetInfoRichTextProgramValue") end)
unreal.class("/Game/Blueprints/UI/CommonWindow/Dialog/WB_DialogWindow.WB_DialogWindow_C").SetMessageText.on("pre", function(call) try(notice.question, call) end)
for path, asks in pairs { ["BP_CampCharaPanelCtrl.BP_CampCharaPanelCtrl_C"] = "Gstatus_SelectDialogOn", ["BP_UniteCharaPanelCtrl.BP_UniteCharaPanelCtrl_C"] = "Gstauts_SelectDialogOn" } do
    for _, name in ipairs { asks, "Gstatus_SetDialogError" } do
        local fn = unreal.class(PANELS .. path)[name]
        fn.on("pre", function(call) try(notice.ask, call) end)
        fn.on("post", function(call) try(notice.asked, call) end)
    end
end
smtvv.script_message.on(function(result) try(notice.loaded, result) end)
try(notice.start)

local state, rest, registered = "", 0, false
infinifusion.tick.on(function(frame)
    if not registered then registered = true; try(screen.refresh, true) end
    target.idle()
    panels.idle()
    notice.idle()
    try(editor.tick, frame.seconds)
    try(screen.tick)
    speech.tick(frame.seconds)
    rest = rest + frame.seconds
    if rest < 0.5 then return end
    rest = 0
    try(function()
        local now = names.state()
        if now ~= state then state = now; panels.again() end
        panels.tidy()
    end)
end)

infinifusion.save.loaded.on(function()
    editor.close()
    screen.fresh()
    names.restart()
    speech.fresh()
    notice.fresh()
    state, rest = "?", -1           -- the party is there a little later
    try(screen.refresh, true)
end)
smtvv.battle.start.on(function() target.fresh(); speech.fresh() end)
