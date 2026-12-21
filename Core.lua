local addonName, ns = ...

local Core = {}
ns.Core = Core

function Core:Print(message)
    if DEFAULT_CHAT_FRAME and type(DEFAULT_CHAT_FRAME.AddMessage) == "function" then
        DEFAULT_CHAT_FRAME:AddMessage("|cffd8b240Simple Arsenal Swap:|r " .. tostring(message))
    elseif type(print) == "function" then
        print("Simple Arsenal Swap: " .. tostring(message))
    end
end

function Core:Initialize()
    ns.Database:Initialize(SimpleArsenalSwapDB)
    _G["BINDING_NAME_" .. ns.Constants.BINDING_ACTION] = ns.L.ADDON_NAME
    ns.Swap:CreateSecureButton()
    ns.SlashCommands:Register()
end

function Core:RefreshTalentGroup()
    if ns.ApiCompat:IsCombatLocked() then
        return false
    end

    local group = ns.ApiCompat:GetActiveTalentGroup()
    if not group or group == ns.Database.talentGroup then
        return false
    end

    ns.Options:FinishSetNameEditing()
    ns.Swap:ClearSwapAttempt()
    ns.Database:SetTalentGroup(group)
    ns.Swap:RefreshSecureButton()
    if ns.Options.frame and ns.Options.frame:IsShown() then
        ns.Options:Refresh()
    end
    return true
end

function Core:OnEvent(event, ...)
    if event == "ADDON_LOADED" then
        local loadedAddon = ...
        if loadedAddon ~= addonName then
            return
        end
        self:Initialize()
        self.frame:UnregisterEvent("ADDON_LOADED")
    elseif event == "PLAYER_LOGIN" then
        if not self:RefreshTalentGroup() then
            ns.Swap:RefreshSecureButton()
        end
        self:Print(ns.L.READY_LOGIN)
    elseif event == "PLAYER_ENTERING_WORLD" or event == "ACTIVE_TALENT_GROUP_CHANGED" then
        self:RefreshTalentGroup()
    elseif event == "PLAYER_REGEN_DISABLED" then
        ns.Options:CancelBindingCaptureForCombat()
    elseif event == "PLAYER_REGEN_ENABLED" then
        if self:RefreshTalentGroup() then
            return
        end
        ns.Swap:OnCombatEnded()
        if ns.Options.frame and ns.Options.frame:IsShown() then
            ns.Options:Refresh()
        end
    elseif event == "PLAYER_EQUIPMENT_CHANGED" then
        ns.Swap:OnEquipmentChanged()
        ns.Swap:RefreshSecureButton()
        if ns.Options.frame and ns.Options.frame:IsShown() then
            ns.Options:Refresh()
        end
    elseif event == "BAG_UPDATE_DELAYED" or event == "GET_ITEM_INFO_RECEIVED" then
        ns.Swap:RefreshSecureButton()
        if ns.Options.frame and ns.Options.frame:IsShown() then
            ns.Options:Refresh()
        end
    elseif event == "UPDATE_BINDINGS" then
        if ns.Options.frame and ns.Options.frame:IsShown() then
            ns.Options:Refresh()
        end
    end
end

Core.frame = CreateFrame("Frame")
Core.frame:RegisterEvent("ADDON_LOADED")
Core.frame:RegisterEvent("PLAYER_LOGIN")
Core.frame:RegisterEvent("PLAYER_ENTERING_WORLD")
if not C_EventUtils or not C_EventUtils.IsEventValid or C_EventUtils.IsEventValid("ACTIVE_TALENT_GROUP_CHANGED") then
    Core.frame:RegisterEvent("ACTIVE_TALENT_GROUP_CHANGED")
end
Core.frame:RegisterEvent("PLAYER_REGEN_DISABLED")
Core.frame:RegisterEvent("PLAYER_REGEN_ENABLED")
Core.frame:RegisterEvent("PLAYER_EQUIPMENT_CHANGED")
Core.frame:RegisterEvent("BAG_UPDATE_DELAYED")
Core.frame:RegisterEvent("GET_ITEM_INFO_RECEIVED")
Core.frame:RegisterEvent("UPDATE_BINDINGS")
Core.frame:SetScript("OnEvent", function(_, event, ...)
    Core:OnEvent(event, ...)
end)
