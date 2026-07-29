import Flutter
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate {
  private var gestureManager: GestureManager?
  private var eventSink: FlutterEventSink?

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    GeneratedPluginRegistrant.register(with: self)

    let controller : FlutterViewController = window?.rootViewController as! FlutterViewController
    let methodChannel = FlutterMethodChannel(name: "com.fixit.app/gesture_control",
                                              binaryMessenger: controller.binaryMessenger)
    let eventChannel = FlutterEventChannel(name: "com.fixit.app/gesture_events",
                                            binaryMessenger: controller.binaryMessenger)

    // Configuração do EventChannel
    eventChannel.setStreamHandler(self)

    // Configuração do MethodChannel
    methodChannel.setMethodCallHandler({
      [weak self] (call: FlutterMethodCall, result: @escaping FlutterResult) -> Void in
      guard let self = self else { return }
      
      switch call.method {
      case "start":
        guard let args = call.arguments as? [String: Any],
              let modelPath = args["modelPath"] as? String else {
          result(FlutterError(code: "INVALID_ARGUMENTS", message: "modelPath is missing", details: nil))
          return
        }
        
        if self.gestureManager == nil {
          self.gestureManager = GestureManager(
            onGestureDetected: { [weak self] gesture in
              self?.eventSink?(["type": "gesture", "value": gesture])
            },
            onStatusChanged: { [weak self] status in
              self?.eventSink?(["type": "status", "value": status])
            }
          )
        }
        self.gestureManager?.start(modelPath: modelPath)
        result(nil)
        
      case "stop":
        self.gestureManager?.stop()
        self.gestureManager = nil
        result(nil)
        
      default:
        result(FlutterMethodNotImplemented)
      }
    })

    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }
}

// Extensão do AppDelegate para atuar como StreamHandler para o EventChannel
extension AppDelegate: FlutterStreamHandler {
  public func onListen(withArguments arguments: Any?, eventSink events: @escaping FlutterEventSink) -> FlutterError? {
    self.eventSink = events
    return nil
  }

  public func onCancel(withArguments arguments: Any?) -> FlutterError? {
    self.eventSink = nil
    return nil
  }
}
