package org.example

import org.junit.jupiter.api.Test as JupiterTest

class JUnitAliasedImport {
    @JupiterTest
    fun pass() {}

    // Not JUnit's @Test once it's imported under an alias
    @Test
    fun ignored() {}
}
