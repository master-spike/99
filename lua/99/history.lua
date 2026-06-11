local utils = require("99.utils")

local M = {}

M.FILE_PATH = vim.fn.stdpath("data") .. "/99-prompt-history.json"

--- @class _99.HistoryEntry
--- @field id string
--- @field prompt string
--- @field timestamp number
--- @field formatted_time string
--- @field file string
--- @field commit string | nil
--- @field operation string

--- @return _99.HistoryEntry[]
function M.get_history()
  local data = utils.read_file_json_safe(M.FILE_PATH)
  return data or {}
end

--- @param history _99.HistoryEntry[]
function M.save_history(history)
  local dir = vim.fs.dirname(M.FILE_PATH)
  if dir and vim.fn.isdirectory(dir) == 0 then
    vim.fn.mkdir(dir, "p")
  end
  utils.write_file_json_safe(history, M.FILE_PATH)
end

--- Get git commit hash for the directory of the file
--- @param file_path string
--- @return string | nil
local function get_commit_hash(file_path)
  local dir = (file_path and file_path ~= "")
      and vim.fn.fnamemodify(file_path, ":h")
    or vim.fn.getcwd()
  local git_root = vim.fs.root(dir, ".git")
  if git_root then
    local cmd =
      string.format("git -C %s rev-parse HEAD", vim.fn.shellescape(git_root))
    local output = vim.fn.system(cmd)
    if vim.v.shell_error == 0 then
      return vim.trim(output)
    end
  end
  return nil
end

--- @param user_prompt string
--- @param file_path string
--- @param operation string
function M.save(user_prompt, file_path, operation)
  if not user_prompt or user_prompt == "" then
    return
  end

  local history = M.get_history()

  local commit = get_commit_hash(file_path)
  local entry = {
    id = tostring(os.time()) .. "-" .. tostring(math.random(1000, 9999)),
    prompt = user_prompt,
    timestamp = os.time(),
    formatted_time = os.date("%Y-%m-%d %H:%M:%S"),
    file = file_path or "",
    commit = commit,
    operation = operation or "search",
  }

  table.insert(history, entry)
  M.save_history(history)
end

--- @param id string
--- @return boolean
function M.delete(id)
  local history = M.get_history()
  local updated = {}
  local found = false
  for _, entry in ipairs(history) do
    if entry.id ~= id then
      table.insert(updated, entry)
    else
      found = true
    end
  end
  if found then
    M.save_history(updated)
  end
  return found
end

function M.clear()
  M.save_history({})
end

--- @param opts table | nil
function M.pick_prompt(opts)
  opts = opts or {}
  local history = M.get_history()
  if #history == 0 then
    vim.notify("99: No prompt history found", vim.log.levels.INFO)
    return
  end

  -- Display most recent prompts first
  local reversed = {}
  for i = #history, 1, -1 do
    table.insert(reversed, history[i])
  end

  local display_items = {}
  for _, entry in ipairs(reversed) do
    local filename = entry.file ~= "" and vim.fn.fnamemodify(entry.file, ":t")
      or "No File"
    local snippet = entry.prompt:gsub("\n", " ")
    if #snippet > 50 then
      snippet = snippet:sub(1, 47) .. "..."
    end
    table.insert(
      display_items,
      string.format("[%s] %s: %s", entry.formatted_time, filename, snippet)
    )
  end

  vim.ui.select(display_items, {
    prompt = "99: Select a prompt from history",
  }, function(selected, idx)
    if not selected or not idx then
      return
    end

    local entry = reversed[idx]
    local options = {
      "1. Use prompt (" .. entry.operation .. ")",
      "2. Edit prompt (" .. entry.operation .. ")",
      "3. Use with Search",
      "4. Use with Vibe",
      "5. Use with Visual",
      "6. Delete from history",
    }

    vim.ui.select(options, {
      prompt = "Action for: " .. entry.prompt:gsub("\n", " "),
    }, function(action_selected, action_idx)
      if not action_selected or not action_idx then
        return
      end

      local _99 = require("99")
      if action_idx == 1 then
        if entry.operation == "search" then
          _99.search({ additional_prompt = entry.prompt })
        elseif entry.operation == "vibe" then
          _99.vibe({ additional_prompt = entry.prompt })
        elseif entry.operation == "visual" then
          _99.visual({ additional_prompt = entry.prompt })
        elseif entry.operation == "tutorial" then
          _99.tutorial({ additional_prompt = entry.prompt })
        end
      elseif action_idx == 2 then
        local lines = vim.split(entry.prompt, "\n")
        if entry.operation == "search" then
          _99.search({ capture_content = lines })
        elseif entry.operation == "vibe" then
          _99.vibe({ capture_content = lines })
        elseif entry.operation == "visual" then
          _99.visual({ capture_content = lines })
        elseif entry.operation == "tutorial" then
          _99.tutorial({ capture_content = lines })
        end
      elseif action_idx == 3 then
        _99.search({ additional_prompt = entry.prompt })
      elseif action_idx == 4 then
        _99.vibe({ additional_prompt = entry.prompt })
      elseif action_idx == 5 then
        _99.visual({ additional_prompt = entry.prompt })
      elseif action_idx == 6 then
        local deleted = M.delete(entry.id)
        if deleted then
          vim.notify("99: Prompt deleted from history")
          M.pick_prompt(opts)
        else
          vim.notify("99: Failed to delete prompt", vim.log.levels.ERROR)
        end
      end
    end)
  end)
end

return M
