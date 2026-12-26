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
local LINGERS = 3 -- how long magic waits on an enemy for another school
local AT_ONCE = 0.15 -- from a cast to its hit, at most
local PHYSICAL = Enum.Damageclass.MaskPhysical
local ANSWERS = { [true] = "yours", [false] = "not yours" }

---@type AddonRow[]
local rows = {}
for index = 1, ROWS do
    rows[index] = {
        mine = false,
        shown = false,
        foreign = false,
        spent = false,
        plate = false,
        at = 0,
        unit = "",
        action = "",
        flag = "",
        amount = 0,
    }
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

---What you cast at about that moment.
---@param at number
---@return number? spell nil when hidden, or nothing
---@return boolean cast whether you did
function Addon.CastAround(at)
    if math.abs(at - castAt) <= AT_ONCE then return castSpell, true end
    return nil, false
end

---The spell or the weapon it came from, as far as that is known.
---@param row AddonRow
---@return (string|number)?
function Addon.IconOf(row)
    if not Addon.db.profile.icons then return end
    local spell, cast = Addon.CastAround(row.at)
    if cast then return spell and C_Spell.GetSpellTexture(spell) end
    if weapon and row.action ~= "HEAL" and row.school == PHYSICAL then
        return GetInventoryItemTexture("player", weapon)
    end
end

---Where what happens to somebody else shows.
---@param action string
---@return string of AREAS
local function AreaOf(action)
    return action == "HEAL" and "heals" or "dealt"
end

---What the magic of a hit makes with that of one just before it on the same enemy, whoever did that. It uses up both.
---@param row AddonRow
---@return string?
local function ReactionOf(row)
    local colors, school = Addon.SCHOOL_COLORS, row.school
    if not Addon.db.profile.reactions or not row.guid or not school or not colors[school] then return end
    if not Addon.DidSomething(row) then return end
    for back = 0, ROWS - 1 do
        local other = rows[(last - back - 1) % ROWS + 1]
        local before = other.school
        if
            other.guid == row.guid
            and other.at <= row.at
            and row.at - other.at <= LINGERS
            and not other.spent
            and before
            and before ~= school
            and colors[before]
            and Addon.DidSomething(other)
        then
            local reaction = Addon.Reaction(before, school)
            if reaction then
                row.spent, other.spent = true, true
                return reaction
            end
        end
    end
end

---Shows a hit on somebody else.
---@param row AddonRow
local function Present(row)
    local area = AreaOf(row.action)
    local unsure = Addon.db.profile.unsure
    -- One that went while the hit waited is hidden.
    local over = row.over and row.over:IsShown() and row.over or nil
    row.shown = row.mine or not row.plate and unsure ~= Addon.UNSURE.hide
    if row.mine then
        local wallop = row.action == "WOUND" and Addon.IsWallop(row.amount)
        local icon, reaction = Addon.IconOf(row), ReactionOf(row)
        Addon.Present(area, row.action, row.flag, row.amount, row.school, icon, false, wallop, over, reaction)
    elseif row.shown then
        local dim = unsure == Addon.UNSURE.dim
        Addon.Present(area, row.action, row.flag, row.amount, row.school, nil, dim, false, over)
    end
end

---The last hit that did something to a unit, and can be yours.
---@param guid string
---@param since number not before that
---@return AddonRow?
local function LastHitOn(guid, since)
    for back = 0, ROWS - 1 do
        local row = rows[(last - back - 1) % ROWS + 1]
        if row.guid == guid and row.at >= since and not row.foreign and Addon.DidSomething(row) then return row end
    end
end

---The hit you killed a unit with. As that makes it yours, it shows as such when it had not shown yet.
---@param guid string
---@param since number not before that
---@return AddonRow? nil when the game did not tell it
function Addon.KillingHit(guid, since)
    local row = LastHitOn(guid, since)
    if row and not row.shown and (Addon.db.profile.others or not row.plate) then
        row.mine, row.waits = true, nil
        Present(row)
    end
    return row
end

local IN_A_ROW = 4 -- amounts; more is too much to read
---@type table<string, AddonRow> by its unit, the hit nearest to a cast
local nearest = {}

---What a cast of yours did to everybody it hit. An enemy can be hit by something else at that moment, so of each only
---the hit nearest to the cast counts. Hidden amounts can be put in a row, but not added.
---@param at number when it was
---@param school number the spell's
---@return string what "1,830 x4", or "457 + 460" when an amount is hidden; may be hidden itself
---@return number count of enemies
---@return boolean crit all of it
function Addon.HitsAround(at, school)
    wipe(nearest)
    for _, row in ipairs(rows) do
        local off = math.abs(row.at - at)
        if row.mine and off <= AT_ONCE and (row.school or school) == school and Addon.DidSomething(row) then
            local other = nearest[row.unit]
            if not other or off < math.abs(other.at - at) then nearest[row.unit] = row end
        end
    end
    local total, count, hidden, crit, each = 0, 0, false, true, ""
    for _, row in pairs(nearest) do
        each = (count > 0 and each .. " + " or "") .. Addon.Amount(row.amount)
        count, crit = count + 1, crit and row.flag == "CRITICAL"
        if Readable(row.amount) then
            total = total + row.amount
        else
            hidden = true
        end
    end
    if hidden and count <= IN_A_ROW then return each, count, crit end
    return (hidden and "" or Addon.Amount(total) .. " ") .. "x" .. count, count, crit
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

---Keeps a hit on somebody else.
---@param unit string
---@param action string
---@param flag string
---@param amount number
---@param school number?
---@param plate boolean? by a nameplate rather than as your target
---@return AddonRow
local function Keep(unit, action, flag, amount, school, plate)
    last = last % ROWS + 1
    local row = rows[last]
    row.mine, row.shown, row.foreign, row.waits = false, false, false, nil
    row.spent, row.plate, row.at = false, plate or false, GetTime()
    row.unit, row.action, row.flag, row.amount, row.school = unit, action, flag, amount, school
    local guid = UnitGUID(unit)
    row.guid = Readable(guid) and guid or nil
    row.over = Addon.PlateOf(AreaOf(action), unit)
    return row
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
    local row = Keep(unit, action, flag, amount, school, plate)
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
    else
        row.foreign = true
    end
end

---Your target; not when that is you, as the game then tells it twice.
---@param unit string
---@param ... any
local function OnTarget(unit, ...)
    if not Says(UnitIsUnit(unit, "player"), false) then OnOther(unit, ...) end
end

---Somebody with a nameplate, but not your target, which is told by itself: who you fight, and who you heal when that
---shows over nameplates.
---@param unit string
---@param action string
---@param flag string
---@param amount number
---@param school number?
local function OnPlate(unit, action, flag, amount, school)
    local db = Addon.db.profile
    if Says(UnitIsUnit(unit, "target"), true) then return end
    if action == "HEAL" then
        -- The nameplate can be your own.
        if not db.areas.heals.plates or Says(UnitIsUnit(unit, "player"), true) then return end
    else
        local threat = UnitThreatSituation("player", unit)
        local fights = not Readable(threat) or threat
        if not (db.others and fights) then
            -- The dead fight nobody, and are your target no more: it may be the hit you killed them with (Kills.lua).
            if Says(UnitIsDead(unit), false) then Keep(unit, action, flag, amount, school, true) end
            return
        end
    end
    if not db.others then return end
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
