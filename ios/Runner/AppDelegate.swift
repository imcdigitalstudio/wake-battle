import Flutter
import UIKit
import UserNotifications
import alarm
#if canImport(AlarmKit)
import AlarmKit
import AppIntents
import SwiftUI
#endif

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    UNUserNotificationCenter.current().delegate = self as UNUserNotificationCenterDelegate
    SwiftAlarmPlugin.registerBackgroundTasks()
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    if let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "WBSystemAlarm") {
      WBSystemAlarm.shared.attach(messenger: registrar.messenger())
    }
  }

  // A backup alarm notification came while the app is open: ring in the app.
  override func userNotificationCenter(
    _ center: UNUserNotificationCenter,
    willPresent notification: UNNotification,
    withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void
  ) {
    if let id = WBSystemAlarm.alarmId(from: notification.request.identifier) {
      WBSystemAlarm.shared.fired(id)
      completionHandler([])
      return
    }
    super.userNotificationCenter(center, willPresent: notification, withCompletionHandler: completionHandler)
  }

  // The person tapped a backup alarm notification: open the ring screen.
  override func userNotificationCenter(
    _ center: UNUserNotificationCenter,
    didReceive response: UNNotificationResponse,
    withCompletionHandler completionHandler: @escaping () -> Void
  ) {
    if let id = WBSystemAlarm.alarmId(from: response.notification.request.identifier) {
      WBSystemAlarm.shared.fired(id)
      completionHandler()
      return
    }
    super.userNotificationCenter(center, didReceive: response, withCompletionHandler: completionHandler)
  }
}

/// Rings the alarm even when the app is closed.
/// iOS 26 and newer: Apple's own alarm system (AlarmKit), like the Clock app.
/// Older iPhones, or if the person said no to alarms: notifications with sound.
/// Stopping is only done in the app (the move, or the 10 second hold).
final class WBSystemAlarm {
  static let shared = WBSystemAlarm()

  private var channel: FlutterMethodChannel?
  private let defaults = UserDefaults.standard
  private let pendingKey = "wb.pendingFired"
  private let infoKey = "wb.alarmInfo"
  private let againKey = "wb.againIds"
  private let againCountKey = "wb.againCount"
  /// Rings again this long after the alarm fired, unless the move is done.
  private let againDelay: TimeInterval = 120
  private let maxAgain = 20

  static func alarmId(from identifier: String) -> Int? {
    let parts = identifier.split(separator: "-")
    guard parts.count >= 3, parts[0] == "wb" else { return nil }
    return Int(parts[1])
  }

  func attach(messenger: FlutterBinaryMessenger) {
    let ch = FlutterMethodChannel(name: "wakebattle/system_alarm", binaryMessenger: messenger)
    channel = ch
    ch.setMethodCallHandler { [weak self] call, flutterResult in
      // Flutter must get every answer on the main thread, or the app crashes.
      let result: FlutterResult = { value in
        if Thread.isMainThread { flutterResult(value) } else {
          DispatchQueue.main.async { flutterResult(value) }
        }
      }
      guard let self = self else { return result(nil) }
      let args = call.arguments as? [String: Any] ?? [:]
      switch call.method {
      case "requestAccess":
        self.requestAccess { result($0) }
      case "schedule":
        guard let id = args["id"] as? Int, let ms = args["at"] as? Int else {
          return result(FlutterError(code: "args", message: "id and at are needed", details: nil))
        }
        let title = args["title"] as? String ?? "Wake up!"
        let body = args["body"] as? String ?? "Open Wake Battle to stop the alarm"
        self.saveInfo(id: id, title: title, body: body)
        self.scheduleMain(id: id, at: Date(timeIntervalSince1970: Double(ms) / 1000)) { result($0) }
      case "pushBack":
        guard let id = args["id"] as? Int else { return result(nil) }
        self.scheduleAgain(id: id, after: self.againDelay, countIt: false) { _ in result(nil) }
      case "done":
        guard let id = args["id"] as? Int else { return result(nil) }
        self.cancelAll(id: id) { result(nil) }
      case "takePending":
        let p = self.defaults.object(forKey: self.pendingKey) as? Int
        self.defaults.removeObject(forKey: self.pendingKey)
        result(p)
      default:
        result(FlutterMethodNotImplemented)
      }
    }
  }

  /// The alarm went off and the person opened the app (or the app was open).
  func fired(_ id: Int) {
    defaults.set(id, forKey: pendingKey)
    stopAlerting(id: id)
    cancelBackup(id: id)
    // If the person leaves the app without the move, it rings again.
    scheduleAgain(id: id, after: againDelay, countIt: false) { _ in }
    DispatchQueue.main.async {
      self.channel?.invokeMethod("onFired", arguments: id)
    }
  }

