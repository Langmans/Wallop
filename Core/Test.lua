local _, ns = ...

-- An example fight, for the options and while you move the areas. It does not count in your average.

---@type Addon
local Addon = ns
local D = Enum.Damageclass

local PACE = 0.3 -- seconds between two of them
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
    { "heals", "HEAL", "CRITICAL", 377, D.MaskHoly, HEAL },
    { "dealt", "WOUND", "GLANCING", 71, D.MaskPhysical, SWORD },
}

---@type FunctionContainer?
local ticker
local shown = 0
local editing = 0 -- how many areas you are moving

local function Stop()
    if ticker then ticker:Cancel() end
    ticker = nil
end

local function Next()
    local index = shown % #FIGHT + 1
    local hit = FIGHT[index]
    local reaction = Addon.db.profile.reactions and hit.react and Addon.Reaction(hit.react, hit[5]) or nil
    Addon.Present(hit[1], hit[2], hit[3], hit[4], hit[5], hit[6], hit[7], hit[8], nil, reaction)
    if index == BUFF_AT then
        local name = C_Spell.GetSpellName(FREEDOM) or Addon.L.BUFF
        Addon.Say("auras", "", "%s", name, Addon.db.profile.colors.buff, C_Spell.GetSpellTexture(FREEDOM))
    end
    if index == WHIRLWIND_AT then Addon.ShowSweep(WHIRLWIND, Addon.Amount(1830) .. " x4", false) end
    shown = shown + 1
    if shown >= ENOUGH and editing == 0 then Stop() end
end

local function Start()
    Stop()
    shown = 0
    ticker = C_Timer.NewTicker(PACE, Next)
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
