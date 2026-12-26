local _, ns = ...

-- What you deal, or heal, over the nameplate of who gets it. A line hangs from the nameplate, and so goes along with it.
-- When the nameplate goes, as it does when its unit dies, the line goes on in its own place: the game gives the same
-- nameplate to the next unit.

---@type Addon
local Addon = ns

---The nameplate to show something over, if you want that and there is one.
---@param area string of AREAS
---@param unit string
---@return Frame?
function Addon.PlateOf(area, unit)
    if not Addon.db.profile.areas[area].plates then return end
    return C_NamePlate.GetNamePlateForUnit(unit)
end

---@param _ Frame
---@param _event string
---@param unit string
local function OnRemoved(_, _event, unit)
    -- The game still knows it at this moment.
    local plate = Addon.Readable(unit) and C_NamePlate.GetNamePlateForUnit(unit)
    if not plate then return end
    Addon.areas.dealt:LetGo(plate)
    Addon.areas.heals:LetGo(plate)
end

function Addon:SetupPlates()
    local ears = CreateFrame("Frame")
    ears:SetScript("OnEvent", OnRemoved)
    ears:RegisterEvent("NAME_PLATE_UNIT_REMOVED")
end
