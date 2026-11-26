package com.itsash.clicker

import android.Manifest
import android.bluetooth.BluetoothAdapter
import android.bluetooth.BluetoothDevice
import android.bluetooth.BluetoothHidDevice
import android.bluetooth.BluetoothHidDeviceAppSdpSettings
import android.bluetooth.BluetoothManager
import android.bluetooth.BluetoothProfile
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.content.pm.PackageManager
import android.os.Build
import android.os.Handler
import android.os.Looper
import java.util.concurrent.Executor
import java.util.concurrent.Executors

/**
 * The phone side of the Bluetooth HID link: registers the combined keyboard / mouse / consumer
 * device with BluetoothHidDevice, tracks the connected host and sends reports.
 *
 * State strings sent to Dart (see lib/hid/hid_models.dart): unsupported, bluetooth_off,
 * no_permission, starting, idle, connecting, connected.
 */
object HidController {
    private const val PREFS = "clicker_prefs"
    private const val KEY_LAST_ADDRESS = "last_address"
    private const val KEY_LAST_NAME = "last_name"
    private const val KEY_AUTO = "auto_reconnect"

    private lateinit var app: Context
    private val main = Handler(Looper.getMainLooper())
    private val mainExecutor = Executor { main.post(it) }
    private val sender = Executors.newSingleThreadExecutor()

    @Volatile private var hid: BluetoothHidDevice? = null
    private var registered = false
    private var starting = false
    private var unsupportedMessage: String? = null
    @Volatile private var host: BluetoothDevice? = null
    @Volatile private var connState = BluetoothProfile.STATE_DISCONNECTED
    private var inited = false

    /** Called on the main thread whenever the state map changes. */
    var onChanged: (() -> Unit)? = null

    fun init(context: Context) {
        if (inited) return
        inited = true
        app = context.applicationContext
        val filter = IntentFilter(BluetoothAdapter.ACTION_STATE_CHANGED)
        val receiver = object : BroadcastReceiver() {
            override fun onReceive(c: Context?, i: Intent?) {
                when (i?.getIntExtra(BluetoothAdapter.EXTRA_STATE, -1)) {
                    BluetoothAdapter.STATE_ON -> register()
                    BluetoothAdapter.STATE_OFF -> {
                        closeProxy()
                        registered = false
                        starting = false
                        host = null
                        connState = BluetoothProfile.STATE_DISCONNECTED
                        HidService.sync(app, null)
                        changed()
                    }
                }
            }
        }
        if (Build.VERSION.SDK_INT >= 33) {
            app.registerReceiver(receiver, filter, Context.RECEIVER_EXPORTED)
        } else {
            app.registerReceiver(receiver, filter)
        }
    }

    private fun closeProxy() {
        val dev = hid ?: return
        hid = null
        runCatching { adapter()?.closeProfileProxy(BluetoothProfile.HID_DEVICE, dev) }
    }

    private fun prefs() = app.getSharedPreferences(PREFS, Context.MODE_PRIVATE)

    private fun adapter(): BluetoothAdapter? =
        (app.getSystemService(Context.BLUETOOTH_SERVICE) as? BluetoothManager)?.adapter

    fun requiredPermissions(): Array<String> {
        val list = ArrayList<String>()
        if (Build.VERSION.SDK_INT >= 31) {
            list += Manifest.permission.BLUETOOTH_CONNECT
            list += Manifest.permission.BLUETOOTH_SCAN
            list += Manifest.permission.BLUETOOTH_ADVERTISE
        }
        if (Build.VERSION.SDK_INT >= 33) list += Manifest.permission.POST_NOTIFICATIONS
        return list.toTypedArray()
    }

    fun hasBluetoothPermissions(): Boolean {
        if (Build.VERSION.SDK_INT < 31) return true
        return listOf(
            Manifest.permission.BLUETOOTH_CONNECT,
            Manifest.permission.BLUETOOTH_SCAN,
            Manifest.permission.BLUETOOTH_ADVERTISE,
        ).all { app.checkSelfPermission(it) == PackageManager.PERMISSION_GRANTED }
    }

    private fun hasConnect(): Boolean =
        Build.VERSION.SDK_INT < 31 || app.checkSelfPermission(Manifest.permission.BLUETOOTH_CONNECT) == PackageManager.PERMISSION_GRANTED

    private fun changed() = main.post { onChanged?.invoke() }

    // --- state -------------------------------------------------------------------------------

