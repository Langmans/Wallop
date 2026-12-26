local _, ns = ...

-- What happens to you, your target and the others you fight, from UNIT_COMBAT. That names every hit on a unit, but
-- not whose it is: LibWasThatMe tells, from your swings and casts, with yes, no or "can't tell".
--
-- A cast can come just after its own hit. So a hit nobody can tell of yet waits a moment, and then shows as yours
-- or as unsure. The rows they wait in are made once.

---@type Addon
local Addon = ns
local Readable = Addon.Readable

-- What to do with a hit nobody can tell of.
Addon.UNSURE = { dim = "dim", show = "show", hide = "hide" }

local ROWS = 32
local PATIENCE = 0.05 -- in seconds; the library looks back 0.03
local AT_ONCE = 0.15 -- from a cast to its hit, at most
local PHYSICAL = Enum.Damageclass.MaskPhysical
local ANSWERS = { [true] = "yours", [false] = "not yours" }

---@type AddonRow[]
local rows = {}
for index = 1, ROWS do
    rows[index] = { mine = false, plate = false, at = 0, action = "", flag = "", amount = 0 }
end
local last = 0
local settling = false

-- Your last cast and swing, for the icons.
local castAt = 0
---@type number?
local castSpell
---@type number?
local weapon
local Hand = Enum.PlayerSwingType
local SLOTS = {
    [Hand.MainHand] = INVSLOT_MAINHAND,
    [Hand.OffHand] = INVSLOT_OFFHAND,
    [Hand.Ranged] = INVSLOT_RANGED,
}

-- The library calls it for each hit that was yours, also a moment after it said it could not tell.
---@type LibWasThatMeAsker
local hits = LibStub("LibWasThatMe-1.0"):New(
    ---@param row AddonRow
    function(row)
        row.mine = true
    end
)

---Whether the game says so; when it hides the answer, `hidden` is it.
---@param answer AddonValue
---@param hidden boolean
---@return boolean
local function Says(answer, hidden)
    if not Readable(answer) then return hidden end
    return answer and true or false
end

---The spell or the weapon it came from, as far as that is known.
---@param row AddonRow
---@return (string|number)?
local function Icon(row)
    if not Addon.db.profile.icons then return end
    if math.abs(row.at - castAt) <= AT_ONCE then return castSpell and C_Spell.GetSpellTexture(castSpell) end
    if weapon and row.action ~= "HEAL" and row.school == PHYSICAL then
        return GetInventoryItemTexture("player", weapon)
    end
end

---Shows a hit on somebody else.
---@param row AddonRow
local function Present(row)
    local area = row.action == "HEAL" and "heals" or "dealt"
    local unsure = Addon.db.profile.unsure
    if row.mine then
        local wallop = row.action == "WOUND" and Addon.IsWallop(row.amount)
        Addon.Present(area, row.action, row.flag, row.amount, row.school, Icon(row), false, wallop)
    elseif not row.plate and unsure ~= Addon.UNSURE.hide then
        Addon.Present(area, row.action, row.flag, row.amount, row.school, nil, unsure == Addon.UNSURE.dim)
    end
end

---Shows the hits that have waited long enough, the first one first.
local function Settle()
    settling = false
    local now = GetTime()
    for offset = 1, ROWS do
        local row = rows[(last + offset - 1) % ROWS + 1]
        if row.waits and now - row.at >= PATIENCE - 0.001 then
            row.waits = nil
            Present(row)
        elseif row.waits and not settling then
            settling = true
            C_Timer.After(PATIENCE, Settle)
        end
    end
end

---@param unit string
---@param action string
---@param flag string
---@param amount number
---@param school number?
---@param what string
local function Log(unit, action, flag, amount, school, what)
    if not DLAPI then return end
    local number, kind = Readable(amount) and amount or "hidden", school or "hidden"
    Addon.Log("hit", ("%s %s %s %s %s: %s"):format(unit, action, flag, number, kind, what))
end

---Something happened to you.
---@param unit string
---@param action string
---@param flag string
---@param amount number
---@param school number?
local function OnYou(unit, action, flag, amount, school)
    Log(unit, action, flag, amount, school, "on you")
    local gain = action == "HEAL" or action == "ENERGIZE"
    Addon.Present(gain and "heals" or "taken", action, flag, amount, school)
end

---Something happened to somebody else.
---@param unit string
---@param action string
---@param flag string
---@param amount number
---@param school number?
---@param plate boolean? by a nameplate rather than as your target
local function OnOther(unit, action, flag, amount, school, plate)
    if action == "ENERGIZE" or action == "HEAL" and Says(UnitCanAttack("player", unit), true) then return end
    last = last % ROWS + 1
    local row = rows[last]
    row.mine, row.waits, row.plate, row.at = false, nil, plate or false, GetTime()
    row.action, row.flag, row.amount, row.school = action, flag, amount, school
    local mine = hits:Hear(unit, action, school, row)
    Log(unit, action, flag, amount, school, ANSWERS[mine] or "can't tell")
    if mine then
        Present(row)
    elseif mine == nil then
        row.waits = true
        if not settling then
            settling = true
            C_Timer.After(PATIENCE, Settle)
        end
    end
end

---Your target; not when that is you, as the game then tells it twice.
---@param unit string
---@param ... any
local function OnTarget(unit, ...)
    if not Says(UnitIsUnit(unit, "player"), false) then OnOther(unit, ...) end
end

---Somebody with a nameplate: only who you fight, and not your target, which is told by itself.
---@param unit string
---@param action string
---@param flag string
---@param amount number
---@param school number?
local function OnPlate(unit, action, flag, amount, school)
    if not Addon.db.profile.others or Says(UnitIsUnit(unit, "target"), true) then return end
    local threat = UnitThreatSituation("player", unit)
    if Readable(threat) and not threat then return end
    OnOther(unit, action, flag, amount, school, true)
end

-- The game tells a hit once for each name it has for the unit; these are the ones listened to.
---@type table<string, fun(unit: string, action: string, flag: string, amount: number, school: number?)>
local HEARD = { player = OnYou, target = OnTarget }
for index = 1, 40 do
    HEARD["nameplate" .. index] = OnPlate
end

---@param unit string
---@param action string
---@param flag string
---@param amount number
---@param school number
local function OnCombat(unit, action, flag, amount, school)
    local hear = Readable(unit) and Readable(action) and HEARD[unit]
    if not hear then return end
    hear(unit, action, Readable(flag) and flag or "", amount, Readable(school) and school or nil)
end

---@param _ Frame
---@param event string
---@param ... any
local function OnEvent(_, event, ...)
    if event == "UNIT_COMBAT" then
        OnCombat(...)
    elseif event == "PLAYER_SWING" then
        weapon = SLOTS[select(2, ...)]
    else
        local spell = select(3, ...) --[[@as number]]
        castAt, castSpell = GetTime(), Readable(spell) and spell or nil
    end
end

function Addon:SetupHits()
    local ears = CreateFrame("Frame")
    ears:SetScript("OnEvent", OnEvent)
    ears:RegisterEvent("UNIT_COMBAT")
    ears:RegisterEvent("PLAYER_SWING")
    ears:RegisterUnitEvent("UNIT_SPELLCAST_SUCCEEDED", "player")
    hits:Start()
end
