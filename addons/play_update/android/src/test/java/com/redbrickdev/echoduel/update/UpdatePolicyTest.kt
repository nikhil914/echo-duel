package com.redbrickdev.echoduel.update

import com.google.android.play.core.install.model.AppUpdateType
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Test

class UpdatePolicyTest {
    @Test
    fun lowPriorityIsFlexible() {
        for (priority in 0..3) assertEquals(AppUpdateType.FLEXIBLE, UpdatePolicy.type(priority, true, true))
    }

    @Test
    fun highPriorityIsImmediate() {
        for (priority in 4..5) assertEquals(AppUpdateType.IMMEDIATE, UpdatePolicy.type(priority, true, true))
    }

    @Test
    fun highPriorityFallsBackToFlexible() {
        assertEquals(AppUpdateType.FLEXIBLE, UpdatePolicy.type(5, false, true))
    }

    @Test
    fun lowPriorityNeverGoesImmediate() {
        assertNull(UpdatePolicy.type(3, true, false))
        assertNull(UpdatePolicy.type(5, false, false))
    }
}
