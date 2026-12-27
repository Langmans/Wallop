-- The example nameplate, and where the text over a nameplate starts (Core\Example.lua, Core\Test.lua, Core\Area.lua).

describe("the example nameplate", function()
    local client, Addon

    local function start(opts)
        _G[TOC_NAME .. "Example"] = nil
        client = NewClient(opts):login()
        Addon = client.Addon
    end
    before_each(function()
        start()
    end)
    after_each(function()
        assert.are.same({}, client.errors)
    end)

    local function option(area, name)
        return LibStub("AceConfigRegistry-3.0"):GetOptionsTable(TOC_NAME, "dialog", "test-1").args.areas.args[area].args[name]
    end
    local function place(area)
        option(area, "place").func({ "areas", area, "place" })
    end
    ---What the last line of an area hangs from, how far to the side and how high.
    local function anchor(area)
        local lines = client:lines(area)
        local point = lines[#lines].frame.points[1]
        return point[2], point[4], point[5]
    end
    local function drawn()
        return _G[Addon.Global("Example")]
    end
    local function handle()
        return _G[Addon.Global("ExampleStart")]
    end
    local function isShown(frame)
        return frame ~= nil and frame:IsShown()
    end

    describe("in the example fight", function()
        it("has what you deal over it, and the rest in its own place", function()
            Addon:ToggleTest()
            client:advance(1.4)
            assert.is_true(isShown(drawn()))
            assert.are.equal(drawn(), (anchor("dealt")))
            assert.are.equal(Addon.areas.taken.frame, (anchor("taken")))
            Addon:ToggleTest()
            assert.is_false(isShown(drawn()) or isShown(handle()))
        end)

        it("is not there without the option, or while you move the places", function()
            Addon:SetArea("dealt", "plates", false)
            Addon:ToggleTest()
            client:advance(0.4)
            assert.is_false(isShown(drawn()))
            assert.are.equal(Addon.areas.dealt.frame, (anchor("dealt")))
            Addon:ToggleTest()
            Addon:SetArea("dealt", "plates", true)
            Addon:SetEditing(true)
            client:advance(3)
            assert.is_false(isShown(drawn()))
            assert.are.equal(Addon.areas.dealt.frame, (anchor("dealt")))
        end)

        it("goes when a real fight begins, and does not come in one", function()
            Addon:ToggleTest()
            client:advance(0.4):fire("PLAYER_REGEN_DISABLED")
            assert.is_false(isShown(drawn()))
            assert.is_true(Addon:IsTesting())
            Addon:ToggleTest()
            client.inCombat = true
            Addon:ToggleTest()
            assert.is_false(isShown(drawn()))
        end)

        it("goes when you switch the option off", function()
            Addon:ToggleTest()
            Addon:SetArea("dealt", "plates", false)
            assert.is_false(isShown(drawn()))
        end)
    end)

    describe("to choose where the text starts", function()
        it("shows only the text it is for, until you press again", function()
            place("dealt")
            client:advance(30)
            assert.is_true(isShown(drawn()) and isShown(handle()))
            assert.is_true(#client:lines("dealt") > 0)
            for _, area in ipairs({ "taken", "heals", "kills", "auras", "sweeps" }) do
                assert.are.equal(0, #client:lines(area), area)
            end
            place("dealt")
            assert.is_false(isShown(drawn()) or Addon:IsTesting())
        end)

        it("goes over from an enemy to a friend", function()
            place("dealt")
            local enemy = drawn().bar.color
            place("heals")
            client:advance(0.4)
            assert.are_not.same(enemy, drawn().bar.color)
            assert.are.equal(drawn(), (anchor("heals")))
            assert.are.equal(0, #client:lines("dealt"))
        end)

        it("stops when a real fight begins, or the option goes off", function()
            place("dealt")
            client:fire("PLAYER_REGEN_DISABLED")
            assert.is_false(Addon:IsTesting())
            place("heals")
            Addon:SetArea("heals", "plates", false)
            assert.is_false(Addon:IsTesting())
        end)

        it("is not offered without nameplates, or in combat", function()
            for _, name in ipairs({ "place", "overX", "overY" }) do
                assert.is_false(option("dealt", name).hidden({ "areas", "dealt", name }))
            end
            assert.is_false(option("dealt", "place").disabled())
            client.inCombat = true
            assert.is_true(option("dealt", "place").disabled())
            Addon:SetArea("dealt", "plates", false)
            for _, name in ipairs({ "place", "overX", "overY" }) do
                assert.is_true(option("dealt", name).hidden({ "areas", "dealt", name }))
            end
            assert.is_nil(option("taken", "place"))
        end)
    end)

    describe("has a handle", function()
        before_each(function()
            place("dealt")
            drawn().center = { 400, 500 }
        end)

        ---Drags the handle until its middle is there; it is 16 high.
        local function drag(x, y)
            handle().scripts.OnDragStart(handle())
            handle().center = { x, y }
            client:advance(0.4)
        end

        it("that says where the text starts, while you drag it", function()
            drag(430, 572)
            local dealt = Addon.db.profile.areas.dealt
            assert.are.same({ 30, 80 }, { dealt.overX, dealt.overY })
            assert.are.same({ drawn(), 30 }, { (anchor("dealt")), (select(2, anchor("dealt"))) })
            assert.are_not.equal(80, Addon.db.profile.areas.heals.overY)
            handle().scripts.OnDragStop(handle())
            assert.are.same({ "TOP", drawn(), "CENTER", 30, 80 }, handle().points[1])
            handle().center = { 0, 0 }
            client:advance(0.4)
            assert.are.equal(30, dealt.overX, "it is let go")
        end)

        it("that stays near the nameplate", function()
            drag(5000, -5000)
            local dealt = Addon.db.profile.areas.dealt
            assert.are.same({ Addon.OVER_SIDE, -Addon.OVER_LOW }, { dealt.overX, dealt.overY })
        end)

        it("that goes back with the right button", function()
            drag(430, 572)
            handle().scripts.OnDragStop(handle())
            handle().scripts.OnMouseUp(handle(), "LeftButton")
            assert.are.equal(80, Addon.db.profile.areas.dealt.overY)
            handle().scripts.OnMouseUp(handle(), "RightButton")
            local was = Addon.DEFAULTS.profile.areas.dealt
            assert.are.equal(was.overY, Addon.db.profile.areas.dealt.overY)
            assert.are.equal(was.overY, handle().points[1][5])
        end)

        it("that says what it is for", function()
            handle().scripts.OnEnter(handle())
            assert.are.equal(Addon.L.OVER_TIP, GameTooltip.text)
        end)

        it("that follows the sliders", function()
            Addon:SetArea("dealt", "overY", 120)
            assert.are.equal(120, handle().points[1][5])
        end)

        it("that lets go when the nameplate does", function()
            drag(430, 572)
            client:fire("PLAYER_REGEN_DISABLED")
            handle().center = { 0, 0 }
            client:advance(0.4)
            assert.are.equal(30, Addon.db.profile.areas.dealt.overX)
            handle().scripts.OnDragStop(handle()) -- you still held it
        end)

        it("and the nameplate itself can be dragged too", function()
            drawn().scripts.OnDragStart(drawn())
            drawn().scripts.OnDragStop(drawn())
        end)
    end)

    it("is as high as the game's, with the name in the bar or over it", function()
        place("dealt")
        assert.are.same({ 190, 63 }, { drawn():GetSize() })
        local inside = drawn().auras[1].points[1][2]
        assert.are.equal(drawn().bar, inside)
        place("dealt")
        NamePlateSetupOptions.unitNameAnchorStyle, NamePlateSetupOptions.spellNameInsideCastBar = 2, false
        place("dealt")
        assert.are.equal(drawn().name, drawn().auras[1].points[1][2])
    end)

    describe("of ElvUI", function()
        local test
        before_each(function()
            start({ elvui = true })
            test = ElvUI[1].NamePlates.TestFrame
        end)

        it("is ElvUI's own, for an enemy or a friend, and goes back to its place", function()
            test:SetPoint("BOTTOM", UIParent, "BOTTOM", 0, 250)
            place("dealt")
            client:advance(0.4)
            assert.is_nil(drawn())
            assert.are.equal(test, (anchor("dealt")))
            assert.are.same({ true, "ENEMY_NPC", "ENEMY_NPC" }, { test.on, test.frameType, test.styled })
            assert.are.equal("CENTER", test.points[1][1])
            place("heals")
            assert.are.same({ true, "FRIENDLY_PLAYER", "FRIENDLY_PLAYER" }, { test.on, test.frameType, test.styled })
            place("heals")
            assert.are.same({ false, nil }, { test.on, test.styled })
            assert.are.same({ { "BOTTOM", UIParent, "BOTTOM", 0, 250 } }, test.points)
        end)

        it("is not there when its nameplates are off", function()
            ElvUI[1].NamePlates.Initialized = nil
            place("dealt")
            assert.is_true(isShown(drawn()))
            assert.is_false(test.on)
        end)
    end)
end)
