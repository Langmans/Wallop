-- The lines of an area: how they move, add up, and stand out (Core\Area.lua, Core\Punch.lua).

local PHYSICAL, FIRE = 1, 4

describe("the lines", function()
    local client, Addon, db

    local function start(opts)
        client = NewClient(opts):login()
        Addon = client.Addon
        db = Addon.db.profile
    end
    before_each(function()
        start()
        Addon:Set("merge", 0)
    end)
    after_each(function()
        assert.are.same({}, client.errors)
    end)

    local function deal(amount, flag, school)
        client:hit("target", "WOUND", flag or "", amount, school or PHYSICAL)
        local lines = client:lines("dealt")
        return lines[#lines]
    end
    ---Where a line starts, from the edge of its area.
    local function startOf(line)
        return line.frame.points[1][5]
    end

    it("go up for as long as set, and are used again", function()
        local first = deal(1)
        assert.are.same({ 0, db.areas.dealt.distance }, first.rise.offset)
        assert.are.equal(db.areas.dealt.seconds, first.rise.duration)
        client:advance(db.areas.dealt.seconds + 0.1)
        assert.are.same({}, client:lines("dealt"))
        assert.are.equal(first, deal(2))
        assert.are.equal(1, first.frame.alpha, "not as it faded out")
        assert.are.equal(1, #Addon.areas.dealt.lines)
    end)

    it("go down from the top", function()
        client:hit("player", "WOUND", "", 5, PHYSICAL)
        local line = client:lines("taken")[1]
        assert.are.same({ 0, -db.areas.taken.distance }, line.rise.offset)
        assert.are.equal("TOP", line.frame.points[1][1])
    end)

    it("start behind one another when they come together, up to a point", function()
        local before = startOf(deal(1))
        assert.are.equal(0, before)
        for index = 2, 5 do
            local now = startOf(deal(index))
            assert.is_true(now < before, "line " .. index)
            before = now
        end
        deal(6)
        assert.are.equal(startOf(deal(7)), startOf(deal(8)))
        client:advance(3)
        assert.are.equal(0, startOf(deal(9)))
    end)

    it("spray to both sides as a fountain", function()
        Addon:SetArea("dealt", "motion", "fountain")
        local one, two = deal(1), deal(2)
        assert.is_true(one.side.offset[1] * two.side.offset[1] < 0)
        assert.is_true(one.rise.offset[2] > 0 and one.drop.offset[2] < 0)
    end)

    it("stand still, each on the lowest free place", function()
        Addon:SetArea("dealt", "motion", "still")
        local one = deal(1)
        client:advance(1)
        local two = deal(2)
        assert.are.equal(0, startOf(one))
        assert.is_true(startOf(two) > 0)
        client:advance(db.areas.dealt.seconds - 0.9)
        assert.are.equal(0, startOf(deal(3)))
        for index = 4, 30 do
            assert.is_true(startOf(deal(index)) < db.areas.dealt.distance)
        end
    end)

    it("are never more than a handful: the oldest makes room", function()
        for index = 1, 60 do
            deal(index)
        end
        assert.are.equal(Addon.MOST_LINES, #Addon.areas.dealt.lines)
        assert.are.equal("60", client:lines("dealt")[Addon.MOST_LINES].text.text)
    end)

    describe("when the place is full", function()
        it("keep the crits: the oldest normal one makes room", function()
            local crit = deal(5, "CRITICAL")
            for index = 1, 60 do
                deal(index)
            end
            assert.are.equal(crit, client:lines("dealt")[1])
            assert.are.equal("5", crit.text.text)
        end)

        it("of crits have none for a normal one, only for another crit", function()
            for index = 1, Addon.MOST_LINES do
                deal(index, "CRITICAL")
            end
            deal(5)
            assert.are.equal("20", client:lines("dealt")[Addon.MOST_LINES].text.text)
            deal(21, "CRITICAL")
            local lines = client:lines("dealt")
            assert.are.equal("2", lines[1].text.text)
            assert.are.equal("21", lines[Addon.MOST_LINES].text.text)
        end)
    end)

    describe("that stand still", function()
        before_each(function()
            Addon:SetArea("dealt", "motion", "still")
        end)

        ---Whether two lines touch, and whether one sticks out.
        local function check()
            local lines = client:lines("dealt")
            for index, line in ipairs(lines) do
                local low, high = startOf(line), startOf(line) + line.frame.height
                assert.is_true(high <= db.areas.dealt.distance)
                for other = index + 1, #lines do
                    local from = startOf(lines[other])
                    assert.is_true(from >= high or from + lines[other].frame.height <= low)
                end
            end
        end

        it("never cover one another, however large a crit is", function()
            for index = 1, 20 do
                deal(index, index % 3 == 0 and "CRITICAL" or "")
                check()
            end
        end)

        it("keep the crits when there is no place left", function()
            local crit = deal(7, "CRITICAL")
            for index = 1, 30 do
                deal(index)
            end
            assert.is_true(crit.frame.shown)
            assert.are.equal("7", crit.text.text)
            for index = 101, 110 do
                deal(index, "CRITICAL")
            end
            local texts = client:texts("dealt")
            assert.are.equal("110", texts[#texts])
            deal(9)
            assert.are.same(texts, client:texts("dealt"))
        end)

        it("have a place even when one alone is too large", function()
            Addon:SetArea("dealt", "distance", 40)
            Addon:SetArea("dealt", "size", 60)
            deal(1)
            deal(2)
            assert.are.same({ "2" }, client:texts("dealt"))
        end)
    end)

    describe("have their way shown", function()
        ---Where the dots are, from the middle of the bottom.
        local function dots(area)
            local at = {}
            for _, dot in ipairs(Addon.areas[area].dots or {}) do
                if dot.shown then at[#at + 1] = { dot.points[1][4], dot.points[1][5] } end
            end
            return at
        end

        it("in dots while you move them, and only those you move", function()
            assert.are.same({}, dots("dealt"))
            Addon.places.dealt.options.onEdit(true)
            local way = dots("dealt")
            assert.is_true(#way > 5)
            for index, dot in ipairs(way) do
                assert.are.equal(0, dot[1])
                assert.is_true(dot[2] >= 0 and dot[2] <= db.areas.dealt.distance)
                if index > 1 then assert.is_true(dot[2] > way[index - 1][2]) end
            end
            assert.are.same({}, dots("taken"))
            Addon.places.dealt.options.onEdit(false)
            assert.are.same({}, dots("dealt"))
        end)

        it("as they go now: down, to both sides, or nowhere", function()
            Addon.places.taken.options.onEdit(true)
            local way = dots("taken")
            assert.is_true(way[1][2] > way[#way][2])
            Addon:SetArea("taken", "motion", "fountain")
            local left, right, highest = false, false, 0
            for _, dot in ipairs(dots("taken")) do
                left, right = left or dot[1] < 0, right or dot[1] > 0
                highest = math.max(highest, dot[2])
            end
            assert.is_true(left and right)
            assert.is_true(highest <= db.areas.taken.distance)
            assert.is_true(highest > 0.9 * db.areas.taken.distance)
            Addon:SetArea("taken", "motion", "still")
            assert.are.same({}, dots("taken"))
        end)
    end)

    describe("of the same", function()
        before_each(function()
            Addon:Set("merge", 0.4)
        end)

        it("add up in the place of the first", function()
            local first = deal(100)
            assert.are.equal("100", first.text.text)
            client:advance(0.3)
            assert.are.equal(first, deal(1000))
            client:advance(0.3)
            deal(5)
            assert.are.same({ "1,105 x3" }, client:texts("dealt"))
            client:advance(0.5)
            deal(5)
            assert.are.equal(2, #client:lines("dealt"))
        end)

        it("get nothing added when they are about to go", function()
            for _ = 1, 8 do
                deal(10)
                client:advance(0.3)
            end
            assert.is_true(#Addon.areas.dealt.lines > 1)
        end)

        it("are of one school, one kind and one icon, and not hidden", function()
            deal(1)
            deal(2, "", FIRE)
            deal(3, "CRITICAL")
            deal(SECRET)
            deal(SECRET)
            client:swing(1)
            deal(4)
            client:hit("target", "DODGE", "", 0, PHYSICAL)
            client:hit("target", "DODGE", "", 0, PHYSICAL)
            assert.are.equal(8, #client:lines("dealt"))
        end)
    end)

    describe("of a crit", function()
        it("are bigger and come in with a move of their own", function()
            local plain, crit = deal(10), deal(20, "CRITICAL")
            assert.are.equal(db.areas.dealt.size, plain.text.font[2])
            assert.are.equal(db.areas.dealt.size * db.critSize, crit.text.font[2])
            assert.is_nil(plain.entered)
            assert.is_true(crit.entered.playing)
        end)

        it("have the move made once, and stop it for the next", function()
            local crit = deal(20, "CRITICAL")
            local move = crit.entered
            client:advance(5)
            crit = deal(20, "CRITICAL")
            assert.are.equal(move, crit.entered)
            assert.are.equal(2, move.plays)
            move.playing = true
            client.regions = {}
            crit.frame:Hide()
            deal(5)
            assert.is_false(move.playing)
        end)

        it("have none when you want none", function()
            Addon:Set("critMove", Addon.NO_MOVE)
            assert.is_nil(deal(20, "CRITICAL").entered)
        end)
    end)

    describe("of a wallop", function()
        local function normal(count)
            for _ = 1, count or 10 do
                deal(100)
            end
        end

        it("are far above your average, once that is known", function()
            normal(9)
            assert.is_nil(deal(1000).entered, "too soon to tell")
            start()
            Addon:Set("merge", 0)
            normal()
            local line = deal(300)
            assert.is_true(line.entered.playing)
            assert.is_true(line.text.font[2] > db.areas.dealt.size * db.critSize)
        end)

        it("are no more once you hit that hard all the time", function()
            normal()
            for _ = 1, 40 do
                deal(300)
            end
            assert.is_nil(deal(310).entered)
        end)

        it("are not every spell beside the ticks of another", function()
            for _ = 1, 10 do
                deal(40)
                deal(40)
                deal(40)
                deal(40)
                deal(300)
            end
            assert.is_nil(deal(300).entered)
        end)

        it("do not count hidden ones, nor are there when you want none", function()
            normal()
            assert.is_nil(deal(SECRET).entered)
            Addon:Set("wallops", false)
            assert.is_nil(deal(5000).entered)
        end)

        it("stay on a line of their own", function()
            normal()
            Addon:Set("merge", 0.4)
            local small = deal(100)
            assert.are_not.equal(small, deal(900))
        end)
    end)

    it("have a font of their own for what stands out and for a school, when you want", function()
        local media = LibStub("LibSharedMedia-3.0")
        for _, key in ipairs({ "crit", "wallop", "kills", "fire" }) do
            media:Register("font", key, "Interface\\" .. key .. ".ttf")
        end
        local function fontOf(line)
            return line.text.font[1]
        end
        local usual = media:Fetch("font", Addon.DefaultFont())
        Addon:SetFontFor("fire", "fire")
        Addon:SetFontFor("crit", "crit")
        assert.are.equal(usual, fontOf(deal(100)))
        assert.are.equal("Interface\\fire.ttf", fontOf(deal(100, "", FIRE)))
        assert.are.equal("Interface\\crit.ttf", fontOf(deal(100, "CRITICAL", FIRE)))
        for _ = 1, 10 do
            deal(100)
        end
        assert.are.equal("Interface\\crit.ttf", fontOf(deal(900, "CRITICAL", FIRE)), "a wallop without its own")
        Addon:SetFontFor("wallop", "wallop")
        assert.are.equal("Interface\\wallop.ttf", fontOf(deal(9000, "CRITICAL", FIRE)))
        client:kill("Creature-1"):advance(0.1)
        assert.are.equal(usual, fontOf(client:lines("kills")[1]))
        Addon:SetFontFor("kills", "kills")
        client:advance(3)
        deal(100)
        client:kill("Creature-1"):advance(0.1)
        assert.are.equal("Interface\\kills.ttf", fontOf(client:lines("kills")[1]))
        Addon:SetFontFor("fire", nil)
        Addon:SetFontFor("crit", "gone")
        assert.are.equal(usual, fontOf(deal(1, "", FIRE)))
        assert.are.equal(usual, fontOf(deal(1, "CRITICAL")))
    end)

    it("have ElvUI's combat font, the game's, or yours", function()
        assert.are.equal(LibStub("LibSharedMedia-3.0"):Fetch("font", Addon.DefaultFont()), deal(1).text.font[1])
        start({ elvui = true })
        assert.are.equal("elv-combat", deal(1).text.font[1])
        LibStub("LibSharedMedia-3.0"):Register("font", "Mine", "Interface\\mine.ttf")
        Addon:Set("font", "Mine")
        Addon:Set("outline", "thick")
        local font = deal(2, "", FIRE).text.font
        assert.are.equal("Interface\\mine.ttf", font[1])
        assert.are.equal("THICKOUTLINE", font[3])
    end)
end)
