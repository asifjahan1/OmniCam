import Flutter
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
    private var nativeBridgePlugin: NativeBridgePlugin?

    override init() {
        self.nativeBridgePlugin = nil
        super.init()
    }

    override func application(
        _ application: UIApplication,
        didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
    ) -> Bool {
        return super.application(application, didFinishLaunchingWithOptions: launchOptions)
    }

    func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
        GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)

        // Register our native camera bridge
        if let engine = engineBridge.pluginRegistry as? FlutterEngine {
            nativeBridgePlugin = NativeBridgePlugin(engine: engine)
        }
    }
}
