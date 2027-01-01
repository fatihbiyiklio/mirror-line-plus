import AVFoundation
import CallKit
import Flutter
import Foundation
import Network

// Bonjour only supplies candidates. Dart validates the paired certificate
// before sending credentials or handling any data from a discovered address.
private final class Discovery: NSObject, NetServiceBrowserDelegate, NetServiceDelegate {
  private let browser = NetServiceBrowser()
  private var services = [NetService]()
  private var found = Set<String>()
  private var reply: FlutterResult?

  func search(_ result: @escaping FlutterResult) {
    guard reply == nil else { result([String]()); return }
    reply = result
    // A mobile hotspot can filter multicast. Its Wi-Fi gateway is a
    // candidate, never a trusted endpoint. Do not probe an entire subnet.
    let monitor = NWPathMonitor(requiredInterfaceType: .wifi)
    monitor.pathUpdateHandler = { [weak self] path in
      guard let self = self, self.reply != nil else { return }
      for endpoint in path.gateways {
        if case let .hostPort(.ipv4(address), _) = endpoint {
          self.found.insert(address.rawValue.map { String($0) }.joined(separator: "."))
        }
      }
    }
    monitor.start(queue: .main)
    browser.delegate = self
    browser.searchForServices(ofType: "_mirrorline._tcp.", inDomain: "local.")
    DispatchQueue.main.asyncAfter(deadline: .now() + 3) { [weak self] in
      guard let self = self else { return }
      monitor.cancel()
      self.browser.stop()
      self.services.forEach { $0.stop() }
      self.services.removeAll()
      self.reply?(Array(self.found))
      self.reply = nil
      self.found.removeAll()
    }
  }

  func netServiceBrowser(_ browser: NetServiceBrowser, didFind service: NetService,
                         moreComing: Bool) {
    guard reply != nil, services.count < 12 else { return }
    services.append(service)
    service.delegate = self
    service.resolve(withTimeout: 2)
  }

  func netServiceDidResolveAddress(_ sender: NetService) {
    guard reply != nil, sender.port == 45680 else { return }
    for data in sender.addresses ?? [] {
      var host = [CChar](repeating: 0, count: Int(NI_MAXHOST))
      let status = data.withUnsafeBytes { (bytes: UnsafeRawBufferPointer) -> Int32 in
        guard let address = bytes.baseAddress?.assumingMemoryBound(to: sockaddr.self),
              bytes.count >= MemoryLayout<sockaddr_in>.size,
              Int32(address.pointee.sa_family) == AF_INET else { return -1 }
        return getnameinfo(address, socklen_t(bytes.count), &host, socklen_t(NI_MAXHOST),
                           nil, 0, NI_NUMERICHOST)
      }
      if status == 0 { found.insert(String(cString: host)) }
    }
  }
}

// Only an answered, system-activated CallKit session may open the microphone.
// Audio is never written to disk. Both directions use 20 ms / mono / 16 kHz.
private final class VoiceIO {
  private let engine = AVAudioEngine()
  private let player = AVAudioPlayerNode()
  private let wire = AVAudioFormat(commonFormat: .pcmFormatInt16, sampleRate: 16000,
                                   channels: 1, interleaved: false)!
  private let playback = AVAudioFormat(standardFormatWithSampleRate: 16000, channels: 1)!
  private var queued = 0
  private var tapping = false
  private let convert = DispatchQueue(label: "mirrorline.audio")
  private var pending = Data()
  private let slots = DispatchSemaphore(value: 5)

