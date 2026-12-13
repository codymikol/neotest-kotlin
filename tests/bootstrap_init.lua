local M = {}

--- Initialize the test environment.
--- Thie file will run once before attempting to run PlenaryBustedDirectory.
function M.init()
  vim.cmd([[set runtimepath=$VIMRUNTIME]]) -- reset, otherwise it contains all of $PATH
  vim.opt.swapfile = false
  local site_dir = ".tests/all/site"
  vim.opt.packpath = { site_dir } -- set packpath to the site directory

  -- Clone down plugins, add to runtimepath
  local plugins = {
    ["plenary.nvim"] = { url = "https://github.com/nvim-lua/plenary.nvim" },
    ["nvim-nio"] = { url = "https://github.com/nvim-neotest/nvim-nio" },
    ["nvim-treesitter"] = {
      url = "https://github.com/nvim-treesitter/nvim-treesitter",
      branch = "main",
    },
    neotest = { url = "https://github.com/nvim-neotest/neotest" },
  }

  for plugin, data in pairs(plugins) do
    local plugin_path = site_dir .. "/pack/deps/start/" .. plugin
    if vim.fn.isdirectory(plugin_path) ~= 1 then
      local branch = data.branch and (" --branch " .. data.branch) or ""
      os.execute(
        "git clone --depth 1" .. branch .. " " .. data.url .. " " .. plugin_path
      )
    else
      print("Plugin " .. plugin .. " already downloaded")
    end

    print("Adding to runtimepath: " .. plugin_path)
    vim.opt.runtimepath:append(plugin_path)
  end

  print("Runtime path: " .. vim.inspect(vim.opt.runtimepath:get()))
  print("Package path: " .. package.path)

  -- Check availability
  require("plenary")
  require("neotest")
  require("nio")
  require("nvim-treesitter")

  -- Install the kotlin parser (requires the tree-sitter CLI). It goes into
  -- its own start package so that each test's nvim instance, which only
  -- shares the packpath, can still find it.
  require("nvim-treesitter").setup({
    install_dir = vim.fn.fnamemodify(
      site_dir .. "/pack/deps/start/treesitter-parsers",
      ":p"
    ),
  })
  local ok = require("nvim-treesitter").install({ "kotlin" }):wait(300000)
  if not ok then
    error("Failed to install the kotlin treesitter parser")
  end

  -- Check if PlenaryBustedDirectory command is available
  vim.cmd([[runtime plugin/plenary.vim]])
  if vim.fn.exists(":PlenaryBustedDirectory") == 0 then
    vim.notify(
      "minimal_init.lua: Failed to find PlenaryBustedDirectory command. Aborting!",
      vim.log.levels.ERROR
    )
    vim.cmd("q!")
  end
end

M.init()
