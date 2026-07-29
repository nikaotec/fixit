import AVFoundation
import UIKit
import MediaPipeTasksVision

class GestureManager: NSObject, AVCaptureVideoDataOutputSampleBufferDelegate, GestureRecognizerLiveStreamDelegate {
    private let tag = "GestureManager"
    private var gestureRecognizer: GestureRecognizer?
    private var captureSession: AVCaptureSession?
    private var videoOutput: AVCaptureVideoDataOutput?
    private let sessionQueue = DispatchQueue(label: "com.fixit.app.camera_queue")

    private var onGestureDetected: (String) -> Void
    private var onStatusChanged: (String) -> Void

    // Estados e variáveis para swipes horizontais
    private var isListening = false
    private var lastX: Float = -1.0
    private var lastTimestamp: Double = 0
    private var lastSwipeTime: Double = 0
    private val swipeThreshold: Float = 0.25
    private val swipeTimeLimitMs: Double = 450
    private val swipeDebounceMs: Double = 1000

    init(onGestureDetected: @escaping (String) -> Void, onStatusChanged: @escaping (String) -> Void) {
        self.onGestureDetected = onGestureDetected
        self.onStatusChanged = onStatusChanged
        super.init()
    }

    func start(modelPath: String) {
        guard gestureRecognizer == nil else { return }

        do {
            let options = GestureRecognizerOptions()
            options.baseOptions.modelAssetPath = modelPath
            options.runningMode = .liveStream
            options.gestureRecognizerLiveStreamDelegate = self

            gestureRecognizer = try GestureRecognizer(options: options)
            setupCamera()
            print("MediaPipe iOS e Câmera inicializados.")
        } catch {
            print("Falha ao iniciar GestureRecognizer no iOS: \(error.localizedDescription)")
            stop()
        }
    }

    func stop() {
        sessionQueue.async { [weak self] in
            guard let self = self else { return }
            self.captureSession?.stopRunning()
            self.captureSession = nil
            self.videoOutput = nil
            self.gestureRecognizer = nil
            self.isListening = false
            print("GestureManager parado com sucesso no iOS.")
        }
    }

    private func setupCamera() {
        sessionQueue.async { [weak self] in
            guard let self = self else { return }

            let session = AVCaptureSession()
            session.beginConfiguration()
            session.sessionPreset = .vga640x480

            // Câmera frontal
            guard let camera = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .front),
                  let input = try? AVCaptureDeviceInput(device: camera) else {
                print("Câmera frontal indisponível no iOS.")
                return
            }

            if session.canAddInput(input) {
                session.addInput(input)
            }

            let output = AVCaptureVideoDataOutput()
            output.alwaysDiscardsLateVideoFrames = true
            output.setSampleBufferDelegate(self, queue: self.sessionQueue)

            if session.canAddOutput(output) {
                session.addOutput(output)
            }

            session.commitConfiguration()
            self.captureSession = session
            self.videoOutput = output
            session.startRunning()
        }
    }

    // Delegate da câmera iOS para processar os frames
    func captureOutput(_ output: AVCaptureOutput, didOutput sampleBuffer: CMSampleBuffer, from connection: AVCaptureConnection) {
        guard let recognizer = gestureRecognizer,
              let imageBuffer = CMSampleBufferGetImageBuffer(sampleBuffer) else { return }

        // Corrige a rotação do frame para que o MediaPipe veja a mão na vertical
        connection.videoOrientation = .portrait
        connection.isVideoMirrored = true // Espelha para comportar como espelho

        let frameTimeMs = Double(dispatch_benchmark_counter()) / 1_000_000.0 // ou usar CACurrentMediaTime()
        let timestampMs = Int(CACurrentMediaTime() * 1000)

        do {
            let mpImage = try MPImage(imageBuffer: imageBuffer)
            try recognizer.recognizeAsync(image: mpImage, timestampInMilliseconds: timestampMs)
        } catch {
            print("Erro ao processar imagem no iOS: \(error.localizedDescription)")
        }
    }

    // Callback assíncrono do MediaPipe
    func gestureRecognizer(_ gestureRecognizer: GestureRecognizer, didFinishRecognition result: GestureRecognizerResult?, timestampInMilliseconds: Int, error: Error?) {
        guard let result = result, error == nil else { return }
        
        let gestures = result.gestures
        let landmarks = result.landmarks

        guard !gestures.isEmpty, !landmarks.isEmpty else {
            lastX = -1.0
            return
        }

        let handGesture = gestures[0][0]
        let handLandmarks = landmarks[0]
        let gestureName = handGesture.categoryName
        
        // Ponto de referência do pulso (Landmark 0) para cálculo de Swipe
        let wristX = handLandmarks[0].x
        let now = CACurrentMediaTime() * 1000

        // 1. Lógica de Ativação (Despertar) por Mão Aberta
        if !isListening {
            if gestureName == "Open_Palm" {
                if lastTimestamp == 0 {
                    lastTimestamp = now
                } else if (now - lastTimestamp >= 1500) {
                    isListening = true
                    lastTimestamp = 0
                    vibrate()
                    onStatusChanged("active")
                    print("Modo Mãos Livres Ativo no iOS")
                }
            } else {
                lastTimestamp = 0
            }
            return
        }

        // Se estiver no modo de escuta ativa:
        // 2. Rastreamento de Swipe Horizontal
        if gestureName == "Open_Palm" {
            if lastX != -1.0 && (now - lastSwipeTime > swipeDebounceMs) {
                let diffX = wristX - lastX
                let timeDiff = now - lastTimestamp

                if timeDiff >= 50 && timeDiff <= swipeTimeLimitMs {
                    if abs(diffX) >= swipeThreshold {
                        // Como a câmera frontal é espelhada:
                        // Movimento para a esquerda (X diminui)
                        if diffX < 0 {
                            onGestureDetected("swipe_left")
                            lastSwipeTime = now
                        } else {
                            onGestureDetected("swipe_right")
                            lastSwipeTime = now
                        }
                        vibrate()
                    }
                }
            }
            lastX = wristX
            lastTimestamp = now
        } else {
            lastX = -1.0
            
            // 3. Reconhecimento de outros gestos embutidos
            switch gestureName {
            case "Thumb_Up":
                onGestureDetected("joinha")
                vibrate()
                lastSwipeTime = now
            case "Thumb_Down":
                onGestureDetected("dedao_baixo")
                vibrate()
                lastSwipeTime = now
            case "Victory":
                onGestureDetected("ok") // Mapeia Victory para o OK por simplicidade e estabilidade
                vibrate()
                lastSwipeTime = now
            default:
                break
            }
        }
    }

    private func vibrate() {
        DispatchQueue.main.async {
            let generator = UIImpactFeedbackGenerator(style: .medium)
            generator.prepare()
            generator.impactOccurred()
        }
    }
}
