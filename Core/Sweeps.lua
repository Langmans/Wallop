local _, ns = ...

-- One blow that lands on several enemies, such as Whirlwind: all of it as one number, in a place of its own. The game
-- names your cast, and its hits come around it; which spells do so is in SweepSpells.lua.

---@type Addon
local Addon = ns
local L = Addon.L

local PATIENCE = 0.2 -- in seconds; by then all hits are there, and whose they are

---Shows one blow on several.
---@param spell number
---@param what string how much, and on how many
---@param crit boolean all of it
function Addon.ShowSweep(spell, what, crit)
    local db = Addon.db.profile
    local name = C_Spell.GetSpellName(spell) or ""
    if crit then name = L.CRITICAL:format(name) end
    local color = db.schools and Addon.SchoolColor(Addon.SWEEP_SPELLS[spell]) or db.colors.dealt
    local icon = db.icons and C_Spell.GetSpellTexture(spell) or nil
    Addon.Say("sweeps", "SWEEP", "%s", name .. " " .. what, color, icon, true)
end

---@param _ Frame
---@param _event string
---@param _unit string
---@param _cast string
---@param spell number may be hidden
local function OnCast(_, _event, _unit, _cast, spell)
    local school = Addon.Readable(spell) and Addon.SWEEP_SPELLS[spell]
    if not school then return end
    local at = GetTime()
    C_Timer.After(PATIENCE, function()
        local what, count, crit = Addon.HitsAround(at, school)
        if count > 1 then Addon.ShowSweep(spell, what, crit) end
    end)
end

function Addon:SetupSweeps()
    local ears = CreateFrame("Frame")
    ears:SetScript("OnEvent", OnCast)
    ears:RegisterUnitEvent("UNIT_SPELLCAST_SUCCEEDED", "player")
end
