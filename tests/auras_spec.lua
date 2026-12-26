-- Buffs and debuffs you gain in combat (Core\Auras.lua).

describe("a buff", function()
    local client, Addon

    before_each(function()
        client = NewClient():login()
        Addon = client.Addon
        client.inCombat = true
    end)
    after_each(function()
        assert.are.same({}, client.errors)
    end)

    it("shows by its name, also when the game hides that", function()
        client:aura("SPELL_AURA_START", "Blessing of Freedom")
        client:aura("SPELL_AURA_START", SECRET)
        assert.are.same({ "Blessing of Freedom", "<secret>" }, client:texts("auras"))
        assert.are.same(Addon.db.profile.colors.buff, client:lines("auras")[1].text.color)
    end)

    it("has its icon right after your own cast, and only then", function()
        client:cast(1044):aura("SPELL_AURA_START", SECRET)
        client:advance(1):aura("SPELL_AURA_START", SECRET)
        local lines = client:lines("auras")
        assert.are.equal("icon 1044", lines[1].icon.texture)
        assert.is_false(lines[2].icon.shown)
        Addon:Set("icons", false)
        client:cast(1044):aura("SPELL_AURA_START", SECRET)
        assert.is_false(client:lines("auras")[3].icon.shown)
    end)

    it("shows only in combat", function()
        client.inCombat = false
        client:aura("SPELL_AURA_START", "Well Fed")
        assert.are.same({}, client:texts("auras"))
    end)

    it("that is a debuff has its own colour, and can stay out", function()
        client:cast(1044):aura("SPELL_AURA_START_HARMFUL", "Hamstring")
        local line = client:lines("auras")[1]
        assert.are.same(Addon.db.profile.colors.debuff, line.text.color)
        assert.is_false(line.icon.shown)
        Addon:Set("debuffs", false)
        client:aura("SPELL_AURA_START_HARMFUL", "Hamstring")
        assert.are.equal(1, #client:lines("auras"))
    end)

    it("that ends shows when you want that", function()
        client:aura("SPELL_AURA_END", "Blessing of Freedom")
        assert.are.same({}, client:texts("auras"))
        Addon:Set("fades", true)
        client:aura("SPELL_AURA_END", "Blessing of Freedom")
        client:aura("SPELL_AURA_END_HARMFUL", SECRET)
        assert.are.same({ "Blessing of Freedom fades", "<secret> fades" }, client:texts("auras"))
    end)

    it("is in the example too", function()
        client.inCombat = false
        Addon:ToggleTest()
        client:advance(1)
        assert.are.same({ "Blessing of Freedom" }, client:texts("auras"))
    end)

    it("is no matter without a name, as another kind, or with its place off", function()
        client:aura("SPELL_AURA_START", nil)
        client:aura("ENERGIZE", 30)
        client:aura(SECRET, "Blessing of Freedom")
        Addon:SetArea("auras", "on", false)
        client:aura("SPELL_AURA_START", "Blessing of Freedom")
        assert.are.same({}, client:texts("auras"))
    end)
end)
