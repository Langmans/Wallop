-- Who heals you, by name (Core\Healers.lua).

local HOLY = 2

describe("a heal on you", function()
    local client, Addon

    before_each(function()
        client = NewClient():login()
        Addon = client.Addon
        client.group = true
    end)
    after_each(function()
        assert.are.same({}, client.errors)
    end)

    ---The game tells the amount and the name each in its own way, in either order.
    local function healed(who, amount, flag, kind)
        client:aura(kind or "HEAL", who)
        client:hit("player", "HEAL", flag or "", amount, HOLY)
    end
    local function texts()
        return client:advance(0.1):texts("heals")
    end

    it("names who it is from, also when the game hides the name and the amount", function()
        healed("Anna", 40)
        assert.are.same({ "+40 [Anna]" }, texts())
        client:advance(1)
        client:hit("player", "HEAL", "CRITICAL", SECRET, HOLY)
        client:aura("HEAL_CRIT", SECRET)
        assert.are.same({ "+40 [Anna]", "+<secret> [<secret>]" }, texts())
    end)

    it("each has its own number, whoever it is from", function()
        healed("Anna", 40)
        healed("Bram", 40)
        client:advance(0.1)
        healed("Bram", 40)
        assert.are.same({ "+40 [Anna]", "+40 [Bram]", "+40 [Bram]" }, texts())
    end)

    it("is not named when it is your own", function()
        Addon:SetArea("heals", "seconds", 5)
        healed("Aldo", 40)
        client:advance(1):cast(635)
        healed(SECRET, 50)
        client:advance(1)
        healed(SECRET, 60)
        client:cast(635)
        assert.are.same({ "+40", "+50", "+60" }, texts())
    end)

    it("is not named by a hidden name when you are alone, as it then is your own most of the time", function()
        client.group = false
        healed(SECRET, 40)
        client:advance(1)
        healed("Anna", 50)
        assert.are.same({ "+40", "+50 [Anna]" }, texts())
    end)

    it("over time comes without a name, and adds up", function()
        healed("Anna", 10, "", "PERIODIC_HEAL")
        client:advance(0.1)
        healed("Anna", 10, "", "PERIODIC_HEAL")
        assert.are.same({ "+20 x2" }, texts())
    end)

    it("is not named when it is not sure which name goes with it", function()
        Addon:SetArea("heals", "seconds", 5)
        client:aura("HEAL", "Anna")
        healed("Bram", 40)
        client:advance(1)
        healed("Anna", 50, "CRITICAL")
        client:advance(1)
        client:aura("HEAL", "Anna"):advance(1)
        client:hit("player", "HEAL", "", 60, HOLY)
        assert.are.same({ "+40", "+50", "+60" }, texts())
    end)

    it("shows at once without a name when you do not want that", function()
        Addon:Set("healers", false)
        healed("Anna", 40)
        assert.are.same({ "+40" }, client:texts("heals"))
    end)

    it("is no matter without a name, or as something else", function()
        healed(nil, 40)
        client:aura(SECRET, "Anna"):aura("SPELL_AURA_START", "Anna")
        assert.are.same({ "+40" }, texts())
    end)

    it("is told by the game only once it knows about whom", function()
        assert.are.equal("player", client.combatTextUnit)
        client.combatTextUnit = nil
        client:fire("PLAYER_ENTERING_WORLD", false, false)
        assert.are.equal("player", client.combatTextUnit)
    end)

    it("is named in the example, but not what you heal over a nameplate", function()
        Addon.TogglePlacing("heals")
        client:advance(1.2)
        for _, text in ipairs(client:texts("heals")) do
            assert.is_nil(text:find("[", 1, true))
        end
        Addon.TogglePlacing("heals")
        client:advance(5)
        Addon:ToggleTest()
        client:advance(4.6)
        assert.are.equal("+377 [Uther]", client:texts("heals")[1])
        Addon:Set("healers", false)
        client:advance(5)
        for _, text in ipairs(client:texts("heals")) do
            assert.is_nil(text:find("Uther", 1, true))
        end
    end)
end)
