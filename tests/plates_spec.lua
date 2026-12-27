-- What you deal over the nameplate of who was hit (Core\Plates.lua, Core\Area.lua).

local PHYSICAL, HOLY = 1, 2
local OVER = 40 -- how far above a nameplate's middle it starts at first

describe("over nameplates", function()
    local client, Addon, plate, other

    before_each(function()
        client = NewClient():login()
        Addon = client.Addon
        Addon:SetArea("dealt", "plates", true)
        client.units.nameplate1 = { same = "target", threat = 3 }
        client.units.nameplate2 = { threat = 1 }
        plate, other = client:addPlate("target", "nameplate1"), client:addPlate("nameplate2")
    end)
    after_each(function()
        assert.are.same({}, client.errors)
    end)

    local function deal(unit, amount)
        client:hit(unit or "target", "WOUND", "", amount or 100, PHYSICAL)
        local lines = client:lines("dealt")
        return lines[#lines]
    end
    ---What a line hangs from, and how high.
    local function anchor(line)
        return line.frame.points[1][2], line.frame.points[1][5]
    end

    it("what you deal goes up from there, on others too", function()
        local line = deal()
        assert.are.equal(plate, (anchor(line)))
        assert.are.equal("BOTTOM", line.frame.points[1][1])
        assert.are.same({ "CENTER", 0, OVER }, { unpack(line.frame.points[1], 3, 5) })
        assert.are.equal(other, (anchor(deal("nameplate2", 50))))
    end)

    it("it starts where you want", function()
        Addon:SetArea("dealt", "overX", -25)
        Addon:SetArea("dealt", "overY", 90)
        assert.are.same({ "CENTER", -25, 90 }, { unpack(deal().frame.points[1], 3, 5) })
        assert.are.equal(OVER, Addon.db.profile.areas.heals.overY)
    end)

    it("is on at first, and can be off", function()
        assert.is_true(Addon.DEFAULTS.profile.areas.dealt.plates and Addon.DEFAULTS.profile.areas.heals.plates)
        Addon:SetArea("dealt", "plates", false)
        assert.are.equal(Addon.areas.dealt.frame, (anchor(deal())))
    end)

    it("what you take, and heals when you want, keep their places", function()
        Addon:SetArea("heals", "plates", false)
        client:hit("player", "WOUND", "", 5, PHYSICAL)
        client.units.target = { friend = true }
        client:hit("target", "HEAL", "", 7, HOLY)
        assert.are.equal(Addon.areas.taken.frame, (anchor(client:lines("taken")[1])))
        assert.are.equal(Addon.areas.heals.frame, (anchor(client:lines("heals")[1])))
    end)

    it("without a nameplate it keeps its own place", function()
        client.plates = {}
        assert.are.equal(Addon.areas.dealt.frame, (anchor(deal())))
    end)

    it("each nameplate has lines of its own", function()
        local first = deal()
        local second = deal("nameplate2")
        assert.are_not.equal(first, second, "the same amount, but on somebody else")
        assert.are.equal(select(2, anchor(first)), (select(2, anchor(second))), "no waiting for each other")
        deal()
        assert.are.same({ 2, 1 }, { first.count, second.count }, "the same mob adds up")
    end)

    describe("of friends", function()
        before_each(function()
            Addon:SetArea("heals", "plates", true)
            client.units.nameplate3 = { friend = true }
        end)

        it("your heals go up, also on who is not your target", function()
            local friend = client:addPlate("nameplate3")
            client:advance(1):cast(635):hit("nameplate3", "HEAL", "", 40, HOLY)
            local line = client:lines("heals")[1]
            assert.are.equal(friend, (anchor(line)))
            client:removePlate("nameplate3")
            assert.are.equal(Addon.areas.heals.frame, (anchor(line)))
        end)

        it("somebody else's heals do not", function()
            client.group = true
            client:addPlate("nameplate3")
            client:advance(5):hit("nameplate3", "HEAL", "", 40, HOLY)
            client:advance(0.1)
            assert.are.equal(0, #client:lines("heals"))
        end)

        it("your own nameplate does not say it twice", function()
            for _, same in ipairs({ "player", SECRET }) do
                client.units.nameplate3.same = same
                client:cast(635):hit("nameplate3", "HEAL", "", 40, HOLY)
            end
            assert.are.equal(0, #client:lines("heals"))
        end)

        it("without the option only your target's heals show", function()
            Addon:SetArea("heals", "plates", false)
            client:cast(635):hit("nameplate3", "HEAL", "", 40, HOLY)
            assert.are.equal(0, #client:lines("heals"))
        end)
    end)

    it("going down, it starts above it", function()
        Addon:SetArea("dealt", "motion", "down")
        local line = deal()
        local from, high = anchor(line)
        assert.are.equal(plate, from)
        assert.are.equal("TOP", line.frame.points[1][1])
        assert.are.equal(OVER + Addon.db.profile.areas.dealt.distance, high)
    end)

    it("standing still, each nameplate counts its own rows", function()
        Addon:SetArea("dealt", "motion", "still")
        local first, second = deal(), deal("nameplate2")
        assert.are.equal(0, first.bottom)
        assert.are.equal(0, second.bottom)
    end)

    it("the hit that kills goes on in its own place when the nameplate goes", function()
        local line, survivor = deal(), deal("nameplate2")
        client:removePlate("nameplate1")
        assert.are.same({ "BOTTOM", Addon.areas.dealt.frame, "BOTTOM", 0, 0 }, line.frame.points[1])
        assert.are.equal(1, #line.frame.points)
        assert.is_true(line.frame.shown and line.group.playing)
        assert.are.equal(other, (anchor(survivor)))
        client:hit("target", "WOUND", "", 3, PHYSICAL)
        assert.are.equal(1, line.count, "nothing is added to it")
    end)

    it("the next unit with that nameplate starts afresh", function()
        for amount = 1, 5 do
            Addon:Set("merge", 0)
            deal(nil, amount)
        end
        client:removePlate("nameplate1")
        client.plates.target = plate
        plate:Show()
        assert.are.equal(OVER, (select(2, anchor(deal(nil, 9)))))
    end)

    it("several that go there keep as far apart as they were", function()
        Addon:Set("merge", 0)
        for _, motion in ipairs({ "up", "down" }) do
            Addon:SetArea("dealt", "motion", motion)
            client:addPlate("target", "nameplate1")
            local first, second = deal(nil, 1), deal(nil, 2)
            local apart = select(2, anchor(second)) - select(2, anchor(first))
            assert.are_not.equal(0, apart)
            client:removePlate("nameplate1")
            assert.are.equal(motion == "up" and "BOTTOM" or "TOP", first.frame.points[1][1])
            assert.is_near(apart, select(2, anchor(second)) - select(2, anchor(first)), 0.001)
            client:advance(5)
        end
    end)

    it("a nameplate that goes without a line, or is not known, is no matter", function()
        client:removePlate("nameplate2")
        client:fire("NAME_PLATE_UNIT_REMOVED", "nameplate9")
        assert.are.equal(0, #client:lines("dealt"))
    end)

    it("a hit that waited for a cast has its own place when the nameplate went meanwhile", function()
        client.group = true
        client:advance(5)
        client:hit("target", "WOUND", "", 70, HOLY)
        client:removePlate("nameplate1")
        client:advance(0.1)
        assert.are.equal(Addon.areas.dealt.frame, (anchor(client:lines("dealt")[1])))
    end)
end)