  /// The person tapped Stop on the system alarm without doing the move.
  func stopTapped(_ id: Int) {
    if id == awakeCheckId {
      // "I'm awake" on the awake check: that is the answer, no more rings.
      cancelAll(id: id) {}
      return
    }
    cancelBackup(id: id)
    scheduleAgain(id: id, after: 60, countIt: true) { _ in }
  }

  // MARK: - Saved info

  private func saveInfo(id: Int, title: String, body: String) {
    var all = defaults.dictionary(forKey: infoKey) as? [String: [String]] ?? [:]
    all[String(id)] = [title, body]
    defaults.set(all, forKey: infoKey)
  }

  private func info(id: Int) -> (String, String) {
    let all = defaults.dictionary(forKey: infoKey) as? [String: [String]] ?? [:]
    let v = all[String(id)] ?? []
    return (v.first ?? "Wake up!", v.count > 1 ? v[1] : "Open Wake Battle to stop the alarm")
  }

  private func againIds(_ id: Int) -> [String] {
    let all = defaults.dictionary(forKey: againKey) as? [String: [String]] ?? [:]
    return all[String(id)] ?? []
  }

  private func setAgainIds(_ id: Int, _ ids: [String]) {
    var all = defaults.dictionary(forKey: againKey) as? [String: [String]] ?? [:]
    all[String(id)] = ids
    defaults.set(all, forKey: againKey)
  }

  /// One fixed system alarm id for each Wake Battle alarm.
  private func mainUUID(_ id: Int) -> UUID {
    UUID(uuidString: String(format: "7AB1E000-0000-4000-8000-%012d", id)) ?? UUID()
  }

  /// A second alarm 3 minutes after the main one. It rings if the person
  /// taps "Do the move" but never opens the app. Stopped by the move.
  private func backupUUID(_ id: Int) -> UUID {
    UUID(uuidString: String(format: "7AB1E000-0000-4000-8001-%012d", id)) ?? UUID()
  }

  private let awakeCheckId = 2

  // MARK: - Scheduling

