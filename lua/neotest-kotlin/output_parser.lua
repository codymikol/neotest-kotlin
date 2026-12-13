local async = require("neotest.async")
local frameworks = require("neotest-kotlin.frameworks")
local neotest = require("neotest.lib")
local treesitter = require("neotest-kotlin.treesitter")

local M = {}

---@enum neotest.ResultStatus
local ResultStatus = {
  passed = "passed",
  failed = "failed",
  skipped = "skipped",
  -- None is not part of neotest
  none = "none",
}

---Gets the result of a Gradle test output line
---@param line string
---@return neotest.ResultStatus status passed, skipped, failed, none
function M.parse_status(line)
  ---@type neotest.ResultStatus
  local result = "none"

  if vim.endswith(line, "PASSED") then
    result = "passed"
  elseif vim.endswith(line, "SKIPPED") then
    result = "skipped"
  elseif vim.endswith(line, "FAILED") then
    result = "failed"
  end

  return result
end

---@class ReportedClass
---@field path string the file declaring the class
---@field framework string name of the framework handler that owns the class

---@alias ReportedClasses table<string, ReportedClass> keyed by the class name Gradle reports

-- org.example.KotestDescribeSpec > a namespace > should handle failed assertions FAILED
-- '/home/nick/GitHub/neotest-kotlin/lua/tests/example_project/app/src/test/kotlin/org/example/KotestDescribeExample.kt::"a namespace"::"a nested namespace"::"should handle failed assertions"'
---Parses the Neotest id from a Gradle test line output
---@param line string
---@param classes ReportedClasses
---@return string? neotest_id
function M.parse_test_id(line, classes)
  local split = vim.split(line, ">", { trimempty = true })
  -- Must have at least "reported class name > test"
  if #split < 2 then
    return nil
  end

  local reported_class = vim.trim(split[1])
  local class = classes[reported_class]
  if class == nil then
    return nil
  end

  local framework = frameworks.get(class.framework)
  local status = M.parse_status(line)
  local result = class.path

  for i = 2, #split do
    local segment = vim.trim(split[i])
    local is_test = i == #split
    if is_test then
      segment = vim.trim(segment:sub(1, -(#status + 1)))
    end

    segment = framework.position_name(segment, reported_class, is_test)
    result = result .. "::" .. segment
  end

  return result
end

---@param line string
---@param classes ReportedClasses
---@return ReportedClass?
local function find_class_by_line(line, classes)
  return classes[vim.trim(vim.split(line, ">", { plain = true })[1])]
end

---Whether the line is a valid gradle test line
---@param line string
---@param classes ReportedClasses
---@return boolean
function M.is_valid_gradle_test_line(line, classes)
  if M.parse_status(line) == "none" then
    return false
  end

  return find_class_by_line(line, classes) ~= nil
end

---Determines the classes declared in `file`, keyed by the name their
---framework's handler says Gradle reports them by.
---@param file string
---@return ReportedClasses
local function determine_all_classes_file(file)
  if neotest.files.is_dir(file) then
    error(
      string.format(
        "determine_all_classes_file only operates on files, not directories '%s'",
        file
      )
    )
  end

  ---@type ReportedClasses
  local results = {}
  local framework = frameworks.detect(file)
  local package = treesitter.java_package(file)

  for _, class in ipairs(treesitter.list_all_classes(file)) do
    results[framework.reported_class(package, class)] =
      { path = file, framework = framework.name }
  end

  return results
end

---Determines all classes in the provided path, keyed by the name Gradle
---reports them by. A name declared in more than one file (e.g. JUnit's short
---class names) is left out, since its results can't be attributed to a file.
---@param path string
---@return ReportedClasses
function M.determine_all_classes(path)
  if not neotest.files.is_dir(path) then
    return determine_all_classes_file(path)
  end

  ---@type table<string, ReportedClass|false> false when ambiguous
  local results = {}

  for _, file in ipairs(neotest.files.find(path)) do
    for name, class in pairs(determine_all_classes_file(file)) do
      results[name] = results[name] == nil and class or false
    end
  end

  for name, class in pairs(results) do
    if class == false then
      results[name] = nil
    end
  end

  return results --[[@as ReportedClasses]]
end

---Converts lines of gradle output to test results
---@param lines string[]
---@param path string
---@return table<string, neotest.Result>
function M.parse_lines(lines, path)
  ---@type neotest.Result[]
  local results = {}
  local classes = M.determine_all_classes(path)

  for i, line in ipairs(lines) do
    if not M.is_valid_gradle_test_line(line, classes) then
      goto continue
    end

    local id = M.parse_test_id(line, classes)
    if not id then
      goto continue
    end

    ---@type string[]
    local output = { line }

    for j = i + 1, #lines do
      if
        vim.trim(lines[j]) == ""
        or M.is_valid_gradle_test_line(lines[j], classes)
      then
        break
      end

      table.insert(output, lines[j])
    end

    local output_path = async.fn.tempname()
    async.fn.writefile(output, output_path)

    local class = find_class_by_line(line, classes)
    local errors = frameworks
      .get(class.framework)
      .parse_errors(output, vim.fs.basename(class.path))

    results[id] = {
      short = #errors > 0 and table.concat(
        vim.tbl_map(function(error)
          return error.message
        end, errors),
        "\n"
      ) or line,
      status = M.parse_status(line),
      output = output_path,
      errors = errors,
    }

    ::continue::
  end

  return results
end

return M
