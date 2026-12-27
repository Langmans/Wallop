local _, ns = ...

-- An example nameplate, to see where the text over a nameplate starts and to drag that where you want it. With ElvUI's
-- nameplates it is the test nameplate ElvUI itself has, with buffs and debuffs as set there; else one is drawn here,
-- laid out as the game does. Unlike a real nameplate it can be measured.

---@type Addon
local Addon = ns
local L = Addon.L

-- How far from the middle of a nameplate the text can start: to a side, under it and above it.
Addon.OVER_SIDE, Addon.OVER_LOW, Addon.OVER_HIGH = 200, 100, 300

local AWAY = -450 -- from the middle of the screen: beside the options
local HANDLE_WIDTH, HANDLE_HEIGHT = 150, 16
local WHITE = "Interface\\Buttons\\WHITE8X8"

-- Whose nameplate it is, by area: ElvUI's name for the kind, and the colour of the one drawn here.
---@type table<string, AddonExampleKind>
local KINDS = {
    dealt = { elv = "ENEMY_NPC", name = L.EXAMPLE_ENEMY, r = 0.8, g = 0.2, b = 0.15 },
    heals = { elv = "FRIENDLY_PLAYER", name = L.EXAMPLE_FRIEND, r = 0.2, g = 0.75, b = 0.2 },
}

local AURAS = {
    "Interface\\Icons\\Ability_Gouge",
    "Interface\\Icons\\Spell_Shadow_ShadowWordPain",
    "Interface\\Icons\\Spell_Fire_Immolation",
    "Interface\\Icons\\Spell_Nature_FaerieFire",
}

---@type AddonExamplePlate?
local drawn
---@type Button
local handle
---@type Frame
local plate -- the last one
---@type string?
local showing -- the area it is there for now
---@type AddonSpot?
local elvSpot -- where ElvUI had its own, while it is here

---ElvUI's nameplates, when they are on.
---@return AddonElvNamePlates?
local function ElvPlates()
    ---@type AddonElvNamePlates?
    local plates = ElvUI and ElvUI[1].NamePlates
    return plates and plates.Initialized and plates or nil
end

---@param frame Frame
local function CanDrag(frame)
    frame:SetMovable(true)
    frame:SetClampedToScreen(true)
    frame:EnableMouse(true)
    frame:RegisterForDrag("LeftButton")
    frame:SetScript("OnDragStart", frame.StartMoving)
    frame:SetScript("OnDragStop", frame.StopMovingOrSizing)
end

---@return AddonExamplePlate
local function NewPlate()
    local frame = CreateFrame("Frame", Addon.Global("Example"), UIParent) --[[@as AddonExamplePlate]]
    frame:SetPoint("CENTER", UIParent, "CENTER", AWAY, 0)
    CanDrag(frame)
    frame.bar = frame:CreateTexture(nil, "ARTWORK")
    frame.bar:SetTexture(WHITE)
    local back = frame:CreateTexture(nil, "BACKGROUND")
    back:SetColorTexture(0, 0, 0, 0.8)
    back:SetPoint("TOPLEFT", frame.bar, "TOPLEFT", -1, 1)
    back:SetPoint("BOTTOMRIGHT", frame.bar, "BOTTOMRIGHT", 1, -1)
    frame.name = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    frame.auras = {}
    for index, icon in ipairs(AURAS) do
        local aura = frame:CreateTexture(nil, "ARTWORK")
        aura:SetTexture(icon)
        aura:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        frame.auras[index] = aura
    end
    return frame
end

