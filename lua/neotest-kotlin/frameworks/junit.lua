local annotation_query = require("neotest-kotlin.treesitter.annotation-query")
local annotation_spec_query =
  require("neotest-kotlin.treesitter.annotation-spec-query")
local import_query = require("neotest-kotlin.treesitter.import-query")
local junit_query = require("neotest-kotlin.treesitter.junit-query")
local stacktrace = require("neotest-kotlin.frameworks.stacktrace")
local treesitter = require("neotest-kotlin.treesitter")

local TEST_ANNOTATIONS = { "org.junit.jupiter.api.Test", "kotlin.test.Test" }

---JUnit Jupiter (JUnit 5) tests, including those written with `kotlin.test`.
---@type neotest-kotlin.Framework
local M = { name = "junit" }

---Whether a bare `@Test` in `file` can come from `kotlin.test.*`. Kotest specs
---often import that only for its assertions.
---@param file string
local function uses_wildcard_test(file)
  -- In an AnnotationSpec, a bare `@Test` is the spec's own annotation. A file
  -- gets one handler, so one such class hands the whole file to Kotest, and
  -- otherwise a bare `@Test` hands it to JUnit, dropping any FunSpec etc.
  -- An aliased or indirect base (`class A : BaseSpec()`) isn't recognized, so
  -- JUnit claims it.
  return vim.list_contains(treesitter.matches(file, annotation_query), "Test")
    and #treesitter.matches(file, annotation_spec_query) == 0
end

---The names `@Test` is imported under in a file: `Test` (or its alias) when
---it's imported directly or through a wildcard import.
---@param file string
---@return string[]
local function imported_test_annotations(file)
  local annotations = {}
  local kotlin_test_wildcard = false
  local test_name_taken = false

  for _, import in ipairs(treesitter.matches(file, import_query)) do
    -- Strip comments and collapse whitespace: "import a.b.C as D"
    import = import:gsub("/%*.-%*/", ""):gsub("//[^\n]*", "")
    import = vim.trim((import:gsub("%s+", " ")))
    local path = import:match("^import ([%w_.]+)")
    local alias = import:match(" as ([%w_]+)$")
    -- An explicit import of any `Test` wins over a wildcard one
    test_name_taken = test_name_taken
      or (alias or (path or ""):match("[%w_]+$")) == "Test"

    if path == "org.junit.jupiter.api." and vim.endswith(import, "*") then
      table.insert(annotations, "Test")
    elseif path == "kotlin.test." and vim.endswith(import, "*") then
      kotlin_test_wildcard = true
    elseif vim.list_contains(TEST_ANNOTATIONS, path) then
      table.insert(annotations, alias or "Test")
    end
  end

  if
    kotlin_test_wildcard
    and not test_name_taken
    and uses_wildcard_test(file)
  then
    table.insert(annotations, "Test")
  end

  return annotations
end

---A file is JUnit when it imports a supported `@Test` or uses it fully qualified.
function M.detect(file)
  if #imported_test_annotations(file) > 0 then
    return true
  end

  return vim.iter(treesitter.matches(file, annotation_query)):any(function(name)
    return vim.list_contains(TEST_ANNOTATIONS, name)
  end)
end

function M.query(file)
  local annotations = imported_test_annotations(file)
  vim.list_extend(annotations, TEST_ANNOTATIONS)

  local quoted = vim.tbl_map(function(name)
    return string.format('"%s"', name)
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
