package org.example

import io.kotest.core.spec.style.StringSpec

// Mentions @kotlin.test.Test without using it
class KotestStringQualifiedTest : StringSpec({
    "handles @kotlin.test.Test" {}
})
