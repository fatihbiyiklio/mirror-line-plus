import CoreBluetooth
import CryptoKit
import Flutter
import UIKit
import UserNotifications

/// Receives opaque hints. Only the authenticated Wi-Fi endpoint can confirm an event.
final class WakeCentral: NSObject, CBCentralManagerDelegate, CBPeripheralDelegate {
  private let service = CBUUID(string: "34f4a091-2e43-4001-b941-38b06dc3b3e2")
  private let signal = CBUUID(string: "34f4a092-2e43-4001-b941-38b06dc3b3e2")
  private let channel: FlutterMethodChannel
  private let defaults = UserDefaults.standard
  private let optIn = "ml.ble.enabled"
  private let deviceID = "ml.ble.device"
  private var manager: CBCentralManager?
  private var peer: CBPeripheral?
  private var key: SymmetricKey?
  private var subscribed = false
  private var deadline: DispatchWorkItem?
  private var ignored = [UUID: Date]()
  private var buffered = [Data]()
  var enabled: Bool { defaults.bool(forKey: optIn) }

  init(_ channel: FlutterMethodChannel) {
    self.channel = channel
    super.init()
    if enabled { start() }
  }

  private func start() {
    if manager == nil {
      manager = CBCentralManager(delegate: self, queue: .main, options: [
        CBCentralManagerOptionRestoreIdentifierKey: "mirrorline.ios.central.v1",
        CBCentralManagerOptionShowPowerAlertKey: false
      ])
    }
  }

