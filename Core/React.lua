local _, ns = ...

-- The colours of magic, and two schools that meet on one enemy: the game's own name for the two together, from the
-- colour of the one to that of the other. Which hits meet is in Hits.lua.

---@type Addon
local Addon = ns

-- The schools of magic by themselves, and their names in the settings; several at once have none.
local D = Enum.Damageclass
---@type table<number, string>
Addon.SCHOOL_NAMES = {
    [D.MaskHoly] = "holy",
    [D.MaskFire] = "fire",
    [D.MaskNature] = "nature",
    [D.MaskFrost] = "frost",
    [D.MaskShadow] = "shadow",
    [D.MaskArcane] = "arcane",
}

---Has the colours that the addons share, or Wallop's own. They are asked for with every line, so nothing waits for a
---change.
function Addon:SetupSchools()
    self.schools = (LibStub("LibOldSchool-1.0") --[[@as LibOldSchool]]):New({
        saved = function()
            return self.db.global.schools
        end,
        magic = true,
    })
end

---What two schools are together, to show beside a number.
---@param first number a school of SCHOOL_NAMES
---@param second number another
---@return string? reaction part of a format; nil when they have no name
function Addon.Reaction(first, second)
    local name = C_Spell.GetSchoolString(first + second)
    if not name or name == "" or name == STRING_SCHOOL_UNKNOWN then return end
    local text = Addon.schools:Blend(name, first, second)
    return text and (text:gsub("%%", "%%%%"))
end
