-- hearth/core/library_query.lua: search, filters, orders and pages of the library.
local LibraryQuery = require("hearth/core/library_query")

local function book(file, title, authors, status, extra)
    local b = { file = file, title = title, authors = authors, status = status, mtime = 0 }
    for k, v in pairs(extra or {}) do
        b[k] = v
    end
    return b
end

local function shelf()
    return {
        book("/b/quijote.epub", "Don Quijote", "Miguel de Cervantes", "reading", {
            percent = 0.07,
            history = 1,
            favorite = true,
        }),
        book("/b/orgullo.epub", "Orgullo y prejuicio", "Jane Austen", "reading", {
            percent = 0.62,
            history = 2,
        }),
        book("/b/frank.epub", "Frankenstein", "Mary Shelley", "abandoned", {
            percent = 0.41,
            history = 3,
        }),
        book(
            "/b/marianela.epub",
            "Marianela",
            "Benito Pérez Galdós",
            "complete",
            { history = 4 }
        ),
        book("/b/tristana.epub", "Tristana", "Benito Pérez Galdós", "new", { mtime = 20 }),
        book("/b/avila.epub", "Ávila de los caballeros", "Anónimo", "new", { mtime = 30 }),
        book("/b/alicia.epub", "Alicia", "Lewis Carroll", "new", { mtime = 10, favorite = true }),
    }
end

local function titles(list)
    local out = {}
    for i, b in ipairs(list) do
        out[i] = b.title
    end
    return table.concat(out, " | ")
end

describe("LibraryQuery", function()
    it("folds case and accents", function()
        assert.are.equal("avila galdos nino", LibraryQuery.fold("Ávila GALDÓS Niño"))
        assert.are.equal("uber cafe", LibraryQuery.fold("über café"))
        assert.are.equal("", LibraryQuery.fold(nil))
    end)

    it("finds the surname of the first author", function()
        assert.are.equal("Galdós", LibraryQuery.surname("Benito Pérez Galdós"))
        assert.are.equal("Austen", LibraryQuery.surname("Jane Austen\nOther Writer"))
        assert.are.equal("Clarín", LibraryQuery.surname("Clarín"))
        assert.are.equal("", LibraryQuery.surname(nil))
    end)

    it("filters by status and favorites", function()
        local books = shelf()
        local function run(filter)
            return titles(LibraryQuery.run(books, { filter = filter, sort = "title" }))
        end
        assert.are.equal(
            "Alicia | Ávila de los caballeros | Don Quijote | Frankenstein | Marianela | "
                .. "Orgullo y prejuicio | Tristana",
            run("all")
        )
        assert.are.equal("Don Quijote | Frankenstein | Orgullo y prejuicio", run("reading"))
        assert.are.equal("Alicia | Ávila de los caballeros | Tristana", run("new"))
        assert.are.equal("Marianela", run("complete"))
        assert.are.equal("Alicia | Don Quijote", run("favorites"))
    end)

    it("sorts by recent, author and progress", function()
        local books = shelf()
        local function run(sort)
            return titles(LibraryQuery.run(books, { filter = "all", sort = sort }))
        end
        -- History first, then the newest files.
        assert.are.equal(
            "Don Quijote | Orgullo y prejuicio | Frankenstein | Marianela | "
                .. "Ávila de los caballeros | Tristana | Alicia",
            run("recent")
        )
        -- Anónimo, Austen, Carroll, Cervantes, Galdós (two, by title), Shelley.
        assert.are.equal(
            "Ávila de los caballeros | Orgullo y prejuicio | Alicia | Don Quijote | "
                .. "Marianela | Tristana | Frankenstein",
            run("author")
        )
        -- Started ones by how far along, then new, then finished.
        assert.are.equal(
            "Orgullo y prejuicio | Frankenstein | Don Quijote | Alicia | "
                .. "Ávila de los caballeros | Tristana | Marianela",
            run("progress")
        )
    end)

    it("searches title and authors, without accents, leaving the filter aside", function()
        local books = shelf()
        local found =
            LibraryQuery.run(books, { filter = "complete", sort = "title", search = " galdos " })
        assert.are.equal("Marianela | Tristana", titles(found))
        assert.are.equal(
            "Ávila de los caballeros",
            titles(LibraryQuery.run(books, { search = "AVILA" }))
        )
        assert.are.equal("", titles(LibraryQuery.run(books, { search = "zzz" })))
    end)

    it("cuts pages and keeps the index in range", function()
        local list = {}
        for i = 1, 25 do
            list[i] = i
        end
        local items, index, count = LibraryQuery.page(list, 3, 12)
        assert.are.same({ 25 }, items)
        assert.are.equal(3, index)
        assert.are.equal(3, count)
        index = select(2, LibraryQuery.page(list, 9, 12))
        assert.are.equal(3, index)
        items, index, count = LibraryQuery.page({}, 2, 12)
        assert.are.same({}, items)
        assert.are.equal(1, index)
        assert.are.equal(1, count)
    end)

    it("knows the choices", function()
        assert.is_true(LibraryQuery.isChoice(LibraryQuery.SORTS, "author"))
        assert.is_false(LibraryQuery.isChoice(LibraryQuery.FILTERS, "deleted"))
        assert.is_false(LibraryQuery.isChoice(LibraryQuery.MODES, nil))
    end)
end)
