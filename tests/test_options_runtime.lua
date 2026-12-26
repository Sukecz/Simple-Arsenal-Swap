local function newWidget()
    local widget = {
        shown = true,
        attributes = {},
        scripts = {},
        events = {},
    }

    function widget:SetSize() end
    function widget:SetWidth() end
    function widget:SetHeight() end
    function widget:SetPoint() end
    function widget:SetAllPoints(target) self.allPointsTarget = target end
    function widget:SetFrameStrata() end
    function widget:SetFrameLevel() end
    function widget:GetFrameLevel() return 1 end
    function widget:SetClampedToScreen() end
    function widget:SetMovable() end
    function widget:EnableMouse() end
    function widget:EnableMouseWheel() end
    function widget:EnableKeyboard() end
    function widget:SetPropagateKeyboardInput() end
    function widget:RegisterForDrag() end
    function widget:RegisterForClicks() end
    function widget:RegisterEvent(event) self.events[event] = true end
    function widget:UnregisterEvent(event) self.events[event] = nil end
    function widget:SetBackdrop() end
    function widget:SetBackdropColor() end
    function widget:SetColorTexture() end
    function widget:SetTexture(value) self.texture = value end
    function widget:SetDesaturated() end
    function widget:SetText(value) self.text = value end
    function widget:GetText() return self.text end
    function widget:SetChecked(value) self.checked = value and true or false end
    function widget:GetChecked() return self.checked end
    function widget:SetTextColor() end
    function widget:SetJustifyH() end
    function widget:SetAutoFocus() end
    function widget:SetMaxLetters() end
    function widget:SetFontObject() end
    function widget:SetOwner() end
    function widget:SetHyperlink() end
    function widget:SetAttribute(key, value) self.attributes[key] = value end
    function widget:GetAttribute(key) return self.attributes[key] end
    function widget:SetScript(name, callback) self.scripts[name] = callback end
    function widget:GetPoint() return "CENTER", UIParent, "CENTER", 0, 0 end
    function widget:CreateTexture() return newWidget() end
    function widget:CreateFontString() return newWidget() end
    function widget:Show() self.shown = true end
    function widget:Hide() self.shown = false end
    function widget:SetShown(value) self.shown = value and true or false end
    function widget:IsShown() return self.shown end
    function widget:Raise() end
    function widget:StartMoving() end
    function widget:StopMovingOrSizing() end
    function widget:LockHighlight() end
    function widget:UnlockHighlight() end
    function widget:ClearFocus() self.focused = false end
    function widget:HasFocus() return self.focused == true end

    return widget
end

UIParent = newWidget()
BackdropTemplateMixin = {}
GameTooltip = newWidget()
DEFAULT_CHAT_FRAME = { AddMessage = function() end }
SlashCmdList = {}
CreateFrame = function(_, _, parent)
    local widget = newWidget()
    widget.parent = parent
    return widget
end
GetInventoryItemID = function() return nil end
local addonBindingKey
local bindingActions = { K = "JUMP" }
GetBindingKey = function(action)
    if action == "CLICK SimpleArsenalSwapSecureButton:LeftButton" then
        return addonBindingKey
    end
    return nil
end
GetBindingAction = function(key)
    return bindingActions[key] or ""
end
GetBindingText = function(value, prefix)
    if prefix == "BINDING_NAME_" and value == "JUMP" then
        return "Jump"
    end
    return value
end
SetBinding = function(key)
    if key == addonBindingKey then
        addonBindingKey = nil
    end
    bindingActions[key] = nil
    return true
end
SetBindingClick = function(key)
    addonBindingKey = key
    bindingActions[key] = "CLICK SimpleArsenalSwapSecureButton:LeftButton"
    return true
end
GetCurrentBindingSet = function() return 1 end
SaveBindings = function() end
StaticPopupDialogs = {}
local shownPopup
StaticPopup_Show = function(name, textArg1, textArg2)
    shownPopup = { name = name, textArg1 = textArg1, textArg2 = textArg2 }
end
CANCEL = "Cancel"
local inCombat = false
InCombatLockdown = function() return inCombat end
local controlDown = false
IsControlKeyDown = function() return controlDown end
IsAltKeyDown = function() return false end
IsShiftKeyDown = function() return false end

local ns = {}
local function loadModule(path)
    local chunk = assert(loadfile(path))
    chunk("SimpleArsenalSwap", ns)
end

loadModule("Locales/enUS.lua")
loadModule("Defaults.lua")
loadModule("ApiCompat.lua")
loadModule("Database.lua")
loadModule("Swap.lua")
loadModule("Options.lua")
loadModule("SlashCommands.lua")
loadModule("Core.lua")