  private var useAlarmKit: Bool {
    #if canImport(AlarmKit)
    if #available(iOS 26.0, *) {
      return AlarmManager.shared.authorizationState == .authorized
    }
    #endif
    return false
  }

  private func requestAccess(_ done: @escaping (String) -> Void) {
    #if canImport(AlarmKit)
    if #available(iOS 26.0, *) {
      Task {
        let state: AlarmManager.AuthorizationState
        if AlarmManager.shared.authorizationState == .notDetermined {
          state = (try? await AlarmManager.shared.requestAuthorization()) ?? .denied
        } else {
          state = AlarmManager.shared.authorizationState
        }
        DispatchQueue.main.async { done(state == .authorized ? "alarmkit" : "notifications") }
      }
      return
    }
    #endif
    done("notifications")
  }

  private func scheduleMain(id: Int, at date: Date, _ done: @escaping (String) -> Void) {
    // If this alarm is ringing right now (the app was opened from its icon),
    // show the ring screen instead of silencing it.
    if isAlerting(id: id) { fired(id) }
    cancelNotifications(prefix: "wb-\(id)-main-")
    #if canImport(AlarmKit)
    if #available(iOS 26.0, *) {
      try? AlarmManager.shared.cancel(id: mainUUID(id))
    }
    #endif
    cancelBackup(id: id)
    defaults.removeObject(forKey: againCountKey + String(id))
    let (title, body) = info(id: id)
    if useAlarmKit {
      #if canImport(AlarmKit)
      if #available(iOS 26.0, *) {
        let uuid = mainUUID(id)
        Task {
          do {
            try await WBAlarmKit.schedule(uuid: uuid, wbId: id, at: date, title: title)
            if id != self.awakeCheckId {
              try? await WBAlarmKit.schedule(
                uuid: self.backupUUID(id), wbId: id, at: date.addingTimeInterval(180), title: title)
            }
            DispatchQueue.main.async { done("alarmkit") }
          } catch {
            self.notify(prefix: "wb-\(id)-main-", at: date, title: title, body: body, count: 15)
            DispatchQueue.main.async { done("notifications") }
          }
        }
        return
      }
      #endif
    }
    notify(prefix: "wb-\(id)-main-", at: date, title: title, body: body, count: 15)
    done("notifications")
  }

  private func scheduleAgain(id: Int, after seconds: TimeInterval, countIt: Bool, _ done: @escaping (Bool) -> Void) {
    let countKey = againCountKey + String(id)
    if countIt {
      let n = defaults.integer(forKey: countKey) + 1
      defaults.set(n, forKey: countKey)
      if n > maxAgain { return done(false) }
    }
    cancelAgain(id: id)
    let (title, body) = info(id: id)
    let date = Date().addingTimeInterval(seconds)
    if useAlarmKit {
      #if canImport(AlarmKit)
      if #available(iOS 26.0, *) {
        let uuid = UUID()
        setAgainIds(id, [uuid.uuidString])
        Task {
          do {
            try await WBAlarmKit.schedule(uuid: uuid, wbId: id, at: date, title: title)
            done(true)
          } catch {
            self.notify(prefix: "wb-\(id)-again-", at: date, title: title, body: body, count: 10)
            done(true)
          }
        }
        return
      }
      #endif
    }
    notify(prefix: "wb-\(id)-again-", at: date, title: title, body: body, count: 10)
    done(true)
  }

  private func isAlerting(id: Int) -> Bool {
    #if canImport(AlarmKit)
    if #available(iOS 26.0, *) {
      let mine = Set([mainUUID(id), backupUUID(id)] + againIds(id).compactMap { UUID(uuidString: $0) })
      if let list = try? AlarmManager.shared.alarms {
        return list.contains { mine.contains($0.id) && $0.state == .alerting }
      }
    }
    #endif
    return false
  }

  private func stopAlerting(id: Int) {
    #if canImport(AlarmKit)
    if #available(iOS 26.0, *) {
      try? AlarmManager.shared.stop(id: mainUUID(id))
      try? AlarmManager.shared.stop(id: backupUUID(id))
      for s in againIds(id) {
        if let u = UUID(uuidString: s) { try? AlarmManager.shared.stop(id: u) }
      }
    }
    #endif
  }

  private func cancelBackup(id: Int) {
    #if canImport(AlarmKit)
    if #available(iOS 26.0, *) {
      try? AlarmManager.shared.cancel(id: backupUUID(id))
    }
    #endif
  }

  private func cancelAgain(id: Int) {
    cancelNotifications(prefix: "wb-\(id)-again-")
    #if canImport(AlarmKit)
    if #available(iOS 26.0, *) {
      for s in againIds(id) {
        if let u = UUID(uuidString: s) { try? AlarmManager.shared.cancel(id: u) }
      }
    }
    #endif
    setAgainIds(id, [])
  }

  private func cancelAll(id: Int, _ done: @escaping () -> Void) {
    cancelAgain(id: id)
    cancelBackup(id: id)
    cancelNotifications(prefix: "wb-\(id)-main-")
    #if canImport(AlarmKit)
    if #available(iOS 26.0, *) {
      try? AlarmManager.shared.cancel(id: mainUUID(id))
    }
    #endif
    defaults.removeObject(forKey: againCountKey + String(id))
    defaults.removeObject(forKey: pendingKey)
    done()
  }

  // MARK: - Backup notifications

  private func cancelNotifications(prefix: String) {
    let center = UNUserNotificationCenter.current()
    let count = prefix.contains("-main-") ? 15 : 10
    let ids = (0..<count).map { "\(prefix)\($0)" }
    center.removePendingNotificationRequests(withIdentifiers: ids)
    center.removeDeliveredNotifications(withIdentifiers: ids)
  }

  /// Several notifications 30 seconds apart, each with a 28 second alarm sound.
  private func notify(prefix: String, at date: Date, title: String, body: String, count: Int) {
    let sound = WBSound.name()
    let center = UNUserNotificationCenter.current()
    for n in 0..<count {
      let content = UNMutableNotificationContent()
      content.title = title
      content.body = body
      content.sound = sound.map { UNNotificationSound(named: UNNotificationSoundName($0)) } ?? .default
      if #available(iOS 15.0, *) {
        content.interruptionLevel = .timeSensitive
      }
      let when = date.addingTimeInterval(Double(n) * 30)
      if when < Date() { continue }
      let parts = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute, .second], from: when)
      let trigger = UNCalendarNotificationTrigger(dateMatching: parts, repeats: false)
      center.add(UNNotificationRequest(identifier: "\(prefix)\(n)", content: content, trigger: trigger))
    }
  }
}

/// Makes a 28 second beeping alarm sound once, in Library/Sounds,
/// where notifications can play it.
enum WBSound {
  static let file = "wb_alarm.wav"

  static func name() -> String? {
    let fm = FileManager.default
    guard let lib = fm.urls(for: .libraryDirectory, in: .userDomainMask).first else { return nil }
    let dir = lib.appendingPathComponent("Sounds", isDirectory: true)
    let url = dir.appendingPathComponent(file)
    if fm.fileExists(atPath: url.path) { return file }
    do {
      try fm.createDirectory(at: dir, withIntermediateDirectories: true)
      try wav().write(to: url)
      return file
    } catch {
      return nil
    }
  }

