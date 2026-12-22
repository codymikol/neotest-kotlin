package org.example

import kotlin.test.*

class KotlinTestWildcardGlob {
    val glob = "src/*"

    @Test
    fun pass() {
        assertTrue(true)
    }

    /** Comment terminator for the "comment" opened inside the string above. */
    fun helper() {}
}
