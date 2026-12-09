-- Same base as koreader/.luacheckrc (std, self), but stricter: no ignored warnings.
std = "luajit"
self = false
unused_args = false
max_line_length = 100

-- Hearth defines no globals (rule A4). KOReader's globals are read-only, and only where allowed.
globals = {}
read_globals = {}

exclude_files = { "koreader/", ".koreader-home/", ".koreader-smoke/" }

-- Rule A4: G_reader_settings is touched only by the settings store.
files["hearth.koplugin/hearth/core/store.lua"] = { read_globals = { "G_reader_settings" } }

-- Translation catalogs hold long strings on purpose.
files["hearth.koplugin/hearth/locale/"] = { max_line_length = false }

files["spec/"] = { std = "+busted" }
