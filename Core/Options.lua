local addonName, ns = ...

-- The options, in the game's own AddOns settings and in a window of their own (`options` of the
-- slash command): the general page, then Profiles.

---@type Addon
local Addon = ns
local L = Addon.L
---@type LibSharedMedia-3.0
local LSM = LibStub("LibSharedMedia-3.0")
local Alive = LibStub("LibComeAlive-1.0") --[[@as LibComeAlive]]

-- The entries of AceDBOptions' own Profiles page. AceDBOptions hands every addon the same args
-- table, and other addons write into it, so only these are copied.
local PROFILE_OPTIONS = {
    "desc",
    "descreset",
    "reset",
    "current",
    "choosedesc",
    "new",
    "choose",
    "copydesc",
    "copyfrom",
    "deldesc",
    "delete",
}

-- The options' own window: the size it opens at and the least it can be dragged to. AceGUI's
-- frames are shared between addons, so its own least size comes back when the window closes.
local WINDOW_WIDTH, WINDOW_HEIGHT = 560, 520
local MIN_WIDTH, MIN_HEIGHT = 460, 400
local ACEGUI_MIN_WIDTH, ACEGUI_MIN_HEIGHT = 400, 200

-- The AceGUI frames the window has been on, each hooked once.
---@type table<Frame, true>
local hookedFrames = {}

---Gives a frame the window closed on back AceGUI's own least size.
---@param frame Frame
local function ResetBounds(frame)
    frame:SetResizeBounds(ACEGUI_MIN_WIDTH, ACEGUI_MIN_HEIGHT)
end

---The Profiles page: AceDBOptions' group with a copy of only its own entries.
---@return table
local function ProfileOptions()
    local shared = LibStub("AceDBOptions-3.0"):GetOptionsTable(Addon.db)
    -- GetOptionsTable always sets args.
    local sharedArgs = shared.args --[[@as table<string, AceConfig.OptionsTable>]]
    ---@type table<string, AceConfig.OptionsTable>
    local args = {}
    for _, key in ipairs(PROFILE_OPTIONS) do
        args[key] = sharedArgs[key]
    end
    return { type = "group", name = shared.name, desc = shared.desc, handler = shared.handler, order = 100, args = args }
end