  private static func wav() -> Data {
    let rate = 22050
    let seconds = 28
    let total = rate * seconds
    var samples = [Int16](repeating: 0, count: total)
    // Beep beep, beep beep, pause. Repeats every second.
    for i in 0..<total {
      let t = Double(i % rate) / Double(rate)
      let on = (t < 0.18) || (t >= 0.28 && t < 0.46)
      if on {
        let v = sin(2.0 * Double.pi * 1000.0 * Double(i) / Double(rate))
        samples[i] = Int16(v * 26000)
      }
    }
    var d = Data()
    func u32(_ v: UInt32) { var x = v.littleEndian; d.append(Data(bytes: &x, count: 4)) }
    func u16(_ v: UInt16) { var x = v.littleEndian; d.append(Data(bytes: &x, count: 2)) }
    let dataSize = UInt32(total * 2)
    d.append("RIFF".data(using: .ascii)!)
    u32(36 + dataSize)
    d.append("WAVE".data(using: .ascii)!)
    d.append("fmt ".data(using: .ascii)!)
    u32(16); u16(1); u16(1); u32(UInt32(rate)); u32(UInt32(rate * 2)); u16(2); u16(16)
    d.append("data".data(using: .ascii)!)
    u32(dataSize)
    samples.withUnsafeBufferPointer { d.append(Data(buffer: $0)) }
    return d
  }
}

#if canImport(AlarmKit)
@available(iOS 26.0, *)
struct WBAlarmData: AlarmMetadata {
  var wbId: Int = 1
}

@available(iOS 26.0, *)
enum WBAlarmKit {
  static func schedule(uuid: UUID, wbId: Int, at date: Date, title: String) async throws {
    let alert: AlarmPresentation.Alert
    if wbId == 2 {
      // The "Are you awake?" check: one tap answers it.
      alert = AlarmPresentation.Alert(
        title: LocalizedStringResource(stringLiteral: title),
        stopButton: AlarmButton(text: "I'm awake", textColor: .white, systemImageName: "checkmark"),
        secondaryButton: nil,
        secondaryButtonBehavior: nil
      )
    } else {
      // Snooze rings again in 1 minute. Only the move in the app stops it.
      alert = AlarmPresentation.Alert(
        title: LocalizedStringResource(stringLiteral: title),
        stopButton: AlarmButton(text: "Snooze", textColor: .white, systemImageName: "zzz"),
        secondaryButton: AlarmButton(text: "Do the move", textColor: .white, systemImageName: "figure.run"),
        secondaryButtonBehavior: .custom
      )
    }
    let attributes = AlarmAttributes<WBAlarmData>(
      presentation: AlarmPresentation(alert: alert),
      metadata: WBAlarmData(wbId: wbId),
      tintColor: Color(red: 1.0, green: 0.42, blue: 0.17)
    )
    let config = AlarmManager.AlarmConfiguration<WBAlarmData>(
      countdownDuration: nil,
      schedule: .fixed(date),
      attributes: attributes,
      stopIntent: WBStopAlarmIntent(wbId: wbId),
      secondaryIntent: WBOpenAlarmIntent(wbId: wbId)
    )
    _ = try await AlarmManager.shared.schedule(id: uuid, configuration: config)
  }
}

/// Snooze on the system alarm: rings again in 1 minute, because the alarm
/// is stopped only by the move in the app. On the awake check it is "I'm awake".
@available(iOS 26.0, *)
struct WBStopAlarmIntent: LiveActivityIntent {
  static let title: LocalizedStringResource = "Stop for now"
  static let isDiscoverable = false

  @Parameter(title: "Alarm")
  var wbId: Int

  init() { self.wbId = 1 }
  init(wbId: Int) { self.wbId = wbId }

  func perform() async throws -> some IntentResult {
    WBSystemAlarm.shared.stopTapped(wbId)
    return .result()
  }
}

/// "Do the move" on the system alarm: opens Wake Battle on the ring screen.
@available(iOS 26.0, *)
struct WBOpenAlarmIntent: LiveActivityIntent {
  static let title: LocalizedStringResource = "Do the move"
  static let openAppWhenRun = true
  static let isDiscoverable = false

  @Parameter(title: "Alarm")
  var wbId: Int

  init() { self.wbId = 1 }
  init(wbId: Int) { self.wbId = wbId }

  func perform() async throws -> some IntentResult {
    WBSystemAlarm.shared.fired(wbId)
    return .result()
  }
}
#endif
