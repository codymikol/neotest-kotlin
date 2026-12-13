package org.example

import org.junit.jupiter.api.Test

/**
 * Plain JUnit Jupiter tests. JUnit isn't supported yet, so these must not be
 * discovered as Kotest AnnotationSpec tests (see issue #114).
 */
class JUnitExample {
    @Test
    fun pass() {}

    @Test
    fun `should pass`() {}
}
