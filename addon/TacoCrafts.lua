-- TacoCrafts.lua (v1.0.0)
-- World of Warcraft: Forever addon that automatically scans learned professions,
-- recipes, reagents, and bag/bank materials into SavedVariablesPerCharacter (TacoCraftsDB).
--
-- Verified WoW Forever APIs:
--   C_TradeSkillUI.*   -> professions, recipes, schematics, links
--   C_Container.*      -> bags and bank tabs
--   C_Item.*           -> item info and async item cache warming
--   GetProfessions() / GetProfessionInfo() -> skill levels across all professions

local ADDON_NAME = "TacoCrafts"
local ADDON_VERSION = "1.0.0"

local frame = CreateFrame("Frame")
local db
local tradeSkillDebounce = nil
local bagDebounce = nil
local hookAttached = false
local minimapButton = nil

-- -----------------------------------------------------------------------------
-- Helpers
-- -----------------------------------------------------------------------------
local function ensureDB()
    if not db then
        db = TacoCraftsDB or {}
    end
    TacoCraftsDB = db
    if not db.professions then db.professions = {} end
    if not db.bagMaterials then db.bagMaterials = {} end
    if not db.bankMaterials then db.bankMaterials = {} end
    if not db.settings then db.settings = { minimapAngle = 220, hideMinimap = false } end
    return db
end

local function tableCount(t)
    if type(t) ~= "table" then return 0 end
    local n = 0
    for _ in pairs(t) do n = n + 1 end
    return n
end

local function linkName(link)
    if not link or type(link) ~= "string" then return nil end
    return strmatch(link, "%|h%[([^%]]+)%]")
end

local function linkItemID(link)
    if not link or type(link) ~= "string" then return nil end
    return tonumber(strmatch(link, "item:(%d+)"))
end

local function itemName(itemID)
    if not itemID then return nil end
    if C_Item and C_Item.GetItemInfo then
        local ok, name = pcall(C_Item.GetItemInfo, itemID)
        if ok and type(name) == "string" and name ~= "" then return name end
    end
    if GetItemInfo then
        local ok, name = pcall(GetItemInfo, itemID)
        if ok and type(name) == "string" and name ~= "" then return name end
    end
    return nil
end

local function normalizeIcon(icon)
    if not icon or type(icon) ~= "string" then return nil end
    icon = icon:gsub("\\", "/")
    local base = icon:match("([^/]+)$") or icon
    base = base:gsub("%.[^.]+$", "")
    if base == "" then return nil end
    return strlower(base)
end

local function itemIcon(itemID)
    if not itemID then return nil, nil end
    if C_Item and C_Item.GetItemIconByID then
        local ok, icon = pcall(C_Item.GetItemIconByID, itemID)
        if ok and icon then
            if type(icon) == "string" then
                local norm = normalizeIcon(icon)
                if norm then return norm, nil end
            elseif type(icon) == "number" and icon > 0 then
                return nil, icon
            end
        end
    end
    if GetItemIcon then
        local ok, icon = pcall(GetItemIcon, itemID)
        if ok and icon then
            if type(icon) == "string" then
                local norm = normalizeIcon(icon)
                if norm then return norm, nil end
            elseif type(icon) == "number" and icon > 0 then
                return nil, icon
            end
        end
    end
    return nil, nil
end

local function spellIcon(spellId)
    if not spellId then return nil, nil end
    if GetSpellTexture then
        local ok, tex = pcall(GetSpellTexture, spellId)
        if ok and tex then
            if type(tex) == "string" then
                local norm = normalizeIcon(tex)
                if norm then return norm, nil end
            elseif type(tex) == "number" and tex > 0 then
                return nil, tex
            end
        end
    end
    if C_Spell and C_Spell.GetSpellTexture then
        local ok, tex = pcall(C_Spell.GetSpellTexture, spellId)
        if ok and tex then
            if type(tex) == "string" then
                local norm = normalizeIcon(tex)
                if norm then return norm, nil end
            elseif type(tex) == "number" and tex > 0 then
                return nil, tex
            end
        end
    end
    return nil, nil
end