  func start(_ send: @escaping (Data) -> Void) throws {
    let input = engine.inputNode
    try input.setVoiceProcessingEnabled(true)
    let hardware = input.outputFormat(forBus: 0)
    guard hardware.sampleRate > 0, hardware.channelCount > 0,
          let converter = AVAudioConverter(from: hardware, to: wire) else {
      throw NSError(domain: "MirrorLine.Audio", code: 1)
    }
    engine.attach(player)
    engine.connect(player, to: engine.mainMixerNode, format: playback)
    input.installTap(onBus: 0, bufferSize: 960, format: hardware) { [weak self] buffer, _ in
      guard let self = self, self.slots.wait(timeout: .now()) == .success else { return }
      self.convert.async { [weak self] in
        guard let self = self else { return }
        defer { self.slots.signal() }
        let count = AVAudioFrameCount(Double(buffer.frameLength) * 16000 / hardware.sampleRate) + 64
        guard let pcm = AVAudioPCMBuffer(pcmFormat: self.wire, frameCapacity: count) else { return }
        var consumed = false
        var error: NSError?
        let status = converter.convert(to: pcm, error: &error) { _, flag in
          if consumed { flag.pointee = .noDataNow; return nil }
          consumed = true
          flag.pointee = .haveData
          return buffer
        }
        guard status != .error, let samples = pcm.int16ChannelData?[0] else { return }
        self.pending.append(Data(bytes: samples, count: Int(pcm.frameLength) * 2))
        while self.pending.count >= 640 {
          let frame = Data(self.pending.prefix(640))
          self.pending.removeFirst(640)
          DispatchQueue.main.async { send(frame) }
        }
      }
    }
    tapping = true
    engine.prepare()
    try engine.start()
    player.play()
  }

  func play(_ data: Data) {
    guard data.count == 640, queued < 8, engine.isRunning,
          let buffer = AVAudioPCMBuffer(pcmFormat: playback, frameCapacity: 320),
          let dest = buffer.floatChannelData?[0] else { return }
    buffer.frameLength = 320
    data.withUnsafeBytes { (bytes: UnsafeRawBufferPointer) in
      for i in 0..<320 {
        let raw = UInt16(bytes[2*i]) | UInt16(bytes[2*i+1]) << 8
        dest[i] = Float(Int16(bitPattern: raw)) / 32768
      }
    }
    queued += 1
    player.scheduleBuffer(buffer, completionCallbackType: .dataPlayedBack) { [weak self] _ in
      DispatchQueue.main.async { self?.queued -= 1 }
    }
  }

  func stop() {
    if tapping { engine.inputNode.removeTap(onBus: 0); tapping = false }
    if player.engine != nil { player.stop() }
    engine.stop()
  }
}

final class PhoneBridge: NSObject, CXProviderDelegate {
  private let channel: FlutterMethodChannel
  private let provider: CXProvider
  private let controller = CXCallController()
  private let discovery = Discovery()
  private let wake: WakeCentral
  private var uuid: UUID?
  private var identifier: String?
  private var voice: VoiceIO?
  private var answered = false
  private var muted = false

  init(messenger: FlutterBinaryMessenger) {
    channel = FlutterMethodChannel(name: "mirrorline/iphone", binaryMessenger: messenger)
    wake = WakeCentral(channel)
    let config = CXProviderConfiguration()
    config.supportedHandleTypes = [.generic]
    config.maximumCallGroups = 1
    config.maximumCallsPerCallGroup = 1
    config.includesCallsInRecents = false
    provider = CXProvider(configuration: config)
    super.init()
    provider.setDelegate(self, queue: .main)
    channel.setMethodCallHandler { [weak self] call, result in self?.handle(call, result) }
  }