    fun stateName(): String {
        if (unsupportedMessage != null) return "unsupported"
        val a = adapter() ?: return "unsupported"
        if (!hasConnect()) return "no_permission"
        if (!a.isEnabled) return "bluetooth_off"
        if (host != null && connState == BluetoothProfile.STATE_CONNECTED) return "connected"
        if (connState == BluetoothProfile.STATE_CONNECTING) return "connecting"
        return if (registered) "idle" else "starting"
    }

    @Suppress("MissingPermission")
    fun stateMap(): Map<String, Any?> {
        val last = prefs()
        val h = host
        val name = if (h != null && hasConnect()) (runCatching { h.name }.getOrNull() ?: h.address) else null
        return mapOf(
            "state" to stateName(),
            "message" to (unsupportedMessage ?: if (adapter() == null) "This phone has no Bluetooth." else null),
            "hostName" to name,
            "hostAddress" to h?.address,
            "lastAddress" to last.getString(KEY_LAST_ADDRESS, null),
            "lastName" to last.getString(KEY_LAST_NAME, null),
            "autoReconnect" to last.getBoolean(KEY_AUTO, true),
        )
    }

    val isConnected: Boolean get() = host != null && connState == BluetoothProfile.STATE_CONNECTED

    // --- register ----------------------------------------------------------------------------

    @Suppress("MissingPermission")
    fun register() {
        if (registered || starting) return
        val a = adapter()
        if (a == null) {
            unsupportedMessage = "This phone has no Bluetooth."
            changed(); return
        }
        if (!hasConnect() || !a.isEnabled) {
            changed(); return
        }
        starting = true
        unsupportedMessage = null
        val ok = try {
            a.getProfileProxy(app, object : BluetoothProfile.ServiceListener {
                override fun onServiceConnected(profile: Int, proxy: BluetoothProfile) {
                    if (profile != BluetoothProfile.HID_DEVICE) return
                    val dev = proxy as BluetoothHidDevice
                    if (hid != null && hid !== dev) closeProxy()
                    hid = dev
                    val sdp = BluetoothHidDeviceAppSdpSettings(
                        "Clicker", "Phone keyboard, mouse and presenter", "Ash",
                        BluetoothHidDevice.SUBCLASS1_COMBO, HidReports.DESCRIPTOR,
                    )
                    val accepted = try {
                        dev.registerApp(sdp, null, null, mainExecutor, callback)
                    } catch (e: Exception) {
                        false
                    }
                    if (!accepted) {
                        closeProxy()
                        starting = false
                        unsupportedMessage = "registerApp was refused by this phone."
                        changed()
                    }
                }

                override fun onServiceDisconnected(profile: Int) {
                    if (profile != BluetoothProfile.HID_DEVICE) return
                    closeProxy()
                    registered = false
                    starting = false
                    host = null
                    connState = BluetoothProfile.STATE_DISCONNECTED
                    HidService.sync(app, null)
                    changed()
                }
            }, BluetoothProfile.HID_DEVICE)
        } catch (e: Exception) {
            false
        }
        if (!ok) {
            starting = false
            unsupportedMessage = "Bluetooth keyboard mode is not available on this phone."
        }
        changed()
    }

    private val callback = object : BluetoothHidDevice.Callback() {
        override fun onAppStatusChanged(pluggedDevice: BluetoothDevice?, registered: Boolean) {
            this@HidController.registered = registered
            starting = false
            if (!registered) {
                unsupportedMessage = "This phone refused to register as a Bluetooth keyboard."
            } else {
                unsupportedMessage = null
                if (pluggedDevice != null && host == null) {
                    host = pluggedDevice
                    connState = BluetoothProfile.STATE_CONNECTED
                    remember(pluggedDevice)
                    HidService.sync(app, hostLabel(pluggedDevice))
                } else if (host == null && prefs().getBoolean(KEY_AUTO, true)) {
                    reconnect()
                }
            }
            changed()
        }

        override fun onConnectionStateChanged(device: BluetoothDevice, state: Int) {
            when (state) {
                BluetoothProfile.STATE_CONNECTED -> {
                    host = device
                    connState = state
                    remember(device)
                    HidService.sync(app, hostLabel(device))
                }
                BluetoothProfile.STATE_CONNECTING -> {
                    host = device
                    connState = state
                }
                else -> {
                    if (host == null || host?.address == device.address) {
                        host = null
                        connState = BluetoothProfile.STATE_DISCONNECTED
                        HidService.sync(app, null)
                    }
                }
            }
            changed()
        }
    }