local function printMsg(msg)
    DEFAULT_CHAT_FRAME:AddMessage("|cffc2abf0[TacoCrafts]|r " .. tostring(msg))
end

-- Bag constants (Forever / Retail container layout with Classic fallbacks)
local InventoryConstants = Constants and Constants.InventoryConstants
local NUM_BAG_SLOTS    = NUM_BAG_SLOTS or 4
local NUM_REAGENT_BAGS = (InventoryConstants and InventoryConstants.NumReagentBagSlots) or 0
local NUM_BANK_BAGS    = (InventoryConstants and InventoryConstants.NumCharacterBankSlots) or NUM_BANKBAGSLOTS or 7
local MAX_BANK_SLOTS   = MAX_BANK_SLOTS_PER_TAB or 98
local BACKPACK         = BACKPACK_CONTAINER or 0

-- -----------------------------------------------------------------------------
-- Skill levels across all learned professions
-- -----------------------------------------------------------------------------
local function scanProfessionSkills()
    ensureDB()
    db.professionSkill = {}
    if not GetProfessions or not GetProfessionInfo then return end

    local profIDs = { GetProfessions() }
    for idx, profID in ipairs(profIDs) do
        if profID then
            local ok, pname, _, level, maxLevel, _, _, skillLine = pcall(GetProfessionInfo, profID)
            if ok and pname and level then
                db.professionSkill[pname] = {
                    level = level,
                    maxLevel = maxLevel,
                    skillLine = skillLine,
                    isSecondary = (idx >= 3),
                }
            end
        end
    end
end

