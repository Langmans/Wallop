local _, ns = ...

-- The font: the one chosen in the options, else the one ElvUI gives combat text, else LibSharedMedia's.

---@type Addon
local Addon = ns
---@type LibSharedMedia-3.0
local LSM = LibStub("LibSharedMedia-3.0")

Addon.OUTLINES = { none = "", thin = "OUTLINE", thick = "THICKOUTLINE" }

-- What the lines are drawn with, read once for all of them.
local file, outline = "", ""

---@return string
function Addon.DefaultFont()
    return LSM:GetDefault("font") or ""
end

function Addon:ReadFont()
    local db = self.db.profile
    local elv = type(ElvUI) == "table" and (ElvUI --[[@as AddonElvEngine[] ]])[1].media
    file = elv and not db.font and elv.combatFont or LSM:Fetch("font", db.font or self.DefaultFont()) --[[@as string]]
    outline = self.OUTLINES[db.outline]
end

---@param text FontString
---@param size number
function Addon.SetFont(text, size)
    text:SetFont(file, size, outline)
end
