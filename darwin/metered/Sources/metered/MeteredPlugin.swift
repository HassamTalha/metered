import Network

#if os(iOS)
  import Flutter
#else
  import FlutterMacOS
#endif

public class MeteredPlugin: NSObject, FlutterPlugin {
  private let channel: FlutterMethodChannel
  private var monitor: NWPathMonitor?

  private init(channel: FlutterMethodChannel) {
    self.channel = channel
  }

  deinit {
    monitor?.cancel()
  }

  public static func register(with registrar: FlutterPluginRegistrar) {
    #if os(iOS)
      let messenger = registrar.messenger()
    #else
      let messenger = registrar.messenger
    #endif
    let channel = FlutterMethodChannel(name: "metered", binaryMessenger: messenger)
    registrar.addMethodCallDelegate(MeteredPlugin(channel: channel), channel: channel)
  }

  public func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    switch call.method {
    case "start": start()
    case "stop": stop()
    default: return result(FlutterMethodNotImplemented)
    }
    result(nil)
  }

  private func start() {
    stop()  // A hot restart starts again without a stop.
    let monitor = NWPathMonitor()
    monitor.pathUpdateHandler = { [weak self] path in
      let online = path.status == .satisfied
      self?.channel.invokeMethod(
        "changed",
        arguments: [
          "metered": online ? path.isExpensive : NSNull(),
          "saver": path.isConstrained,
        ] as [String: Any])
    }
    monitor.start(queue: .main)
    self.monitor = monitor
  }

  private func stop() {
    monitor?.cancel()
    monitor = nil
  }
}
