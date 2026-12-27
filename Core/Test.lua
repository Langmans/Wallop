local _, ns = ...

-- An example fight, for the options and while you move the areas. It does not count in your average.

---@type Addon
local Addon = ns
local D = Enum.Damageclass

local PACE = 0.3 -- seconds between two of them
local SETTLED = 0.2 -- seconds without another change
local ENOUGH = 66 -- of them, unless you are moving things
local SWORD, FIRE, HEAL =
    "Interface\\Icons\\INV_Sword_04", "Interface\\Icons\\Spell_Fire_FlameBolt", "Interface\\Icons\\Spell_Holy_FlashHeal"

local SHADOW = "Interface\\Icons\\Spell_Shadow_ShadowBolt"
local FREEDOM = 1044 -- Blessing of Freedom
local BUFF_AT = 3 -- the one you gain it with
local WHIRLWIND, WHIRLWIND_AT = 1680, 12

---@type AddonExample[]
local FIGHT = {
    { "dealt", "WOUND", "", 143, D.MaskPhysical, SWORD },
    { "taken", "WOUND", "", 87, D.MaskPhysical },
    { "dealt", "WOUND", "", 151, D.MaskPhysical, SWORD },
    { "dealt", "WOUND", "CRITICAL", 612, D.MaskFire, FIRE },
    { "heals", "HEAL", "", 240, D.MaskHoly, HEAL },
    { "dealt", "DODGE", "", 0, D.MaskPhysical, SWORD },
    { "dealt", "WOUND", "", 38, D.MaskNature },
    { "dealt", "WOUND", "", 38, D.MaskNature },
    { "taken", "PARRY", "", 0, D.MaskPhysical },
    { "dealt", "WOUND", "", 187, D.MaskShadow, SHADOW, react = D.MaskFire },
    { "dealt", "WOUND", "", 95, D.MaskShadow, nil, true },
    { "taken", "WOUND", "CRITICAL", 204, D.MaskFrost },
    { "dealt", "WOUND", "CRITICAL", 2380, D.MaskPhysical, SWORD, false, true },
    { "kills", "WOUND", "CRITICAL", 2380, D.MaskPhysical, SWORD, false, true },
    { "heals", "HEAL", "CRITICAL", 377, D.MaskHoly, healer = "Uther" },
    { "dealt", "WOUND", "GLANCING", 71, D.MaskPhysical, SWORD },
}

---@type FunctionContainer?
local ticker
local shown = 0
local editing = 0 -- how many areas you are moving
---@type string?
local placing -- the area whose start over a nameplate you are choosing: only that shows

local function Stop()
    if ticker then ticker:Cancel() end
    ticker, placing = nil, nil
    Addon.HideExample()
end

---@param hit AddonExample
local function ShowHit(hit)
    local db = Addon.db.profile
    local reaction = db.reactions and hit.react and Addon.Reaction(hit.react, hit[5]) or nil
    local plate = Addon.ExamplePlate(hit[1])
    -- Over a nameplate it is a heal of yours.
    local healer = db.healers and not plate and hit.healer or nil
    Addon.Present(hit[1], hit[2], hit[3], hit[4], hit[5], hit[6], hit[7], hit[8], plate, reaction, healer)
end

local function ShowBuff()
    local name = C_Spell.GetSpellName(FREEDOM) or Addon.L.BUFF
    Addon.Say("auras", "", "%s", name, Addon.db.profile.colors.buff, C_Spell.GetSpellTexture(FREEDOM))
end

local function ShowSweep()
    Addon.ShowSweep(WHIRLWIND, Addon.Amount(1830) .. " x4", false)
end

local function Next()
    ---@type number
    local index
    repeat
        index = shown % #FIGHT + 1
        shown = shown + 1
    until not placing or FIGHT[index][1] == placing
    ShowHit(FIGHT[index])
    if placing then return end
    if index == BUFF_AT then ShowBuff() end
    if index == WHIRLWIND_AT then ShowSweep() end
    if shown >= ENOUGH and editing == 0 then Stop() end
end

---@param area "dealt"|"heals"|nil the one whose start over a nameplate you choose
local function Start(area)
    Stop()
    shown, placing = 0, area
    ticker = C_Timer.NewTicker(PACE, Next)
    -- While you move the places, the text is to show in them.
    if area or editing == 0 then Addon.ShowExample(area or "dealt") end
end

---@return boolean
function Addon:IsTesting()
    return ticker ~= nil
end

---Whether you are moving areas.
---@return boolean
function Addon.IsEditing()
    return editing > 0
end

function Addon:ToggleTest()
    if self:IsTesting() then
        Stop()
    else
        Start()
    end
end

-- What shows a setting at work: a hit of the example fight, or for an area without one, how to show it.
---@type table<string, AddonExample|fun()>
local SAMPLES = {
    dealt = FIGHT[1],
    taken = FIGHT[2],
    heals = FIGHT[5],
    kills = FIGHT[14],
    auras = ShowBuff,
    sweeps = ShowSweep,
    critMove = FIGHT[4],
    critSize = FIGHT[4],
    wallopMove = FIGHT[13],
}

local changes = 0 -- so far; only the last of several shows
---@type table<Frame, number>
local raised = {} -- until when an area shows over the options

---Shows once what you just changed, over the options. A slider changes all the time while you drag it, so it waits
---until you are done.
---@param what string an area, or a setting of SAMPLES
function Addon.ShowChange(what)
    changes = changes + 1
    local change = changes
    C_Timer.After(SETTLED, function()
        if change ~= changes then return end
        local sample = SAMPLES[what]
        local area = Addon.areas[type(sample) == "table" and sample[1] or what]
        local frame, seconds = area.frame, area:Settings().seconds
        frame:SetFrameStrata("TOOLTIP")
        raised[frame] = GetTime() + seconds
        if type(sample) == "table" then
            ShowHit(sample)
        else
            sample()
        end
        C_Timer.After(seconds, function()
            if GetTime() >= raised[frame] - 0.01 then frame:SetFrameStrata(Addon.STRATA) end
        end)
    end)
end

---Starts or stops choosing where the text of an area starts over a nameplate.
---@param area "dealt"|"heals"
function Addon.TogglePlacing(area)
    if placing == area then
        Stop()
    else
        Start(area)
    end
end

---Follows the settings: without nameplates there is nothing to choose.
function Addon.FitTest()
    if placing and not Addon.db.profile.areas[placing].plates then
        Stop()
    else
        Addon.FitExample()
    end
end

---A real fight ends the choosing, and takes the example nameplate away: ElvUI's cannot be touched in one.
function Addon:SetupTest()
    local ears = CreateFrame("Frame")
    ears:SetScript("OnEvent", function()
        if placing then
            Stop()
        else
            self.HideExample()
        end
    end)
    ears:RegisterEvent("PLAYER_REGEN_DISABLED")
end

---You start or stop moving an area. Each says so for itself.
---@param on boolean
function Addon:SetEditing(on)
    editing = editing + (on and 1 or -1)
    if on and editing == 1 then
        Start()
    elseif editing == 0 then
        Stop()
    end
end
