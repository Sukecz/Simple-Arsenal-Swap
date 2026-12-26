local addonName, ns = ...

local Swap = {}
ns.Swap = Swap

local C = ns.Constants
local MAIN_HAND_CMD = "/equipslot [combat] " .. C.MAIN_HAND_SLOT .. " "
local OFF_HAND_CMD = "/equipslot [combat] " .. C.OFF_HAND_SLOT .. " "
local macroLines = {}

local function effectiveItemID(item)
    if type(item) ~= "table" then
        return nil
    end

    local itemID = tonumber(item.itemID)
    return itemID and math.floor(itemID) or nil
end

local function itemToken(item)
    local itemID = effectiveItemID(item)
    return itemID and ("item:" .. itemID) or nil
end

local function getMacroSignature(setA, setB)
    if type(setA) ~= "table" or not setA.main or type(setB) ~= "table" or not setB.main then
        return nil, nil, nil, nil
    end

    local aMain = effectiveItemID(setA.main)
    local aOff = setA.off and not ns.ApiCompat:IsTwoHanded(setA.main) and effectiveItemID(setA.off) or nil
    local bMain = effectiveItemID(setB.main)
    local bOff = setB.off and not ns.ApiCompat:IsTwoHanded(setB.main) and effectiveItemID(setB.off) or nil
    return aMain, aOff, bMain, bOff
end

local function appendCombatSet(lines, count, set)
    if type(set) ~= "table" or not set.main then
        return count
    end

    count = count + 1
    lines[count] = MAIN_HAND_CMD .. itemToken(set.main)
    if set.off and not ns.ApiCompat:IsTwoHanded(set.main) then
        count = count + 1
        lines[count] = OFF_HAND_CMD .. itemToken(set.off)
    end
    return count
end

function Swap:BuildMacro(setA, setB)
    if type(setA) ~= "table" or not setA.main or type(setB) ~= "table" or not setB.main then
        return ""
    end

    local count = 0
    count = appendCombatSet(macroLines, count, setA)
    count = appendCombatSet(macroLines, count, setB)
    return table.concat(macroLines, "\n", 1, count)
end

function Swap:IsSetEquipped(set, mainItemID, offItemID)
    if type(set) ~= "table" or not set.main then
        return false
    end

    if tonumber(mainItemID) ~= tonumber(set.main.itemID) then
        return false
    end

    if ns.ApiCompat:IsTwoHanded(set.main) then
        return offItemID == nil
    end

    if set.off then
        return tonumber(offItemID) == tonumber(set.off.itemID)
    end

    return true
end

function Swap:GetActiveSet()
    local mainItemID = ns.ApiCompat:GetInventoryItemID(C.MAIN_HAND_SLOT)
    local offItemID = ns.ApiCompat:GetInventoryItemID(C.OFF_HAND_SLOT)

    local setA = ns.Database:GetSet("A")
    local setB = ns.Database:GetSet("B")
    local matchesA = self:IsSetEquipped(setA, mainItemID, offItemID)
    local matchesB = self:IsSetEquipped(setB, mainItemID, offItemID)
    -- Prefer the explicitly configured off hand over a main-hand-only match.
    if matchesA and matchesB and not setA.off and setB.off then
        return "B"
    end
    if matchesA then
        return "A"
    end
    if matchesB then
        return "B"
    end

    return nil
end

function Swap:GetTargetSetKey()
    return self:GetActiveSet() == "A" and "B" or "A"
end

function Swap:FindMissingItem(set)
    if type(set) ~= "table" then
        return nil
    end

    if set.main then
        local equippedMain = ns.ApiCompat:GetInventoryItemID(C.MAIN_HAND_SLOT)
        if tonumber(equippedMain) ~= tonumber(set.main.itemID)
            and ns.ApiCompat:GetItemCount(set.main) < 1 then
            return set.main
        end
    end

    if set.off then
        local equippedOff = ns.ApiCompat:GetInventoryItemID(C.OFF_HAND_SLOT)
        if tonumber(equippedOff) ~= tonumber(set.off.itemID)
            and ns.ApiCompat:GetItemCount(set.off) < 1 then
            return set.off
        end
    end

    return nil
end

function Swap:ClearSwapAttempt(attemptID)
    if attemptID and self.pendingAttemptID ~= attemptID then
        return
    end

    self.pendingAttemptID = nil
    self.pendingTargetKey = nil
    self.pendingStartedAt = nil
end

function Swap:BeginSwapAttempt(targetKey)
    self.nextAttemptID = (self.nextAttemptID or 0) + 1
    local attemptID = self.nextAttemptID
    self.pendingAttemptID = attemptID
    self.pendingTargetKey = targetKey
    self.pendingStartedAt = type(GetTime) == "function" and GetTime() or 0

    if C_Timer and type(C_Timer.After) == "function" then
        C_Timer.After(3, function()
            self:ClearSwapAttempt(attemptID)
        end)
    end

    return attemptID
end

function Swap:OnEquipmentChanged()
    if not self.pendingTargetKey then
        return false
    end

    if type(GetTime) == "function" and self.pendingStartedAt
        and GetTime() - self.pendingStartedAt > 3 then
        self:ClearSwapAttempt()
        return false
    end

    if self:GetActiveSet() ~= self.pendingTargetKey then
        return false
    end

    local targetKey = self.pendingTargetKey
    self:ClearSwapAttempt()
    if ns.Database:AreSwapNotificationsEnabled() then
        local arsenalName = ns.Database:GetSetName(targetKey)
        ns.ApiCompat:ShowCombatMessage(string.format(ns.L.SWAP_SUCCESS, arsenalName), 0.2, 1, 0.2)
    end
    return true
