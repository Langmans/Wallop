-- The options (Core\Options.lua) and the slash command (Core\Commands.lua).

---The options table as AceConfig gets it.
---@return table
local function options()
    return LibStub("AceConfigRegistry-3.0"):GetOptionsTable(TOC_NAME, "dialog", "test-1")
end

describe("the options", function()
    for name, era in pairs(CLIENTS) do
        it("are pages in the game's settings, the addon's then Profiles: " .. name, function()
            local client = NewClient({ era = era }):login()
            assert.are.same({ TOC_NAME, "Places", "Look", "Sounds", "Profiles" }, client.pageNames)
            assert.are.same({}, client.errors)
            assert.are.equal(era, client.Addon.isEra)
        end)
    end

    it("give every other tab a page of its own, in the window's order", function()
        local client = NewClient()
        local get = client.Addon.GetOptionsTable
        client.Addon.GetOptionsTable = function(self)
            local options = get(self)
            options.args.extra = { type = "group", name = "Extra", order = 50, args = {} }
            return options
        end
        client:login()
        assert.are.same({ TOC_NAME, "Places", "Look", "Sounds", "Extra", "Profiles" }, client.pageNames)
    end)

    it("all have a value, which a dropdown knows", function()
        local client = NewClient():login()
        local seen = 0
        ---@param option table
        ---@param info string[]
        local function look(key, option, info)
            info[#info + 1] = key
            if option.type == "group" then
                for name, arg in pairs(option.args) do
                    look(name, arg, info)
                end
            elseif option.get then
                local path = table.concat(info, ".")
                local value = option.get(info)
                assert.is_not_nil(value, path)
                local values = type(option.values) == "function" and option.values() or option.values
                if values then assert.is_not_nil(values[value], path) end
                seen = seen + 1
            end
            info[#info] = nil
        end
        for _, page in ipairs({ "general", "areas", "look", "sounds" }) do
            look(page, options().args[page], {})
        end
        assert.is_true(seen > 30)
        assert.are.same({}, client.errors)
    end)

    it("choose a font for one kind of hit, or the one the others have", function()
        local Addon = NewClient():login().Addon
        local crit = options().args.look.args.fonts.args.crit
        assert.are.equal("", crit.get({ "crit" }))
        assert.are.equal("", crit.sorting()[1])
        crit.set({ "crit" }, Addon.DefaultFont())
        assert.are.equal(Addon.DefaultFont(), crit.get({ "crit" }))
        crit.set({ "crit" }, "")
        assert.is_nil(Addon.db.profile.fonts.crit)
    end)

    it("choose a sound, and the buffs that have one", function()
        local client = NewClient():login()
        local Addon = client.Addon
        ---@return table<string, table>
        local function sounds()
            return options().args.sounds.args
        end
        sounds().crit.set({ "crit" }, Addon.NAME .. ": Crack")
        assert.are.equal(Addon.NAME .. ": Crack", sounds().crit.get({ "crit" }))
        assert.are.equal(1, #client.played)

        local buffs = sounds().buffs.args
        buffs.buff1044.set(nil, false)
        assert.is_false(buffs.buff1044.get())
        assert.is_string(buffs.add.validate(nil, "nothing"))
        assert.is_true(buffs.add.validate(nil, "Blessing of Freedom"))
        buffs.add.set(nil, "Blessing of Freedom")
        assert.is_true(sounds().buffs.args.buff1044.get())
    end)

    it("open in a window of their own that can be resized, and close again", function()
        local client = NewClient():login()
        local dialog = LibStub("AceConfigDialog-3.0")
        client:slash("options")
        local frame = dialog.OpenFrames[TOC_NAME].frame
        assert.are.same({ 460, 400 }, frame.resizeBounds)
        client:slash("options")
        assert.is_nil(dialog.OpenFrames[TOC_NAME])
        -- AceGUI's frames are shared: the next addon gets AceGUI's own least size back.
        assert.are.same({ 400, 200 }, frame.resizeBounds)
        client:slash("options")
        client:slash("options")
        assert.are.equal(1, #frame.hooks.OnHide)
    end)

    it("copy only AceDBOptions' own entries to the Profiles page", function()
        NewClient():login()
        local profiles = options().args.profiles
        assert.is_table(profiles.args.reset)
        assert.is_table(profiles.args.choose)
        LibStub("AceDBOptions-3.0"):GetOptionsTable(LibStub("AceAddon-3.0"):GetAddon(TOC_NAME).db).args.other = {}
        assert.is_nil(options().args.profiles.args.other)
    end)

    it("have no development box in a release", function()
        NewClient():login()
        assert.is_nil(options().args.general.args.dev)
    end)
end)

describe("the slash command", function()
    it("lists its commands for a word it does not know", function()
        local client = NewClient():login()
        client:slash("what")
        assert.is_true(client:printedContains("/" .. client.Addon.SLASH_ALIAS .. " options"))
    end)

    it("opens the options by their other name too", function()
        local client = NewClient():login()
        client:slash("config")
        assert.is_table(LibStub("AceConfigDialog-3.0").OpenFrames[TOC_NAME])
    end)
end)
