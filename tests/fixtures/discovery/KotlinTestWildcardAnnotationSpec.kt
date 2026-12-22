package org.example

import io.kotest.core.spec.style.AnnotationSpec
import kotlin.test.*

class KotlinTestWildcardAnnotationSpec : AnnotationSpec() {
    @Test
    fun pass() {
        assertTrue(true)
    }
}
