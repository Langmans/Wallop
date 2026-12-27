-- The areas' places, the example, the game's own numbers and the options (Core\Place.lua, Core\Test.lua,
-- Core\GameText.lua, Core\Options.lua).

describe("the settings", function()
    local client, Addon

    local function start(opts)
        client = NewClient(opts):login()
        client:loadLayout("Modern"):advance(1)
        Addon = client.Addon
    end
    before_each(function()
        start()
    end)
    after_each(function()
        assert.are.same({}, client.errors)
    end)

    ---The options as AceConfig gets them, down the names given.
    local function option(...)
        local found = LibStub("AceConfigRegistry-3.0"):GetOptionsTable(TOC_NAME, "dialog", "test-1")
        for _, key in ipairs({ ... }) do
            found = found.args[key]
        end
        return found
    end
    ---Sets an option as AceConfig does, by the way to it.
    local function set(value, ...)
        local path = { ... }
        option(...).set(path, value)
    end
    local function get(...)
        return option(...).get({ ... })
    end
    ---Everything all areas show now.
    local function count()
        return #client:lines("dealt") + #client:lines("taken") + #client:lines("heals")
    end

    describe("of the places", function()
        it("move each area in Edit Mode, and it is kept", function()
            for _, key in ipairs(Addon.AREAS) do
                assert.is_table(client.editMode.frames[Addon.areas[key].frame], key)
            end
            client:moveInEditMode(Addon.areas.dealt.frame, "TOP", 5, -40)
            assert.are.equal(-40, Addon.db.profile.places.dealt.Modern.y)
            assert.is_nil(Addon.db.profile.places.taken.Modern)
        end)

        it("move with ElvUI's movers when it is there, a button away", function()
            assert.is_true(option("areas", "dealt", "move").hidden())
            start({ elvui = true })
            local movers = 0
            for _ in pairs(ElvUI[1].CreatedMovers) do
                movers = movers + 1
            end
            assert.are.equal(#Addon.AREAS, movers)
            assert.is_false(option("areas", "taken", "move").hidden())
            option("areas", "taken", "move").func({ "areas", "taken", "move" })
            for _, key in ipairs(Addon.AREAS) do
                assert.are.equal(key == "taken", Addon.places[key].editing)
            end
            assert.is_true(ElvUI[1].ConfigurationMode)
            assert.are.equal("elvui", get("general", "mover"))
            assert.is_false(option("general", "mover").hidden())
            assert.is_string(option("general", "mover").values().editmode)
            set("editmode", "general", "mover")
            assert.are.equal(1, client.reloads)
            assert.are.equal("editmode", Addon.db.profile.mover)
        end)

        it("show the example until you are done with the last one", function()
            for _, key in ipairs(Addon.AREAS) do
                Addon.places[key].options.onEdit(true)
            end
            for _, key in ipairs(Addon.AREAS) do
                assert.is_true(Addon:IsTesting())
                Addon.places[key].options.onEdit(false)
            end
            assert.is_false(Addon:IsTesting())
        end)

        it("show the example while you move them", function()
            client:enterEditMode():advance(2)
            assert.is_true(count() > 0)
            client:exitEditMode():advance(6)
            assert.are.equal(0, count())
        end)

        it("are as large as the way the lines go", function()
            set(220, "areas", "dealt", "distance")
            assert.are.equal(220, Addon.areas.dealt.frame.height)
            assert.are.equal(220, get("areas", "dealt", "distance"))
            set("fountain", "areas", "dealt", "motion")
            assert.are.equal("fountain", Addon.db.profile.areas.dealt.motion)
        end)
    end)

    describe("of the example", function()
        it("start and stop with the button and the command", function()
            option("general", "test").func()
            client:advance(4.6)
            assert.is_true(#client:lines("dealt") > 0 and #client:lines("taken") > 0 and #client:lines("heals") > 0)
            client:slash("test"):advance(6)
            assert.are.equal(0, count())
        end)

        it("end by themselves, but not while you move things", function()
            Addon:ToggleTest()
            client:advance(40)
            assert.are.equal(0, count())
            client:enterEditMode():advance(40)
            assert.is_true(count() > 0)
        end)
    end)

    describe("of the game's own numbers", function()
        local ENEMIES, YOU = "floatingCombatTextCombatDamage_v2", "enableFloatingCombatText"

        it("take those away, and give back what there was", function()
            assert.is_false(get("general", "game", "enemies"))
            set(true, "general", "game", "enemies")
            set(true, "general", "game", "enemies")
            assert.are.equal("0", client.cvars[ENEMIES])
            assert.are.equal("1", client.cvars[YOU])
            assert.is_true(get("general", "game", "enemies"))
            set(false, "general", "game", "enemies")
            assert.are.equal("1", client.cvars[ENEMIES])
            assert.are.equal("0", client.cvars.floatingCombatTextCombatHealing_v2)
            set(false, "general", "game", "enemies")
            set(true, "general", "game", "you")
            assert.are.equal("0", client.cvars[YOU])
        end)

        it("wait for the end of a fight", function()
            assert.is_false(option("general", "game", "you").disabled())
            client.inCombat = true
            assert.is_true(option("general", "game", "you").disabled())
        end)
    end)

    describe("of the look", function()
        it("are kept, a colour too", function()
            set(2, "look", "crits", "critSize")
            assert.are.equal(2, Addon.db.profile.critSize)
            local r, g, b = get("look", "colors", "taken")
            assert.are.same(Addon.db.profile.colors.taken, { r, g, b })
            option("look", "colors", "taken").set({ "look", "colors", "taken" }, 0.1, 0.2, 0.3)
            assert.are.same({ 0.1, 0.2, 0.3 }, Addon.db.profile.colors.taken)
        end)

        it("choose from the fonts there are, and the moves of LibAnimate", function()
            assert.are.equal(Addon.DefaultFont(), get("look", "text", "font"))
            local fonts = option("look", "text", "font").values()
            assert.are.equal(Addon.DefaultFont(), fonts[Addon.DefaultFont()])
            set("Other", "look", "text", "font")
            assert.are.equal("Other", get("look", "text", "font"))
            local moves = option("look", "crits", "critMove")
            assert.is_string(moves.values()[Addon.db.profile.critMove])
            assert.is_string(moves.values()[Addon.db.profile.wallopMove])
            assert.are.equal(Addon.NO_MOVE, moves.sorting()[1])
        end)

        it("show what a crit or a wallop does with it at once, over the options", function()
            local area = Addon.areas.dealt
            set("zoomIn", "look", "crits", "critMove")
            client:advance(0.3)
            local crit = client:lines("dealt")[1]
            assert.is_true(crit.crit and not crit.wallop and crit.moves.zoomIn ~= nil)
            assert.are.equal("TOOLTIP", area.frame.strata)
            client:advance(1)
            set("zoomIn", "look", "crits", "wallopMove")
            client:advance(1.5)
            assert.is_true(client:lines("dealt")[1].wallop)
            assert.are.equal("TOOLTIP", area.frame.strata)
            client:advance(2)
            assert.are.equal("HIGH", area.frame.strata)
            assert.are.equal(0, count())
        end)

        it("show how the text of a place goes at once, and only the last of many changes", function()
            for size = 20, 30 do
                set(size, "areas", "taken", "size")
            end
            client:advance(0.4)
            assert.are.equal(1, count())
            assert.are.equal(30, client:lines("taken")[1].text.font[2])
            for _, area in ipairs(Addon.AREAS) do
                set("down", "areas", area, "motion")
                client:advance(0.4)
                assert.is_true(#client:lines(area) > 0, area)
            end
        end)

        it("show nothing of a place that is off, or for another setting", function()
            Addon:SetArea("taken", "on", false)
            set(30, "areas", "taken", "size")
            set(true, "general", "which", "power")
            client:advance(0.4)
            assert.are.equal(0, count())
        end)

        it("follow another profile", function()
            Addon:SetArea("dealt", "distance", 300)
            Addon.db:SetProfile("Other")
            assert.are.equal(160, Addon.areas.dealt.frame.height)
        end)
    end)
end)