  func configure(_ args: [String: Any]) {
    guard args["enabled"] as? Bool == true,
          let bytes = (args["key"] as? FlutterStandardTypedData)?.data,
          bytes.count == 32 else {
      defaults.set(false, forKey: optIn)
      defaults.removeObject(forKey: deviceID)
      key = nil
      buffered.removeAll()
      ignored.removeAll()
      if manager?.state == .poweredOn { manager?.stopScan() }
      detach()
      return
    }
    key = SymmetricKey(data: bytes)
    defaults.set(true, forKey: optIn)
    if args["ask"] as? Bool == true {
      UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound]) {
        [weak self] granted, _ in
        if !granted {
          DispatchQueue.main.async { self?.channel.invokeMethod("noticeDenied", arguments: nil) }
        }
      }
    }
    start()
    resume()
    for value in buffered { receive(value) }
    buffered.removeAll()
  }

  func notice(_ kind: String) {
    guard enabled, UIApplication.shared.applicationState != .active else { return }
    let labels = ["sms": "Yeni SMS", "note": "Yeni bildirim",
                  "test": "Bluetooth uyandırma ve Wi-Fi bağlantısı çalışıyor."]
    guard let body = labels[kind] else { return }
    let content = UNMutableNotificationContent()
    content.title = "MirrorLine Plus"
    content.body = body
    content.sound = .default
    UNUserNotificationCenter.current().add(
      UNNotificationRequest(identifier: "ml.wake." + kind, content: content, trigger: nil))
  }

  private func status(_ text: String) {
    guard enabled, key != nil else { return }
    channel.invokeMethod("wakeState", arguments: text)
  }

  func centralManager(_ central: CBCentralManager, willRestoreState dict: [String: Any]) {
    guard enabled else { return }
    peer = (dict[CBCentralManagerRestoredStatePeripheralsKey] as? [CBPeripheral])?.first
    peer?.delegate = self
    let restored = peer?.services?.first(where: { $0.uuid == service })
    subscribed = restored?.characteristics?.contains(where: {
      $0.uuid == signal && $0.isNotifying
    }) == true
  }

  func centralManagerDidUpdateState(_ central: CBCentralManager) {
    if central.state != .poweredOn { detach() }
    resume()
  }

  private func resume() {
    guard let central = manager, enabled, key != nil else { return }
    switch central.state {
    case .unauthorized: status("Ayarlar’dan Bluetooth izni ver.")
    case .unsupported: status("Bluetooth LE desteklenmiyor.")
    case .poweredOff: status("Bluetooth kapalı")
    case .poweredOn:
      if let p = peer {
        if p.state == .connected {
          if subscribed { status("Android bağlı") }
          else { discover(p) }
        } else if p.state == .connecting { timeout(p) }
        else { detach(); scan() }
      } else if let id = defaults.string(forKey: deviceID).flatMap(UUID.init(uuidString:)),
                let known = central.retrievePeripherals(withIdentifiers: [id]).first {
        connect(known)
      } else { scan() }
    default: status("Bluetooth bekleniyor…")
    }
  }

  private func scan() {
    guard enabled, key != nil, peer == nil, manager?.state == .poweredOn else { return }
    status("Android aranıyor…")
    manager?.scanForPeripherals(withServices: [service])
  }

  func centralManager(_ central: CBCentralManager, didDiscover p: CBPeripheral,
                      advertisementData: [String: Any], rssi RSSI: NSNumber) {
    guard peer == nil, enabled, key != nil else { return }
    ignored = ignored.filter { $0.value > Date() }
    if ignored[p.identifier] == nil { connect(p) }
  }

  private func connect(_ p: CBPeripheral) {
    manager?.stopScan()
    peer = p
    p.delegate = self
    status("Android’e bağlanıyor…")
    manager?.connect(p)
    timeout(p)
  }

  private func timeout(_ p: CBPeripheral) {
    deadline?.cancel()
    let task = DispatchWorkItem { [weak self, weak p] in
      guard let self = self, let p = p, self.peer === p, !self.subscribed else { return }
      self.failed(p)
    }
    deadline = task
    DispatchQueue.main.asyncAfter(deadline: .now() + 12, execute: task)
  }

  private func detach() {
    let p = peer
    peer = nil
    subscribed = false
    deadline?.cancel()
    p?.delegate = nil
    if let p = p, manager?.state == .poweredOn, p.state != .disconnected {
      manager?.cancelPeripheralConnection(p)
    }
  }

  private func failed(_ p: CBPeripheral) {
    guard peer === p else { return }
    detach()
    ignored[p.identifier] = Date().addingTimeInterval(5)
    scan()
    // CoreBluetooth coalesces duplicate discoveries in the background.
    DispatchQueue.main.asyncAfter(deadline: .now() + 6) { [weak self] in
      guard let self = self, self.peer == nil, self.manager?.state == .poweredOn else { return }
      self.manager?.stopScan()
      self.scan()
    }
  }

  func centralManager(_ central: CBCentralManager, didConnect p: CBPeripheral) {
    if peer === p && key != nil { discover(p) }
  }

  private func discover(_ p: CBPeripheral) {
    timeout(p)
    p.discoverServices([service])
  }

  func centralManager(_ central: CBCentralManager, didFailToConnect p: CBPeripheral,
                      error: Error?) { failed(p) }

  func centralManager(_ central: CBCentralManager, didDisconnectPeripheral p: CBPeripheral,
                      error: Error?) {
    guard peer === p else { return }
    let retry = subscribed
    detach()
    if retry && enabled && key != nil && central.state == .poweredOn { connect(p) }
    else { scan() }
  }

  func peripheral(_ p: CBPeripheral, didDiscoverServices error: Error?) {
    guard peer === p else { return }
    guard error == nil, let target = p.services?.first(where: { $0.uuid == service }) else {
      failed(p); return
    }
    p.discoverCharacteristics([signal], for: target)
  }

  func peripheral(_ p: CBPeripheral, didDiscoverCharacteristicsFor s: CBService, error: Error?) {
    guard peer === p, s.uuid == service else { return }
    guard error == nil, let c = s.characteristics?.first(where: { $0.uuid == signal }) else {
      failed(p); return
    }
    p.readValue(for: c)
  }

  private func tag(_ domain: String, _ nonce: Data, _ count: Int) -> Data {
    guard let key = key else { return Data() }
    let bytes = HMAC<SHA256>.authenticationCode(for: Data(domain.utf8) + nonce, using: key)
    return Data(bytes.prefix(count))
  }

  func peripheral(_ p: CBPeripheral, didUpdateValueFor c: CBCharacteristic, error: Error?) {
    guard peer === p, c.uuid == signal else { return }
    guard error == nil, let bytes = c.value, bytes.count == 20 else { failed(p); return }
    if subscribed || c.isNotifying {
      if key == nil {
        if buffered.count < 32 { buffered.append(bytes) }
      } else { receive(bytes) }
      return
    }
    let id = Data(bytes.prefix(8))
    guard key != nil, bytes.suffix(12) == tag("source", id, 12) else { failed(p); return }
    p.writeValue(tag("phone", id, 16), for: c, type: .withResponse)
  }

  private func receive(_ bytes: Data) {
    let id = Data(bytes.prefix(8))
    guard enabled, bytes.suffix(12) == tag("event", id, 12) else { return }
    channel.invokeMethod("wakeSignal", arguments: id.map { String(format: "%02X", $0) }.joined())
  }

  func peripheral(_ p: CBPeripheral, didWriteValueFor c: CBCharacteristic, error: Error?) {
    guard peer === p, c.uuid == signal else { return }
    if error == nil { p.setNotifyValue(true, for: c) } else { failed(p) }
  }

  func peripheral(_ p: CBPeripheral, didUpdateNotificationStateFor c: CBCharacteristic,
                  error: Error?) {
    guard peer === p, c.uuid == signal else { return }
    guard error == nil, c.isNotifying else { failed(p); return }
    deadline?.cancel()
    subscribed = true
    defaults.set(p.identifier.uuidString, forKey: deviceID)
    status("Android bağlı")
  }
}