    @Suppress("MissingPermission")
    private fun hostLabel(d: BluetoothDevice): String = runCatching { d.name }.getOrNull() ?: d.address

    @Suppress("MissingPermission")
    private fun remember(d: BluetoothDevice) {
        prefs().edit().putString(KEY_LAST_ADDRESS, d.address).putString(KEY_LAST_NAME, hostLabel(d)).apply()
    }

    // --- connect -----------------------------------------------------------------------------

    @Suppress("MissingPermission")
    fun bonded(): List<Map<String, Any?>> {
        val a = adapter() ?: return emptyList()
        if (!hasConnect()) return emptyList()
        val connected = host?.address
        val last = prefs().getString(KEY_LAST_ADDRESS, null)
        return a.bondedDevices.orEmpty().map {
            mapOf(
                "name" to (it.name ?: it.address),
                "address" to it.address,
                "connected" to (it.address == connected && isConnected),
                "last" to (it.address == last),
            )
        }.sortedWith(compareByDescending<Map<String, Any?>> { it["connected"] as Boolean }
            .thenByDescending { it["last"] as Boolean }
            .thenBy { (it["name"] as String).lowercase() })
    }

    @Suppress("MissingPermission")
    fun connect(address: String): Boolean {
        val dev = hid ?: return false
        if (!registered) return false
        val target = adapter()?.getRemoteDevice(address) ?: return false
        val current = host
        if (current != null && current.address != address && connState == BluetoothProfile.STATE_CONNECTED) {
            dev.disconnect(current)
        }
        return dev.connect(target)
    }

    fun reconnect(): Boolean {
        val last = prefs().getString(KEY_LAST_ADDRESS, null) ?: return false
        return connect(last)
    }

    @Suppress("MissingPermission")
    fun disconnect() {
        val h = host ?: return
        hid?.disconnect(h)
    }

    fun setAutoReconnect(on: Boolean) {
        prefs().edit().putBoolean(KEY_AUTO, on).apply()
        changed()
    }

    // --- sending -----------------------------------------------------------------------------

    @Suppress("MissingPermission")
    private fun send(id: Int, data: ByteArray): Boolean {
        val h = host ?: return false
        val dev = hid ?: return false
        if (connState != BluetoothProfile.STATE_CONNECTED) return false
        return try {
            dev.sendReport(h, id, data)
        } catch (e: Exception) {
            false
        }
    }

    /** Runs [block] on the sender thread so reports keep their order. */
    private fun queue(block: () -> Unit) {
        if (!isConnected) return
        sender.execute(block)
    }

    private fun pause() = try { Thread.sleep(6) } catch (_: InterruptedException) {}

    fun key(usage: Int, modifiers: Int) = queue {
        HidReports.tap(usage, modifiers).forEach { send(HidReports.ID_KEYBOARD, it); pause() }
    }

    fun text(text: String, modifiers: Int) = queue {
        HidReports.typeText(text, modifiers).forEach { send(HidReports.ID_KEYBOARD, it); pause() }
    }

    fun move(dx: Int, dy: Int, buttons: Int) = queue {
        HidReports.splitMove(dx, dy).forEach { (x, y) -> send(HidReports.ID_MOUSE, HidReports.mouse(buttons, x, y)) }
    }

    fun buttons(mask: Int) = queue {
        send(HidReports.ID_MOUSE, HidReports.mouse(mask, 0, 0))
    }

    /** Press and release of [button] (a HidReports.BTN_* bit). */
    fun click(button: Int) = queue {
        send(HidReports.ID_MOUSE, HidReports.mouse(button, 0, 0))
        pause()
        send(HidReports.ID_MOUSE, HidReports.mouse(0, 0, 0))
    }

    fun scroll(amount: Int, buttons: Int) = queue {
        var left = amount
        while (left != 0) {
            val step = HidReports.clampDelta(left)
            send(HidReports.ID_MOUSE, HidReports.mouse(buttons, 0, 0, step))
            left -= step
        }
    }

    fun consumer(usage: Int) = queue {
        send(HidReports.ID_CONSUMER, HidReports.consumer(usage))
        pause()
        send(HidReports.ID_CONSUMER, HidReports.consumer(HidReports.CONSUMER_NONE))
    }
}
