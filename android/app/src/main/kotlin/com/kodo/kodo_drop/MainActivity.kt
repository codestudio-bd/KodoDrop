package com.kodo.kodo_drop

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val CHANNEL = "com.kodo.drop/native"
    private lateinit var wifiDirect: WifiDirectEngine

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        wifiDirect = WifiDirectEngine(applicationContext)

        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            CHANNEL
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "platformName" -> result.success("Android")
                "engineVersion" -> result.success("Kodo Drop Native Bridge 1.0")
                "wifiDirectAvailable" -> result.success(wifiDirect.isAvailable())
                "wifiDirectStartDiscovery" -> wifiDirect.startDiscovery(result)
                "wifiDirectStopDiscovery" -> wifiDirect.stopDiscovery(result)
                "wifiDirectPeers" -> wifiDirect.getPeers(result)
                "wifiDirectConnect" -> {
                    val macAddress = call.argument<String>("macAddress")
                    if (macAddress.isNullOrBlank()) {
                        result.error("INVALID_ARGUMENT", "macAddress is required", null)
                    } else {
                        wifiDirect.connect(macAddress, result)
                    }
                }
                "wifiDirectGroupOwnerAddress" -> wifiDirect.getGroupOwnerAddress(result)
                else -> result.notImplemented()
            }
        }
    }
}
