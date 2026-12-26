local _, ns = ...

-- What something from UNIT_COMBAT says on screen: a number or a word, its colour and its size.
--
-- The game can hide an amount, a flag or a school from addons. A hidden amount only goes on to the game's own number
-- formatters, and is never compared; the flag then says whether it came to anything.

---@type Addon
local Addon = ns

-- Colours of the magic schools; several at once have the area's own.
local D = Enum.Damageclass
---@type table<number, number[]>
local SCHOOL_COLORS = {
    [D.MaskHoly] = { 1, 0.9, 0.5 },
    [D.MaskFire] = { 1, 0.5, 0 },
    [D.MaskNature] = { 0.3, 0.85, 0.3 },
    [D.MaskFrost] = { 0.4, 0.8, 1 },
    [D.MaskShadow] = { 0.7, 0.5, 1 },
    [D.MaskArcane] = { 1, 0.5, 1 },
}

-- The flags of a hit that came to nothing, which are its word.
local AVOIDED = { ABSORB = true, BLOCK = true, RESIST = true }
local BIG = { CRITICAL = true, CRUSHING = true }
-- Beside a normal hit.
local GLANCING, WORD = 0.75, 0.8

-- The sign before a number, by area.
---@type { [string]: string }
local FORMATS = { dealt = "%s", taken = "-%s", heals = "+%s" }

-- What is shown now. One table for all, filled again each time: an area draws from it at once.
---@type AddonShown
local shown = { format = "%s", scale = 1, r = 1, g = 1, b = 1, crit = false, dim = false, wallop = false }

---Whether the client lets an addon look at a value.
---@param value AddonValue
---@return boolean
function Addon.Readable(value)
    return not issecretvalue(value)
end
local Readable = Addon.Readable

---An amount as text, by the game's formatters, which take a hidden one too (and hide the text).
---@param amount number
---@return string
function Addon.Amount(amount)
    if Addon.db.profile.short then return AbbreviateNumbers(amount) end
    return BreakUpLargeNumbers(amount)
end

---@param color number[]
local function Paint(color)
    shown.r, shown.g, shown.b = color[1], color[2], color[3]
end

---Whether a hit did nothing.
---@param flag string
---@param amount number
---@return boolean
local function CameToNothing(flag, amount)
    if Readable(amount) then return amount == 0 end
    return AVOIDED[flag] or false
end

---Shows something in an area, if the settings want it there.
---@param key string the area, of AREAS
---@param action string UNIT_COMBAT's: WOUND, HEAL, DODGE and so on
---@param flag string "" when hidden
---@param amount number may be hidden
---@param school number? nil: hidden
---@param icon? string|number
---@param dim? boolean nobody can tell whose it is
---@param wallop? boolean far above your average
function Addon.Present(key, action, flag, amount, school, icon, dim, wallop)
    local db = Addon.db.profile
    if not db.areas[key].on then return end
    local power = action == "ENERGIZE"
    shown.school, shown.icon, shown.dim, shown.wallop = school, icon, dim or false, wallop or false
    if power or action == "HEAL" or action == "WOUND" and not CameToNothing(flag, amount) then
        if power and not db.power or Readable(amount) and amount < db.least then return end
        shown.action, shown.amount, shown.word, shown.format = action, amount, nil, FORMATS[key]
        shown.crit = BIG[flag] or false
        shown.scale = shown.wallop and db.critSize * 1.4 or shown.crit and db.critSize or 1
        if flag == "GLANCING" then shown.scale = GLANCING end
        -- What may be somebody else's does not stand out.
        if dim then shown.scale = 1 end
        local colors = db.colors
        local own = db.schools and action == "WOUND" and school and SCHOOL_COLORS[school]
        Paint(own or power and colors.power or action == "HEAL" and colors.heal or colors[key])
    else
        local kind = action == "WOUND" and (AVOIDED[flag] and flag or "MISS") or action
        shown.word = CombatFeedbackText[kind]
        if not db.misses or not shown.word then return end
        shown.action, shown.amount, shown.format, shown.crit, shown.scale = action, nil, "%s", false, WORD
        Paint(db.colors.miss)
    end
    Addon.areas[key]:Show(shown)
end
