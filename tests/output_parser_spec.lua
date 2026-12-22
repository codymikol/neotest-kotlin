local nio = require("nio")
local output_parser = require("neotest-kotlin.output_parser")

describe("output_parser", function()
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

  local classes = {
    ["org.example.KotestDescribeSpec"] = {
      path = "/home/user/project/org/example/KotestDescribeSpec.kt",
      framework = "kotest",
    },
    ["org.example.inner.inner2.inner3.KotestDescribeSpec"] = {
      path = "/home/user/project/org/example/inner/inner2/inner3/KotestDescribeSpec.kt",
      framework = "kotest",
    },
    ["org.example.inner.KotestDescribeSpec"] = {
      path = "/home/user/project/org/example/inner/KotestDescribeSpec.kt",
      framework = "kotest",
    },
  }

  describe("determine_all_classes", function()
    nio.tests.it("directory", function()
      local actual = output_parser.determine_all_classes(example_project_path)

      assert.not_nil(actual["org.example.KotestDescribeSpec"])
      assert.is_true(
        vim.startswith(
          actual["org.example.KotestDescribeSpec"].path,
          example_project_path
        )
      )
    end)

    nio.tests.it("file", function()
      local test_path =
        vim.fs.joinpath(example_project_path, "KotestDescribeSpec.kt")
      local actual = output_parser.determine_all_classes(test_path)

      assert.not_nil(actual["org.example.KotestDescribeSpec"])
      assert.is_true(
        vim.startswith(actual["org.example.KotestDescribeSpec"].path, test_path)
      )
    end)
  end)

  describe("parse_lines", function()
    nio.tests.it("complete example", function()
      local actual = output_parser.parse_lines({
        "> Task :app:cleanTest",
        "> Task :app:checkKotlinGradlePluginConfigurationErrors",
        "> Task :app:compileKotlin UP-TO-DATE",
        "> Task :app:compileJava NO-SOURCE",
        "> Task :app:processResources NO-SOURCE",
        "> Task :app:classes UP-TO-DATE",
        "> Task :app:compileTestKotlin UP-TO-DATE",
        "> Task :app:compileTestJava NO-SOURCE",
        "> Task :app:processTestResources NO-SOURCE",
        "> Task :app:testClasses UP-TO-DATE",
        "> Task :app:test",
        "org.example.KotestDescribeSpec > namespace > fail FAILED",
        "io.kotest.assertions.MultiAssertionError: The following 3 assertions failed:",
        '1) expected:<"b"> but was:<"a">',
        "at org.example.KotestDescribeSpec$1$1$2.invokeSuspend(KotestDescribeSpec.kt:15)",
        '2) expected:<"c"> but was:<"b">',
        "at org.example.KotestDescribeSpec$1$1$2.invokeSuspend(KotestDescribeSpec.kt:16)",
        '3) expected:<"d"> but was:<"c">',
        "at org.example.KotestFunSpec$1$1$2.invokeSuspend(KotestDescribeSpec.kt:17)",
        "org.example.KotestDescribeSpec > a namespace > should handle failed assertions FAILED",
        '   io.kotest.assertions.AssertionFailedError: expected:<"b"> but was:<"a">',
        "       at app//org.example.KotestDescribeSpec$1$1$1.invokeSuspend(KotestDescribeSpec.kt:9)",
        "       at app//org.example.KotestDescribeSpec$1$1$1.invoke(KotestDescribeSpec.kt)",
        "org.example.KotestDescribeSpec > a namespace > should handle passed assertions PASSED",
        "",
        "org.example.KotestDescribeSpec > a namespace > should handle skipped assertions SKIPPED",
        "",
        "org.example.KotestDescribeSpec > a namespace > a nested namespace > org.example.KotestDescribeSpec.should handle failed assertions FAILED",
        '   io.kotest.assertions.AssertionFailedError: expected:<"b"> but was:<"a">',
        "       at app//org.example.KotestDescribeSpec$1$1$4$1.invokeSuspend(KotestDescribeSpec.kt:22)",
        "       at app//org.example.KotestDescribeSpec$1$1$4$1.invoke(KotestDescribeSpec.kt)",
        "       at app//org.example.KotestDescribeSpec$1$1$4$1.invoke(KotestDescribeSpec.kt)",
        "       at app//io.kotest.core.spec.style.scopes.DescribeSpecContainerScope$it$3.invokeSuspend(DescribeSpecContainerScope.kt:112)",
        "org.example.KotestDescribeSpec > a namespace > a nested namespace > org.example.KotestDescribeSpec.should handle passed assertions PASSED",
        "org.example.KotestDescribeSpec > a namespace > a nested namespace > org.example.KotestDescribeSpec.should handle skipped assertions SKIPPED",
        "6 tests completed, 2 failed, 2 skipped",
        "> Task :app:test FAILED",
        "FAILURE: Build failed with an exception.",
        "* What went wrong:",
        "Execution failed for task ':app:test'.",
        "> There were failing tests. See the report at: file:///home/nick/GitHub/neotest-kotlin/lua/tests/example_project/app/build/reports/tests/test/index.html",
        "* Try:",
        "> Run with --scan to get full insights.",
        "BUILD FAILED in 4s",
        "5 actionable tasks: 3 executed, 2 up-to-date",
      }, example_project_path)

      assert.equals(7, #vim.tbl_keys(actual))

      local test_path =
        vim.fs.joinpath(example_project_path, "KotestDescribeSpec.kt")

      local soft_assert_test = actual[test_path .. "::namespace::fail"]
      assert.is_not_nil(soft_assert_test)
      assert.equals("failed", soft_assert_test.status)

      assert.equals(
        'expected:<"b"> but was:<"a">\nexpected:<"c"> but was:<"b">\nexpected:<"d"> but was:<"c">',
        soft_assert_test.short
      )
      local errors = soft_assert_test.errors
      assert.is_not_nil(errors)
      assert.equals(14, errors[1].line)
      assert.equals('expected:<"b"> but was:<"a">', errors[1].message)
      assert.equals(15, errors[2].line)
      assert.equals('expected:<"c"> but was:<"b">', errors[2].message)
      assert.equals(16, errors[3].line)
      assert.equals('expected:<"d"> but was:<"c">', errors[3].message)

      local test1 =
        actual[test_path .. "::a namespace::should handle failed assertions"]
      assert.is_not_nil(test1)
      assert.equals("failed", test1.status)
      errors = test1.errors
      assert.is_not_nil(errors)
      assert.equals(8, errors[1].line)
      assert.equals('expected:<"b"> but was:<"a">', errors[1].message)
      assert.equals('expected:<"b"> but was:<"a">', test1.short)

      local test2 =
        actual[test_path .. "::a namespace::should handle passed assertions"]
      assert.is_not_nil(test2)
      assert.equals("passed", test2.status)
      assert.is_true(vim.tbl_isempty(test2.errors))
      assert.equals(
        "org.example.KotestDescribeSpec > a namespace > should handle passed assertions PASSED",
        test2.short
      )

      assert.equals(2, #vim.tbl_keys(vim.tbl_filter(function(value)
        return value.status == "passed"
      end, actual)))

      assert.equals(3, #vim.tbl_keys(vim.tbl_filter(function(value)
        return value.status == "failed"
      end, actual)))

      assert.equals(2, #vim.tbl_keys(vim.tbl_filter(function(value)
        return value.status == "skipped"
      end, actual)))
    end)

    -- Gradle reports JUnit Jupiter tests by their short class name, with "()"
    -- after the method name.
    local junit_output = {
      "> Task :app:test FAILED",
      "",
      "JUnitExample > should pass() PASSED",
      "",
      "JUnitExample > fail() FAILED",
      "    org.opentest4j.AssertionFailedError: expected: <1> but was: <2>",
      "        at app//org.junit.jupiter.api.AssertionFailureBuilder.build(AssertionFailureBuilder.java:151)",
      "        at app//org.junit.jupiter.api.AssertionFailureBuilder.buildAndThrow(AssertionFailureBuilder.java:132)",
      "        at app//org.junit.jupiter.api.AssertEquals.failNotEqual(AssertEquals.java:197)",
      "        at app//org.junit.jupiter.api.AssertEquals.assertEquals(AssertEquals.java:150)",
      "        at app//org.junit.jupiter.api.AssertEquals.assertEquals(AssertEquals.java:145)",
      "        at app//org.junit.jupiter.api.Assertions.assertEquals(Assertions.java:531)",
      "        at app//org.example.JUnitExample.fail(JUnitExample.kt:20)",
      "",
      "JUnitExample > pass() PASSED",
      "",
      "JUnitExample > should fail() FAILED",
      "    org.opentest4j.AssertionFailedError: strings differ ==> expected: <a> but was: <b>",
      "        at app//org.junit.jupiter.api.AssertionFailureBuilder.build(AssertionFailureBuilder.java:151)",
      "        at app//org.junit.jupiter.api.AssertionFailureBuilder.buildAndThrow(AssertionFailureBuilder.java:132)",
      "        at app//org.junit.jupiter.api.AssertEquals.failNotEqual(AssertEquals.java:197)",
      "        at app//org.junit.jupiter.api.AssertEquals.assertEquals(AssertEquals.java:182)",
      "        at app//org.junit.jupiter.api.Assertions.assertEquals(Assertions.java:1156)",
      "        at app//org.example.JUnitExample.should fail(JUnitExample.kt:25)",
      "",
      "JUnitExample > skipped() SKIPPED",
      "",
      "5 tests completed, 2 failed, 1 skipped",
    }

    nio.tests.it("JUnit statuses", function()
      local junit_file =
        vim.fs.joinpath(example_project_path, "JUnitExample.kt")
      local actual = output_parser.parse_lines(junit_output, junit_file)

      local statuses = {}
      for id, result in pairs(actual) do
        statuses[id] = result.status
      end

      assert.are.same({
        [junit_file .. "::pass"] = "passed",
        [junit_file .. "::`should pass`"] = "passed",
        [junit_file .. "::fail"] = "failed",
        [junit_file .. "::`should fail`"] = "failed",
        [junit_file .. "::skipped"] = "skipped",
      }, statuses)
    end)

    nio.tests.it("JUnit failure diagnostics", function()
      local junit_file =
        vim.fs.joinpath(example_project_path, "JUnitExample.kt")
      local actual = output_parser.parse_lines(junit_output, junit_file)

      local fail = actual[junit_file .. "::fail"]
      assert.are.same(
        { { message = "expected: <1> but was: <2>", line = 19 } },
        fail.errors
      )
      assert.equals("expected: <1> but was: <2>", fail.short)

      assert.are.same({
        {
          message = "strings differ ==> expected: <a> but was: <b>",
          line = 24,
        },
      }, actual[junit_file .. "::`should fail`"].errors)
    end)

    nio.tests.it("JUnit failure without a message", function()
      local junit_file =
        vim.fs.joinpath(example_project_path, "JUnitExample.kt")
      local actual = output_parser.parse_lines({
        "JUnitExample > fail() FAILED",
        "    org.opentest4j.AssertionFailedError",
        "        at app//org.example.JUnitExample.fail(JUnitExample.kt:20)",
        "",
        "1 test completed, 1 failed",
      }, junit_file)

      assert.are.same(
        { { message = "AssertionFailedError", line = 19 } },
        actual[junit_file .. "::fail"].errors
      )
    end)

    nio.tests.it("JUnit failure with an empty message", function()
      local junit_file =
        vim.fs.joinpath(example_project_path, "JUnitExample.kt")
      local actual = output_parser.parse_lines({
        "JUnitExample > fail() FAILED",
        "    org.opentest4j.AssertionFailedError: ",
        "        at app//org.example.JUnitExample.fail(JUnitExample.kt:20)",
        "",
        "1 test completed, 1 failed",
      }, junit_file)

      assert.are.same(
        { { message = "AssertionFailedError", line = 19 } },
        actual[junit_file .. "::fail"].errors
      )
    end)

    nio.tests.it("JUnit message starting below the exception line", function()
      local junit_file =
        vim.fs.joinpath(example_project_path, "JUnitExample.kt")
      local actual = output_parser.parse_lines({
        "JUnitExample > fail() FAILED",
        "    java.lang.AssertionError: ",
        "    Expecting actual:",
        "      1",
        "        at app//org.example.JUnitExample.fail(JUnitExample.kt:20)",
      }, junit_file)

      assert.are.same(
        { { message = "Expecting actual:", line = 19 } },
        actual[junit_file .. "::fail"].errors
      )
    end)

    nio.tests.it("JUnit message ending in a colon", function()
      local junit_file =
        vim.fs.joinpath(example_project_path, "JUnitExample.kt")
      local actual = output_parser.parse_lines({
        "JUnitExample > fail() FAILED",
        "    java.lang.AssertionError: Values differ:",
        "    expected 1 but was 2",
        "        at app//org.example.JUnitExample.fail(JUnitExample.kt:20)",
      }, junit_file)

      assert.are.same(
        { { message = "Values differ:", line = 19 } },
        actual[junit_file .. "::fail"].errors
      )
    end)

    nio.tests.it("JUnit message line beginning with 'at'", function()
      local junit_file =
        vim.fs.joinpath(example_project_path, "JUnitExample.kt")
      local actual = output_parser.parse_lines({
        "JUnitExample > fail() FAILED",
        "    java.lang.AssertionError: ",
        "    at least one element (of the list) should match",
        "        at app//org.example.JUnitExample.should fail (twice)(JUnitExample.kt:20)",
      }, junit_file)

      assert.are.same({
        {
          message = "at least one element (of the list) should match",
          line = 19,
        },
      }, actual[junit_file .. "::fail"].errors)
    end)

    nio.tests.it("JUnit non-ASCII exception without a message", function()
      local junit_file =
        vim.fs.joinpath(example_project_path, "JUnitExample.kt")
      local actual = output_parser.parse_lines({
        "JUnitExample > fail() FAILED",
        "    org.example.ÜberError",
        "        at app//org.example.JUnitExample.fail(JUnitExample.kt:20)",
      }, junit_file)

      assert.are.same(
        { { message = "ÜberError", line = 19 } },
        actual[junit_file .. "::fail"].errors
      )
    end)

    nio.tests.it("JUnit IllegalStateException without a message", function()
      local junit_file =
        vim.fs.joinpath(example_project_path, "JUnitExample.kt")
      local actual = output_parser.parse_lines({
        "JUnitExample > fail() FAILED",
        "    java.lang.IllegalStateException",
        "        at app//org.example.JUnitExample.fail(JUnitExample.kt:20)",
      }, junit_file)

      assert.are.same(
        { { message = "IllegalStateException", line = 19 } },
        actual[junit_file .. "::fail"].errors
      )
    end)

    nio.tests.it("JUnit nested exception class without a message", function()
      local junit_file =
        vim.fs.joinpath(example_project_path, "JUnitExample.kt")
      local actual = output_parser.parse_lines({
        "JUnitExample > fail() FAILED",
        "    org.example.Outer$MyEx",
        "        at app//org.example.JUnitExample.fail(JUnitExample.kt:20)",
      }, junit_file)

      assert.are.same(
        { { message = "Outer$MyEx", line = 19 } },
        actual[junit_file .. "::fail"].errors
      )
    end)

    nio.tests.it("Kotest failure without a message", function()
      local kotest_file =
        vim.fs.joinpath(example_project_path, "KotestDescribeSpec.kt")
      local actual = output_parser.parse_lines({
        "org.example.KotestDescribeSpec > a namespace > should fail FAILED",
        "    java.lang.AssertionError",
        "        at app//org.example.KotestDescribeSpec$1$1$1.invokeSuspend(KotestDescribeSpec.kt:9)",
      }, kotest_file)

      assert.are.same(
        { { message = "AssertionError", line = 8 } },
        actual[kotest_file .. "::a namespace::should fail"].errors
      )
    end)

    -- Two `MainTest` classes in different packages: Gradle prints both as
    -- "MainTest > pass() PASSED", so which file a result belongs to is
    -- only known when a single file was run.
    local ambiguous_path = vim.fs.joinpath(
      debug.getinfo(1).source:match("@?(.*/)"),
      "fixtures",
      "ambiguous_short_name"
    )

    nio.tests.it("JUnit ambiguous short class name", function()
      local actual = output_parser.parse_lines(
        { "MainTest > pass() PASSED" },
        ambiguous_path
      )

      assert.are.same({}, actual)
    end)

    nio.tests.it("JUnit short class name within a single file", function()
      local file = vim.fs.joinpath(ambiguous_path, "b", "MainTest.kt")
      local actual =
        output_parser.parse_lines({ "MainTest > pass() PASSED" }, file)

      assert.are.same({ file .. "::pass" }, vim.tbl_keys(actual))
    end)
  end)

  describe("is_valid_gradle_test_line", function()
    it("valid", function()
      local actual = output_parser.is_valid_gradle_test_line(
        "org.example.KotestDescribeSpec > should handle failed assertions FAILED",
        classes
      )

      assert.is_true(actual)
    end)

    it("unknown package prefix", function()
      local actual = output_parser.is_valid_gradle_test_line(
        "org.example.Unknown > should handle failed assertions FAILED",
        classes
      )

      assert.is_false(actual)
    end)

    it("no status", function()
      local actual = output_parser.is_valid_gradle_test_line(
        "org.example.KotestDescribeSpec > should handle failed assertions unknown",
        classes
      )

      assert.is_false(actual)
    end)
  end)

  describe("parse_status", function()
    it("passed", function()
      local actual = output_parser.parse_status("PASSED")
      assert.equal("passed", actual)
    end)

    it("failed", function()
      local actual = output_parser.parse_status("FAILED")
      assert.equal("failed", actual)
    end)

    it("skipped", function()
      local actual = output_parser.parse_status("SKIPPED")
      assert.equal("skipped", actual)
    end)

    it("none", function()
      local actual = output_parser.parse_status("random input")
      assert.equal("none", actual)
    end)
  end)

  describe("parse_test_id", function()
    it("invalid test line - gradle task", function()
      local actual = output_parser.parse_test_id("> Task :app:test", classes)

      assert.is_nil(actual)
    end)

    it("invalid test line - assertion error", function()
      local actual = output_parser.parse_test_id(
        [[io.kotest.assertions.AssertionFailedError: expected:<"b"> but was:<"a">]],
        classes
      )

      assert.is_nil(actual)
    end)

    it("invalid test line - stacktrace", function()
      local actual = output_parser.parse_test_id(
        [[at app//io.kotest.engine.test.TestInvocationInterceptor$runBeforeTestAfter$executeWithBeforeAfter$1.invokeSuspend(TestInvocatio]],
        classes
      )

      assert.is_nil(actual)
    end)

    it("invalid test line - failure", function()
      local actual = output_parser.parse_test_id(
        [[FAILURE: Build failed with an exception.]],
        classes
      )

      assert.is_nil(actual)
    end)

    it("invalid test line - build actions", function()
      local actual = output_parser.parse_test_id(
        [[5 actionable tasks: 3 executed, 2 up-to-date]],
        classes
      )

      assert.is_nil(actual)
    end)

    it("invalid test line - no test only fqn", function()
      local actual =
        output_parser.parse_test_id("org.example.KotestDescribeSpec", classes)

      assert.is_nil(actual)
    end)

    it("valid top-level test", function()
      local actual = output_parser.parse_test_id(
        "org.example.KotestDescribeSpec > should handle failed assertions FAILED",
        classes
      )

      assert.equal(
        "/home/user/project/org/example/KotestDescribeSpec.kt::should handle failed assertions",
        actual
      )
    end)

    it("valid single namespace", function()
      local actual = output_parser.parse_test_id(
        "org.example.KotestDescribeSpec > a namespace > should handle failed assertions FAILED",
        classes
      )

      assert.equal(
        "/home/user/project/org/example/KotestDescribeSpec.kt::a namespace::should handle failed assertions",
        actual
      )
    end)

    it("valid multiple nested namespace", function()
      local actual = output_parser.parse_test_id(
        "org.example.KotestDescribeSpec > a namespace > a nested namespace > org.example.KotestDescribeSpec.should handle failed assertions FAILED",
        classes
      )

      assert.equal(
        "/home/user/project/org/example/KotestDescribeSpec.kt::a namespace::a nested namespace::should handle failed assertions",
        actual
      )
    end)
  end)
end)