---Lays the nameplate drawn here out as the game does its own now: from the bottom the cast bar, the health bar, the
---name in or over that, and the debuffs.
---@param frame AddonExamplePlate
---@param kind AddonExampleKind
local function LayOut(frame, kind)
    local set = NamePlateSetupOptions
    frame:SetSize(C_NamePlate.GetNamePlateSize())
    ---@type number
    local under = set.castBarHeight + set.castBarToHealthBarSpacing
    if not set.spellNameInsideCastBar then under = under + set.castBarFontHeight end
    frame.bar:ClearAllPoints()
    frame.bar:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", set.insetWidth, under)
    frame.bar:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -set.insetWidth, under)
    frame.bar:SetHeight(set.healthBarHeight)
    frame.bar:SetVertexColor(kind.r, kind.g, kind.b)
    local inside = set.unitNameAnchorStyle == NamePlateConstants.NAME_ANCHOR_STYLES.InsideHealthBar
    frame.name:ClearAllPoints()
    frame.name:SetPoint(inside and "CENTER" or "BOTTOM", frame.bar, inside and "CENTER" or "TOP", 0, inside and 0 or 2)
    frame.name:SetText(kind.name)
    local size = 25 * set.verticalScale
    for index, aura in ipairs(frame.auras) do
        aura:ClearAllPoints()
        aura:SetSize(size, size)
        aura:SetPoint("BOTTOM", inside and frame.bar or frame.name, "TOP", (index - #AURAS / 2 - 0.5) * (size + 2), 2)
    end
end

---Puts the handle where the text starts.
local function HangHandle()
    local db = Addon.db.profile.areas[showing]
    handle:ClearAllPoints()
    handle:SetPoint("TOP", plate, "CENTER", db.overX, db.overY)
end

---@param value number
---@param least number
---@param most number
---@return number
local function Within(value, least, most)
    return math.max(least, math.min(most, math.floor(value + 0.5)))
end

---The text starts where the handle is now.
local function Keep()
    local x, y = handle:GetCenter()
    local plateX, plateY = plate:GetCenter()
    local scale = plate:GetEffectiveScale() / handle:GetEffectiveScale()
    local db = Addon.db.profile.areas[showing]
    db.overX = Within(x - plateX * scale, -Addon.OVER_SIDE, Addon.OVER_SIDE)
    db.overY = Within(y + HANDLE_HEIGHT / 2 - plateY * scale, -Addon.OVER_LOW, Addon.OVER_HIGH)
end

---Lets the handle go.
local function Drop()
    handle:StopMovingOrSizing()
    handle:SetScript("OnUpdate", nil)
end

---Has the handle in its place, and the options show where that is.
local function Settle()
    HangHandle()
    LibStub("AceConfigRegistry-3.0"):NotifyChange(Addon.NAME)
end

---@return Button
local function NewHandle()
    local button = CreateFrame("Button", Addon.Global("ExampleStart"), UIParent)
    button:SetSize(HANDLE_WIDTH, HANDLE_HEIGHT)
    button:SetFrameStrata("DIALOG")
    CanDrag(button)
    button:SetScript("OnDragStart", function()
        button:StartMoving()
        button:SetScript("OnUpdate", Keep)
    end)
    button:SetScript("OnDragStop", function()
        Drop()
        -- A fight can have taken it away while you held it.
        if showing then Settle() end
    end)
    ---@param _ Button
    ---@param pressed string
    button:SetScript("OnMouseUp", function(_, pressed)
        if pressed ~= "RightButton" then return end
        local db, was = Addon.db.profile.areas[showing], Addon.DEFAULTS.profile.areas[showing]
        db.overX, db.overY = was.overX, was.overY
        Settle()
    end)
    button:SetScript("OnEnter", function()
        GameTooltip:SetOwner(button, "ANCHOR_BOTTOM")
        GameTooltip:SetText(L.OVER_TIP)
        GameTooltip:Show()
    end)
    button:SetScript("OnLeave", GameTooltip_Hide)
    local back = button:CreateTexture(nil, "BACKGROUND")
    back:SetAllPoints(button)
    back:SetColorTexture(0, 0, 0, 0.7)
    local edge = button:CreateTexture(nil, "ARTWORK")
    edge:SetPoint("TOPLEFT", button, "TOPLEFT", 0, 0)
    edge:SetPoint("TOPRIGHT", button, "TOPRIGHT", 0, 0)
    edge:SetHeight(2)
    edge:SetColorTexture(1, 0.82, 0)
    local text = button:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    text:SetPoint("CENTER", button, "CENTER", 0, -1)
    text:SetText(L.OVER_HANDLE)
    return button
end

---Has ElvUI show its test nameplate, as the button in its own options does, but beside our options.
---@param elv AddonElvNamePlates
---@param kind string
---@return Frame
local function ShowElv(elv, kind)
    local test = elv.TestFrame
    elvSpot = { test:GetPoint(1) } --[[@as AddonSpot]]
    test:ClearAllPoints()
    test:SetPoint("CENTER", UIParent, "CENTER", AWAY, 0)
    test:Enable()
    test.frameType = kind
    elv.NAME_PLATE_UNIT_ADDED(test, "NAME_PLATE_UNIT_ADDED", test.__unit)
    test:UpdateAllElements("ForceUpdate")
    return test
end

---Has ElvUI hide it again, back in its place.
---@param elv AddonElvNamePlates
---@param spot AddonSpot
local function HideElv(elv, spot)
    local test = elv.TestFrame
    elv:DisablePlate(test)
    test:Disable()
    test:ClearAllPoints()
    test:SetPoint(spot[1], spot[2], spot[3], spot[4], spot[5])
    elvSpot = nil
end

---The example nameplate to show something of an area over, if it is there for that.
---@param area string of AREAS
---@return Frame?
function Addon.ExamplePlate(area)
    return area == showing and plate or nil
end

function Addon.HideExample()
    if not showing then return end
    Drop()
    handle:Hide()
    if elvSpot then
        HideElv(ElvPlates() --[[@as AddonElvNamePlates]], elvSpot)
    else
        plate:Hide()
    end
    showing = nil
end

---Shows the nameplate of who gets what the area shows. Not in combat, when ElvUI's cannot be touched.
---@param area "dealt"|"heals"
function Addon.ShowExample(area)
    Addon.HideExample()
    if InCombatLockdown() or not Addon.db.profile.areas[area].plates then return end
    local elv, kind = ElvPlates(), KINDS[area]
    if elv then
        plate = ShowElv(elv, kind.elv)
    else
        drawn = drawn or NewPlate()
        LayOut(drawn, kind)
        drawn:Show()
        plate = drawn
    end
    showing = area
    handle = handle or NewHandle()
    HangHandle()
    handle:Show()
end

---Follows the settings.
function Addon.FitExample()
    if not showing then return end
    if Addon.db.profile.areas[showing].plates then
        HangHandle()
    else
        Addon.HideExample()
    end
end
