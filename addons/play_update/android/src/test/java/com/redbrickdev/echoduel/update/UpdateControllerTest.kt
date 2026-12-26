package com.redbrickdev.echoduel.update

import android.app.Activity
import android.os.Looper
import androidx.activity.result.ActivityResultLauncher
import androidx.activity.result.IntentSenderRequest
import androidx.activity.result.contract.ActivityResultContract
import androidx.activity.result.contract.ActivityResultContracts.StartIntentSenderForResult
import androidx.core.app.ActivityOptionsCompat
import com.google.android.play.core.appupdate.testing.FakeAppUpdateManager
import com.google.android.play.core.install.model.ActivityResult
import com.google.android.play.core.install.model.InstallErrorCode
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.RuntimeEnvironment
import org.robolectric.Shadows.shadowOf
import org.robolectric.annotation.Config

@RunWith(RobolectricTestRunner::class)
@Config(sdk = [34])
class UpdateControllerTest {
    private val manager = FakeAppUpdateManager(RuntimeEnvironment.getApplication())
    private val log = mutableListOf<String>()
    private val controller = newController()

    private val launcher = object : ActivityResultLauncher<IntentSenderRequest>() {
        override fun getContract(): ActivityResultContract<IntentSenderRequest, *> = StartIntentSenderForResult()
        override fun launch(input: IntentSenderRequest, options: ActivityOptionsCompat?) = Unit
        override fun unregister() = Unit
    }

    private fun newController() = UpdateController(manager, object : UpdateController.Events {
        override fun onState(state: UpdateState, versionCode: Int, immediate: Boolean) {
            log += if (immediate) "$state immediate" else "$state"
        }

        override fun onDeclined(versionCode: Int, immediate: Boolean) {
            log += "declined $versionCode"
        }
    })

    private fun idle() = shadowOf(Looper.getMainLooper()).idle()

    private fun check(target: UpdateController = controller): String {
        target.check()
        idle()
        return log.last()
    }

    private fun start() {
        controller.start(launcher)
        idle()
    }

    private fun acceptFlexible() {
        manager.setUpdateAvailable(NEW)
        start()
        manager.userAcceptsUpdate()
        controller.onFlowResult(Activity.RESULT_OK)
        idle()
    }

    @Test
    fun noUpdate() {
        manager.setUpdateNotAvailable()
        assertEquals("NONE", check())
    }

    @Test
    fun flexibleUpdateRunsToRestart() {
        manager.setUpdateAvailable(NEW)
        assertEquals("AVAILABLE", check())
        start()
        assertTrue(manager.isConfirmationDialogVisible)
        manager.userAcceptsUpdate()
        controller.onFlowResult(Activity.RESULT_OK)
        manager.downloadStarts()
        idle()
        assertEquals("DOWNLOADING", log.last())
        assertEquals("DOWNLOADING", check())
        manager.downloadCompletes()
        idle()
        assertEquals("READY_TO_INSTALL", log.last())
        controller.install()
        idle()
        assertTrue(manager.isInstallSplashScreenVisible)
    }

    @Test
    fun downloadedUpdateIsFoundAgainOnResume() {
        acceptFlexible()
        manager.downloadStarts()
        manager.downloadCompletes()
        idle()
        assertEquals("READY_TO_INSTALL", check())
        assertEquals("READY_TO_INSTALL", check(newController()))
    }

    @Test
    fun downloadIsPickedUpAfterTheAppWasClosed() {
        acceptFlexible()
        manager.downloadStarts()
        controller.close()
        assertEquals("DOWNLOADING", check(newController()))
        manager.downloadCompletes()
        idle()
        assertEquals("READY_TO_INSTALL", log.last())
        assertEquals(1, log.count { it == "READY_TO_INSTALL" })
    }

    @Test
    fun highPriorityOpensTheImmediateFlow() {
        manager.setUpdateAvailable(NEW)
        manager.setUpdatePriority(4)
        assertEquals("AVAILABLE immediate", check())
        start()
        assertTrue(manager.isImmediateFlowVisible)
        assertFalse(manager.isConfirmationDialogVisible)
    }

    @Test
    fun stalledImmediateUpdateResumes() {
        manager.setUpdateAvailable(NEW)
        manager.setUpdatePriority(5)
        start()
        manager.userAcceptsUpdate()
        manager.downloadStarts()
        assertEquals("AVAILABLE immediate", check(newController()))
        start()
        assertTrue(manager.isImmediateFlowVisible)
    }

    @Test
    fun cancelIsDeclinedNotFailed() {
        manager.setUpdateAvailable(NEW)
        start()
        manager.userRejectsUpdate()
        controller.onFlowResult(Activity.RESULT_CANCELED)
        assertEquals(listOf("NONE", "declined $NEW"), log)
        assertEquals("AVAILABLE", check())
    }

    @Test
    fun cancelledDownloadIsDeclined() {
        acceptFlexible()
        manager.downloadStarts()
        manager.userCancelsDownload()
        idle()
        assertEquals("declined $NEW", log.last())
    }

    @Test
    fun failedFlowAndFailedDownloadReportFailure() {
        manager.setUpdateAvailable(NEW)
        start()
        controller.onFlowResult(ActivityResult.RESULT_IN_APP_UPDATE_FAILED)
        assertEquals("FAILED", log.last())
        acceptFlexible()
        manager.downloadStarts()
        manager.downloadFails()
        idle()
        assertEquals("FAILED", log.last())
    }

    @Test
    fun failedCheckIsSilentButFailedStartIsNot() {
        manager.setInstallErrorCode(InstallErrorCode.ERROR_APP_NOT_OWNED)
        controller.check()
        idle()
        assertTrue(log.isEmpty())
        start()
        assertEquals(listOf("FAILED"), log)
    }

    @Test
    fun closedControllerReportsNothing() {
        acceptFlexible()
        log.clear()
        controller.close()
        manager.downloadStarts()
        manager.downloadCompletes()
        controller.check()
        idle()
        assertTrue(log.isEmpty())
    }

    private companion object {
        const val NEW = 10900
    }
}
