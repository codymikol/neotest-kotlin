package org.example

import kotlin.test.Ignore
import kotlin.test.Test
import kotlin.test.assertEquals

// With its JUnit 5 variant selected, kotlin.test runs on JUnit Jupiter, so
// Gradle reports these like plain JUnit tests.
class KotlinTest {
    @Test
    fun pass() {}

    @Test
    fun fail() {
        assertEquals(1, 2)
    }

    @Ignore
    @Test
    fun ignore() {}
}
