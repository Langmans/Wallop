local _, ns = ...

-- What stands out: a crit, and a wallop, which is a hit far above your average. The average follows your last
-- hits, so it goes along with your level, your gear and what you fight. Each hit counts for as much as it does
-- (squares over average), or the small ticks of a spell would make a wallop of all else.

---@type Addon
local Addon = ns
local Alive = LibStub("LibComeAlive-1.0") --[[@as LibComeAlive]]

Addon.NO_MOVE = "none"

local KNOWN = 10 -- after so many hits there is an average
local WEIGHT = 0.1 -- of one hit in it
local SECONDS = 0.5 -- that a move takes
local average, squares, hits = 0, 0, 0

---Tells whether a hit of yours is a wallop, and counts it in your average.
---@param amount number may be hidden
---@return boolean
function Addon.IsWallop(amount)
    if not Addon.Readable(amount) or amount == 0 then return false end
    local db = Addon.db.profile
    ---@type boolean
    local is = db.wallops and hits >= KNOWN and amount >= squares / average * db.wallop
    hits = hits + 1
    -- The first ones all weigh the same.
    local weight = math.max(WEIGHT, 1 / hits)
    average = average + (amount - average) * weight
    squares = squares + (amount * amount - squares) * weight
    return is
end

---Has a line come in with the move for a crit or a wallop, or with none. A dimmed one has none: a move brings a line
---to its full light.
---@param line AddonLine
---@param shown AddonShown
function Addon.Punch(line, shown)
    if line.entered then line.entered:Stop() end
    line.entered = nil
    if shown.dim then return end
    local db = Addon.db.profile
    local name = shown.wallop and db.wallopMove or (shown.crit or shown.reacts) and db.critMove or Addon.NO_MOVE
    if name == Addon.NO_MOVE then return end
    -- A group is never freed, so each line makes one per move and keeps it.
    line.moves[name] = line.moves[name] or Alive:Entrance(line.body, name, SECONDS)
    line.entered = line.moves[name]
    if line.entered then line.entered:Play() end
end
