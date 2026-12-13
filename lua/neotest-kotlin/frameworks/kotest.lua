local kotest_query = require("neotest-kotlin.treesitter.kotest-query")
local stacktrace = require("neotest-kotlin.frameworks.stacktrace")
local treesitter = require("neotest-kotlin.treesitter")

---Kotest specs. The fallback handler for any file no other framework claims.
---@type neotest-kotlin.Framework
local M = { name = "kotest" }

function M.detect(_)
  return true
end

function M.query(_)
  return kotest_query
end

---Kotest specs are reported by their fully qualified class name, e.g.
---"org.example.KotestDescribeSpec > a namespace > a test PASSED"
function M.reported_class(package, class)
  return package .. "." .. class
end

function M.position_name(segment, reported_class, _)
  -- Deeply nested tests potentially have segments prefixed by the
  -- fully qualified class name.
  --
  -- example: org.example.KotestDescribeExample.this is the test name
  if vim.startswith(segment, reported_class .. ".") then
    return segment:sub(#reported_class + 2)
  end

  return segment
end

function M.parse_errors(output, file_name)
  -- Match a Kotest soft assertion
  --
  -- Example:
  -- ```text
  -- org.example.KotestFunSpec > namespace > fail FAILED
  -- io.kotest.assertions.MultiAssertionError: The following 3 assertions failed:
  -- 1) expected:<"b"> but was:<"a">
  -- at org.example.KotestFunSpec$1$1$2.invokeSuspend(KotestFunSpec.kt:15)
  -- 2) expected:<"c"> but was:<"b">
  -- at org.example.KotestFunSpec$1$1$2.invokeSuspend(KotestFunSpec.kt:16)
  -- 3) expected:<"d"> but was:<"c">
  -- at org.example.KotestFunSpec$1$1$2.invokeSuspend(KotestFunSpec.kt:17)
  -- ```
  -- Output: {
  --   { message = 'expected:<"b"> but was:<"a">', line = 14 }
  --   { message = 'expected:<"c"> but was:<"b">', line = 15 }
  --   { message = 'expected:<"d"> but was:<"c">', line = 16 }
  -- }
  if #output >= 3 and output[2]:find("MultiAssertionError") then
    local errors = {}
    local count =
      tonumber(output[2]:match("MultiAssertionError: The following (%d+)"))
    if count == nil then
      return errors
    end

    local total_test_assertion_lines = (count * 2) + 2
    if #output < total_test_assertion_lines then
      return errors
    end

    for i = 3, total_test_assertion_lines, 2 do
      local message = output[i]:match("%) (.*)")
      local line_number = output[i + 1]:match(file_name .. ":(%d+)")
      table.insert(
        errors,
        { message = vim.trim(message), line = tonumber(line_number) - 1 }
      )
    end

    return errors
  end

  return stacktrace.first_error(output, file_name)
end

---Runs the whole spec; Kotest filters tests within it by environment variable.
function M.run_filter(position, package)
  return M.reported_class(
    package,
    treesitter.list_all_classes(position.path)[1]
  )
end

return M
