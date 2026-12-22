package org.example

import kotlin.test.Test as KotlinTestCase

class KotlinTestAliasedImport {
    @KotlinTestCase
    fun pass() {}

    // Not kotlin.test's @Test once it's imported under an alias
    @Test
    fun ignored() {}
}