ns.Core:OnEvent("ADDON_LOADED", "SimpleArsenalSwap")
assert(not ns.Core.frame.events.ADDON_LOADED, "ADDON_LOADED should unregister after initialization")
assert(not ns.Core.frame.events.BAG_UPDATE_DELAYED, "bag events do not affect the macro or options UI")
assert(not ns.Core.frame.events.GET_ITEM_INFO_RECEIVED, "unfiltered item cache events should not be registered")
assert(SimpleArsenalSwapDB and SimpleArsenalSwapDB.schemaVersion == 3)
assert(ns.Swap.button)
assert(ns.Swap.button:GetAttribute("type") == nil, "incomplete arsenals should have no action")
assert(SimpleArsenalSwap_ToggleOutOfCombat == nil)
assert(type(SlashCmdList.SIMPLEARSENALSWAP) == "function")

local frame = ns.Options:CreateFrame()
assert(frame and frame.setA and frame.setB)
assert(frame.capture.parent == UIParent, "hotkey capture should cover the full UI")
assert(frame.capture.allPointsTarget == UIParent, "mouse capture should work outside the options window")
assert(frame.hotkey.text == ns.L.NOT_BOUND)
assert(frame.status.text == ns.L.CONFIGURE_BOTH)
assert(frame.showSwapNotifications:GetChecked())
assert(frame.showSwapNotifications.label.text == ns.L.SHOW_SWAP_NOTIFICATIONS)
local swapMacro = ns.Swap.button:GetAttribute("macrotext")
inCombat = true
frame.showSwapNotifications:SetChecked(false)
frame.showSwapNotifications.scripts.OnClick(frame.showSwapNotifications)
assert(not ns.Database:AreSwapNotificationsEnabled())
assert(ns.Swap.button:GetAttribute("macrotext") == swapMacro,
    "notification preferences must not modify the protected action")
inCombat = false
ns.Database:Initialize(SimpleArsenalSwapDB)
ns.Options:Refresh()
assert(not frame.showSwapNotifications:GetChecked(), "refresh should restore the saved preference")
frame.showSwapNotifications:SetChecked(true)
frame.showSwapNotifications.scripts.OnClick(frame.showSwapNotifications)
assert(ns.Database:AreSwapNotificationsEnabled())

frame.setA.title:SetText("Tank")
frame.setA.title.scripts.OnEnterPressed(frame.setA.title)
assert(ns.Database:GetSetName("A") == "Tank")
assert(frame.setA.title.text == "Tank")

ns.Options:StartBindingCapture()
ns.Options:OnBindingKeyDown("K")
assert(shownPopup and shownPopup.textArg1 == "K" and shownPopup.textArg2 == "Jump")
assert(addonBindingKey == nil, "a conflicting binding must not be replaced before confirmation")
StaticPopupDialogs[shownPopup.name].OnAccept()
assert(addonBindingKey == "K", "accepting the dialog should replace the binding")
assert(frame.hotkey.text == "K")

bindingActions.L = "OPENALLBAGS"
ns.Options:StartBindingCapture()
ns.Options:OnBindingKeyDown("L")
assert(addonBindingKey == "K")
StaticPopupDialogs[shownPopup.name].OnCancel()
assert(addonBindingKey == "K", "cancelling the dialog must keep the existing addon binding")
assert(bindingActions.L == "OPENALLBAGS", "cancelling must preserve the conflicting action")

controlDown = true
ns.Options:StartBindingCapture()
frame.capture.scripts.OnMouseDown(frame.capture, "LeftButton")
frame.capture.scripts.OnMouseDown(frame.capture, "RightButton")
assert(addonBindingKey == "K", "left and right mouse buttons must not be bindable")
assert(frame.capture:IsShown(), "ignored primary mouse clicks should keep capture active")
frame.capture.scripts.OnMouseDown(frame.capture, "Button4")
controlDown = false
assert(addonBindingKey == "CTRL-BUTTON4", "modifier and mouse button should be bindable together")
assert(frame.hotkey.text == "CTRL-BUTTON4")

ns.Options:StartBindingCapture()
frame.capture.scripts.OnMouseWheel(frame.capture, -1)
assert(addonBindingKey == "MOUSEWHEELDOWN", "mouse wheel should be bindable")

frame.setA.title.focused = true
ns.Options:StartBindingCapture()
assert(not frame.setA.title:HasFocus(), "binding capture should release the name editor")
inCombat = true
ns.Core:OnEvent("PLAYER_REGEN_DISABLED")
assert(not frame.capture:IsShown(), "combat must release the full-screen input capture")
assert(frame.status.text == ns.L.COMBAT_LOCKED)
assert(addonBindingKey == "MOUSEWHEELDOWN")
inCombat = false
ns.Options:StartBindingCapture()
ns.Options:OnBindingKeyDown("L")
assert(ns.Options.pendingBindingConfirmation)
inCombat = true
ns.Core:OnEvent("PLAYER_REGEN_DISABLED")
assert(ns.Options.pendingBindingConfirmation == nil)
StaticPopupDialogs[shownPopup.name].OnAccept()
assert(addonBindingKey == "MOUSEWHEELDOWN", "a stale confirmation must not replace bindings")
inCombat = false