  private func handle(_ call: FlutterMethodCall, _ result: @escaping FlutterResult) {
    let session = AVAudioSession.sharedInstance()
    switch call.method {
    case "wakeEnabled": result(wake.enabled)
    case "wakeConfigure":
      wake.configure(call.arguments as? [String: Any] ?? [:])
      result(wake.enabled)
    case "wakeNotice":
      wake.notice(call.arguments as? String ?? "")
      result(nil)
    case "discover": discovery.search(result)
    case "permission":
      session.requestRecordPermission { granted in DispatchQueue.main.async { result(granted) } }
    case "ring":
      guard let args = call.arguments as? [String: String], let id = args["id"],
            let uid = UUID(uuidString: id), uuid == nil else { result(false); return }
      uuid = uid
      identifier = id
      let update = CXCallUpdate()
      let name = args["name"] ?? "MirrorLine Plus"
      update.remoteHandle = CXHandle(type: .generic, value: name)
      update.localizedCallerName = name
      update.supportsHolding = false
      update.supportsGrouping = false
      update.supportsUngrouping = false
      update.supportsDTMF = false
      provider.reportNewIncomingCall(with: uid, update: update) { [weak self] error in
        DispatchQueue.main.async {
          if error != nil && self?.uuid == uid { self?.clear() }
          result(error == nil)
        }
      }
    case "answer", "mute":
      guard let uid = uuid else {
        result(FlutterError(code: "no_call", message: nil, details: nil)); return
      }
      let action: CXCallAction
      if call.method == "answer" { action = CXAnswerCallAction(call: uid) }
      else { action = CXSetMutedCallAction(call: uid, muted: call.arguments as? Bool ?? true) }
      controller.request(CXTransaction(action: action)) { error in
        DispatchQueue.main.async {
          if error == nil { result(true) }
          else { result(FlutterError(code: "call", message: nil, details: nil)) }
        }
      }
    case "play":
      if let bytes = call.arguments as? FlutterStandardTypedData { voice?.play(bytes.data) }
      result(nil)
    case "speaker":
      let speaker = (call.arguments as? Bool) == true
      do { try session.overrideOutputAudioPort(speaker ? .speaker : .none); result(speaker) }
      catch { result(false) }
    case "finish":
      if let uid = uuid { provider.reportCall(with: uid, endedAt: nil, reason: .remoteEnded) }
      clear()
      result(nil)
    default: result(FlutterMethodNotImplemented)
    }
  }

  private func clear() {
    voice?.stop()
    voice = nil
    identifier = nil
    uuid = nil
    answered = false
    muted = false
  }

  func providerDidReset(_ provider: CXProvider) {
    if let id = identifier { channel.invokeMethod("interrupted", arguments: id) }
    clear()
  }

  func provider(_ provider: CXProvider, perform action: CXAnswerCallAction) {
    let session = AVAudioSession.sharedInstance()
    guard uuid == action.callUUID, session.recordPermission == .granted else {
      action.fail()
      if let id = identifier { channel.invokeMethod("interrupted", arguments: id) }
      clear()
      return
    }
    do {
      try session.setCategory(.playAndRecord, mode: .voiceChat, options: [.allowBluetooth])
      try session.setPreferredIOBufferDuration(0.02)
      answered = true
      action.fulfill()
    } catch { action.fail(); providerDidReset(provider) }
  }

  func provider(_ provider: CXProvider, didActivate audioSession: AVAudioSession) {
    guard answered, let id = identifier, voice == nil else { return }
    let io = VoiceIO()
    voice = io
    do {
      try io.start { [weak self, weak io] data in
        guard let self = self, let io = io, self.voice === io else { return }
        self.channel.invokeMethod("mic", arguments: FlutterStandardTypedData(
          bytes: self.muted ? Data(count: 640) : data))
      }
      channel.invokeMethod("answer", arguments: id)
    } catch {
      if let uid = uuid { provider.reportCall(with: uid, endedAt: nil, reason: .failed) }
      providerDidReset(provider)
    }
  }

  func provider(_ provider: CXProvider, didDeactivate audioSession: AVAudioSession) {
    if voice != nil { providerDidReset(provider) }
  }

  func provider(_ provider: CXProvider, perform action: CXSetMutedCallAction) {
    guard uuid == action.callUUID else { action.fail(); return }
    muted = action.isMuted
    channel.invokeMethod("mute", arguments: muted)
    action.fulfill()
  }

  func provider(_ provider: CXProvider, perform action: CXEndCallAction) {
    guard uuid == action.callUUID, let id = identifier else { action.fail(); return }
    clear()
    channel.invokeMethod("end", arguments: id)
    action.fulfill()
  }
}
