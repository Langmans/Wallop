local _, ns = ...

-- What something from UNIT_COMBAT says on screen: a number or a word, its colour and its size.
--
-- The game can hide an amount, a flag or a school from addons. A hidden amount only goes on to the game's own number
-- formatters, and is never compared; the flag then says whether it came to anything.

---@type Addon
local Addon = ns

-- The flags of a hit that came to nothing, which are its word.
local AVOIDED = { ABSORB = true, BLOCK = true, RESIST = true }
local BIG = { CRITICAL = true, CRUSHING = true }
-- Beside a normal hit.
local GLANCING, WORD = 0.75, 0.8

local SHORTEST = 1000

-- Beside the number of a killing blow; part of a format, so without a percent sign.
Addon.KO = "|TInterface\\TargetingFrame\\UI-TargetingFrame-Skull:0|t " .. Addon.L.KO

-- The sign before a number, by area.
---@type { [string]: string }
local FORMATS = { dealt = "%s", taken = "-%s", heals = "+%s", kills = "%s" }

-- What is shown now. One table for all, filled again each time: an area draws from it at once.
---@type AddonShown
local shown =
    { format = "%s", scale = 1, r = 1, g = 1, b = 1, crit = false, dim = false, wallop = false, reacts = false }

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
    local from = Addon.db.profile.shortFrom
    -- The game's own formatter starts at 1,000. How large a hidden one is, nobody can tell.
    if from == SHORTEST or from > 0 and Readable(amount) and amount >= from then return AbbreviateNumbers(amount) end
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

---Whether it was a hit, and came to something.
---@param row AddonRow
---@return boolean
function Addon.DidSomething(row)
    return row.action == "WOUND" and not CameToNothing(row.flag, row.amount)
end

---Shows a text in an area, if that is on.
---@param key string the area, of AREAS
---@param action string what it is
---@param format string
---@param word string may be hidden
---@param color number[]
---@param icon? string|number
---@param wallop? boolean comes in as one, but not larger
function Addon.Say(key, action, format, word, color, icon, wallop)
    if not Addon.db.profile.areas[key].on then return end
    shown.action, shown.format, shown.word, shown.icon = action, format, word, icon
    shown.amount, shown.school, shown.plate, shown.healer = nil, nil, nil, nil
    shown.crit, shown.dim, shown.reacts, shown.wallop, shown.scale = false, false, false, wallop or false, 1
    Paint(color)
    Addon.areas[key]:Show(shown)
    Addon.PlayFor(key, shown)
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
---@param plate? Frame the nameplate to show it over, in place of the area
---@param reaction? string what its school makes with another, as Addon.Reaction gives it
---@param healer? string who healed you; may be hidden
function Addon.Present(key, action, flag, amount, school, icon, dim, wallop, plate, reaction, healer)
    local db = Addon.db.profile
    if not db.areas[key].on then return end
    local power = action == "ENERGIZE"
    shown.plate, shown.healer = plate, healer
    shown.school, shown.icon, shown.dim, shown.wallop = school, icon, dim or false, wallop or false
    if power or action == "HEAL" or action == "WOUND" and not CameToNothing(flag, amount) then
        if power and not db.power or Readable(amount) and amount < db.least then return end
        shown.action, shown.amount, shown.word, shown.format = action, amount, nil, FORMATS[key]
        shown.crit = BIG[flag] or false
        shown.scale = shown.wallop and db.critSize * 1.4 or shown.crit and db.critSize or 1
        if flag == "GLANCING" then shown.scale = GLANCING end
        -- What may be somebody else's does not stand out, and kills all do.
        if dim or key == "kills" then shown.scale = 1 end
        local colors = db.colors
        local own = db.schools and action == "WOUND" and key ~= "kills" and Addon.schools:Get(school)
        Paint(own or power and colors.power or action == "HEAL" and colors.heal or colors[key])
    else
        local kind = action == "WOUND" and (AVOIDED[flag] and flag or "MISS") or action
        shown.word = CombatFeedbackText[kind]
        if not db.misses or not shown.word then return end
        shown.action, shown.amount, shown.format, shown.crit, shown.scale = action, nil, "%s", false, WORD
        Paint(db.colors.miss)
    end
    shown.reacts = reaction and true or false
    if reaction then shown.format = shown.format .. " " .. reaction end
    if healer then shown.format = shown.format .. " [%s]" end
    if key == "kills" and db.ko then shown.format = shown.format .. " " .. Addon.KO end
    Addon.areas[key]:Show(shown)
    Addon.PlayFor(key, shown)
end
