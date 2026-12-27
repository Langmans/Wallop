local _, ns = ...

-- Who heals you, by name. The game tells the amount in one event and the name in another, and can hide both. So what
-- comes at one moment is paired in order, and only when there is as much of the one as of the other: no name is better
-- than a wrong one. The rows they wait in are made once.

---@type Addon
local Addon = ns

local PATIENCE = 0.05 -- in seconds
local CRIT = "CRITICAL"

-- What the game calls a heal on you. What heals over time comes too often for a name.
---@type table<string, { flag: string, named: boolean }>
local KINDS = {
    HEAL = { flag = "", named = true },
    HEAL_CRIT = { flag = CRIT, named = true },
    HEAL_ABSORB = { flag = "", named = true },
    HEAL_CRIT_ABSORB = { flag = CRIT, named = true },
    PERIODIC_HEAL = { flag = "", named = false },
    PERIODIC_HEAL_CRIT = { flag = CRIT, named = false },
    PERIODIC_HEAL_ABSORB = { flag = "", named = false },
}

---@type AddonHeal[], AddonHealer[]
local heals, healers = {}, {}
local healCount, healerCount = 0, 0
local waiting = false

---Whether it is you. A hidden name can only be guessed at: yours when you just cast something, and when you are alone,
---as what heals you then is mostly a proc of your own.
---@param healer AddonHealer
---@return boolean
local function IsYou(healer)
    if Addon.Readable(healer.name) then return healer.name == UnitName("player") end
    local _, cast = Addon.CastAround(healer.at)
    return cast or not IsInGroup()
end

---Shows the heals that waited, with their names.
local function Settle()
    local paired = healCount == healerCount
    for index = 1, healCount do
        local heal, healer = heals[index], healers[index]
        ---@type string?
        local name
        if paired and healer.name and healer.flag == heal.flag and not IsYou(healer) then name = healer.name end
        Addon.Present("heals", "HEAL", heal.flag, heal.amount, heal.school, nil, false, false, nil, nil, name)
    end
    if healCount > 0 then Addon.Log("healer", ("%d heals, %d told by whom"):format(healCount, healerCount)) end
    healCount, healerCount, waiting = 0, 0, false
end

local function Wait()
    if waiting then return end
    waiting = true
    C_Timer.After(PATIENCE, Settle)
end

---A heal on you, which shows in a moment.
---@param flag string "" when hidden
---@param amount number may be hidden
---@param school number? nil: hidden
function Addon.HealedBySomeone(flag, amount, school)
    healCount = healCount + 1
    heals[healCount] = heals[healCount] or { flag = "", amount = 0 }
    local heal = heals[healCount]
    heal.flag, heal.amount, heal.school = flag, amount, school
    Wait()
end

---@param _ Frame
---@param _event string
---@param what string
local function OnCombatText(_, _event, what)
    local kind = Addon.Readable(what) and KINDS[what]
    if not kind or not Addon.db.profile.healers then return end
    healerCount = healerCount + 1
    healers[healerCount] = healers[healerCount] or { flag = "", at = 0 }
    local healer = healers[healerCount]
    healer.flag, healer.at = kind.flag, GetTime()
    healer.name = kind.named and C_CombatText.GetCurrentEventInfo() --[[@as string?]] or nil
    Wait()
end

function Addon:SetupHealers()
    local ears = CreateFrame("Frame")
    ears:SetScript("OnEvent", OnCombatText)
    ears:RegisterEvent("COMBAT_TEXT_UPDATE")
end
