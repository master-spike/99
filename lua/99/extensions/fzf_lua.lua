local pickers_util = require("99.extensions.pickers")

local M = {}

-- move the current value to the top of the list so fzf opens with it focused
--- @param list string[]
--- @param current string
--- @return string[]
local function promote_current(list, current)
  local out = { unpack(list) }
  for i, item in ipairs(out) do
    if item == current then
      table.remove(out, i)
      table.insert(out, 1, current)
      break
    end
  end
  return out
end

--- @param provider _99.Providers.BaseProvider?
function M.select_model(provider)
  local ok, fzf = pcall(require, "fzf-lua")
  if not ok then
    vim.notify(
      "99: fzf-lua is required for this extension",
      vim.log.levels.ERROR
    )
    return
  end

  pickers_util.get_models(provider, function(models, current)
    fzf.fzf_exec(promote_current(models, current), {
      prompt = "99: Select Model (current: " .. current .. ")> ",
      actions = {
        ["enter"] = function(selected)
          if not selected or #selected == 0 then
            return
          end
          pickers_util.on_model_selected(selected[1])
        end,
      },
    })
  end)
end

function M.select_provider()
  local ok, fzf = pcall(require, "fzf-lua")
  if not ok then
    vim.notify(
      "99: fzf-lua is required for this extension",
      vim.log.levels.ERROR
    )
    return
  end

  local info = pickers_util.get_providers()

  fzf.fzf_exec(promote_current(info.names, info.current), {
    prompt = "99: Select Provider (current: " .. info.current .. ")> ",
    actions = {
      ["enter"] = function(selected)
        if not selected or #selected == 0 then
          return
        end
        pickers_util.on_provider_selected(selected[1], info.lookup)
      end,
    },
  })
end

function M.select_prompt_history()
  local ok, fzf = pcall(require, "fzf-lua")
  if not ok then
    vim.notify(
      "99: fzf-lua is required for this extension",
      vim.log.levels.ERROR
    )
    return
  end

  local history_mod = require("99.history")
  local history = history_mod.get_history()
  if #history == 0 then
    vim.notify("99: No prompt history found", vim.log.levels.INFO)
    return
  end

  local reversed = {}
  for i = #history, 1, -1 do
    table.insert(reversed, history[i])
  end

  local display_items = {}
  for _, entry in ipairs(reversed) do
    local filename = entry.file ~= "" and vim.fn.fnamemodify(entry.file, ":t")
      or "No File"
    local snippet = entry.prompt:gsub("\n", " ")
    table.insert(
      display_items,
      string.format("[%s] %s: %s", entry.formatted_time, filename, snippet)
    )
  end

  fzf.fzf_exec(display_items, {
    prompt = "99: Prompt History> ",
    actions = {
      ["enter"] = function(selected)
        if not selected or #selected == 0 then
          return
        end
        local idx = nil
        for i, item in ipairs(display_items) do
          if item == selected[1] then
            idx = i
            break
          end
        end
        if not idx then
          return
        end

        local entry = reversed[idx]
        vim.ui.select({
          "1. Use prompt (" .. entry.operation .. ")",
          "2. Edit prompt (" .. entry.operation .. ")",
          "3. Use with Search",
          "4. Use with Vibe",
          "5. Use with Visual",
          "6. Delete from history",
        }, {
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
            local deleted = history_mod.delete(entry.id)
            if deleted then
              vim.notify("99: Prompt deleted from history")
              M.select_prompt_history()
            end
          end
        end)
      end,
    },
  })
end

return M