local mainA = { itemID = 1001, equipLoc = "INVTYPE_WEAPON" }
local mainB = { itemID = 2001, equipLoc = "INVTYPE_2HWEAPON" }
ns.Database:SetItem("A", "main", mainA)
ns.Database:SetItem("B", "main", mainB)
local printed
ns.Core.Print = function(_, message) printed = message end
GetInventoryItemID = function(_, slot) return slot == 16 and 1001 or nil end
ns.SlashCommands:Handle("status")
assert(printed == "Tank is equipped.")
GetInventoryItemID = function(_, slot) return slot == 16 and 2001 or nil end
ns.SlashCommands:Handle("status")
assert(printed == "Arsenal B is equipped.")
GetInventoryItemID = function() return nil end
ns.SlashCommands:Handle("status")
assert(printed == string.format(ns.L.ACTIVE_OTHER, "Tank"))

local group = 2
C_SpecializationInfo = { GetActiveSpecGroup = function() return group end }
local offhand = { itemID = 3002, equipLoc = "INVTYPE_WEAPON" }
local shield = { itemID = 1002, equipLoc = "INVTYPE_SHIELD" }
ns.Database:SetItem("A", "off", shield)
ns.Options:Show()
ns.Core:OnEvent("PLAYER_LOGIN")
assert(not ns.Core.frame.events.PLAYER_LOGIN, "PLAYER_LOGIN should unregister once handled")
assert(ns.Database.talentGroup == 2 and frame.title.text == string.format(ns.L.ADDON_NAME_WITH_SPEC, 2))
assert(ns.Database:GetSet("B").main.itemID == 2001 and ns.Database:GetSetName("A") == "Tank")
ns.Database:SetItem("B", "main", { itemID = 3001, equipLoc = "INVTYPE_WEAPON" })
ns.Database:SetItem("B", "off", offhand)
ns.Core:OnEvent("PLAYER_EQUIPMENT_CHANGED")
local dualWieldMacro = ns.Swap.button:GetAttribute("macrotext")
assert(dualWieldMacro:find("item:3002", 1, true) and not dualWieldMacro:find("item:2001", 1, true))
assert(not dualWieldMacro:find("/run", 1, true))

local equips = {}
EquipItemByName = function(item, slot)
    assert(not inCombat)
    equips[#equips + 1] = { item = item, slot = slot }
end
GetItemCount = function() return 1 end
local keyDown
GetCVarBool = function(name)
    assert(name == "ActionButtonUseKeyDown")
    return keyDown
end
GetInventoryItemID = function(_, slot) return slot == 16 and 3001 or 3002 end
local button = ns.Swap.button
for _, down in ipairs({ true, false }) do
    keyDown = down
    equips = {}
    button.scripts.PreClick(button, "LeftButton", true)
    button.scripts.PreClick(button, "LeftButton", false)
    assert(#equips == 2 and equips[1].item == "item:1001" and equips[2].item == "item:1002")
end

equips = {}
inCombat = true
group = 1
ns.Core:OnEvent("ACTIVE_TALENT_GROUP_CHANGED")
assert(button:GetAttribute("macrotext") == dualWieldMacro and ns.Database.talentGroup == 2)
inCombat = false
ns.Core:OnEvent("PLAYER_REGEN_ENABLED")
assert(ns.Database.talentGroup == 1 and ns.Database:GetSet("B").main.itemID == 2001)
assert(button:GetAttribute("macrotext"):find("item:2001", 1, true))
assert(addonBindingKey == "MOUSEWHEELDOWN" and #equips == 0)

ns.Database:Initialize(SimpleArsenalSwapDB)
group = 2
ns.Core:OnEvent("PLAYER_ENTERING_WORLD")
assert(ns.Database:GetSet("A").off.itemID == 1002 and ns.Database:GetSet("B").off.itemID == 3002)
assert(button:GetAttribute("macrotext") == dualWieldMacro and #equips == 0)

local refreshCalls = 0
local originalRefresh = ns.Options.Refresh
ns.Options.Refresh = function(self)
    refreshCalls = refreshCalls + 1
    return originalRefresh(self)
end
ns.Core:OnEvent("PLAYER_EQUIPMENT_CHANGED", 13, true)
assert(refreshCalls == 0, "non-weapon equipment slot changes should be ignored")
ns.Core:OnEvent("PLAYER_EQUIPMENT_CHANGED", 16, true)
assert(refreshCalls == 1, "main-hand changes should still refresh shown options")
ns.Core:OnEvent("PLAYER_EQUIPMENT_CHANGED", 17, true)
assert(refreshCalls == 2, "off-hand changes should still refresh shown options")
ns.Options.Refresh = originalRefresh

print("test_options_runtime.lua: ok")
