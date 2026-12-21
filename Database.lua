local addonName, ns = ...

local Database = {}
ns.Database = Database

local VALID_POINTS = {
    TOP = true,
    BOTTOM = true,
    LEFT = true,
    RIGHT = true,
    CENTER = true,
    TOPLEFT = true,
    TOPRIGHT = true,
    BOTTOMLEFT = true,
    BOTTOMRIGHT = true,
}

local function copyItem(item)
    if type(item) ~= "table" then
        return nil
    end

    local itemID = tonumber(item.itemID)
    local equipLoc = type(item.equipLoc) == "string" and item.equipLoc or nil
    if not itemID or itemID <= 0 or not equipLoc then
        return nil
    end

    return {
        itemID = math.floor(itemID),
        itemLink = type(item.itemLink) == "string" and item.itemLink or ("item:" .. math.floor(itemID)),
        name = type(item.name) == "string" and item.name or ("Item " .. math.floor(itemID)),
        icon = item.icon,
        equipLoc = equipLoc,
    }
end

local function sanitizeName(name)
    if type(name) ~= "string" then
        return nil
    end

    name = name:match("^%s*(.-)%s*$")
    if name == "" or #name > 48 then
        return nil
    end
    return name
end

local function sanitizeSet(set)
    set = type(set) == "table" and set or {}
    local main = copyItem(set.main)
    local off = copyItem(set.off)

    if main and not ns.ApiCompat:IsMainHandType(main.equipLoc) then
        main = nil
    end
    if off and not ns.ApiCompat:IsOffHandType(off.equipLoc) then
        off = nil
    end
    if main and ns.ApiCompat:IsTwoHanded(main) then
        off = nil
    end

    return {
        name = sanitizeName(set.name),
        main = main,
        off = off,
    }
end

local function sanitizeArsenals(sets)
    sets = type(sets) == "table" and sets or {}
    return { A = sanitizeSet(sets.A), B = sanitizeSet(sets.B) }
end

function Database:Initialize(saved)
    saved = type(saved) == "table" and saved or {}
    local frame = type(saved.frame) == "table" and saved.frame or {}
    local showSwapNotifications = saved.showSwapNotifications
    if type(showSwapNotifications) ~= "boolean" then
        showSwapNotifications = ns.Defaults.showSwapNotifications
    end

    self.data = {
        schemaVersion = ns.Constants.SCHEMA_VERSION,
        showSwapNotifications = showSwapNotifications,
        frame = {
            point = VALID_POINTS[frame.point] and frame.point or ns.Defaults.frame.point,
            relativePoint = VALID_POINTS[frame.relativePoint] and frame.relativePoint or ns.Defaults.frame.relativePoint,
            x = math.max(-5000, math.min(5000, tonumber(frame.x) or ns.Defaults.frame.x)),
            y = math.max(-5000, math.min(5000, tonumber(frame.y) or ns.Defaults.frame.y)),
        },
        sets = sanitizeArsenals(saved.sets),
        secondarySets = type(saved.secondarySets) == "table" and sanitizeArsenals(saved.secondarySets) or nil,
    }
    self.talentGroup = nil

    SimpleArsenalSwapDB = self.data
    return self.data
end

function Database:SetTalentGroup(group)
    if group == 2 and not self.data.secondarySets then
        self.data.secondarySets = sanitizeArsenals(self.data.sets)
    end
    self.talentGroup = group
end

function Database:AreSwapNotificationsEnabled()
    return self.data.showSwapNotifications
end

function Database:SetSwapNotificationsEnabled(enabled)
    self.data.showSwapNotifications = enabled and true or false
end

function Database:GetSet(setKey)
    if self.data then
        local sets = self.talentGroup == 2 and self.data.secondarySets or self.data.sets
        return sets[setKey]
    end
end

function Database:GetSetName(setKey)
    local set = self:GetSet(setKey)
    if set and set.name then
        return set.name
    end
    return setKey == "B" and ns.L.ARSENAL_B or ns.L.ARSENAL_A
end

function Database:SetSetName(setKey, name)
    local set = self:GetSet(setKey)
    if not set then
        return false
    end

    if type(name) == "string" and name:match("^%s*(.-)%s*$") == "" then
        set.name = nil
        return true
    end

    local sanitized = sanitizeName(name)
    if not sanitized then
        return false
    end
    set.name = sanitized
    return true
end

function Database:SetItem(setKey, slotKey, item)
    local set = self:GetSet(setKey)
    if not set or (slotKey ~= "main" and slotKey ~= "off") then
        return false
    end

    local copied = copyItem(item)
    if slotKey == "main" then
        if copied and not ns.ApiCompat:IsMainHandType(copied.equipLoc) then
            return false
        end
        set.main = copied
        if copied and ns.ApiCompat:IsTwoHanded(copied) then
            set.off = nil
        end
    else
        if copied and not ns.ApiCompat:IsOffHandType(copied.equipLoc) then
            return false
        end
        if set.main and ns.ApiCompat:IsTwoHanded(set.main) then
            return false
        end
        set.off = copied
    end

    return true
end

function Database:ClearItem(setKey, slotKey)
    return self:SetItem(setKey, slotKey, nil)
end

function Database:IsReady()
    local setA = self:GetSet("A")
    local setB = self:GetSet("B")
    return setA and setA.main and setB and setB.main and true or false
end

function Database:SaveFramePosition(frame)
    if not self.data or not frame or type(frame.GetPoint) ~= "function" then
        return
    end

    local point, _, relativePoint, x, y = frame:GetPoint(1)
    self.data.frame.point = VALID_POINTS[point] and point or "CENTER"
    self.data.frame.relativePoint = VALID_POINTS[relativePoint] and relativePoint or self.data.frame.point
    self.data.frame.x = tonumber(x) or 0
    self.data.frame.y = tonumber(y) or 0
end
