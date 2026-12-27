-- What of UNIT_COMBAT is shown, where, and as whose (Core\Hits.lua, Core\Words.lua).

local PHYSICAL, HOLY, FIRE = 1, 2, 4

describe("the hits", function()
    local client, Addon, db

    before_each(function()
        client = NewClient():login()
        Addon = client.Addon
        db = Addon.db.profile
    end)
    after_each(function()
        assert.are.same({}, client.errors)
    end)

    ---In a group, a while after anything you did.
    local function group()
        client.group = true
        client:advance(5)
    end

    describe("on your target", function()
        it("show among what you deal, thousands apart", function()
            client:hit("target", "WOUND", "", 1234, PHYSICAL)
            assert.are.same({ "1,234" }, client:texts("dealt"))
            assert.are.same({}, client:texts("taken"))
        end)

        it("are short numbers from 10,000 up, from 1,000 up, or never", function()
            Addon:Set("merge", 0)
            local function texts(from)
                if from then Addon:Set("shortFrom", from) end
                client:advance(5)
                for _, amount in ipairs({ 900, 1500, 12000, SECRET }) do
                    client:hit("target", "WOUND", "", amount, PHYSICAL)
                end
                return client:texts("dealt")
            end
            assert.are.same({ "900", "1,500", "12K", "<secret>" }, texts())
            assert.are.same({ "900", "1.5K", "12K", "<secret>" }, texts(1000))
            assert.are.same({ "900", "1,500", "12,000", "<secret>" }, texts(0))
        end)

        it("have the colour of their school, or of what you deal", function()
            Addon:Set("merge", 0)
            client:hit("target", "WOUND", "", 10, FIRE)
            assert.are.same({ 1, 0.5, 0 }, client:lines("dealt")[1].text.color)
            Addon:Set("schools", false)
            client:hit("target", "WOUND", "", 10, FIRE)
            assert.are.same(db.colors.dealt, client:lines("dealt")[2].text.color)
        end)

        it("are words when they do nothing, unless you leave those out", function()
            client:hit("target", "DODGE", "", 0, PHYSICAL)
            client:hit("target", "WOUND", "ABSORB", 0, PHYSICAL)
            client:hit("target", "WOUND", "", 0, PHYSICAL)
            client:hit("target", "SOMETHING_NEW", "", 0, PHYSICAL)
            assert.are.same({ "Dodge", "Absorb", "Miss" }, client:texts("dealt"))
            Addon:Set("misses", false)
            client:hit("target", "PARRY", "", 0, PHYSICAL)
            assert.are.equal(3, #client:lines("dealt"))
        end)

        it("are left out below the least you want to see, a hidden one never", function()
            Addon:Set("least", 50)
            client:hit("target", "WOUND", "", 49, PHYSICAL)
            client:hit("target", "WOUND", "", 50, PHYSICAL)
            client:hit("target", "WOUND", "", SECRET, PHYSICAL)
            assert.are.same({ "50", "<secret>" }, client:texts("dealt"))
        end)

        it("show when the game hides all but what it was", function()
            client:hit("target", "WOUND", SECRET, SECRET, SECRET)
            client:hit("target", "WOUND", "BLOCK", SECRET, PHYSICAL)
            client:hit("target", SECRET, SECRET, SECRET, SECRET)
            client:hit(SECRET, "WOUND", "", 5, PHYSICAL)
            assert.are.same({ "<secret>", "Block" }, client:texts("dealt"))
        end)

        it("are not its own heals, nor what you do to yourself twice", function()
            client:hit("target", "HEAL", "", 100, HOLY)
            client:hit("target", "ENERGIZE", "", 100, HOLY)
            client.units.target = { friend = true, same = "player" }
            client:hit("target", "HEAL", "", 100, HOLY)
            client:hit("player", "HEAL", "", 100, HOLY)
            assert.are.same({}, client:texts("dealt"))
            assert.are.same({ "+100" }, client:advance(0.1):texts("heals"))
        end)

        it("are heals of yours when it is a friend", function()
            client.units.target = { friend = true }
            client:hit("target", "HEAL", "CRITICAL", 250, HOLY)
            assert.are.same({ "+250" }, client:texts("heals"))
        end)
    end)

    describe("on you", function()
        it("show among what you take, and heals among the heals", function()
            client:hit("player", "WOUND", "", 80, PHYSICAL)
            client:hit("player", "PARRY", "", 0, PHYSICAL)
            client:hit("player", "HEAL", "", 40, HOLY)
            assert.are.same({ "-80", "Parry" }, client:texts("taken"))
            assert.are.same({ "+40" }, client:advance(0.1):texts("heals"))
        end)

        it("show power you gain only if you want it", function()
            client:hit("player", "ENERGIZE", "", 30, HOLY)
            Addon:Set("power", true)
            client:hit("player", "ENERGIZE", "", 31, HOLY)
            assert.are.same({ "+31" }, client:texts("heals"))
        end)

        it("leave an area empty that is off", function()
            Addon:SetArea("taken", "on", false)
            client:hit("player", "WOUND", "", 80, PHYSICAL)
            assert.are.same({}, client:texts("taken"))
        end)
    end)

    describe("on others near you", function()
        before_each(function()
            client.units.nameplate1 = { same = "target", threat = 3 }
            client.units.nameplate2 = { threat = 1 }
            client.units.nameplate3 = {}
        end)

        it("show when you fight them, and your target's once", function()
            for index = 1, 3 do
                client:hit("nameplate" .. index, "WOUND", "", index, PHYSICAL)
            end
            client.units.nameplate2.same = SECRET
            client:hit("nameplate2", "WOUND", "", 9, FIRE)
            assert.are.same({ "2" }, client:texts("dealt"))
        end)

        it("show when the game hides whether you fight them", function()
            client.units.nameplate2.threat = SECRET
            client:hit("nameplate2", "WOUND", "", 5, PHYSICAL)
            assert.are.same({ "5" }, client:texts("dealt"))
        end)

        it("stay out when you do not want them", function()
            Addon:Set("others", false)
            client:hit("nameplate2", "WOUND", "", 5, PHYSICAL)
            assert.are.same({}, client:texts("dealt"))
        end)

        it("stay out in a group unless they are surely yours", function()
            group()
            client:hit("nameplate2", "WOUND", "", 5, HOLY):advance(1)
            assert.are.same({}, client:texts("dealt"))
            client:cast(5):hit("nameplate2", "WOUND", "", 6, HOLY)
            assert.are.same({ "6" }, client:texts("dealt"))
        end)

        it("know no other units", function()
            client:hit("party1", "WOUND", "", 5, PHYSICAL)
            assert.are.same({}, client:texts("dealt"))
        end)
    end)

    describe("in a group", function()
        before_each(group)

        it("are yours by their line in the combat log: what flies and what ticks, on others too", function()
            client.units.nameplate2 = { threat = 1 }
            client:fire("PLAYER_REGEN_DISABLED")
            client:hit("target", "WOUND", "", 40, HOLY):line():advance(0.1)
            client:advance(1):hit("nameplate2", "WOUND", "", 30, HOLY):line():advance(0.1)
            local lines = client:lines("dealt")
            assert.are.same({ "40", "30" }, client:texts("dealt"))
            assert.are.same({ 1, 1 }, { lines[1].body.alpha, lines[2].body.alpha })
        end)

        it("are dimmed when nobody can tell whose they are", function()
            client:hit("target", "WOUND", "", 70, HOLY)
            assert.are.same({}, client:texts("dealt"), "it waits for a cast")
            client:advance(0.1)
            assert.are.same({ "70" }, client:texts("dealt"))
            assert.are.equal(Addon.DIM, client:lines("dealt")[1].body.alpha)
        end)

        it("are no bigger for a crit then", function()
            client:hit("target", "WOUND", "CRITICAL", 900, HOLY):advance(0.1)
            assert.are.equal(db.areas.dealt.size, client:lines("dealt")[1].text.font[2])
        end)

        it("or as any other, or left out", function()
            Addon:Set("unsure", "show")
            client:hit("target", "WOUND", "", 70, HOLY):advance(0.1)
            assert.are.equal(1, client:lines("dealt")[1].body.alpha)
            Addon:Set("unsure", "hide")
            client:hit("target", "WOUND", "", 71, HOLY):advance(0.1)
            assert.are.same({ "70" }, client:texts("dealt"))
        end)

        it("are yours when your cast comes just after, once, with its icon", function()
            client:hit("target", "WOUND", "", 70, HOLY)
            client:cast(635)
            client:advance(0.1)
            local lines = client:lines("dealt")
            assert.are.equal(1, #lines)
            assert.are.equal(1, lines[1].body.alpha)
            assert.are.equal("icon 635", lines[1].icon.texture)
        end)

        it("leave out what cannot be yours", function()
            client:hit("target", "WOUND", "", 70, 16):advance(0.1)
            assert.are.same({}, client:texts("dealt"))
        end)

        it("wait each for itself", function()
            Addon:Set("merge", 0)
            client:hit("target", "WOUND", "", 1, HOLY):advance(0.03)
            client:hit("target", "WOUND", "", 2, HOLY):advance(0.03)
            assert.are.same({ "1" }, client:texts("dealt"))
            client:advance(0.05)
            assert.are.same({ "1", "2" }, client:texts("dealt"))
        end)
    end)

    describe("their icon", function()
        ---@return table line
        local function last()
            local lines = client:lines("dealt")
            return lines[#lines]
        end

        it("is the spell's, the weapon's you swung last, or none", function()
            client:cast(20271):hit("target", "WOUND", "", 5, HOLY)
            assert.are.equal("icon 20271", last().icon.texture)
            client:advance(1):swing(1):hit("target", "WOUND", "", 6, PHYSICAL)
            assert.are.equal("weapon 17", last().icon.texture)
            assert.is_true(last().icon.shown)
            client:advance(1):hit("target", "WOUND", "", 7, FIRE)
            assert.is_false(last().icon.shown, "a tick of something: which is not known")
        end)

        it("is none for a spell the game hides, or when you want none", function()
            client:cast(SECRET):hit("target", "WOUND", "", 5, HOLY)
            assert.is_false(last().icon.shown)
            Addon:Set("icons", false)
            client:cast(5):hit("target", "WOUND", "", 6, HOLY)
            assert.is_false(last().icon.shown)
        end)
    end)

    it("go to the log with what became of them", function()
        local logged = {}
        _G.DLAPI = {
            DebugLog = function(_, pattern, text)
                logged[#logged + 1] = pattern:format(text)
            end,
        }
        group()
        client:hit("target", "WOUND", "CRITICAL", SECRET, HOLY)
        client:hit("target", "WOUND", "", 5, 16)
        client:cast(1):hit("target", "WOUND", "", 6, HOLY)
        client:hit("player", "WOUND", "", 7, PHYSICAL)
        _G.DLAPI = nil
        assert.are.same({
            "hit~target WOUND CRITICAL hidden 2: can't tell",
            "hit~target WOUND  5 16: not yours",
            "hit~target WOUND  6 2: yours",
            "hit~player WOUND  7 1: on you",
        }, logged)
    end)
end)
