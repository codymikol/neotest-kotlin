---Test framework handlers.
---
---Everything that differs between test frameworks lives behind a handler,
---so the rest of the adapter never branches on the framework itself: it asks
---`detect` for the file's handler and calls that.

---@class neotest-kotlin.Framework
---@field name string
---Whether the tests in `file` are written with this framework.
---@field detect fun(file: string): boolean
---The treesitter query that discovers this framework's positions in `file`.
---@field query fun(file: string): string
---How Gradle names `class` (declared in `package`) in its test output.
---@field reported_class fun(package: string, class: string): string
---Converts a segment of a Gradle test line into the matching position name.
---@field position_name fun(segment: string, reported_class: string, is_test: boolean): string
---Parses the inline errors from a failed test's output.
---@field parse_errors fun(output: string[], file_name: string): neotest.Error[]
---The Gradle `--tests` filter that runs `position` (a file, namespace or test).
---@field run_filter fun(position: Position, package: string): string

local M = {}

---Checked in order; the first handler that detects a file owns it. Kotest
---detects every file, so it's the fallback and must stay last.
---@type neotest-kotlin.Framework[]
M.handlers = {
  require("neotest-kotlin.frameworks.junit"),
  require("neotest-kotlin.frameworks.kotest"),
}

---The handler for the tests in `file`.
---@param file string
---@return neotest-kotlin.Framework
function M.detect(file)
  for _, handler in ipairs(M.handlers) do
    if handler.detect(file) then
      return handler
    end
  end

  error(string.format("no test framework handles '%s'", file))
end

---The handler with the given name.
---@param name string
---@return neotest-kotlin.Framework
function M.get(name)
  for _, handler in ipairs(M.handlers) do
    if handler.name == name then
      return handler
    end
  end

  error(string.format("unknown test framework '%s'", name))
end

return M
