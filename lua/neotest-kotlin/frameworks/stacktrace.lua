local M = {}

---A message line may also begin with "at", so the source location is required.
---@param line string
---@return boolean
local function is_frame(line)
  return line:match("^%s*at .*%([^()]*:%d+%)%s*$") ~= nil
    or line:match("^%s*at .*%(Native Method%)%s*$") ~= nil
    or line:match("^%s*at .*%(Unknown Source%)%s*$") ~= nil
end

---Parses a single failed assertion or exception from a test's output: the
---message from the exception line, and the line of the first stack frame in
---the test's file (the framework's own frames may come first). If the exception
---line is just the class and a colon, the message is the following line.
---Without a message, it's the class name without the package
---(`org.example.Outer$MyEx` gives `Outer$MyEx`).
---
---Example:
---```text
---JUnitExample > fail() FAILED
---    org.opentest4j.AssertionFailedError: expected: <1> but was: <2>
---        at app//org.junit.jupiter.api.AssertionFailureBuilder.build(AssertionFailureBuilder.java:151)
---        at app//org.example.JUnitExample.fail(JUnitExample.kt:20)
---```
---Output: { { message = "expected: <1> but was: <2>", line = 19 } }
---@param output string[] the test line followed by its output
---@param file_name string base name of the test's file
---@return neotest.Error[]
function M.first_error(output, file_name)
  if #output < 3 then
    return {}
  end

  local message = output[2]:match(": (.*)")
  -- Only a bare "Class:" line: a real message may also end in a colon
  if output[2]:match("^%s*[^%s:]+:%s*$") and not is_frame(output[3]) then
    message = output[3]
  end
  if message == nil or vim.trim(message) == "" then
    message = output[2]:match("([^%.%s:]+)%s*:?%s*$")
  end
  local line_number = nil
  for i = 3, #output do
    line_number = output[i]:match(vim.pesc(file_name) .. ":(%d+)")
    if line_number then
      break
    end
  end

  if message == nil or line_number == nil then
    return {}
  end

  return { { message = vim.trim(message), line = tonumber(line_number) - 1 } }
end

return M
