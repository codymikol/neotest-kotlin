package org.example

import org.junit.jupiter.api.Assertions.assertEquals
import org.junit.jupiter.api.Disabled
import org.junit.jupiter.api.Test

/**
 * Plain JUnit Jupiter tests (see issue #114). Gradle reports these by their
 * short class name, e.g. `JUnitExample > should pass() PASSED`.
 */
class JUnitExample {
    @Test
    fun pass() {}

    @Test
    fun `should pass`() {}

    @Test
    fun fail() {
        assertEquals(1, 2)
    }

    @Test
    fun `should fail`() {
        assertEquals("a", "b", "strings differ")
    }

    @Disabled
    @Test
    fun skipped() {}
}
