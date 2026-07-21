package avs.com.fixit

import android.content.Context
import android.os.Build
import android.os.VibrationEffect
import android.os.Vibrator
import android.os.VibratorManager
import android.util.Log
import androidx.annotation.OptIn
import androidx.camera.core.*
import androidx.camera.lifecycle.ProcessCameraProvider
import androidx.core.content.ContextCompat
import androidx.lifecycle.LifecycleOwner
import com.google.mediapipe.framework.image.BitmapImageBuilder
import com.google.mediapipe.framework.image.MPImage
import com.google.mediapipe.tasks.core.BaseOptions
import com.google.mediapipe.tasks.vision.core.RunningMode
import com.google.mediapipe.tasks.vision.gesturerecognizer.GestureRecognizer
import com.google.mediapipe.tasks.vision.gesturerecognizer.GestureRecognizer.GestureRecognizerOptions
import com.google.mediapipe.tasks.vision.gesturerecognizer.GestureRecognizerResult
import java.io.File
import java.util.concurrent.ExecutorService
import java.util.concurrent.Executors

class GestureManager(
    private val context: Context,
    private val lifecycleOwner: LifecycleOwner,
    private val onGestureDetected: (String) -> Unit,
    private val onStatusChanged: (String) -> Unit
) {
    private val tag = "GestureManager"
    private var gestureRecognizer: GestureRecognizer? = null
    private var cameraProvider: ProcessCameraProvider? = null
    private var imageAnalysis: ImageAnalysis? = null
    private var cameraExecutor: ExecutorService? = null

    // Estados e variáveis para rastreamento de swipes horizontais
    private var isListening = false
    private var lastX = -1f
    private var lastTimestamp = 0L
    private var lastSwipeTime = 0L
    private val swipeThreshold = 0.25f // Deslocamento horizontal mínimo
    private val swipeTimeLimitMs = 450L // Janela de tempo do deslize
    private val swipeDebounceMs = 1000L // Tempo de recarga entre swipes
    private var frameCounter = 0L

    fun start(modelPath: String) {
        if (gestureRecognizer != null) return

        try {
            cameraExecutor = Executors.newSingleThreadExecutor()

            val baseOptionsBuilder = BaseOptions.builder().setModelAssetPath(modelPath)
            val options = GestureRecognizerOptions.builder()
                .setBaseOptions(baseOptionsBuilder.build())
                .setMinHandDetectionConfidence(0.15f)
                .setRunningMode(RunningMode.LIVE_STREAM)
                .setResultListener { result: GestureRecognizerResult, image: MPImage ->
                    processRecognizerResult(result)
                }
                .setErrorListener { error: Throwable ->
                    Log.e(tag, "MediaPipe erro: ${error.message}")
                    onStatusChanged("error: ${error.localizedMessage}")
                }
                .build()

            gestureRecognizer = GestureRecognizer.createFromOptions(context, options)
            isListening = true
            frameCounter = 0L
            onStatusChanged("active")
            setupCamera()
            Log.d(tag, "MediaPipe e Câmera inicializados em modo ativo.")
        } catch (e: Throwable) {
            Log.e(tag, "Falha ao iniciar GestureManager: ${e.message}", e)
            onStatusChanged("error: ${e.localizedMessage}")
            stop()
        }
    }

    fun stop() {
        try {
            imageAnalysis?.clearAnalyzer()
            imageAnalysis = null
            cameraProvider?.unbindAll()
            cameraProvider = null
            gestureRecognizer?.close()
            gestureRecognizer = null
            cameraExecutor?.shutdown()
            cameraExecutor = null
            isListening = false
            onStatusChanged("inactive")
            Log.d(tag, "GestureManager parado com sucesso.")
        } catch (e: Exception) {
            Log.e(tag, "Erro ao parar GestureManager: ${e.message}")
        }
    }

    private fun setupCamera() {
        val cameraProviderFuture = ProcessCameraProvider.getInstance(context)
        cameraProviderFuture.addListener({
            try {
                cameraProvider = cameraProviderFuture.get()

                imageAnalysis = ImageAnalysis.Builder()
                    .setBackpressureStrategy(ImageAnalysis.STRATEGY_KEEP_ONLY_LATEST)
                    .setOutputImageFormat(ImageAnalysis.OUTPUT_IMAGE_FORMAT_RGBA_8888)
                    .build()

                imageAnalysis?.setAnalyzer(cameraExecutor!!) { imageProxy ->
                    analyzeImage(imageProxy)
                }

                val cameraSelector = CameraSelector.Builder()
                    .requireLensFacing(CameraSelector.LENS_FACING_FRONT)
                    .build()

                cameraProvider?.unbindAll()
                cameraProvider?.bindToLifecycle(
                    lifecycleOwner,
                    cameraSelector,
                    imageAnalysis
                )
            } catch (e: Exception) {
                Log.e(tag, "Erro ao configurar câmera: ${e.message}")
                onStatusChanged("error: Falha ao abrir câmera - ${e.message}")
            }
        }, ContextCompat.getMainExecutor(context))
    }

    @OptIn(ExperimentalGetImage::class)
    private fun analyzeImage(imageProxy: ImageProxy) {
        if (gestureRecognizer == null) {
            imageProxy.close()
            return
        }

        try {
            frameCounter++
            if (frameCounter % 15L == 0L) {
                onStatusChanged("frame:$frameCounter")
            }

            val rotationDegrees = imageProxy.imageInfo.rotationDegrees
            var bitmap = imageProxy.toBitmap()

            if (rotationDegrees != 0) {
                val matrix = android.graphics.Matrix().apply {
                    postRotate(rotationDegrees.toFloat())
                }
                bitmap = android.graphics.Bitmap.createBitmap(
                    bitmap, 0, 0, bitmap.width, bitmap.height, matrix, true
                )
            }

            val mpImage = BitmapImageBuilder(bitmap).build()
            val frameTime = System.currentTimeMillis()
            gestureRecognizer?.recognizeAsync(mpImage, frameTime)
        } catch (e: Exception) {
            Log.e(tag, "Erro ao analisar frame: ${e.message}")
        } finally {
            imageProxy.close()
        }
    }

    private fun processRecognizerResult(result: GestureRecognizerResult) {
        val gestures = result.gestures()
        val landmarks = result.landmarks()

        if (gestures.isEmpty() || landmarks.isEmpty()) {
            lastX = -1f
            return
        }

        val handGesture = gestures[0][0]
        val handLandmarks = landmarks[0]
        val gestureName = handGesture.categoryName()
        val score = handGesture.score()
        val now = System.currentTimeMillis()
        val wristX = handLandmarks[0].x()

        // Envia telemetria de depuração em tempo real
        val pct = (score * 100).toInt()
        onStatusChanged("debug:$gestureName|$pct%")

        if (gestureName == "None" || score < 0.20f) {
            lastX = -1f
            return
        }

        Log.d(tag, "Gesto detectado: $gestureName (score: $score)")

        if (now - lastSwipeTime < 500L) {
            return
        }

        if (gestureName == "Open_Palm") {
            if (lastX != -1f) {
                val diffX = wristX - lastX
                if (Math.abs(diffX) >= 0.12f) {
                    if (diffX < 0) {
                        onGestureDetected("swipe_left")
                    } else {
                        onGestureDetected("swipe_right")
                    }
                    vibrate()
                    lastSwipeTime = now
                }
            } else {
                onGestureDetected("open_palm")
                vibrate()
                lastSwipeTime = now
            }
            lastX = wristX
        } else {
            lastX = -1f
            when (gestureName) {
                "Thumb_Up" -> {
                    onGestureDetected("joinha")
                    vibrate()
                    lastSwipeTime = now
                }
                "Thumb_Down" -> {
                    onGestureDetected("dedao_baixo")
                    vibrate()
                    lastSwipeTime = now
                }
                "Victory", "Pointing_Up" -> {
                    onGestureDetected("ok")
                    vibrate()
                    lastSwipeTime = now
                }
                "Closed_Fist" -> {
                    onGestureDetected("fist")
                    vibrate()
                    lastSwipeTime = now
                }
            }
        }
    }

    private fun vibrate() {
        val vibrator = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            val vibratorManager = context.getSystemService(Context.VIBRATOR_MANAGER_SERVICE) as VibratorManager
            vibratorManager.defaultVibrator
        } else {
            @Suppress("DEPRECATION")
            context.getSystemService(Context.VIBRATOR_SERVICE) as Vibrator
        }

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            vibrator.vibrate(VibrationEffect.createOneShot(100, VibrationEffect.DEFAULT_AMPLITUDE))
        } else {
            @Suppress("DEPRECATION")
            vibrator.vibrate(100)
        }
    }
}
