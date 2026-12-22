local junit_query = require("neotest-kotlin.treesitter.junit-query")
local stacktrace = require("neotest-kotlin.frameworks.stacktrace")
local treesitter = require("neotest-kotlin.treesitter")

local TEST_ANNOTATION = "org.junit.jupiter.api.Test"

---JUnit Jupiter (JUnit 5) tests.
---@type neotest-kotlin.Framework
local M = { name = "junit" }

---The names `@Test` is imported under in a file: `Test` (or its alias) when
---it's imported directly or through `org.junit.jupiter.api.*`.
---@param file string
---@return string[]
local function imported_test_annotations(file)
  local annotations = {}

  for _, import in ipairs(treesitter.imports(file)) do
    local name
    if import.wildcard and import.path == "org.junit.jupiter.api" then
      name = "Test"
    elseif not import.wildcard and import.path == TEST_ANNOTATION then
      name = import.alias or "Test"
    end

    if name then
      table.insert(annotations, name)
      -- user_type keeps the backticks an alias may be written with.
      table.insert(annotations, "`" .. name .. "`")
    end
  end

  return annotations
end

---A file is JUnit when it imports Jupiter's `@Test` or uses it fully qualified.
function M.detect(file)
  if #imported_test_annotations(file) > 0 then
    return true
  end

  local source = table.concat(vim.fn.readfile(file), "\n")
  return source:find("@" .. TEST_ANNOTATION, 1, true) ~= nil
end

function M.query(file)
  local annotations = imported_test_annotations(file)
  table.insert(annotations, TEST_ANNOTATION)

  local quoted = vim.tbl_map(function(name)
    -- A backtick alias may contain `"` or `\`, which would break the query.
    local escaped = name:gsub('[\\"]', "\\%0")
    return '"' .. escaped .. '"'
  end, annotations)

  return string.format(junit_query, table.concat(quoted, " "))
end

---JUnit tests are reported by their short class name, e.g.
---"JUnitExample > should pass() PASSED"
function M.reported_class(_, class)
  return class
end

function M.position_name(segment, _, is_test)
  if not is_test then
    return segment
  end

  segment = segment:gsub("%(%)$", "")
  -- Kotlin function names that aren't plain identifiers are declared with
  -- backticks, which neotest keeps in the position id.
  if not segment:match("^[%a_][%w_]*$") then
    segment = "`" .. segment .. "`"
  end

  return segment
end

function M.parse_errors(output, file_name)
  return stacktrace.first_error(output, file_name)
end

---Runs a single test method, or the whole class for a file or namespace.
function M.run_filter(position, package)
  if position.type == "test" then
    -- Gradle filters by the JVM method name, without backticks
    local method = position.name:gsub("^`(.*)`$", "%1")
    return string.format("%s.%s.%s", package, position.class, method)
  end

  return string.format(
    "%s.%s",
    package,
    treesitter.list_all_classes(position.path)[1]
  )
end

return M
