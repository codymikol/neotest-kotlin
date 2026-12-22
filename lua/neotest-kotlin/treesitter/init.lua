local neotest = require("neotest.lib")

local class_query = require("neotest-kotlin.treesitter.class-query")
local import_query = require("neotest-kotlin.treesitter.import-query")
local package_query = require("neotest-kotlin.treesitter.package-query")

local M = {}

---@enum neotest.PositionType
M.PositionType = {
  dir = "dir",
  file = "file",
  namespace = "namespace",
  test = "test",
}

---@class neotest.Position
---@field id string
---@field type neotest.PositionType
---@field name string
---@field path string
---@field range integer[]

---@class Position : neotest.Position
---@field custom_id string a custom id that differs from the name
---@field class? string the class declaring a test, when the query captures it

---Parse a file into a scratch buffer and run `fn` on the Kotlin syntax tree.
---@generic T
---@param path string
---@param fn fun(root: TSNode, bufnr: integer): T
---@return T
local function with_tree(path, fn)
  local language = "kotlin"

  local bufnr = vim.api.nvim_create_buf(false, true)
  local ok, result = pcall(function()
    local content = vim.fn.readfile(path)
    vim.api.nvim_buf_set_lines(bufnr, 0, -1, false, content)
    vim.api.nvim_set_option_value("filetype", language, { buf = bufnr })

    local parser = vim.treesitter.get_parser(bufnr, language, {})
    if not parser then
      error("Kotlin parser is not available. Please ensure it's installed.")
    end

    local tree = parser:parse()[1]
    return fn(tree:root(), bufnr)
  end)

  vim.api.nvim_buf_delete(bufnr, { force = true })

  if not ok then
    error(result, 0)
  end

  return result
end

---Get all matches for the query perform on the path
---@param path string
---@param query string
---@return string[]
function M.matches(path, query)
  return with_tree(path, function(root, bufnr)
    ---@type vim.treesitter.Query
    local treesitter_query = vim.treesitter.query.parse("kotlin", query)
    local results = {}

    for _, match, _ in treesitter_query:iter_matches(root, bufnr, 0, -1) do
      for _, nodes in pairs(match) do
        for _, node in ipairs(nodes) do
          local text = vim.treesitter.get_node_text(node, bufnr)

          if type(text) == "table" then
            table.insert(results, table.concat(text, "\n"))
          else
            table.insert(results, text)
          end
        end
      end
    end

    return results
  end)
end

---@class neotest-kotlin.Import
---@field path string the imported name, without any alias or `.*`
---@field alias? string the `as` name, without backticks
---@field wildcard boolean whether the import ends in `.*`

---List the imports of a file, one entry per import statement
---@param file string
---@return neotest-kotlin.Import[]
function M.imports(file)
  return with_tree(file, function(root, bufnr)
    ---@type vim.treesitter.Query
    local treesitter_query = vim.treesitter.query.parse("kotlin", import_query)
    local imports = {}

    local function text(nodes)
      return nodes and vim.treesitter.get_node_text(nodes[1], bufnr)
    end

    -- The identifier's own text keeps any backticks and comments written
    -- between its segments.
    local function dotted_path(identifier)
      local segments = {}
      for child in identifier:iter_children() do
        if child:type() == "simple_identifier" then
          local segment = vim.treesitter.get_node_text(child, bufnr)
          table.insert(segments, (segment:gsub("`", "")))
        end
      end
      return table.concat(segments, ".")
    end

    for _, match in treesitter_query:iter_matches(root, bufnr, 0, -1) do
      local captures = {}
      for id, nodes in pairs(match) do
        captures[treesitter_query.captures[id]] = nodes
      end

      local alias = text(captures.alias)
      table.insert(imports, {
        path = dotted_path(captures.path[1]),
        alias = alias and alias:gsub("`", ""),
        wildcard = captures.wildcard ~= nil,
      })
    end

    return imports
  end)
end

---List all classes in a provided file using treesitter
---@param file string
---@return string[] classes
function M.list_all_classes(file)
  return M.matches(file, class_query)
end

---Get the first java package in a provided file using treesitter
---@param file string
---@return string? package
function M.java_package(file)
  return M.matches(file, package_query)[1]
end

---Creates a neotest id of the form 'path::namespace::test' using the Position.custom_id if it exists otherwise name.
---@param position Position
---@param parents Position[]
---@return string
local function position_id(position, parents)
  return table.concat(
    vim
      .iter({
        position.path,
        ---@param pos Position
        vim.tbl_map(function(pos)
          return pos.custom_id or pos.name
        end, parents),
        position.custom_id or position.name,
      })
      :flatten(math.huge)
      :totable(),
    "::"
  )
end

---builds a neotest.Position from a treesitter query
---@param file_path string
---@param source string
---@param captured_nodes table<string, userdata>
---@param metadata table<string, vim.treesitter.query.TSMetadata>
---@return Position
local function build_position(file_path, source, captured_nodes, metadata)
  ---@param captured_nodes table<string, userdata>
  local function get_match_type(captured_nodes)
    if captured_nodes["test.name"] then
      return "test"
    end
    if captured_nodes["namespace.name"] then
      return "namespace"
    end
  end

  local match_type = get_match_type(captured_nodes)
  if match_type then
    local node_name = match_type .. ".name"
    ---@type string
    local name = vim.treesitter.get_node_text(captured_nodes[node_name], source)

    local definition = captured_nodes[match_type .. ".definition"]

    local class = captured_nodes["test.class"]

    return {
      type = match_type,
      path = file_path,
      name = name,
      custom_id = metadata[node_name] and metadata[node_name].text,
      range = { definition:range() },
      class = class and vim.treesitter.get_node_text(class, source),
    }
  end
end

---Uses neotest.treeistter.parse_positions to discover all namespaces/tests in a file.
---@param file string
---@return neotest.Tree?
function M.parse_positions(file)
  -- Required here: the framework handlers use this module themselves.
  local framework = require("neotest-kotlin.frameworks").detect(file)

  return neotest.treesitter.parse_positions(file, framework.query(file), {
    nested_namespaces = true,
    nested_tests = false,
    build_position = build_position,
    position_id = position_id,
  })
end

return M