end

function Swap:ToggleOutOfCombat()
    if ns.ApiCompat:IsCombatLocked() then
        return false, "combat"
    end

    if not ns.Database:IsReady() then
        ns.Core:Print(ns.L.STATUS_INCOMPLETE)
        return false, "incomplete"
    end

    local targetKey = self:GetTargetSetKey()
    local target = ns.Database:GetSet(targetKey)
    local attemptID = self:BeginSwapAttempt(targetKey)
    local missing = self:FindMissingItem(target)
    if missing then
        self:ClearSwapAttempt(attemptID)
        ns.Core:Print(string.format(ns.L.MISSING_ITEM, missing.itemLink or missing.name))
        return false, "missing"
    end

    if not ns.ApiCompat:EquipItem(target.main, C.MAIN_HAND_SLOT) then
        self:ClearSwapAttempt(attemptID)
        return false, "failed"
    end
    if target.off and not ns.ApiCompat:IsTwoHanded(target.main) then
        if not ns.ApiCompat:EquipItem(target.off, C.OFF_HAND_SLOT) then
            self:ClearSwapAttempt(attemptID)
            return false, "failed"
        end
    end

    return true, targetKey
end

function Swap:OnHotkey(button, mouseButton, down)
    if mouseButton ~= "LeftButton" or (down == true) ~= ns.ApiCompat:UsesKeyDown(button) then
        return
    end
    if ns.ApiCompat:IsCombatLocked() then
        if ns.Database:IsReady() then
            self:BeginSwapAttempt(self:GetTargetSetKey())
        end
    else
        self:ToggleOutOfCombat()
    end
end

function Swap:CreateSecureButton()
    if self.button then
        return self.button
    end

    self.button = CreateFrame("Button", C.SECURE_BUTTON_NAME, nil, "SecureActionButtonTemplate")
    self.button:RegisterForClicks("LeftButtonDown", "LeftButtonUp")
    self.button:SetScript("PreClick", function(button, mouseButton, down)
        self:OnHotkey(button, mouseButton, down)
    end)
    -- With no override, the secure template follows ActionButtonUseKeyDown live.
    self:RefreshSecureButton()
    return self.button
end

function Swap:RefreshSecureButton()
    if not self.button then
        return
    end

    local setA = ns.Database:GetSet("A")
    local setB = ns.Database:GetSet("B")
    local aMain, aOff, bMain, bOff = getMacroSignature(setA, setB)
    if self.appliedButton == self.button
        and self.appliedAMain == aMain
        and self.appliedAOff == aOff
        and self.appliedBMain == bMain
        and self.appliedBOff == bOff then
        self.refreshPending = false
        return
    end

    if ns.ApiCompat:IsCombatLocked() then
        self.refreshPending = true
        return
    end

    local macroText = self:BuildMacro(setA, setB)
    if #macroText > C.MAX_MACRO_BYTES then
        ns.Core:Print("The generated swap action is too long and was not activated.")
        return
    end

    local hasMacro = macroText ~= ""
    self.button:SetAttribute("type", hasMacro and "macro" or nil)
    self.button:SetAttribute("macrotext", hasMacro and macroText or nil)
    self.appliedButton = self.button
    self.appliedAMain = aMain
    self.appliedAOff = aOff
    self.appliedBMain = bMain
    self.appliedBOff = bOff
    self.refreshPending = false
end

function Swap:OnCombatEnded()
    if self.refreshPending then
        self:RefreshSecureButton()
    end
end

function Swap:GetBindingKey()
    return ns.ApiCompat:GetBindingKey(C.BINDING_ACTION)
end

function Swap:ClearBinding()
    if ns.ApiCompat:IsCombatLocked() then
        return false, "combat"
    end

    local changed = false
    local attempts = 0
    local key = self:GetBindingKey()
    while key and attempts < 8 do
        attempts = attempts + 1
        local ok = SetBinding(key)
        if ok == false then
            return false, "failed"
        end
        changed = true
        key = self:GetBindingKey()
    end

    if key then
        return false, "failed"
    end

    if changed and type(SaveBindings) == "function" then
        SaveBindings(GetCurrentBindingSet())
    end
    return true
end

function Swap:SetBinding(key)
    if ns.ApiCompat:IsCombatLocked() then
        return false, "combat"
    end
    if type(key) ~= "string" or key == "" or type(SetBindingClick) ~= "function" then
        return false, "invalid"
    end

    local oldKeys = { ns.ApiCompat:GetBindingKey(C.BINDING_ACTION) }
    local previousAction = type(GetBindingAction) == "function" and GetBindingAction(key) or ""
    local ok = SetBindingClick(key, C.SECURE_BUTTON_NAME, "LeftButton")
    if ok == false then
        return false, "failed"
    end
    for _, oldKey in ipairs(oldKeys) do
        if oldKey ~= key and SetBinding(oldKey) == false then
            -- Restore the session bindings before reporting failure; save only on success.
            SetBinding(key, previousAction ~= "" and previousAction or nil)
            for _, restoreKey in ipairs(oldKeys) do
                SetBindingClick(restoreKey, C.SECURE_BUTTON_NAME, "LeftButton")
            end
            return false, "failed"
        end
    end
    if type(SaveBindings) == "function" then
        SaveBindings(GetCurrentBindingSet())
    end
    return true
end