---An option kept in the profile under its own name.
---@param option table
---@return table option
local function Setting(option)
    ---@param info table AceConfig's
    ---@return boolean|number|string
    option.get = function(info)
        return Addon.db.profile[info[#info]] --[[@as boolean|number|string]]
    end
    ---@param info table AceConfig's
    ---@param value boolean|number|string
    option.set = function(info, value)
        Addon:Set(info[#info], value)
    end
    return option
end

---An option of one area, which is the group it is in.
---@param option table
---@return table option
local function AreaSetting(option)
    ---@param info table AceConfig's
    ---@return boolean|number|string
    option.get = function(info)
        return Addon.db.profile.areas[info[#info - 1]][info[#info]] --[[@as boolean|number|string]]
    end
    ---@param info table AceConfig's
    ---@param value boolean|number|string
    option.set = function(info, value)
        Addon:SetArea(info[#info - 1], info[#info], value)
    end
    return option
end

---Has an option show at once what it does (Test.lua).
---@param option table
---@param up number? how many groups up the name of what to show is; 0 for the option's own
---@return table option
local function Shows(option, up)
    ---@type fun(info: table, value: boolean|number|string)
    local set = option.set
    ---@param info table AceConfig's
    ---@param value boolean|number|string
    option.set = function(info, value)
        set(info, value)
        Addon.ShowChange(info[#info - (up or 0)])
    end
    return option
end

---Adds to an area's box what is about nameplates.
---@param area "dealt"|"heals"
---@param args table<string, table> the box's
---@param name string of the switch
---@param desc string
local function AddPlates(area, args, name, desc)
    ---@return boolean
    local function isOff()
        return not Addon.db.profile.areas[area].plates
    end
    args.plates = AreaSetting({ type = "toggle", name = name, desc = desc, order = 7, width = "full" })
    args.place = {
        type = "execute",
        name = L.OVER,
        desc = L.OVER_DESC,
        order = 8,
        hidden = isOff,
        ---@return boolean
        disabled = function()
            return InCombatLockdown()
        end,
        func = function()
            Addon.TogglePlacing(area)
        end,
    }
    args.overX = AreaSetting({
        type = "range",
        name = L.OVER_X,
        order = 9,
        min = -Addon.OVER_SIDE,
        max = Addon.OVER_SIDE,
        step = 1,
        hidden = isOff,
    })
    args.overY = AreaSetting({
        type = "range",
        name = L.OVER_Y,
        desc = L.OVER_Y_DESC,
        order = 10,
        min = -Addon.OVER_LOW,
        max = Addon.OVER_HIGH,
        step = 1,
        hidden = isOff,
    })
end

---@param name string
---@param order number
---@param args table<string, table>
---@return table option
local function Box(name, order, args)
    return { type = "group", inline = true, name = name, order = order, args = args }
end

---@param name string
---@param order number
---@return table option
local function Color(name, order)
    return {
        type = "color",
        name = name,
        order = order,
        ---@param info table AceConfig's
        ---@return number, number, number
        get = function(info)
            local color = Addon.db.profile.colors[info[#info]]
            return color[1], color[2], color[3]
        end,
        ---@param info table AceConfig's
        ---@param r number
        ---@param g number
        ---@param b number
        set = function(info, r, g, b)
            Addon.db.profile.colors[info[#info]] = { r, g, b }
        end,
    }
end

---What there is of LibSharedMedia's, by name.
---@param kind string
---@return table<string, string>
local function Media(kind)
    ---@type table<string, string>
    local names = {}
    for _, name in ipairs(LSM:List(kind)) do
        names[name] = name
    end
    return names
end

---How a line comes in, with "nothing" on top.
---@param name string
---@param order number
---@return table option
local function MoveChoice(name, order)
    return Setting({
        type = "select",
        name = name,
        order = order,
        ---@return table<string, string>
        values = function()
            local names = Alive:Entrances()
            names[Addon.NO_MOVE] = L.NO_MOVE
            return names
        end,
        ---@return string[]
        sorting = function()
            ---@type string[]
            local names = {}
            for move in pairs(Alive:Entrances()) do
                names[#names + 1] = move
            end
            table.sort(names)
            table.insert(names, 1, Addon.NO_MOVE)
            return names
        end,
    })
end

---What moves the areas, when there is more than one way.
---@return table option
local function MoverChoice()
    local lib = LibStub("LibPutItThere-1.0") --[[@as LibPutItThere]]
    return {
        type = "select",
        name = L.MOVER,
        desc = L.MOVER_DESC,
        order = 4,
        confirm = true,
        confirmText = L.MOVER_CONFIRM,
        ---@return table<string, string>
        values = function()
            ---@type table<string, string>
            local values = {}
            for _, way in ipairs(lib:GetWays()) do
                values[way] = lib.names[way]
            end
            return values
        end,
        ---@return boolean
        hidden = function()
            return #lib:GetWays() < 2
        end,
        ---@return string?
        get = function()
            return Addon.places.dealt.way
        end,
        ---@param _ table AceConfig's info
        ---@param way LibPutItThereWay
        set = function(_, way)
            Addon:Set("mover", way)
            C_UI.Reload()
        end,
    }
end

---Hides some of the game's own numbers.
---@param name string
---@param order number
---@return table option
local function GameTextOption(name, order)
    return {
        type = "toggle",
        name = name,
        desc = L.GAME_DESC,
        order = order,
        width = "full",
        ---@return boolean
        disabled = function()
            return InCombatLockdown()
        end,
        ---@param info table AceConfig's
        ---@return boolean
        get = function(info)
            return Addon:IsGameTextOff(info[#info])
        end,
        ---@param info table AceConfig's
        ---@param off boolean
        set = function(info, off)
            Addon:SetGameTextOff(info[#info], off)
        end,
    }
end

---@return table<string, table>
local function GeneralOptions()
    return {
        desc = { type = "description", name = C_AddOns.GetAddOnMetadata(Addon.NAME, "Notes"), order = 1 },
        test = {
            type = "execute",
            name = L.TEST,
            desc = L.TEST_DESC,
            order = 2,
            func = function()
                Addon:ToggleTest()
            end,
        },
        mover = MoverChoice(),
        which = Box(L.WHICH, 5, {
            unsure = Setting({
                type = "select",
                name = L.UNSURE,
                desc = L.UNSURE_DESC,
                order = 1,
                values = { dim = L.UNSURE_DIM, show = L.UNSURE_SHOW, hide = L.UNSURE_HIDE },
                sorting = { "dim", "show", "hide" },
            }),
            others = Setting({ type = "toggle", name = L.OTHERS, desc = L.OTHERS_DESC, order = 2, width = "full" }),
            misses = Setting({ type = "toggle", name = L.MISSES, order = 3, width = "full" }),
            power = Setting({ type = "toggle", name = L.POWER, order = 4, width = "full" }),
            least = Setting({
                type = "range",
                name = L.LEAST,
                desc = L.LEAST_DESC,
                order = 5,
                min = 0,
                max = 1000,
                step = 5,
            }),
            merge = Setting({
                type = "range",
                name = L.MERGE,
                desc = L.MERGE_DESC,
                order = 6,
                min = 0,
                max = 1.5,
                step = 0.1,
            }),
        }),
        game = Box(L.GAME, 6, {
            enemies = GameTextOption(L.GAME_ENEMIES, 1),
            you = GameTextOption(L.GAME_YOU, 2),
        }),
        -- Only in a copy straight from the repository (Core\Dev.lua).
        dev = Addon.DevOptions and Addon:DevOptions() or nil,
    }
end

local SAME = "" -- of a font: the one the others have

---The font for one kind of hit, with that of the others on top.
---@param name string
---@param order number
---@return table option
local function FontChoice(name, order)
    return {
        type = "select",
        dialogControl = "TakeYourPick-Font",
        name = name,
        order = order,
        ---@return table<string, string>
        values = function()
            local fonts = Media("font")
            fonts[SAME] = L.FONT_SAME
            return fonts
        end,
        ---@return string[]
        sorting = function()
            ---@type string[]
            local fonts = { SAME }
            for _, font in ipairs(LSM:List("font")) do
                fonts[#fonts + 1] = font
            end
            return fonts
        end,
        ---@param info table AceConfig's
        ---@return string
        get = function(info)
            return Addon.db.profile.fonts[info[#info]] or SAME
        end,
        ---@param info table AceConfig's
        ---@param font string
        set = function(info, font)
            Addon:SetFontFor(info[#info], font ~= SAME and font or nil)
        end,
    }
end

---@return table<string, table>
local function FontOptions()
    ---@type table<string, table>
    local options = {
        crit = FontChoice(L.SOUND_CRIT, 1),
        wallop = FontChoice(L.SOUND_WALLOP, 2),
        kills = FontChoice(L.SOUND_KILL, 3),
    }
    for mask, key in pairs(Addon.SCHOOL_NAMES) do
        options[key] = FontChoice(C_Spell.GetSchoolString(mask) or key, 3 + mask)
    end
    return options
end

---@return table<string, table>
local function LookOptions()
    return {
        text = Box(L.TEXT, 1, {
            font = {
                type = "select",
                dialogControl = "TakeYourPick-Font",
                name = L.FONT,
                order = 1,
                values = function()
                    return Media("font")
                end,
                ---@return string
                get = function()
                    return Addon.db.profile.font or Addon.DefaultFont()
                end,
                ---@param _ table AceConfig's info
                ---@param font string
                set = function(_, font)
                    Addon:Set("font", font)
                end,
            },
            outline = Setting({
                type = "select",
                name = L.OUTLINE,
                order = 2,
                values = { none = L.OUTLINE_NONE, thin = L.OUTLINE_THIN, thick = L.OUTLINE_THICK },
                sorting = { "none", "thin", "thick" },
            }),
            shortFrom = Setting({
                type = "select",
                name = L.SHORT,
                desc = L.SHORT_DESC,
                order = 3,
                values = { [0] = L.SHORT_NEVER, [1000] = L.SHORT_THOUSAND, [10000] = L.SHORT_TEN_THOUSAND },
                sorting = { 0, 1000, 10000 },
            }),
            icons = Setting({ type = "toggle", name = L.ICONS, order = 4, width = 1.5 }),
        }),
        crits = Box(L.CRITS, 2, {
            critSize = Shows(Setting({
                type = "range",
                name = L.CRIT_SIZE,
                desc = L.CRIT_SIZE_DESC,
                order = 1,
                min = 1,
                max = 3,
                step = 0.1,
            })),
            critMove = Shows(MoveChoice(L.CRIT_MOVE, 2)),
            wallops = Setting({ type = "toggle", name = L.WALLOPS, desc = L.WALLOPS_DESC, order = 3, width = "full" }),
            wallop = Setting({ type = "range", name = L.WALLOP, order = 4, min = 1.5, max = 10, step = 0.5 }),
            wallopMove = Shows(MoveChoice(L.WALLOP_MOVE, 5)),
            reactions = Setting({
                type = "toggle",
                name = L.REACTIONS,
                desc = L.REACTIONS_DESC,
                order = 6,
                width = "full",
            }),
        }),
        colors = Box(L.COLORS, 3, {
            schools = Setting({ type = "toggle", name = L.SCHOOLS, order = 1, width = "full" }),
            dealt = Color(L.DEALT, 2),
            taken = Color(L.TAKEN, 3),
            heal = Color(L.HEAL, 4),
            power = Color(L.POWER_COLOR, 5),
            miss = Color(L.MISS, 6),
            kills = Color(L.KILLS, 7),
            buff = Color(L.BUFF, 8),
            debuff = Color(L.DEBUFF, 9),
        }),
        schoolColors = Addon.schools:Options(4),
        fonts = Box(L.FONTS, 5, FontOptions()),
    }
end

---The sound for something.
---@param name string
---@param order number
---@return table option
local function SoundChoice(name, order)
    return {
        type = "select",
        dialogControl = "TakeYourPick-Sound",
        name = name,
        order = order,
        width = 1.5,
        values = function()
            return Media("sound")
        end,
        ---@param info table AceConfig's
        ---@return string
        get = function(info)
            return Addon.db.profile.sounds[info[#info]]
        end,
        ---@param info table AceConfig's
        ---@param sound string
        set = function(info, sound)
            Addon:SetSound(info[#info], sound)
        end,
    }
end

---The buffs that can have a sound, a switch each, and a box to add one.
---@return table<string, table>
local function BuffOptions()
    ---@type table<string, table>
    local options = {
        desc = { type = "description", name = L.BUFFS_DESC, order = 1 },
        add = {
            type = "input",
            name = L.BUFFS_ADD,
            desc = L.BUFFS_ADD_DESC,
            order = 1000,
            width = 1.5,
            ---@param _ table AceConfig's info
            ---@param text string
            ---@return boolean|string
            validate = function(_, text)
                return Addon.FindSpell(text) and true or L.BUFFS_UNKNOWN
            end,
            ---@param _ table AceConfig's info
            ---@param text string
            set = function(_, text)
                Addon:SetBuff(Addon.FindSpell(text) --[[@as number]], true)
            end,
        },
    }
    for spell in pairs(Addon.db.profile.buffs) do
        local icon = C_Spell.GetSpellTexture(spell)
        options["buff" .. spell] = {
            type = "toggle",
            name = ("|T%s:16|t %s"):format(icon or "", C_Spell.GetSpellName(spell) or spell),
            order = 2,
            ---@return boolean
            get = function()
                return Addon.db.profile.buffs[spell]
            end,
            ---@param _ table AceConfig's info
            ---@param on boolean
            set = function(_, on)
                Addon:SetBuff(spell, on)
            end,
        }
    end
    return options
end

---@return table<string, table>
local function SoundOptions()
    return {
        desc = { type = "description", name = L.SOUNDS_DESC, order = 1 },
        crit = SoundChoice(L.SOUND_CRIT, 2),
        wallop = SoundChoice(L.SOUND_WALLOP, 3),
        kill = SoundChoice(L.SOUND_KILL, 4),
        buff = SoundChoice(L.SOUND_BUFF, 5),
        buffs = Box(L.BUFFS, 6, BuffOptions()),
    }
end

---A box per area.
---@return table<string, table>
local function AreaOptions()
    ---@type table<string, table>
    local boxes = {}
    for order, key in ipairs(Addon.AREAS) do
        boxes[key] = Box(Addon.AREA_NAMES[key], order, {
            on = AreaSetting({ type = "toggle", name = L.ON, order = 1 }),
            motion = Shows(
                AreaSetting({
                    type = "select",
                    name = L.MOTION,
                    order = 2,
                    values = {
                        up = L.MOTION_UP,
                        down = L.MOTION_DOWN,
                        fountain = L.MOTION_FOUNTAIN,
                        still = L.MOTION_STILL,
                    },
                    sorting = { "up", "down", "fountain", "still" },
                }),
                1
            ),
            size = Shows(AreaSetting({ type = "range", name = L.SIZE, order = 3, min = 8, max = 60, step = 1 }), 1),
            seconds = Shows(
                AreaSetting({ type = "range", name = L.SECONDS, order = 4, min = 0.8, max = 5, step = 0.1 }),
                1
            ),
            distance = Shows(
                AreaSetting({ type = "range", name = L.DISTANCE, order = 5, min = 40, max = 500, step = 10 }),
                1
            ),
            move = {
                type = "execute",
                name = L.MOVE,
                desc = L.MOVE_DESC,
                order = 6,
                ---@return boolean
                hidden = function()
                    return not Addon.places[key]:CanToggle()
                end,
                func = function()
                    Addon.places[key]:Toggle()
                end,
            },
        })
    end
    AddPlates("dealt", boxes.dealt.args, L.PLATES, L.PLATES_DESC)
    AddPlates("heals", boxes.heals.args, L.PLATES_HEALS, L.PLATES_HEALS_DESC)
    boxes.heals.args.healers =
        Setting({ type = "toggle", name = L.HEALERS, desc = L.HEALERS_DESC, order = 20, width = "full" })
    boxes.kills.args.ko = Setting({ type = "toggle", name = L.KO_TOO, desc = L.KO_DESC, order = 7, width = "full" })
    boxes.auras.args.debuffs = Setting({ type = "toggle", name = L.DEBUFFS, order = 7 })
    boxes.auras.args.fades = Setting({ type = "toggle", name = L.FADES_TOO, order = 8 })
    return boxes
end

---@return table
function Addon:GetOptionsTable()
    return {
        type = "group",
        name = addonName,
        childGroups = "tab",
        args = {
            general = { type = "group", name = L.GENERAL, order = 1, args = GeneralOptions() },
            areas = { type = "group", name = L.AREAS, order = 2, args = AreaOptions() },
            look = { type = "group", name = L.LOOK, order = 3, args = LookOptions() },
            sounds = { type = "group", name = L.SOUNDS, order = 4, args = SoundOptions() },
            profiles = ProfileOptions(),
        },
    }
end

function Addon:SetupOptions()
    LibStub("AceConfig-3.0"):RegisterOptionsTable(addonName, function()
        return self:GetOptionsTable()
    end)
    local dialog = LibStub("AceConfigDialog-3.0")
    dialog:SetDefaultSize(addonName, WINDOW_WIDTH, WINDOW_HEIGHT)
    dialog:AddToBlizOptions(addonName, addonName, nil, "general")
    -- Every other tab becomes a page under it, in the window's order.
    ---@type table<string, { name: string, order: number }>
    local tabs = self:GetOptionsTable().args
    ---@type string[]
    local keys = {}
    for key in pairs(tabs) do
        if key ~= "general" then keys[#keys + 1] = key end
    end
    ---@param a string
    ---@param b string
    table.sort(keys, function(a, b)
        return tabs[a].order < tabs[b].order
    end)
    for _, key in ipairs(keys) do
        dialog:AddToBlizOptions(addonName, tabs[key].name, addonName, key)
    end
end

---Opens the options in their own window, which can be moved and resized, or closes it when open.
function Addon:OpenOptions()
    local dialog = LibStub("AceConfigDialog-3.0")
    if dialog.OpenFrames[addonName] then
        dialog:Close(addonName)
        return
    end
    dialog:Open(addonName)
    local frame = dialog.OpenFrames[addonName].frame --[[@as Frame]]
    frame:SetResizeBounds(MIN_WIDTH, MIN_HEIGHT)
    if not hookedFrames[frame] then
        hookedFrames[frame] = true
        frame:HookScript("OnHide", ResetBounds)
    end
end
