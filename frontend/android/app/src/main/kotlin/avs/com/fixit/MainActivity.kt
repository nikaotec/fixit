package avs.com.fixit

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.common.EventChannel

class MainActivity : FlutterActivity() {
    private val methodChannelName = "com.fixit.app/gesture_control"
    private val eventChannelName = "com.fixit.app/gesture_events"
    private var gestureManager: GestureManager? = null
    private var eventSink: EventChannel.EventSink? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        // Configuração do EventChannel para streaming de gestos em tempo real
        EventChannel(flutterEngine.dartExecutor.binaryMessenger, eventChannelName).setStreamHandler(
            object : EventChannel.StreamHandler {
                override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
                    eventSink = events
                }

                override fun onCancel(arguments: Any?) {
                    eventSink = null
                }
            }
        )

        // Configuração do MethodChannel para controle de ativação/desativação
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, methodChannelName).setMethodCallHandler { call, result ->
            when (call.method) {
                "start" -> {
                    val modelPath = call.argument<String>("modelPath")
                    if (modelPath != null) {
                        try {
                            if (gestureManager == null) {
                                gestureManager = GestureManager(
                                    context = this,
                                    lifecycleOwner = this,
                                    onGestureDetected = { gesture ->
                                        runOnUiThread {
                                            eventSink?.success(mapOf("type" to "gesture", "value" to gesture))
                                        }
                                    },
                                    onStatusChanged = { status ->
                                        runOnUiThread {
                                            eventSink?.success(mapOf("type" to "status", "value" to status))
                                        }
                                    }
                                )
                            }
                            gestureManager?.start(modelPath)
                            result.success(null)
                        } catch (e: Throwable) {
                            result.error("START_FAILED", "Falha ao iniciar o gerenciador de gestos: ${e.message}", null)
                        }
                    } else {
                        result.error("INVALID_ARGUMENT", "Caminho do modelo está nulo.", null)
                    }
                }
                "stop" -> {
                    gestureManager?.stop()
                    gestureManager = null
                    result.success(null)
                }
                else -> {
                    result.notImplemented()
                }
            }
        }
    }

    override fun onDestroy() {
        gestureManager?.stop()
        gestureManager = null
        super.onDestroy()
    }
}
