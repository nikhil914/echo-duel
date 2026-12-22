package com.redbrickdev.echoduel.update

import android.app.Activity
import androidx.activity.result.ActivityResultLauncher
import androidx.activity.result.IntentSenderRequest
import com.google.android.play.core.appupdate.AppUpdateInfo
import com.google.android.play.core.appupdate.AppUpdateManager
import com.google.android.play.core.appupdate.AppUpdateOptions
import com.google.android.play.core.install.InstallState
import com.google.android.play.core.install.InstallStateUpdatedListener
import com.google.android.play.core.install.model.AppUpdateType
import com.google.android.play.core.install.model.InstallStatus
import com.google.android.play.core.install.model.UpdateAvailability

/** Drives one [AppUpdateManager]. Every call and callback is on the main thread. */
internal class UpdateController(
    private val manager: AppUpdateManager,
    private val events: Events,
) {
    interface Events {
        fun onState(state: UpdateState, versionCode: Int, immediate: Boolean)
        fun onDeclined(versionCode: Int, immediate: Boolean)
    }

    private val installListener = InstallStateUpdatedListener(::onInstallState)
    private var listening = false
    private var closed = false
    private var state = UpdateState.NONE
    private var version = 0

    /** Type of the Play flow on screen, or null. */
    private var flow: Int? = null

    /** A failed check (offline, no Play Store, not installed from Play) reports nothing. */
    fun check() {
        manager.appUpdateInfo.addOnSuccessListener { info -> if (!closed) report(info) }
    }

    /** An [AppUpdateInfo] works for one flow only, so this always asks for a new one. */
    fun start(launcher: ActivityResultLauncher<IntentSenderRequest>) {
        manager.appUpdateInfo
            .addOnSuccessListener { info -> if (!closed) launch(info, launcher) }
            .addOnFailureListener { fail() }
    }

    fun install() {
        manager.completeUpdate().addOnFailureListener { fail() }
    }

    fun onFlowResult(resultCode: Int) {
        val type = flow ?: return
        flow = null
        when (resultCode) {
            Activity.RESULT_OK -> if (type == AppUpdateType.FLEXIBLE && listening) emit(UpdateState.DOWNLOADING)
            Activity.RESULT_CANCELED -> decline(type == AppUpdateType.IMMEDIATE)
            else -> fail(type == AppUpdateType.IMMEDIATE)
        }
    }

    fun close() {
        closed = true
        stopListening()
    }

    private fun report(info: AppUpdateInfo) {
        version = info.availableVersionCode()
        val status = info.installStatus()
        when {
            status == InstallStatus.DOWNLOADED -> {
                stopListening()
                emit(UpdateState.READY_TO_INSTALL)
            }
            immediateInProgress(info) -> emit(UpdateState.AVAILABLE, immediate = true)
            status == InstallStatus.PENDING || status == InstallStatus.DOWNLOADING -> {
                listen()
                emit(UpdateState.DOWNLOADING)
            }
            listening -> emit(UpdateState.DOWNLOADING)
            info.updateAvailability() == UpdateAvailability.UPDATE_AVAILABLE -> {
                val type = typeFor(info)
                if (type == null) emit(UpdateState.NONE)
                else emit(UpdateState.AVAILABLE, type == AppUpdateType.IMMEDIATE)
            }
            else -> emit(UpdateState.NONE)
        }
    }

    private fun launch(info: AppUpdateInfo, launcher: ActivityResultLauncher<IntentSenderRequest>) {
        val available = info.updateAvailability() == UpdateAvailability.UPDATE_AVAILABLE
        val type = when {
            info.installStatus() == InstallStatus.DOWNLOADED -> null
            immediateInProgress(info) -> AppUpdateType.IMMEDIATE
            available -> typeFor(info)
            else -> null
        }
        if (type == null) {
            report(info)
            return
        }
        version = info.availableVersionCode()
        flow = type
        if (type == AppUpdateType.FLEXIBLE) listen()
        val shown = try {
            manager.startUpdateFlowForResult(info, launcher, AppUpdateOptions.newBuilder(type).build())
        } catch (_: RuntimeException) {
            false
        }
        if (!shown) fail(type == AppUpdateType.IMMEDIATE)
    }

    /**
     * Play reports a running flexible download the same way as a stalled immediate update,
     * so the priority tells them apart.
     */
    private fun immediateInProgress(info: AppUpdateInfo): Boolean =
        info.updateAvailability() == UpdateAvailability.DEVELOPER_TRIGGERED_UPDATE_IN_PROGRESS &&
            info.updatePriority() >= UpdatePolicy.IMMEDIATE_PRIORITY &&
            !listening

    private fun typeFor(info: AppUpdateInfo): Int? = UpdatePolicy.type(
        info.updatePriority(),
        info.isUpdateTypeAllowed(AppUpdateType.IMMEDIATE),
        info.isUpdateTypeAllowed(AppUpdateType.FLEXIBLE),
    )

    private fun onInstallState(install: InstallState) {
        when (install.installStatus()) {
            InstallStatus.PENDING, InstallStatus.DOWNLOADING ->
                if (state != UpdateState.DOWNLOADING) emit(UpdateState.DOWNLOADING)
            InstallStatus.DOWNLOADED -> {
                stopListening()
                emit(UpdateState.READY_TO_INSTALL)
            }
            InstallStatus.INSTALLED -> {
                stopListening()
                emit(UpdateState.NONE)
            }
            InstallStatus.FAILED -> fail()
            InstallStatus.CANCELED -> decline(immediate = false)
            else -> Unit
        }
    }

    private fun decline(immediate: Boolean) {
        stopListening()
        emit(UpdateState.NONE)
        if (!closed) events.onDeclined(version, immediate)
    }

    private fun fail(immediate: Boolean = false) {
        flow = null
        stopListening()
        emit(UpdateState.FAILED, immediate)
    }

    private fun emit(next: UpdateState, immediate: Boolean = false) {
        if (closed) return
        state = next
        events.onState(next, version, immediate)
    }

    private fun listen() {
        if (listening) return
        listening = true
        manager.registerListener(installListener)
    }

    private fun stopListening() {
        if (!listening) return
        listening = false
        manager.unregisterListener(installListener)
    }
}
