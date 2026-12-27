local _, ns = ...

-- An area and its lines. The game itself moves them: a line gets its way once, when it starts, so nothing here runs
-- per frame. Two frames in each other make a line: the outer one goes its way, and the inner one can bounce or
-- shake on the go (Punch.lua).
--
-- What is the same as a line that was just there is added to it, in its place. A hidden amount cannot be added, so
-- it gets a line of its own.

---@type Addon
local Addon = ns

-- How lines go: up from the bottom, down from the top, out to both sides, or not at all.
Addon.MOTIONS = { up = "up", down = "down", fountain = "fountain", still = "still" }
local MOTIONS = Addon.MOTIONS
Addon.MOST_LINES = 20 -- per area; the oldest makes room
Addon.STRATA = "HIGH"
Addon.DIM = 0.45 -- how much shows of what may be somebody else's

local WIDTH = 160
local ROW = 1.15 -- of the text's size
local MOST_BEHIND = 5 -- how many rows a line can start behind the edge
local FADE = 0.4 -- in seconds, at the end
-- The fountain: how far to the side, when it is at its highest, and how much of that it falls.
local SPRAY, TOP, FALL = 70, 0.4, 0.7
local DOTS = 14 -- that show one way
local DOT, DOT_SIZE = "Interface\\CharacterFrame\\TempPortraitAlphaMask", 6

---@type AddonArea
local Area = {}
Area.__index = Area

---@param area AddonArea
---@return AddonLine
local function NewLine(area)
    local frame = CreateFrame("Frame", nil, area.frame)
    frame:SetSize(WIDTH, 1)
    local body = CreateFrame("Frame", nil, frame)
    body:SetAllPoints(frame)
    local text = body:CreateFontString(nil, "OVERLAY")
    text:SetPoint("CENTER", body, "CENTER", 0, 0)
    local icon = body:CreateTexture(nil, "ARTWORK")
    icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    icon:SetPoint("RIGHT", text, "LEFT", -4, 0)
    local edge = body:CreateTexture(nil, "BACKGROUND")
    edge:SetColorTexture(0, 0, 0, 1)
    edge:SetPoint("TOPLEFT", icon, "TOPLEFT", -1, 1)
    edge:SetPoint("BOTTOMRIGHT", icon, "BOTTOMRIGHT", 1, -1)
    local group = frame:CreateAnimationGroup()
    group:SetToFinalAlpha(true)
    ---@type AddonLine
    local line = {
        frame = frame,
        body = body,
        text = text,
        icon = icon,
        edge = edge,
        group = group,
        side = group:CreateAnimation("Translation"),
        rise = group:CreateAnimation("Translation"),
        drop = group:CreateAnimation("Translation"),
        fade = group:CreateAnimation("Alpha"),
        moves = {},
        number = 0,
        at = 0,
        leaves = 0,
        count = 1,
        from = "BOTTOM",
        y = 0,
        bottom = -1,
        height = 0,
        format = "%s",
        crit = false,
        dim = false,
        wallop = false,
    }
    line.fade:SetFromAlpha(1)
    line.fade:SetToAlpha(0)
    line.fade:SetDuration(FADE)
    group:SetScript("OnFinished", function()
        frame:Hide()
    end)
    return line
end

---Whether it keeps its place when that gets full: crits, wallops and kills do.
---@param what AddonLine|AddonShown
---@return boolean
local function StandsOut(what)
    return (what.crit or what.wallop) and not what.dim
end

---Takes the oldest line away that has to make room: a normal one first, and one that stands out only for another.
---@param area AddonArea
---@param standsOut boolean what comes does
---@param plate Frame? only of those standing over this one, or in the area
---@param standing boolean? only of those standing
---@return boolean made whether there was one
local function MakeRoom(area, standsOut, plate, standing)
    ---@type AddonLine?, AddonLine?
    local normal, any
    for _, line in ipairs(area.lines) do
        if line.frame:IsShown() and (not standing or line.bottom >= 0 and line.plate == plate) then
            if not any or line.number < any.number then any = line end
            if not StandsOut(line) and (not normal or line.number < normal.number) then normal = line end
        end
    end
    local goes = normal or standsOut and any
    if not goes then return false end
    goes.group:Stop()
    goes.frame:Hide()
    return true
end

