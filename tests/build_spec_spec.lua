local neotest_kotlin = require("neotest-kotlin")
local nio = require("nio")
local treesitter = require("neotest-kotlin.treesitter")

describe("build_spec", function()
  local example_project_path = vim.fs.joinpath(
    debug.getinfo(1).source:match("@?(.*/)"),
    "example_project",
    "app",
    "src",
    "test",
    "kotlin",
    "org",
    "example"
  )
  local junit_file = vim.fs.joinpath(example_project_path, "JUnitExample.kt")
  local annotationspec_file =
    vim.fs.joinpath(example_project_path, "KotestAnnotationSpec.kt")

  ---Builds the command for running the position `id` in `file`.
  ---@param file string
  ---@param id string
  ---@return string
  local function command_for(file, id)
    local tree = treesitter.parse_positions(file)
    local node = tree:get_key(id)
    assert.is_not_nil(node, "no position " .. id)
    return neotest_kotlin.build_spec({ tree = node }).command
  end

  nio.tests.it("JUnit test runs only that method", function()
    local command = command_for(junit_file, junit_file .. "::`should pass`")
    assert.matches(
      "--tests 'org.example.JUnitExample.should pass'",
      command,
      1,
      true
    )
  end)

  nio.tests.it("JUnit test name with a single quote", function()
    local file = vim.fs.joinpath(
      debug.getinfo(1).source:match("@?(.*/)"),
      "fixtures",
      "run",
      "JUnitQuoting.kt"
    )
    local command = command_for(file, file .. "::`it's quoted`")
    assert.matches(
      [[--tests 'org.example.JUnitQuoting.it'\''s quoted']],
      command,
      1,
      true
    )
  end)

  nio.tests.it("JUnit file runs only its class", function()
    local command = command_for(junit_file, junit_file)
    assert.matches("--tests 'org.example.JUnitExample' ", command, 1, true)
  end)

  nio.tests.it("Kotest spec runs only its class", function()
    local command = command_for(annotationspec_file, annotationspec_file)
    assert.matches(
      "--tests 'org.example.KotestAnnotationSpec' ",
      command,
      1,
      true
    )
  end)

  nio.tests.it("Kotest AnnotationSpec test isn't a JUnit method", function()
    local command =
      command_for(annotationspec_file, annotationspec_file .. "::pass")
    assert.matches(
      "--tests 'org.example.KotestAnnotationSpec' ",
      command,
      1,
      true
    )
  end)

  nio.tests.it("directory runs its package", function()
    local tree = neotest_kotlin.build_spec({
      tree = {
        data = function()
          return { type = "dir", path = example_project_path }
        end,
      },
    })
    assert.matches("--tests 'org.example.*' ", tree.command, 1, true)
  end)
end)
