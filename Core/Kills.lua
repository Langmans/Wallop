local _, ns = ...

-- The hit you kill something with, in a place of its own: its nameplate is gone by then. The game tells who killed
-- whom, but not with what, so it is the last hit on who died. That hit can come just after the news, so it waits.
--
-- The game tells nothing of some of them, such as a swing that kills before it lands. Then there is only the K.O.

---@type Addon
local Addon = ns
local Readable = Addon.Readable

local PATIENCE = 0.05 -- in seconds
local RECENT = 0.2 -- how long before it a hit can have killed

---@param _ Frame
---@param _event string
---@param killer string
---@param victim string
local function OnKill(_, _event, killer, victim)
    if not Readable(killer) or not Readable(victim) or killer ~= UnitGUID("player") then return end
    C_Timer.After(PATIENCE, function()
        local row = Addon.KillingHit(victim, GetTime() - PATIENCE - RECENT)
        if row then
            Addon.Present("kills", row.action, row.flag, row.amount, row.school, Addon.IconOf(row), false, true)
        elseif Addon.db.profile.ko then
            Addon.Say("kills", "KILL", "%s", Addon.KO, Addon.db.profile.colors.kills, nil, true)
        end
    end)
end

function Addon:SetupKills()
    local ears = CreateFrame("Frame")
    ears:SetScript("OnEvent", OnKill)
    ears:RegisterEvent("PARTY_KILL")
end