-- -----------------------------------------------------------------------------
-- Recipe scanning (runs automatically when a profession window is open)
-- -----------------------------------------------------------------------------
local function scanProfession(silent)
    ensureDB()
    db.lastScan = { reason = nil, at = time(), n = nil, profession = nil }

    local function bail(reason)
        db.lastScan.reason = reason
        return false
    end

    if not C_TradeSkillUI then return bail("no C_TradeSkillUI") end

    local ok, base = pcall(C_TradeSkillUI.GetBaseProfessionInfo)
    if not ok then return bail("GetBaseProfessionInfo error: " .. tostring(base)) end
    if not base or not base.profession then return bail("profession window not open") end

    if C_TradeSkillUI.IsTradeSkillReady and not C_TradeSkillUI.IsTradeSkillReady() then
        return bail("profession not ready")
    end

    -- Save current filter states? Clear unlearned filter so we capture all learned recipes.
    if C_TradeSkillUI.SetShowLearned then pcall(C_TradeSkillUI.SetShowLearned, true) end
    if C_TradeSkillUI.SetShowUnlearned then pcall(C_TradeSkillUI.SetShowUnlearned, false) end
    if C_TradeSkillUI.SetOnlyShowMakeableRecipes then pcall(C_TradeSkillUI.SetOnlyShowMakeableRecipes, false) end

    local okRecipes, recipeIDs = pcall(function()
        local ctx = {}
        C_TradeSkillUI.GetFilteredRecipeIDs(ctx)
        return ctx
    end)
    if not okRecipes then return bail("GetFilteredRecipeIDs error: " .. tostring(recipeIDs)) end
    if not recipeIDs or #recipeIDs == 0 then return bail("recipe list empty") end

    scanProfessionSkills()

    local profName = base.professionName or base.parentProfessionName or "Unknown"
    local skillEntry = db.professionSkill and db.professionSkill[profName]
    local profession = {
        name = profName,
        skillId = base.profession,
        level = (skillEntry and skillEntry.level) or base.skillLevel,
        maxLevel = (skillEntry and skillEntry.maxLevel) or base.maxSkillLevel,
        isSecondary = (skillEntry and skillEntry.isSecondary) or false,
        scannedAt = time(),
        recipes = {},
    }

    local categoryCache = {}
    local function getCategoryName(catID)
        if not catID then return nil end
        if categoryCache[catID] ~= nil then return categoryCache[catID] or nil end
        if C_TradeSkillUI.GetCategoryInfo then
            local okCat, catInfo = pcall(C_TradeSkillUI.GetCategoryInfo, catID)
            if okCat and catInfo and catInfo.name then
                categoryCache[catID] = catInfo.name
                return catInfo.name
            end
        end
        categoryCache[catID] = false
        return nil
    end

    for _, spellIdRaw in ipairs(recipeIDs) do
        local spellId = tonumber(spellIdRaw)
        if spellId then
            local recipe = {
                spellId = spellId,
                name = nil,
                itemId = nil,
                icon = nil,
                category = nil,
                reagents = {},
            }

            -- Recipe metadata (category / name fallback)
            if C_TradeSkillUI.GetRecipeInfo then
                local okInfo, rInfo = pcall(C_TradeSkillUI.GetRecipeInfo, spellId)
                if okInfo and rInfo then
                    if rInfo.categoryID then
                        recipe.category = getCategoryName(rInfo.categoryID)
                    end
                    if rInfo.name and rInfo.name ~= "" then
                        recipe.name = rInfo.name
                    end
                end
            end

            -- Crafted item link (preferred display name + itemId)
            local okLink, itemLink = pcall(C_TradeSkillUI.GetRecipeItemLink, spellId)
            if okLink and itemLink then
                local ln = linkName(itemLink)
                if ln then recipe.name = ln end
                recipe.itemId = linkItemID(itemLink)
            end

            if not recipe.name and C_TradeSkillUI.GetRecipeLink then
                local okRl, recipeLink = pcall(C_TradeSkillUI.GetRecipeLink, spellId)
                if okRl and recipeLink then
                    recipe.name = linkName(recipeLink)
                end
            end

            -- Icon: spell texture first, then crafted item icon, then rInfo.icon
            local iconStr, iconFid = spellIcon(spellId)
            if not iconStr and recipe.itemId then
                local iStr, iFid = itemIcon(recipe.itemId)
                iconStr = iStr or iconStr
                iconFid = iFid or iconFid
            end
            recipe.icon = iconStr
            if iconFid then
                recipe.iconFileId = iconFid
            end

            -- Required basic reagents from schematic
            local okSch, sch = pcall(C_TradeSkillUI.GetRecipeSchematic, spellId, false, nil)
            if okSch and sch and sch.reagentSlotSchematics then
                if not recipe.itemId and sch.outputItemID then
                    recipe.itemId = sch.outputItemID
                    if not recipe.icon then
                        recipe.icon = itemIcon(recipe.itemId)
                    end
                end
                for _, slot in ipairs(sch.reagentSlotSchematics) do
                    local isBasic = slot.reagentType and Enum and Enum.CraftingReagentType
                        and slot.reagentType == Enum.CraftingReagentType.Basic
                    local isReqSlot = slot.dataSlotType and Enum and Enum.TradeskillSlotDataType and (
                        slot.dataSlotType == Enum.TradeskillSlotDataType.Reagent
                        or slot.dataSlotType == Enum.TradeskillSlotDataType.ModifiedReagent
                    )
                    if isBasic and isReqSlot and slot.reagents and slot.reagents[1] and slot.reagents[1].itemID then
                        local rItem = slot.reagents[1]
                        local itemID = rItem.itemID
                        local rName = itemName(itemID)
                        if not rName and rItem.itemLink then
                            rName = linkName(rItem.itemLink)
                        end
                        tinsert(recipe.reagents, {
                            itemId = itemID,
                            name = rName,
                            icon = itemIcon(itemID),
                            count = slot.quantityRequired or 1,
                        })
                    end
                end
            end

            tinsert(profession.recipes, recipe)
        end
    end

    -- Store per-profession so multiple professions coexist cleanly!
    db.professions[profName] = profession
    -- Keep legacy single field updated for backward compatibility
    db.profession = profession
    db.lastScan.n = #profession.recipes
    db.lastScan.profession = profName
    db.lastScan.reason = nil

    if not silent then
        printMsg(string.format("Scanned %s (%d recipes).", profName, #profession.recipes))
    end
    return true
end

-- -----------------------------------------------------------------------------
-- Material scanning (bags + remembered bank stock)
-- -----------------------------------------------------------------------------
local function scanBagRange(firstBag, lastBag, maxSlotsPerBag)
    local found = {}
    local function matName(bag, slot, itemID)
        if C_Container and C_Container.GetContainerItemLink then
            local link = C_Container.GetContainerItemLink(bag, slot)
            local name = linkName(link)
            if name then return name end
        end
        return itemName(itemID)
    end

    for bag = firstBag, lastBag do
        local numSlots = C_Container and C_Container.GetContainerNumSlots(bag) or 0
        if maxSlotsPerBag and numSlots > maxSlotsPerBag then
            numSlots = maxSlotsPerBag
        end
        for slot = 1, numSlots do
            local itemID = C_Container.GetContainerItemID(bag, slot)
            if itemID then
                local info = C_Container.GetContainerItemInfo(bag, slot)
                local count = (info and info.stackCount) or 1
                if count <= 0 then count = 1 end
                local entry = found[itemID]
                if entry then
                    entry.count = entry.count + count
                else
                    found[itemID] = {
                        itemId = itemID,
                        name = matName(bag, slot, itemID),
                        icon = itemIcon(itemID),
                        count = count,
                    }
                end
            end
        end
    end
    return found
end

local function mergeMaterials()
    ensureDB()
    local merged = {}

    local function addSource(src, fieldName)
        if not src then return end
        for itemID, m in pairs(src) do
            local entry = merged[itemID]
            if entry then
                entry.count = entry.count + (m.count or 0)
                entry[fieldName] = (entry[fieldName] or 0) + (m.count or 0)
                if not entry.name and m.name then entry.name = m.name end
                if not entry.icon and m.icon then entry.icon = m.icon end
            else
                merged[itemID] = {
                    itemId = itemID,
                    name = m.name,
                    icon = m.icon,
                    count = m.count or 0,
                    bagCount = (fieldName == "bagCount") and (m.count or 0) or 0,
                    bankCount = (fieldName == "bankCount") and (m.count or 0) or 0,
                }
            end
        end
    end

    addSource(db.bagMaterials, "bagCount")
    addSource(db.bankMaterials, "bankCount")
    db.materials = merged
end

local function scanMaterials(includeBankIfOpen)
    ensureDB()
    if not C_Container then return false end

    local numBags = BACKPACK + NUM_BAG_SLOTS + NUM_REAGENT_BAGS
    db.bagMaterials = scanBagRange(BACKPACK, numBags, nil)
    db.bagsUpdated = time()

    local bankOpen = includeBankIfOpen and BankFrame and BankFrame:IsShown() or false
    if bankOpen then
        local firstBankBag = numBags + 1
        db.bankMaterials = scanBagRange(firstBankBag, firstBankBag + NUM_BANK_BAGS - 1, MAX_BANK_SLOTS)
        db.bankUpdated = time()
    end

    mergeMaterials()
    return true
end

-- -----------------------------------------------------------------------------
-- Metadata & JSON-friendly sorted materials list
-- -----------------------------------------------------------------------------
local function buildMeta()
    ensureDB()
    local realm = GetRealmName and GetRealmName() or ""
    if (not realm or realm == "") and GetNormalizedRealmName then
        realm = GetNormalizedRealmName() or ""
    end

    db.meta = {
        addonVersion = ADDON_VERSION,
        updated = time(),
        bagsUpdated = db.bagsUpdated,
        bankUpdated = db.bankUpdated,
        character = UnitName("player"),
        realm = realm,
        faction = UnitFactionGroup and UnitFactionGroup("player") or nil,
        classKey = UnitClass and select(2, UnitClass("player")) or nil,
    }

    db.materialsList = {}
    if db.materials then
        for itemID, m in pairs(db.materials) do
            tinsert(db.materialsList, {
                itemId = itemID,
                name = m.name,
                icon = m.icon,
                count = m.count,
                bagCount = m.bagCount or 0,
                bankCount = m.bankCount or 0,
            })
        end
        sort(db.materialsList, function(a, b)
            if a.name ~= b.name then return (a.name or "") < (b.name or "") end
            return a.itemId < b.itemId
        end)
    end
end

-- -----------------------------------------------------------------------------
-- Async missing-name recovery (warms cold item cache after /reload)
-- -----------------------------------------------------------------------------
local function iterAllItemEntries(fn)
    if db.professions then
        for _, prof in pairs(db.professions) do
            if prof.recipes then
                for _, r in ipairs(prof.recipes) do
                    if r.reagents then
                        for _, g in ipairs(r.reagents) do fn(g) end
                    end
                end
            end
        end
    end
    if db.bagMaterials then for _, m in pairs(db.bagMaterials) do fn(m) end end
    if db.bankMaterials then for _, m in pairs(db.bankMaterials) do fn(m) end end
    if db.materials then for _, m in pairs(db.materials) do fn(m) end end
end

local function resolveMissingNames()
    ensureDB()
    local fixed = false
    iterAllItemEntries(function(entry)
        if entry and not entry.name and entry.itemId then
            local name = itemName(entry.itemId)
            if name then
                entry.name = name
                fixed = true
            end
        end
    end)
    if fixed then
        pcall(buildMeta)
    end
    return fixed
end

local function requestMissingNames()
    ensureDB()
    if not (C_Item and C_Item.RequestLoadItemDataByID) then return end
    local requested = {}
    iterAllItemEntries(function(entry)
        if entry and not entry.name and entry.itemId and not requested[entry.itemId] then
            requested[entry.itemId] = true
            pcall(C_Item.RequestLoadItemDataByID, entry.itemId)
        end
    end)
end

local function scheduleNameRecovery()
    requestMissingNames()
    C_Timer.After(2, function() pcall(resolveMissingNames) end)
    C_Timer.After(6, function() pcall(resolveMissingNames) end)
end

-- -----------------------------------------------------------------------------
-- Minimap button (draggable, zero external dependencies)
-- -----------------------------------------------------------------------------
local function updateMinimapPosition()
    if not minimapButton then return end
    local angle = math.rad((db and db.settings and db.settings.minimapAngle) or 220)
    local radius = 80
    local x = math.cos(angle) * radius
    local y = math.sin(angle) * radius
    minimapButton:ClearAllPoints()
    minimapButton:SetPoint("CENTER", Minimap, "CENTER", x, y)
end

local function createMinimapButton()
    if minimapButton or not Minimap then return end
    ensureDB()

    local btn = CreateFrame("Button", "TacoCraftsMinimapButton", Minimap)
    btn:SetSize(31, 31)
    btn:SetFrameStrata("MEDIUM")
    btn:SetFrameLevel(8)
    btn:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")

    local overlay = btn:CreateTexture(nil, "OVERLAY")
    overlay:SetSize(53, 53)
    overlay:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
    overlay:SetPoint("TOPLEFT")

    local bg = btn:CreateTexture(nil, "BACKGROUND")
    bg:SetSize(20, 20)
    bg:SetTexture("Interface\\Minimap\\UI-Minimap-Background")
    bg:SetPoint("CENTER")

    local icon = btn:CreateTexture(nil, "ARTWORK")
    icon:SetSize(18, 18)
    icon:SetTexture("Interface\\ICONS\\INV_Potion_17")
    icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    icon:SetPoint("CENTER")

    btn:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    btn:RegisterForDrag("LeftButton")

    btn:SetScript("OnDragStart", function(self)
        self:LockHighlight()
        self:SetScript("OnUpdate", function()
            local mx, my = Minimap:GetCenter()
            local cx, cy = GetCursorPosition()
            local scale = Minimap:GetEffectiveScale()
            cx, cy = cx / scale, cy / scale
            local angle = math.deg(math.atan2(cy - my, cx - mx))
            db.settings.minimapAngle = angle
            updateMinimapPosition()
        end)
    end)

    btn:SetScript("OnDragStop", function(self)
        self:UnlockHighlight()
        self:SetScript("OnUpdate", nil)
    end)

    btn:SetScript("OnClick", function(_, button)
        if button == "LeftButton" then
            local profOk = scanProfession(true)
            scanMaterials(true)
            scanProfessionSkills()
            buildMeta()
            scheduleNameRecovery()
            if profOk and db.lastScan and db.lastScan.profession then
                printMsg(string.format("Synced %s (%d recipes) + %d materials. /reload or log out to save to disk.",
                    db.lastScan.profession, db.lastScan.n or 0, tableCount(db.materials)))
            else
                printMsg(string.format("Synced %d materials (open a profession window to scan recipes). /reload or log out to save.",
                    tableCount(db.materials)))
            end
        else
            TacoCraftsDebug()
        end
    end)

    btn:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_LEFT")
        GameTooltip:AddLine("TacoCrafts v" .. ADDON_VERSION, 0.76, 0.67, 0.94)
        local profCount = 0
        if db.professions then
            for pname, p in pairs(db.professions) do
                profCount = profCount + 1
                local count = p.recipes and #p.recipes or 0
                local skillStr = (p.level and p.maxLevel) and string.format(" (%d/%d)", p.level, p.maxLevel) or ""
                GameTooltip:AddDoubleLine(pname .. skillStr, count .. " recipes", 1, 1, 1, 0.5, 0.85, 0.55)
            end
        end
        if profCount == 0 then
            GameTooltip:AddLine("Open any profession window to auto-scan.", 0.8, 0.8, 0.8)
        end
        GameTooltip:AddDoubleLine("Bags + Bank items", tostring(tableCount(db.materials)), 0.85, 0.85, 0.9, 1, 1, 1)
        if db.bankUpdated then
            GameTooltip:AddLine("Bank cached (re-open bank to refresh)", 0.6, 0.8, 0.6)
        else
            GameTooltip:AddLine("Open your bank once to include bank mats", 0.9, 0.75, 0.4)
        end
        GameTooltip:AddLine(" ")
        GameTooltip:AddLine("Left-Click: Scan now  |  Right-Click: Debug info", 0.7, 0.7, 0.7)
        GameTooltip:AddLine("Drag: Move button", 0.6, 0.6, 0.6)
        GameTooltip:Show()
    end)

    btn:SetScript("OnLeave", function()
        GameTooltip:Hide()
    end)

    minimapButton = btn
    updateMinimapPosition()
    if db.settings.hideMinimap then
        btn:Hide()
    end
end

-- -----------------------------------------------------------------------------
-- Debug & Slash commands
-- -----------------------------------------------------------------------------
function TacoCraftsDebug()
    ensureDB()
    pcall(buildMeta)
    local out = {}
    tinsert(out, string.format("TacoCrafts v%s | %s (%s) realm=%s",
        ADDON_VERSION,
        (db.meta and db.meta.character) or "?",
        (db.meta and db.meta.classKey) or "?",
        (db.meta and db.meta.realm ~= "" and db.meta.realm) or "auto"))

    local pCount = 0
    if db.professions then
        for pname, p in pairs(db.professions) do
            pCount = pCount + 1
            tinsert(out, string.format("  %s: %s/%s | %d recipes",
                pname, tostring(p.level or "?"), tostring(p.maxLevel or "?"), p.recipes and #p.recipes or 0))
        end
    end
    if pCount == 0 then
        tinsert(out, "  No professions scanned yet (open a profession window).")
    end

    tinsert(out, string.format("  Materials: %d total (%d bag, %d bank)",
        tableCount(db.materials), tableCount(db.bagMaterials), tableCount(db.bankMaterials)))

    if db.lastScan then
        if db.lastScan.reason then
            tinsert(out, "  Last scan note: " .. db.lastScan.reason)
        elseif db.lastScan.n then
            tinsert(out, string.format("  Last scan OK: %s (%d recipes)", tostring(db.lastScan.profession or "?"), db.lastScan.n))
        end
    end

    for _, line in ipairs(out) do
        printMsg(line)
    end
    return true
end

SLASH_TACOCRAFTS1 = "/tacocrafts"
SLASH_TACOCRAFTS2 = "/tc"
SlashCmdList["TACOCRAFTS"] = function(msg)
    ensureDB()
    local key = strlower(strtrim(msg or ""))
    if key == "debug" or key == "status" then
        TacoCraftsDebug()
    elseif key == "scan" then
        local profOk = scanProfession(false)
        scanMaterials(true)
        scanProfessionSkills()
        buildMeta()
        scheduleNameRecovery()
        if not profOk and db.lastScan and db.lastScan.reason then
            printMsg("Materials scanned. Profession note: " .. db.lastScan.reason)
        end
    elseif key == "minimap" then
        db.settings.hideMinimap = not db.settings.hideMinimap
        if minimapButton then
            if db.settings.hideMinimap then minimapButton:Hide() else minimapButton:Show() end
        end
        printMsg("Minimap button " .. (db.settings.hideMinimap and "hidden." or "shown."))
    elseif key == "reset" then
        TacoCraftsDB = {}
        db = nil
        ensureDB()
        buildMeta()
        printMsg("Cleared saved data for this character.")
    else
        printMsg("Commands: /tc scan | /tc debug | /tc minimap | /tc reset")
    end
end

-- -----------------------------------------------------------------------------
-- ProfessionsFrame hook & Events
-- -----------------------------------------------------------------------------
local function triggerProfessionScan()
    if tradeSkillDebounce then
        tradeSkillDebounce:Cancel()
        tradeSkillDebounce = nil
    end
    tradeSkillDebounce = C_Timer.NewTimer(0.4, function()
        tradeSkillDebounce = nil
        local ok = pcall(scanProfession, false)
        pcall(scanMaterials, true)
        pcall(buildMeta)
        if ok then
            pcall(scheduleNameRecovery)
        end
    end)
end

local function ensureProfessionsHook()
    if hookAttached then return end
    if C_AddOns and not C_AddOns.IsAddOnLoaded("Blizzard_Professions") then
        pcall(C_AddOns.LoadAddOn, "Blizzard_Professions")
    end
    if ProfessionsFrame then
        hookAttached = true
        ProfessionsFrame:HookScript("OnShow", triggerProfessionScan)
    end
end

frame:RegisterEvent("ADDON_LOADED")
frame:RegisterEvent("PLAYER_ENTERING_WORLD")
frame:RegisterEvent("TRADE_SKILL_LIST_UPDATE")
frame:RegisterEvent("TRADE_SKILL_UPDATE")
frame:RegisterEvent("TRADE_SKILL_SHOW")
frame:RegisterEvent("BAG_UPDATE_DELAYED")
frame:RegisterEvent("BANKFRAME_OPENED")
frame:RegisterEvent("PLAYER_LOGOUT")
frame:RegisterEvent("ITEM_INFO_RECEIVED")

frame:SetScript("OnEvent", function(_, event, arg1)
    if event == "ADDON_LOADED" and arg1 == ADDON_NAME then
        ensureDB()
        -- Migrate legacy v0.3 single db.profession into db.professions
        if db.profession and db.profession.name and not db.professions[db.profession.name] then
            db.professions[db.profession.name] = db.profession
        end
        pcall(buildMeta)
        pcall(createMinimapButton)
        pcall(ensureProfessionsHook)
        return
    end

    if event == "PLAYER_ENTERING_WORLD" then
        ensureDB()
        pcall(createMinimapButton)
        pcall(ensureProfessionsHook)
        C_Timer.After(2, function()
            pcall(scanProfessionSkills)
            pcall(scanMaterials, false)
            pcall(buildMeta)
        end)
    elseif event == "ITEM_INFO_RECEIVED" then
        pcall(resolveMissingNames)
    elseif event == "TRADE_SKILL_SHOW" or event == "TRADE_SKILL_UPDATE" or event == "TRADE_SKILL_LIST_UPDATE" then
        pcall(ensureProfessionsHook)
        triggerProfessionScan()
    elseif event == "BAG_UPDATE_DELAYED" then
        if bagDebounce then
            bagDebounce:Cancel()
            bagDebounce = nil
        end
        bagDebounce = C_Timer.NewTimer(1.0, function()
            bagDebounce = nil
            pcall(scanMaterials, true)
            pcall(buildMeta)
        end)
    elseif event == "BANKFRAME_OPENED" then
        C_Timer.After(0.4, function()
            pcall(scanMaterials, true)
            pcall(buildMeta)
            printMsg("Bank inventory updated (" .. tableCount(db.bankMaterials) .. " distinct bank items).")
        end)
    elseif event == "PLAYER_LOGOUT" then
        pcall(scanProfessionSkills)
        pcall(scanMaterials, true)
        pcall(buildMeta)
    end
end)
