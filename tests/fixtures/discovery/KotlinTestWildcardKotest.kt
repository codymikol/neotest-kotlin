package org.example

import io.kotest.core.spec.style.StringSpec
import kotlin.test.*

/* No @Test here, only kotlin.test's assertions */
class KotlinTestWildcardKotest : StringSpec({
    "pass" {
        assertTrue(true)
    }
})
