local M = {}

---Parses a single failed assertion or exception from a test's output: the
---message from the exception line, and the line of the first stack frame in
---the test's file (the framework's own frames may come first).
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
