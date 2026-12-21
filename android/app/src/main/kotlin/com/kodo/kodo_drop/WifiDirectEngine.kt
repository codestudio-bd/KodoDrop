package com.kodo.kodo_drop

import android.content.Context
import android.net.wifi.p2p.WifiP2pManager
import android.net.wifi.p2p.WifiP2pDevice
import android.net.wifi.p2p.WifiP2pConfig
import android.os.Looper
import io.flutter.plugin.common.MethodChannel

class WifiDirectEngine(context: Context) {
    private val manager: WifiP2pManager? =
        context.getSystemService(Context.WIFI_P2P_SERVICE) as? WifiP2pManager
    private val channel: WifiP2pManager.Channel? =
        manager?.initialize(context, Looper.getMainLooper(), null)

    fun isAvailable(): Boolean = manager != null

    fun startDiscovery(result: MethodChannel.Result) {
        val p2pManager = manager
        val p2pChannel = channel
        if (p2pManager == null || p2pChannel == null) {
            result.error("WIFI_DIRECT_UNAVAILABLE", "Wi-Fi Direct is unavailable", null)
            return
        }
        p2pManager.discoverPeers(p2pChannel, object : WifiP2pManager.ActionListener {
            override fun onSuccess() = result.success(true)
            override fun onFailure(reason: Int) =
                result.error("WIFI_DIRECT_FAILED", "Peer discovery failed ($reason)", null)
        })
    }

    fun stopDiscovery(result: MethodChannel.Result) {
        val p2pManager = manager
        val p2pChannel = channel
        if (p2pManager == null || p2pChannel == null) {
            result.error("WIFI_DIRECT_UNAVAILABLE", "Wi-Fi Direct is unavailable", null)
            return
        }
        p2pManager.stopPeerDiscovery(p2pChannel, object : WifiP2pManager.ActionListener {
            override fun onSuccess() = result.success(true)
            override fun onFailure(reason: Int) =
                result.error("WIFI_DIRECT_FAILED", "Could not stop discovery ($reason)", null)
        })
    }

    fun getPeers(result: MethodChannel.Result) {
        val p2pManager = manager
        val p2pChannel = channel
        if (p2pManager == null || p2pChannel == null) {
            result.error("WIFI_DIRECT_UNAVAILABLE", "Wi-Fi Direct is unavailable", null)
            return
        }
        p2pManager.requestPeers(p2pChannel) { peers ->
            val devices = peers.deviceList.map { device: WifiP2pDevice ->
                mapOf(
                    "name" to device.deviceName,
                    "address" to device.deviceAddress,
                    "status" to device.status
                )
            }
            result.success(devices)
        }
    }

    fun connect(macAddress: String, result: MethodChannel.Result) {
        val p2pManager = manager
        val p2pChannel = channel
        if (p2pManager == null || p2pChannel == null) {
            result.error("WIFI_DIRECT_UNAVAILABLE", "Wi-Fi Direct is unavailable", null)
            return
        }
        val config = WifiP2pConfig()
        config.deviceAddress = macAddress
        p2pManager.connect(p2pChannel, config, object : WifiP2pManager.ActionListener {
            override fun onSuccess() = result.success(true)
            override fun onFailure(reason: Int) =
                result.error("WIFI_DIRECT_FAILED", "Connection failed ($reason)", null)
        })
    }

    fun getGroupOwnerAddress(result: MethodChannel.Result) {
        val p2pManager = manager
        val p2pChannel = channel
        if (p2pManager == null || p2pChannel == null) {
            result.error("WIFI_DIRECT_UNAVAILABLE", "Wi-Fi Direct is unavailable", null)
            return
        }
        p2pManager.requestConnectionInfo(p2pChannel) { info ->
            if (info == null || !info.groupFormed) {
                result.success(null)
            } else {
                result.success(info.groupOwnerAddress?.hostAddress)
            }
        }
    }
}
