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
Addon.DIM = 0.45 -- how much shows of what may be somebody else's

local WIDTH = 160
local ROW = 1.15 -- of the text's size
local MOST_BEHIND = 5 -- how many rows a line can start behind the edge
local FADE = 0.4 -- in seconds, at the end
local SPRAY, TOP = 70, 0.4 -- the fountain: how far to the side, and when it is at its highest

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
        row = -1,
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

---A line that is free, a new one, or else the one that has been there longest.
---@param area AddonArea
---@return AddonLine
local function FreeLine(area)
    local oldest
    for _, line in ipairs(area.lines) do
        if not line.frame:IsShown() then return line end
        if not oldest or line.number < oldest.number then oldest = line end
    end
    if oldest and #area.lines >= Addon.MOST_LINES then
        oldest.group:Stop()
        return oldest
    end
    local line = NewLine(area)
    area.lines[#area.lines + 1] = line
    return line
end

---The line of the same that was just there.
---@param area AddonArea
---@param shown AddonShown
---@param now number
---@return AddonLine?
local function SameLine(area, shown, now)
    local window = Addon.db.profile.merge
    if window == 0 or shown.wallop or not shown.amount or not Addon.Readable(shown.amount) then return end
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
            and line.dim == shown.dim
            and line.plate == shown.plate
        then
            return line
        end
    end
end

---The lowest row no standing line is on; the first when all are taken.
---@param area AddonArea
---@param plate Frame? the nameplate it is over
---@param rows number
---@return number from 0
local function FreeRow(area, plate, rows)
    for row = 0, rows - 1 do
        local taken = false
        for _, line in ipairs(area.lines) do
            taken = taken or line.frame:IsShown() and line.row == row and line.plate == plate
        end
        if not taken then return row end
    end
    return 0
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

---Sends a line on its way.
---@param area AddonArea
---@param line AddonLine
---@param size number
---@param now number
local function Launch(area, line, size, now)
    local db = area:Settings()
    local seconds, distance = db.seconds, db.distance
    local height = size * ROW
    local edge, y, side, rise, drop = "BOTTOM", 0, 0, 0, 0
    local plate = line.plate
    local from = plate or area.frame
    line.row = -1
    if db.motion == MOTIONS.still then
        local normal = db.size * ROW
        line.row = FreeRow(area, plate, math.max(1, math.floor(distance / normal)))
        y = line.row * normal
    elseif db.motion == MOTIONS.fountain then
        area.left = not area.left
        side = (area.left and -1 or 1) * SPRAY * (0.6 + 0.4 * math.random())
        rise, drop = distance, -0.7 * distance
    elseif db.motion == MOTIONS.down then
        edge, rise = "TOP", -distance
        y = Behind(area, from, height, distance / seconds, now)
    else
        rise = distance
        y = -Behind(area, from, height, distance / seconds, now)
    end
    line.frame:ClearAllPoints()
    if plate then
        -- As if the area stood on it.
        line.frame:SetPoint(edge, plate, "TOP", 0, y + (edge == "TOP" and distance or 0))
    else
        line.frame:SetPoint(edge, area.frame, edge, 0, y)
    end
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

---As large as the way its lines go.
function Area:Fit()
    self.frame:SetSize(WIDTH, self:Settings().distance)
end

---A nameplate goes: its lines stay where they are, and nothing is added to them.
---@param plate Frame
function Area:LetGo(plate)
    self.free[plate] = nil
    for _, line in ipairs(self.lines) do
        if line.plate == plate and line.frame:IsShown() then
            local frame = line.frame
            local x, y = frame:GetCenter()
            frame:ClearAllPoints()
            -- The game may keep to itself where a nameplate is.
            if x and Addon.Readable(x) then
                frame:SetPoint("CENTER", UIParent, "BOTTOMLEFT", x, y)
            else
                frame:SetPoint("CENTER", self.frame)
            end
            line.plate, line.leaves, line.row = nil, 0, -1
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
    line = FreeLine(self)
    self.number = self.number + 1
    line.number, line.at, line.count = self.number, now, 1
    line.action, line.school, line.format, line.crit, line.dim, line.wallop =
        shown.action, shown.school, shown.format, shown.crit, shown.dim, shown.wallop
    line.plate = shown.plate
    line.amount = shown.amount and Addon.Readable(shown.amount) and shown.amount or nil
    local size = self:Settings().size * shown.scale
    Addon.SetFont(line.text, size)
    line.text:SetFormattedText(shown.format, shown.word or Addon.Amount(shown.amount --[[@as number]]))
    line.text:SetTextColor(shown.r, shown.g, shown.b)
    line.iconFile = shown.icon
    line.icon:SetShown(shown.icon ~= nil)
    line.edge:SetShown(shown.icon ~= nil)
    if shown.icon then
        line.icon:SetTexture(shown.icon)
        line.icon:SetSize(size, size)
    end
    line.body:SetAlpha(shown.dim and Addon.DIM or 1)
    Launch(self, line, size, now)
    Addon.Punch(line, shown)
end

function Addon:SetupAreas()
    self.areas = {}
    for _, key in ipairs(self.AREAS) do
        local frame = CreateFrame("Frame", self.Global(key:sub(1, 1):upper() .. key:sub(2)), UIParent)
        frame:SetFrameStrata("HIGH")
        ---@type AddonArea
        local area = setmetatable({ key = key, frame = frame, lines = {}, number = 0, free = {}, left = false }, Area)
        self.areas[key] = area
    end
end
