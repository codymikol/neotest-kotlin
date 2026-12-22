-- Treesitter query for JUnit Jupiter tests, see CONTRIBUTING.md
--
-- Only @Test functions in top-level classes are matched; @Nested classes,
-- parameterized tests and @DisplayName aren't supported yet.
--
-- `%s` is replaced with the quoted annotation names that refer to
-- Jupiter's or kotlin.test's `Test` in the file being parsed, because a query
-- can't check the file's imports itself (see `frameworks/junit.lua`).
return [[
(source_file
  (class_declaration
    (type_identifier) @test.class
    (class_body
      (function_declaration
        (modifiers
          (annotation
            (user_type) @_annotation (#any-of? @_annotation %s)
          )
        )
        (simple_identifier) @test.name
        (function_value_parameters)
        (function_body)
      ) @test.definition
    )
  )
)
]]
