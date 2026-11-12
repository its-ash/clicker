package com.itsash.clicker

import android.bluetooth.BluetoothAdapter
import android.content.Intent
import android.content.pm.PackageManager
import android.provider.Settings
import android.view.KeyEvent
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

/**
 * MethodChannel "com.itsash.clicker/control" (Dart: lib/hid/hid_platform.dart):
 *   - state() -> state map (see HidController.stateMap)
 *   - hasPermissions() -> bool, requestPermissions() -> bool (Bluetooth + notifications)
 *   - register(): registers the HID device (call once permissions and Bluetooth are on)
 *   - bondedDevices() -> [{name, address, connected, last}]
 *   - discoverable(): system dialog, discoverable for 5 minutes
 *   - enableBluetooth(), openBluetoothSettings()
 *   - connect({address}) -> bool, reconnect() -> bool, disconnect(), setAutoReconnect({value})
 *   - key({usage, modifiers}), text({text, modifiers}), move({dx, dy, buttons}), buttons({mask}),
 *     scroll({amount, buttons}), consumer({usage})
 *   - setVolumeKeys({enabled, next, prev}): phone volume keys send the given keyboard usages.
 * EventChannel "com.itsash.clicker/state": the state map on every change.
 */
class MainActivity : FlutterActivity() {

    private var sink: EventChannel.EventSink? = null
    private var pendingPermission: MethodChannel.Result? = null

    private var volumeKeys = false
    private var volumeNext = HidReports.KEY_RIGHT
    private var volumePrev = HidReports.KEY_LEFT

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        HidController.init(this)
        val messenger = flutterEngine.dartExecutor.binaryMessenger

        EventChannel(messenger, "com.itsash.clicker/state").setStreamHandler(object : EventChannel.StreamHandler {
            override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
                sink = events
                HidController.onChanged = { sink?.success(HidController.stateMap()) }
                events?.success(HidController.stateMap())
            }

            override fun onCancel(arguments: Any?) {
                sink = null
                HidController.onChanged = null
            }
        })

        MethodChannel(messenger, "com.itsash.clicker/control").setMethodCallHandler { call, result ->
            try {
                when (call.method) {
                    "state" -> result.success(HidController.stateMap())
                    "hasPermissions" -> result.success(HidController.hasBluetoothPermissions())
                    "requestPermissions" -> requestBluetoothPermissions(result)
                    "register" -> { HidController.register(); result.success(null) }
                    "bondedDevices" -> result.success(HidController.bonded())
                    "discoverable" -> {
                        startActivity(
                            Intent(BluetoothAdapter.ACTION_REQUEST_DISCOVERABLE)
                                .putExtra(BluetoothAdapter.EXTRA_DISCOVERABLE_DURATION, 300)
                        )
                        result.success(null)
                    }
                    "enableBluetooth" -> {
                        startActivity(Intent(BluetoothAdapter.ACTION_REQUEST_ENABLE))
                        result.success(null)
                    }
                    "openBluetoothSettings" -> {
                        startActivity(Intent(Settings.ACTION_BLUETOOTH_SETTINGS))
                        result.success(null)
                    }
                    "connect" -> result.success(HidController.connect(call.argument<String>("address") ?: ""))
                    "reconnect" -> result.success(HidController.reconnect())
                    "disconnect" -> { HidController.disconnect(); result.success(null) }
                    "setAutoReconnect" -> {
                        HidController.setAutoReconnect(call.argument<Boolean>("value") ?: true)
                        result.success(null)
                    }
                    "key" -> {
                        HidController.key(int(call, "usage"), int(call, "modifiers"))
                        result.success(null)
                    }
                    "text" -> {
                        HidController.text(call.argument<String>("text") ?: "", int(call, "modifiers"))
                        result.success(null)
                    }
                    "move" -> {
                        HidController.move(int(call, "dx"), int(call, "dy"), int(call, "buttons"))
                        result.success(null)
                    }
                    "click" -> { HidController.click(int(call, "button")); result.success(null) }
                    "buttons" -> { HidController.buttons(int(call, "mask")); result.success(null) }
                    "scroll" -> {
                        HidController.scroll(int(call, "amount"), int(call, "buttons"))
                        result.success(null)
                    }
                    "consumer" -> { HidController.consumer(int(call, "usage")); result.success(null) }
                    "setVolumeKeys" -> {
                        volumeKeys = call.argument<Boolean>("enabled") ?: false
                        volumeNext = int(call, "next").takeIf { it > 0 } ?: HidReports.KEY_RIGHT
                        volumePrev = int(call, "prev").takeIf { it > 0 } ?: HidReports.KEY_LEFT
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            } catch (e: Exception) {
                result.error("hid_error", e.message, null)
            }
        }
    }

    private fun int(call: MethodCall, key: String): Int = (call.argument<Number>(key) ?: 0).toInt()

    private fun requestBluetoothPermissions(result: MethodChannel.Result) {
        val need = HidController.requiredPermissions().filter {
            checkSelfPermission(it) != PackageManager.PERMISSION_GRANTED
        }
        if (need.isEmpty()) {
            result.success(HidController.hasBluetoothPermissions())
            return
        }
        pendingPermission?.success(false)
        pendingPermission = result
        requestPermissions(need.toTypedArray(), 4711)
    }

    override fun onRequestPermissionsResult(requestCode: Int, permissions: Array<String>, grantResults: IntArray) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode == 4711) {
            pendingPermission?.success(HidController.hasBluetoothPermissions())
            pendingPermission = null
        }
    }

    /** While the Presenter screen is open, the volume keys send next / previous to the host. */
    override fun dispatchKeyEvent(event: KeyEvent): Boolean {
        if (volumeKeys && HidController.isConnected &&
            (event.keyCode == KeyEvent.KEYCODE_VOLUME_UP || event.keyCode == KeyEvent.KEYCODE_VOLUME_DOWN)
        ) {
            if (event.action == KeyEvent.ACTION_DOWN && event.repeatCount == 0) {
                // Volume down = next slide, volume up = previous slide.
                val usage = if (event.keyCode == KeyEvent.KEYCODE_VOLUME_DOWN) volumeNext else volumePrev
                HidController.key(usage, 0)
            }
            return true
        }
        return super.dispatchKeyEvent(event)
    }

    override fun onDestroy() {
        HidController.onChanged = null
        super.onDestroy()
    }
}
