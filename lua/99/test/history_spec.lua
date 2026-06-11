-- luacheck: globals describe it assert
local _99 = require("99")
local test_utils = require("99.test.test_utils")
local history = require("99.history")
local eq = assert.are.same

describe("prompt history", function()
  local temp_file = vim.fn.tempname() .. "-history.json"

  before_each(function()
    -- Point history to a temporary file for tests
    history.FILE_PATH = temp_file
    history.clear()
  end)

  after_each(function()
    pcall(os.remove, temp_file)
  end)

  it("should start with an empty history", function()
    local h = history.get_history()
    eq(0, #h)
  end)

  it("should save a prompt with metadata", function()
    history.save("explain how this plugin works", "lua/99/init.lua", "search")
    local h = history.get_history()
    eq(1, #h)

    local entry = h[1]
    eq("explain how this plugin works", entry.prompt)
    eq("lua/99/init.lua", entry.file)
    eq("search", entry.operation)
    assert(entry.id ~= nil)
    assert(entry.timestamp ~= nil)
    assert(entry.formatted_time ~= nil)
  end)

  it("should delete a prompt by ID", function()
    history.save("prompt 1", "file1.lua", "vibe")
    history.save("prompt 2", "file2.lua", "search")

    local h = history.get_history()
    eq(2, #h)

    local id_to_delete = h[1].id
    local deleted = history.delete(id_to_delete)
    assert(deleted)

    local h2 = history.get_history()
    eq(1, #h2)
    eq("prompt 2", h2[1].prompt)
  end)

  it("should clear all history", function()
    history.save("prompt 1", "file1.lua", "vibe")
    history.save("prompt 2", "file2.lua", "search")

    local h = history.get_history()
    eq(2, #h)

    history.clear()
    local h2 = history.get_history()
    eq(0, #h2)
  end)
end)
