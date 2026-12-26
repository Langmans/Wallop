local _, ns = ...

-- The colours of magic, and two schools that meet on one enemy: the game's own name for the two together, from the
-- colour of the one to that of the other. Which hits meet is in Hits.lua.

---@type Addon
local Addon = ns

local LETTER = "[%z\1-\127\194-\244][\128-\191]*" -- one in UTF-8

-- The schools of magic by themselves, and their names in the settings, which are also those of ElvUI School Castbar;
-- several at once have no colour.
local D = Enum.Damageclass
---@type table<number, number[]>
Addon.SCHOOL_COLORS = {
    [D.MaskHoly] = { 1, 0.9, 0.5 },
    [D.MaskFire] = { 1, 0.5, 0 },
    [D.MaskNature] = { 0.3, 0.85, 0.3 },
    [D.MaskFrost] = { 0.4, 0.8, 1 },
    [D.MaskShadow] = { 0.7, 0.5, 1 },
    [D.MaskArcane] = { 1, 0.5, 1 },
}
---@type table<number, string>
Addon.SCHOOL_NAMES = {
    [D.MaskHoly] = "holy",
    [D.MaskFire] = "fire",
    [D.MaskNature] = "nature",
    [D.MaskFrost] = "frost",
    [D.MaskShadow] = "shadow",
    [D.MaskArcane] = "arcane",
}

---The colour of a school: that of ElvUI School Castbar when it is there, as the player can change it at any time.
---@param school number?
---@return number[]? nil for anything but one school of magic
function Addon.SchoolColor(school)
    local color = school and Addon.SCHOOL_COLORS[school]
    if not color then return end
    local elv = type(ElvUI) == "table" and (ElvUI --[[@as AddonElvEngine[] ]])[1].db
    local castbar = elv and elv.schoolCastbar
    local theirs = castbar and castbar.colors[Addon.SCHOOL_NAMES[school]]
    if theirs then
        color[1], color[2], color[3] = theirs.r, theirs.g, theirs.b
    end
    return color
end

---What two schools are together, to show beside a number.
---@param first number a school that has a colour
---@param second number another
---@return string? reaction part of a format; nil when they have no name
function Addon.Reaction(first, second)
    local name = C_Spell.GetSchoolString(first + second)
    local from, to = Addon.SchoolColor(first), Addon.SchoolColor(second)
    if not from or not to or not name or name == "" or name == STRING_SCHOOL_UNKNOWN then return end
    local _, count = name:gsub(LETTER, "")
    local at = -1
    local text = name:gsub(LETTER, function(letter)
        at = at + 1
        local part = at / math.max(1, count - 1)
        local color = "|cff"
        for index = 1, 3 do
            color = color .. ("%02x"):format(math.floor(255 * (from[index] + (to[index] - from[index]) * part)))
        end
        return color .. letter .. "|r"
    end)
    return (text:gsub("%%", "%%%%"))
end
