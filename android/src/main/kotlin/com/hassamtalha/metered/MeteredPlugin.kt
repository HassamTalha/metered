package com.hassamtalha.metered

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.net.ConnectivityManager
import android.net.Network
import android.net.NetworkCapabilities
import android.os.Build
import android.os.Handler
import android.os.Looper
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

class MeteredPlugin : FlutterPlugin, MethodChannel.MethodCallHandler {
    private lateinit var context: Context
    private lateinit var channel: MethodChannel
    private lateinit var connectivity: ConnectivityManager
    private val main = Handler(Looper.getMainLooper())
    private var started = false

    private val networkWatcher = object : ConnectivityManager.NetworkCallback() {
        override fun onCapabilitiesChanged(network: Network, capabilities: NetworkCapabilities) = send(capabilities)
        override fun onLost(network: Network) = send(null)
    }

    private val saverWatcher = object : BroadcastReceiver() {
        override fun onReceive(context: Context, intent: Intent) = sendNow()
    }

    override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        context = binding.applicationContext
        connectivity = context.getSystemService(ConnectivityManager::class.java)
        channel = MethodChannel(binding.binaryMessenger, "metered")
        channel.setMethodCallHandler(this)
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        stop()
        channel.setMethodCallHandler(null)
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "start" -> {
                stop() // A hot restart starts again without a stop.
                start()
            }
            "stop" -> stop()
            else -> return result.notImplemented()
        }
        result.success(null)
    }

    private fun start() {
        started = true
        connectivity.registerDefaultNetworkCallback(networkWatcher)
        context.registerReceiver(saverWatcher, IntentFilter(ConnectivityManager.ACTION_RESTRICT_BACKGROUND_CHANGED))
        sendNow() // The watcher stays silent while the phone is offline.
    }

    private fun stop() {
        if (!started) return
        started = false
        connectivity.unregisterNetworkCallback(networkWatcher)
        context.unregisterReceiver(saverWatcher)
    }

    private fun sendNow() = send(connectivity.getNetworkCapabilities(connectivity.activeNetwork))

    private fun send(network: NetworkCapabilities?) {
        val state = mapOf("metered" to network?.let(::isMetered), "saver" to isSaverOn())
        main.post { if (started) channel.invokeMethod("changed", state) }
    }

    private fun isMetered(network: NetworkCapabilities): Boolean {
        val free = network.hasCapability(NetworkCapabilities.NET_CAPABILITY_NOT_METERED)
        // Some 5G plans are free for a while.
        val freeForNow = Build.VERSION.SDK_INT >= 30 &&
            network.hasCapability(NetworkCapabilities.NET_CAPABILITY_TEMPORARILY_NOT_METERED)
        return !free && !freeForNow
    }

    // Also true when this app is allowed through: Android asks such apps to go easy as well.
    private fun isSaverOn(): Boolean =
        connectivity.restrictBackgroundStatus != ConnectivityManager.RESTRICT_BACKGROUND_STATUS_DISABLED
}