---A line that is free, or a new one; else the oldest makes room.
---@param area AddonArea
---@param standsOut boolean what comes does
---@return AddonLine? nil when nothing makes room for it
local function FreeLine(area, standsOut)
    for _, line in ipairs(area.lines) do
        if not line.frame:IsShown() then return line end
    end
    if #area.lines >= Addon.MOST_LINES then return MakeRoom(area, standsOut) and FreeLine(area, standsOut) or nil end
    local line = NewLine(area)
    area.lines[#area.lines + 1] = line
    return line
end

---The line of the same that was just there. What has a healer's name is never the same: names can be hidden.
---@param area AddonArea
---@param shown AddonShown
---@param now number
---@return AddonLine?
local function SameLine(area, shown, now)
    local window = Addon.db.profile.merge
    if window == 0 or shown.wallop or shown.healer or not shown.amount or not Addon.Readable(shown.amount) then
        return
    end
    for _, line in ipairs(area.lines) do
        if
            line.frame:IsShown()
            and line.amount
            and now - line.at <= window
            and now <= line.leaves
            and not line.wallop
            and line.action == shown.action
            and line.school == shown.school
            and line.iconFile == shown.icon
            and line.crit == shown.crit
            and line.format == shown.format
            and line.dim == shown.dim
            and line.plate == shown.plate
        then
            return line
        end
    end
end

---The lowest place between the standing lines where a line fits.
---@param area AddonArea
---@param plate Frame? the nameplate it is over
---@param height number the line's
---@return number? bottom nil when it fits nowhere
local function FreePlace(area, plate, height)
    local bottom, highest = 0, area:Settings().distance
    ---@type boolean
    local moved
    repeat
        moved = false
        for _, line in ipairs(area.lines) do
            local top = line.bottom + line.height
            if
                line.bottom >= 0
                and line.frame:IsShown()
                and line.plate == plate
                and line.bottom < bottom + height
                and top > bottom
            then
                bottom, moved = top, true
            end
        end
    until not moved
    -- One alone always fits.
    if bottom == 0 or bottom + height <= highest then return bottom end
end

---Where a line that stands still goes; what is there makes room when it has to.
---@param area AddonArea
---@param plate Frame?
---@param height number
---@param standsOut boolean
---@return number? bottom nil when nothing makes room for it
local function Stand(area, plate, height, standsOut)
    repeat
        local bottom = FreePlace(area, plate, height)
        if bottom then return bottom end
    until not MakeRoom(area, standsOut, plate, true)
end

---How far behind the edge a line starts so that it does not cover the one before: they all go at one speed.
---@param area AddonArea
---@param from Frame the area's, or a nameplate
---@param height number the line's
---@param speed number
---@param now number
---@return number
local function Behind(area, from, height, speed, now)
    local wait = math.min(math.max(0, (area.free[from] or 0) - now), MOST_BEHIND * height / speed)
    area.free[from] = now + wait + height / speed
    return wait * speed
end

---Hangs a line where it starts: in the area, or over its nameplate as if the area stood there. From the nameplate's
---middle, as that is also the middle of what ElvUI puts on it, whatever the size of either.
---@param area AddonArea
---@param line AddonLine
local function Hang(area, line)
    line.frame:ClearAllPoints()
    if line.plate then
        local db = area:Settings()
        local high = line.from == "TOP" and db.distance or 0
        line.frame:SetPoint(line.from, line.plate, "CENTER", db.overX, db.overY + line.y + high)
    else
        line.frame:SetPoint(line.from, area.frame, line.from, 0, line.y)
    end
end

---Sends a line on its way.
---@param area AddonArea
---@param line AddonLine
---@param now number
local function Launch(area, line, now)
    local db = area:Settings()
    local seconds, distance, height = db.seconds, db.distance, line.height
    local edge, y, side, rise, drop = "BOTTOM", 0, 0, 0, 0
    local from = line.plate or area.frame
    if db.motion == MOTIONS.still then
        y = line.bottom
    elseif db.motion == MOTIONS.fountain then
        area.left = not area.left
        side = (area.left and -1 or 1) * SPRAY * (0.6 + 0.4 * math.random())
        rise, drop = distance, -FALL * distance
    elseif db.motion == MOTIONS.down then
        edge, rise = "TOP", -distance
        y = Behind(area, from, height, distance / seconds, now)
    else
        rise = distance
        y = -Behind(area, from, height, distance / seconds, now)
    end
    line.from, line.y = edge, y
    Hang(area, line)
    line.frame:SetHeight(height)
    -- Without a drop it rises all the way.
    local high = drop == 0 and seconds or seconds * TOP
    line.side:SetOffset(side, 0)
    line.side:SetDuration(seconds)
    line.rise:SetOffset(0, rise)
    line.rise:SetDuration(high)
    line.rise:SetSmoothing(drop == 0 and "NONE" or "OUT")
    line.drop:SetOffset(0, drop)
    line.drop:SetStartDelay(high)
    line.drop:SetDuration(seconds - high)
    line.drop:SetSmoothing("IN")
    line.fade:SetStartDelay(seconds - FADE)
    line.leaves = now + seconds - 2 * FADE
    line.frame:SetAlpha(1) -- the last time it went, it faded out
    line.frame:Show()
    line.group:Play()
end

---The area's own settings.
---@return AddonAreaSettings
function Area:Settings()
    return Addon.db.profile.areas[self.key]
end

---Puts dots along one way that lines go, fainter towards its end.
---@param first number of the dots
---@param side number how far it goes to the side
function Area:DrawWay(first, side)
    local db = self:Settings()
    for index = 0, DOTS - 1 do
        local dot = self.dots[first + index]
        if not dot then
            dot = self.frame:CreateTexture(nil, "BACKGROUND")
            dot:SetTexture(DOT)
            dot:SetSize(DOT_SIZE, DOT_SIZE)
            self.dots[first + index] = dot
        end
        local part = index / (DOTS - 1) -- of the time
        local high = part
        if db.motion == MOTIONS.down then
            high = 1 - part
        elseif db.motion == MOTIONS.fountain then
            local before, after = 1 - part / TOP, (part - TOP) / (1 - TOP)
            high = part < TOP and 1 - before * before or 1 - FALL * after * after
        end
        dot:SetPoint("CENTER", self.frame, "BOTTOM", side * part, high * db.distance)
        dot:SetAlpha(1 - 0.7 * part)
        dot:Show()
    end
end

---Shows the way the lines go, in dots, or hides it.
---@param on boolean
function Area:ShowWay(on)
    self.shows = on
    for _, dot in ipairs(self.dots) do
        dot:ClearAllPoints()
        dot:Hide()
    end
    local motion = self:Settings().motion
    if not on or motion == MOTIONS.still then return end
    local fountain = motion == MOTIONS.fountain
    self:DrawWay(1, fountain and -SPRAY or 0)
    if fountain then self:DrawWay(1 + DOTS, SPRAY) end
end

---As large as the way its lines go.
function Area:Fit()
    self.frame:SetSize(WIDTH, self:Settings().distance)
    if self.shows then self:ShowWay(true) end
end

---A nameplate goes: its lines go on in the area, and nothing is added to them. They cannot stay where they are, as the
---game raises an error when an addon measures what hangs from a nameplate.
---@param plate Frame
function Area:LetGo(plate)
    self.free[plate] = nil
    for _, line in ipairs(self.lines) do
        if line.plate == plate and line.frame:IsShown() then
            line.plate, line.leaves = nil, 0
            Hang(self, line)
        end
    end
end

---Shows something, on a line of its own or with the same that was just there.
---@param shown AddonShown
function Area:Show(shown)
    local now = GetTime()
    local line = SameLine(self, shown, now)
    if line then
        line.at, line.count = now, line.count + 1
        line.amount = line.amount + shown.amount
        line.text:SetFormattedText(line.format .. " x%d", Addon.Amount(line.amount), line.count)
        return
    end
    local db, standsOut = self:Settings(), StandsOut(shown)
    local size = db.size * shown.scale
    ---@type number?
    local bottom = -1
    if db.motion == MOTIONS.still then bottom = Stand(self, shown.plate, size * ROW, standsOut) end
    line = bottom and FreeLine(self, standsOut) or nil
    if not line then return end
    line.bottom, line.height = bottom, size * ROW
    self.number = self.number + 1
    line.number, line.at, line.count = self.number, now, 1
    line.action, line.school, line.format, line.crit, line.dim, line.wallop =
        shown.action, shown.school, shown.format, shown.crit, shown.dim, shown.wallop
    line.plate = shown.plate
    line.amount = shown.amount and Addon.Readable(shown.amount) and shown.amount or nil
    Addon.SetFont(line.text, size, shown, self.key)
    local said, healer = shown.word or Addon.Amount(shown.amount --[[@as number]]), shown.healer --[[@as string]]
    line.text:SetFormattedText(shown.format, said, healer)
    line.text:SetTextColor(shown.r, shown.g, shown.b)
    line.iconFile = shown.icon
    line.icon:SetShown(shown.icon ~= nil)
    line.edge:SetShown(shown.icon ~= nil)
    if shown.icon then
        line.icon:SetTexture(shown.icon)
        line.icon:SetSize(size, size)
    end
    line.body:SetAlpha(shown.dim and Addon.DIM or 1)
    Launch(self, line, now)
    Addon.Punch(line, shown)
end

function Addon:SetupAreas()
    self.areas = {}
    for _, key in ipairs(self.AREAS) do
        local frame = CreateFrame("Frame", self.Global(key:sub(1, 1):upper() .. key:sub(2)), UIParent)
        frame:SetFrameStrata(Addon.STRATA)
        ---@type AddonArea
        local area = setmetatable({
            key = key,
            frame = frame,
            lines = {},
            number = 0,
            free = {},
            left = false,
            dots = {},
        }, Area)
        self.areas[key] = area
    end
end
