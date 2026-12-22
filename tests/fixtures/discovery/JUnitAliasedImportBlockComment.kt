package org.example

import org.junit.jupiter.api.Test as JTest /* x */

class JUnitAliasedImportBlockComment {
    @JTest
    fun pass() {}

    // Not JUnit's @Test once it's imported under an alias
    @Test
    fun ignored() {}
}
