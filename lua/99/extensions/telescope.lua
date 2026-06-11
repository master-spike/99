local pickers_util = require("99.extensions.pickers")

local M = {}

--- @param list string[]
--- @param value string
--- @return number
local function index_of(list, value)
  for i, item in ipairs(list) do
    if item == value then
      return i
    end
  end
  return 1
end

--- @param provider _99.Providers.BaseProvider?
function M.select_model(provider)
  local ok, pickers = pcall(require, "telescope.pickers")
  if not ok then
    vim.notify(
      "99: telescope.nvim is required for this extension",
      vim.log.levels.ERROR
    )
    return
  end

  local finders = require("telescope.finders")
  local conf = require("telescope.config").values
  local actions = require("telescope.actions")
  local action_state = require("telescope.actions.state")

  pickers_util.get_models(provider, function(models, current)
    pickers
      .new({}, {
        prompt_title = "99: Select Model (current: " .. current .. ")",
        default_selection_index = index_of(models, current),
        finder = finders.new_table({ results = models }),
        sorter = conf.generic_sorter({}),
        attach_mappings = function(prompt_bufnr)
          actions.select_default:replace(function()
            actions.close(prompt_bufnr)
            local selection = action_state.get_selected_entry()
            if not selection then
              return
            end
            pickers_util.on_model_selected(selection[1])
          end)
          return true
        end,
      })
      :find()
  end)
end

function M.select_provider()
  local ok, pickers = pcall(require, "telescope.pickers")
  if not ok then
    vim.notify(
      "99: telescope.nvim is required for this extension",
      vim.log.levels.ERROR
    )
    return
  end

  local finders = require("telescope.finders")
  local conf = require("telescope.config").values
  local actions = require("telescope.actions")
  local action_state = require("telescope.actions.state")

  local info = pickers_util.get_providers()

  pickers
    .new({}, {
      prompt_title = "99: Select Provider (current: " .. info.current .. ")",
      default_selection_index = index_of(info.names, info.current),
      finder = finders.new_table({ results = info.names }),
      sorter = conf.generic_sorter({}),
      attach_mappings = function(prompt_bufnr)
        actions.select_default:replace(function()
          actions.close(prompt_bufnr)
          local selection = action_state.get_selected_entry()
          if not selection then
            return
          end
          pickers_util.on_provider_selected(selection[1], info.lookup)
        end)
        return true
      end,
    })
    :find()
end

function M.select_prompt_history()
  local ok, pickers = pcall(require, "telescope.pickers")
  if not ok then
    vim.notify(
      "99: telescope.nvim is required for this extension",
      vim.log.levels.ERROR
    )
    return
  end

  local finders = require("telescope.finders")
  local conf = require("telescope.config").values
  local actions = require("telescope.actions")
  local action_state = require("telescope.actions.state")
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

  pickers
    .new({}, {
      prompt_title = "99: Prompt History",
      finder = finders.new_table({
        results = reversed,
        entry_maker = function(entry)
          local filename = entry.file ~= ""
              and vim.fn.fnamemodify(entry.file, ":t")
            or "No File"
          local snippet = entry.prompt:gsub("\n", " ")
          local display = string.format(
            "[%s] %s: %s",
            entry.formatted_time,
            filename,
            snippet
          )
          return {
            value = entry,
            display = display,
            ordinal = display,
          }
        end,
      }),
      sorter = conf.generic_sorter({}),
      attach_mappings = function(prompt_bufnr)
        actions.select_default:replace(function()
          local selection = action_state.get_selected_entry()
          if not selection then
            return
          end
          actions.close(prompt_bufnr)
          local entry = selection.value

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
        end)
        return true
      end,
    })
    :find()
end

return M
