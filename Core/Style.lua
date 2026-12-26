local _, ns = ...

-- The font: the one chosen in the options, else the one ElvUI gives combat text, else LibSharedMedia's.

---@type Addon
local Addon = ns
---@type LibSharedMedia-3.0
local LSM = LibStub("LibSharedMedia-3.0")

Addon.OUTLINES = { none = "", thin = "OUTLINE", thick = "THICKOUTLINE" }

-- What the lines are drawn with, read once for all of them.
local file, outline = "", ""
---@type table<string, string> by what the setting `fonts` has them by, only those there are
local own = {}

---@return string
function Addon.DefaultFont()
    return LSM:GetDefault("font") or ""
end

function Addon:ReadFont()
    local db = self.db.profile
    local elv = type(ElvUI) == "table" and (ElvUI --[[@as AddonElvEngine[] ]])[1].media
    file = elv and not db.font and elv.combatFont or LSM:Fetch("font", db.font or self.DefaultFont()) --[[@as string]]
    outline = self.OUTLINES[db.outline]
    wipe(own)
    for key, font in pairs(db.fonts) do
        own[key] = LSM:Fetch("font", font, true) --[[@as string?]]
    end
end

---A font for one kind of hit.
---@param key string crit, wallop, kills, or a school of SCHOOL_NAMES
---@param font string? LibSharedMedia's name; nil: the one the others have
function Addon:SetFontFor(key, font)
    self.db.profile.fonts[key] = font
    self:Apply()
end

---The font for a line: that of what stands out goes before that of its school.
---@param text FontString
---@param size number
---@param shown AddonShown
---@param area string of AREAS
function Addon.SetFont(text, size, shown, area)
    local key = shown.school and Addon.SCHOOL_NAMES[shown.school]
    if area == "kills" then
        key = "kills"
    -- What may be somebody else's does not stand out.
    elseif shown.wallop and not shown.dim and own.wallop then
        key = "wallop"
    elseif shown.crit and not shown.dim and own.crit then
        key = "crit"
    end
    text:SetFont(key and own[key] or file, size, outline)
end
