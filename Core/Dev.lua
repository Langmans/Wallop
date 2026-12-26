--@debug@
local _, ns = ...

-- Screenshots for development: the first time each kind of moment from the in-game checks happens,
-- a grey chat line says which, then one screenshot. The whole file is a --@debug@ block, so only a
-- copy straight from the repository has it; off until switched on, English only. A new kind is a
-- hook on one of the addon's own methods (or its messages) that calls Notice, then Flush.

---@type Addon
local Addon = ns

local SHOT_DELAY = 0.3 -- seconds for the game to draw what changed before the screenshot
local SHOT_GAP = 2 -- seconds at least between two screenshots
local lastShot = -SHOT_GAP
-- The kinds noticed in the moment being looked at, for one screenshot together.
---@type string[]
local pending = {}

---The saved development data, made on first use.
---@return AddonDevData
local function Dev()
    local global = Addon.db.global
    global.dev = global.dev or { on = false, shots = {} }
    return global.dev
end

---The screenshot itself. C_Timer.After takes only a Lua function, not the client's Screenshot.
local function TakeScreenshot()
    Screenshot()
end

---Notes a kind for this moment's screenshot, when switched on and not shot yet.
---@param kind string
local function Notice(kind)
    local dev = Dev()
    if not dev.on or dev.shots[kind] then return end
    pending[#pending + 1] = kind
end

---One screenshot for the kinds noticed, each said in chat first. Within SHOT_GAP of the last one
---there is none, and the kinds stay unmarked, so they are shot the next time.
local function Flush()
    if #pending == 0 then return end
    if GetTime() - lastShot < SHOT_GAP then
        wipe(pending)
        return
    end
    local shots = Dev().shots
    for _, kind in ipairs(pending) do
        shots[kind] = date("%Y-%m-%d %H:%M:%S")
        print("|cff888888[" .. Addon.NAME .. " dev] " .. kind .. "|r")
        Addon.Log("dev", kind)
    end
    wipe(pending)
    lastShot = GetTime()
    C_Timer.After(SHOT_DELAY, TakeScreenshot)
end

hooksecurefunc(Addon, "OpenOptions", function()
    if not LibStub("AceConfigDialog-3.0").OpenFrames[Addon.NAME] then return end
    Notice("options window")
    Flush()
end)

---As Addon.Present.
---@param key string
---@param _ string
---@param flag string
---@param amount number
---@param _school number?
---@param _icon (string|number)?
---@param dim boolean?
---@param wallop boolean?
---@param plate Frame?
local function OnPresent(key, _, flag, amount, _school, _icon, dim, wallop, plate)
    if not Dev().on or Addon:IsTesting() then return end
    if plate then Notice(key .. " over a nameplate") end
    if key == "kills" then
        Notice(key)
    elseif not Addon.Readable(amount) then
        Notice("hidden amount")
    elseif dim then
        Notice("unsure")
    elseif wallop then
        Notice("wallop")
    elseif flag == "CRITICAL" then
        Notice("crit")
    else
        Notice(key)
    end
    Flush()
end
hooksecurefunc(Addon, "Present", OnPresent)

hooksecurefunc(
    Addon,
    "Say",
    ---@param key string
    function(key)
        if Addon:IsTesting() then return end
        Notice(key)
        Flush()
    end
)

---The switch and the forget button, a box on the general options page.
---@return table
function Addon:DevOptions()
    return {
        type = "group",
        inline = true,
        name = "Development",
        order = 100,
        args = {
            on = {
                type = "toggle",
                name = "Dev screenshots",
                desc = "A screenshot the first time each kind of moment from the in-game checks happens. Repository copies only.",
                order = 1,
                get = function()
                    return Dev().on
                end,
                ---@param _ table AceConfig's info
                ---@param value boolean
                set = function(_, value)
                    Dev().on = value
                end,
            },
            forget = {
                type = "execute",
                name = "Forget the screenshots taken",
                order = 2,
                func = function()
                    wipe(Dev().shots)
                end,
            },
        },
    }
end
--@end-debug@
