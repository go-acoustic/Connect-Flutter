//
// Copyright (C) 2026 Acoustic, L.P. All rights reserved.
//
// NOTICE: This file contains material that is confidential and proprietary to
// Acoustic, L.P. and/or other developers. No license is granted under any intellectual or
// industrial property rights of Acoustic, L.P. except as may be provided in an agreement with
// Acoustic, L.P. Any unauthorized copying or distribution of content from this file is
// prohibited.
//

import Connect
import EOCore
import Flutter
import Tealeaf
import UIKit

/// An NSException the Obj-C plugin raised. `handle` answers it as a FlutterError with the
/// exception's name as code, its reason as message and the call stack as details.
struct PluginException: Error, CustomStringConvertible {
  let name: String
  let reason: String?
  var callStack = Thread.callStackSymbols

  var description: String {
    "\(name): \(reason ?? "")"
  }

  /// What Obj-C raised when it sent a message to an object of a class that does not answer it.
  static func unrecognizedSelector(_ selector: String, _ value: Any) -> PluginException {
    PluginException(
      name: NSExceptionName.invalidArgumentException.rawValue,
      reason: "-[\(type(of: value)) \(selector)]: unrecognized selector sent to instance")
  }
}

extension PluginException {
  init(_ exception: NSException) {
    self.init(name: exception.name.rawValue, reason: exception.reason, callStack: exception.callStackSymbols)
  }
}

/// Runs the body inside an Obj-C @try; an NSException it raises is thrown as a PluginException.
func catchingObjCException(_ body: () throws -> Void) throws {
  var swiftError: Error?
  if let exception = ConnectFlutterExceptionCatcher.catchException({
    do {
      try body()
    } catch {
      swiftError = error
    }
  }) {
    throw PluginException(exception)
  }
  if let swiftError {
    throw swiftError
  }
}

func describe(_ value: Any?) -> String {
  guard let value else {
    return "(null)"
  }
  if let object = value as? NSObject {
    return object.description
  }
  return String(describing: value)
}

// The Obj-C code read numbers by messaging the argument: nil answers 0, NSNumber and NSString
// convert, and any other class raises.

func objcFloat(_ value: Any?) throws -> Float {
  guard let value else {
    return 0
  }
  if let number = value as? NSNumber {
    return number.floatValue
  }
  if let string = value as? NSString {
    return string.floatValue
  }
  throw PluginException.unrecognizedSelector("floatValue", value)
}

func objcInt(_ value: Any?) throws -> Int32 {
  guard let value else {
    return 0
  }
  if let number = value as? NSNumber {
    return number.int32Value
  }
  if let string = value as? NSString {
    return string.intValue
  }
  throw PluginException.unrecognizedSelector("intValue", value)
}

func objcInteger(_ value: Any?) throws -> Int {
  guard let value else {
    return 0
  }
  if let number = value as? NSNumber {
    return number.intValue
  }
  if let string = value as? NSString {
    return string.integerValue
  }
  throw PluginException.unrecognizedSelector("integerValue", value)
}

func objcBool(_ value: Any?) throws -> Bool {
  guard let value else {
    return false
  }
  if let number = value as? NSNumber {
    return number.boolValue
  }
  if let string = value as? NSString {
    return string.boolValue
  }
  throw PluginException.unrecognizedSelector("boolValue", value)
}

/// Integrates Connect analytics and monitoring capabilities into Flutter apps.
@objc(ConnectFlutterPlugin)
public class ConnectFlutterPlugin: NSObject, FlutterPlugin {
  @objc public var fromWeb = false
  @objc public var screenLoadTime: Int32 = 0

  private var screenWidth = -1
  private var screenHeight = -1
  private let scale = UIScreen.main.scale
  private var mimeType = "png"
  private var screenOffset: Int32 = 0
  private var basicConfig: NSMutableDictionary?
  private var layoutConfig: NSDictionary?
  private var imageAttributes: NSDictionary = [:]
  private var firstMotionEvent: PointerEvent?
  private var lastMotionUpEvent: PointerEvent?
  private var lastScreen: String? = ""
  private var lastDown = 0
  private var screenOnDisplay: String?
  private var screenOnDisplaySession: String?

  public static func register(with registrar: FlutterPluginRegistrar) {
    let channel = FlutterMethodChannel(name: "connect_flutter_plugin", binaryMessenger: registrar.messenger())
    registrar.addMethodCallDelegate(ConnectFlutterPlugin(), channel: channel)
  }

  public override init() {
    super.init()
    resetScreenLoadTime()

    setenv("EODebug", "1", 1)
    setenv("TLF_DEBUG", "1", 1)

    // The SDK defaults overwrite every setting made before them, so only the shim sets the
    // kill-switch keys before enable; the settings below follow it, as in the React Native wrapper.
    let connectData = readConnectConfig()
    MainActor.assumeIsolated {
      ConnectFlutterSDK.enable(appKey: connectData?["AppKey"], postURL: connectData?["PostMessageUrl"], config: connectData)
    }

    let ignoredKeys = ["KillSwitchUrl", "DynamicConfigurationEnabled", "DoPostOnIntervals", "PostMessageTimeIntervals"]
      .filter { connectData?[$0] != nil }
    if !ignoredKeys.isEmpty {
      NSLog("Warning: ConnectConfig.json keys ignored on iOS: %@", ignoredKeys.joined(separator: ", "))
    }

    // Disable native SDK auto instrumentation to avoid duplicatation and meta data.
    let coreItems: [(String, String)] = [
      (kConfigurableItemAddGestureRecognizerUIButton, "false"),
      (kConfigurableItemAddGestureRecognizerUIDatePicker, "false"),
      (kConfigurableItemAddGestureRecognizerUIPageControl, "false"),
      (kConfigurableItemAddGestureRecognizerUIPickerView, "false"),
      (kConfigurableItemAddGestureRecognizerUIScrollView, "false"),
      (kConfigurableItemAddGestureRecognizerUISegmentedControl, "false"),
      (kConfigurableItemAddGestureRecognizerUISwitch, "false"),
      (kConfigurableItemAddGestureRecognizerUITextView, "false"),
      (kConfigurableItemDisableAlertAutoCapture, "true"),
      (kConfigurableItemSetGestureDetector, "false"),
      (kConfigurableItemLogViewLayoutOnScreenTransition, "false"),
      ("textBox:textChange", "false"),
      ("gestures", "0"),
      ("autolog:FlutterView:click", "0"),
      ("autolog:canvas:click", "0"),
      ("canvas:click", "0"),
    ]
    for (key, value) in coreItems {
      setConfigItem(key, value, kTLFCoreModule)
    }

    loadConnectConfig(connectData)

    NSLog("Connect Enabled: %@", ConnectApplicationHelper.sharedInstance().isTLFEnabled() ? "Yes" : "No")
    NSLog("Device Pixel Density (scale): %f", scale)

    basicConfig = connectResourcePath("ConnectBasicConfig", "plist").flatMap { NSMutableDictionary(contentsOfFile: $0) }
    layoutConfig = getLayoutConfig()

    let imageFormat = basicConfig?["ScreenshotFormat"] as? String ?? ""
    let isJpgFormat = imageFormat.caseInsensitiveCompare("JPG") == .orderedSame
      || imageFormat.caseInsensitiveCompare("JPEG") == .orderedSame
    mimeType = isJpgFormat ? "jpg" : "png"

    imageAttributes = [
      "format": imageFormat,
      "isJpg": isJpgFormat,
      "scale": scale,
      "@mimeType": isJpgFormat ? "jpg" : "png",
      "%screenSize": (try? objcFloat(basicConfig?["PercentOfScreenshotsSize"])) ?? 0,
      "%compress": Double((try? objcFloat(basicConfig?["PercentToCompressImage"])) ?? 0) / 100.0,
    ]
  }

  /// Reads the "Connect" object of the AcousticConnectConfig.json the build wrote into the
  /// plugin's resource bundle.
  private func readConnectConfig() -> [String: Any]? {
    let bundleURL = Bundle(for: ConnectFlutterPlugin.self).resourceURL?.appendingPathComponent("AcousticConnectConfig.bundle")
    guard let path = bundleURL.flatMap({ Bundle(url: $0) })?.path(forResource: "AcousticConnectConfig", ofType: "json"),
          let data = FileManager.default.contents(atPath: path),
          let json = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any] else {
      return nil
    }
    return json["Connect"] as? [String: Any]
  }

  private func loadConnectConfig(_ connectData: [String: Any]?) {
    let eocoreKeys = ["CachingLevel", "DoPostAppComesFromBackground", "DoPostAppGoesToBackground", "DoPostAppGoesToClose", "DoPostAppIsLaunched", "DoPostOnIntervals", "DynamicConfigurationEnabled", "HasToPersistLocalCache", "LoggingLevel", "ManualPostEnabled", "PostMessageLevelCellular", "PostMessageLevelWiFi", "PostMessageTimeIntervals", "CachedFileMaxBytesSize", "CompressPostMessage", "DefaultOrientation", "LibraryVersion", "MaxNumberOfFilesToCache", "MessageVersion", "PostMessageMaxBytesSize", "PostMessageTimeout", "TurnOffCorrectOrientationUpdates"]
    let tealeafKeys = ["AppKey", "DisableAutoInstrumentation", "GetImageDataOnScreenLayout", "JavaScriptInjectionDelay", "KillSwitchEnabled", "KillSwitchMaxNumberOfTries", "KillSwitchTimeInterval", "KillSwitchTimeout", "KillSwitchUrl", "UseWhiteList", "WhiteListParam", "LogLocationEnabled", "MaxStringsLength", "PercentOfScreenshotsSize", "PercentToCompressImage", "ScreenShotPixelDensity", "PostMessageUrl", "DoPostOnScreenChange", "printScreen", "ScreenshotFormat", "SessionTimeout", "SessionizationCookieName", "CookieSecure", "disableTLTDID", "SetGestureDetector", "AddGestureRecognizerUIButton", "AddGestureRecognizerUIDatePicker", "AddGestureRecognizerUIPageControl", "AddGestureRecognizerUIPickerView", "AddGestureRecognizerUIScrollView", "AddGestureRecognizerUISegmentedControl", "AddGestureRecognizerUISwitch", "AddGestureRecognizerUITextView", "AddGestureRecognizerWKWebView", "AddMessageTypeHeader", "DisableAlertAutoCapture", "DisableAlertBackgroundForDisabledLogViewLayout", "DisableKeyboardCapture", "EnableWebViewInjectionForDisabledAutoCapture", "FilterMessageTypes", "InitialZIndex", "IpPlaceholder", "LibraryVersion", "LogFullRequestResponsePayloads", "LogViewLayoutOnScreenTransition", "MessageTypeHeader", "MessageTypes", "RemoveIp", "RemoveSwiftUIDuplicates", "SubViewArrayZIndexIncrementTrigger", "SwiftUICaptureNonVariadic", "TextFieldBeingEditedUseSender", "TreatJsonDictionariesAsString", "UICPayload", "UIKeyboardCaptureTouches", "UseJPGForReplayImagesExtension", "UseXpathId", "actionSheet:buttonIndex", "actionSheet:show", "alertView:buttonIndex", "alertView:show", "autolog:pageControl", "autolog:textBox:_searchFieldEndEditing", "button:click", "button:load", "canvas:click", "connection", "customEvent", "datePicker:dateChange", "exception", "gestures", "label:load", "label:textChange", "layout", "location", "mobileState", "orientation", "pageControl:valueChanged", "pickerView:valueChanged", "screenChangeLevel", "scroller:scrollChange", "selectList:UITableViewSelectionDidChangeNotification", "selectList:load", "selectList:valueChange", "slider:valueChange", "stepper:valueChange", "textBox:_searchFieldBeginChanged", "textBox:_searchFieldBeginEditing", "textBox:_searchFieldEditingChanged", "textBox:textChange", "textBox:textChanged", "textBox:textFieldDidChange", "toggleButton:click"]

    for (key, value) in connectData ?? [:] {
      if tealeafKeys.contains(key) {
        setConfigItem(key, value, kTLFCoreModule)
      } else if eocoreKeys.contains(key) {
        setConfigItem(key, value, kEOCoreModule)
      } else if key == "layoutConfigIos" {
        let layoutConfigIos = value as? NSDictionary
        setConfigItem("AutoLayout", layoutConfigIos?["AutoLayout"], kTLFCoreModule)
        setConfigItem("AppendMapIds", layoutConfigIos?["AppendMapIds"], kTLFCoreModule)
      }
    }
  }

  @discardableResult
  private func setConfigItem(_ key: String, _ value: Any?, _ moduleName: String) -> Bool {
    EOApplicationHelper.sharedInstance().setConfigItem(key, value: value, forModuleName: moduleName)
  }

  /// 1 for landscape, 0 for portrait.
  private func getOrientation() -> Int {
    let orientation = UIApplication.shared.windows.first?.windowScene?.interfaceOrientation
    return orientation == .landscapeLeft || orientation == .landscapeRight ? 1 : 0
  }

  private func resetScreenLoadTime() {
    screenLoadTime = Int32(clamping: Int64(Date.timeIntervalSinceReferenceDate))
  }

  /// `[[NSNumberFormatter new] numberFromString:value].longValue`, which raises for a value that
  /// is not a string.
  private func checkParameterStringAsInteger(_ map: Any?, _ key: String) throws -> Int {
    let value = try checkForParameter(map, key)
    guard let string = value as? String else {
      throw PluginException.unrecognizedSelector("length", value)
    }
    return NumberFormatter().number(from: string)?.intValue ?? 0
  }

  private func getScreenViewOffset() {
    let now = Date.timeIntervalSinceReferenceDate
    screenOffset = Int32(clamping: Int64((now - Double(screenLoadTime)) * 1000))
  }

  private func connectResourcePath(_ name: String, _ type: String) -> String? {
    let resources = Bundle.main.path(forResource: "ConnectResources", ofType: "bundle").flatMap { Bundle(path: $0) }
    return resources?.path(forResource: name, ofType: type)
  }

  private func getAdvancedConfig() throws -> NSDictionary? {
    let path = connectResourcePath("ConnectAdvancedConfig", "json")
    NSLog("Connect Advanced Config file: %@", describe(path))
    guard let data = path.flatMap({ FileManager.default.contents(atPath: $0) }) else {
      throw PluginException(name: NSExceptionName.invalidArgumentException.rawValue, reason: "data parameter is nil")
    }
    return (try? JSONSerialization.jsonObject(with: data)) as? NSDictionary
  }

  private func getLayoutConfig() -> NSDictionary? {
    let path = connectResourcePath("ConnectLayoutConfig", "json")
    NSLog("Connect Layout Config file: %@", describe(path))
    guard let data = path.flatMap({ FileManager.default.contents(atPath: $0) }) else {
      return nil
    }
    return (try? JSONSerialization.jsonObject(with: data)) as? NSDictionary
  }

  /// Pretty-printed JSON; raises, as NSJSONSerialization does, for an object JSON cannot hold.
  private func getJSONString(_ object: Any?) throws -> String {
    guard let object, JSONSerialization.isValidJSONObject(object) else {
      throw PluginException(name: NSExceptionName.invalidArgumentException.rawValue, reason: "Invalid top-level type in JSON write: \(describe(object))")
    }
    do {
      let data = try JSONSerialization.data(withJSONObject: object, options: .prettyPrinted)
      return String(data: data, encoding: .utf8) ?? ""
    } catch {
      NSLog("JSON conversion error: %@", describe(error))
      return ""
    }
  }

  private func lookup(_ map: Any?, _ key: String) throws -> Any? {
    guard let map else {
      return nil
    }
    guard let dictionary = map as? NSDictionary else {
      throw PluginException.unrecognizedSelector("objectForKeyedSubscript:", map)
    }
    return dictionary[key]
  }

  private func parameterError(_ message: String) -> PluginException {
    NSLog("%@", message)
    return PluginException(name: "ParameterError", reason: "Flutter iOS native method call error: \(message)")
  }

  private func checkForParameter(_ map: Any?, _ key: String, _ subKey: String) throws -> Any {
    let object = try lookup(map, key)
    NSLog("Checking for primary key parameter %@, description: %@", key, describe(object))
    guard let object else {
      throw parameterError("Parameter (Primary key) \(key) not found in \(describe(map))")
    }
    return try checkForParameter(object, subKey)
  }

  private func checkForParameter(_ map: Any?, _ key: String) throws -> Any {
    let object = try lookup(map, key)
    NSLog("Checking for parameter %@, description: %@", key, describe(object))
    guard let object else {
      throw parameterError("Parameter \(key) not found in \(describe(map))")
    }
    return object
  }

  private func alternateCustomEvent(_ name: Any, data: Any) throws {
    try tlLogMessage(["customData": ["name": name, "data": data]], type: 5)
  }

  @discardableResult
  private func getPointerEvent(_ map: Any?) throws -> PointerEvent {
    let event = try checkForParameter(map, "action")
    let dx = CGFloat(try objcFloat(try checkForParameter(map, "position", "dx")))
    let dy = CGFloat(try objcFloat(try checkForParameter(map, "position", "dy")))
    let pressure = try objcFloat(try checkForParameter(map, "pressure"))
    let device = try objcInt(try checkForParameter(map, "kind"))
    let timestampString = try checkForParameter(map, "timestamp")
    let timestamp = try checkParameterStringAsInteger(map, "timestamp")
    let downTime = timestamp &- (lastDown == 0 ? timestamp : lastDown)

    let pointerEvent = PointerEvent(action: describe(event), x: dx, y: dy, timestamp: timestampString, downTime: downTime, pressure: pressure, kind: device)

    if firstMotionEvent == nil {
      firstMotionEvent = pointerEvent
    }
    if (event as? String) == "DOWN" {
      lastDown = timestamp
    } else if (event as? String) == "UP" {
      lastMotionUpEvent = pointerEvent
    }
    return pointerEvent
  }

  /// Draws a light grey bar with the mask text over the background image for each mask object.
  private func maskImage(_ bgImage: UIImage, objects maskObjects: NSArray) throws -> UIImage? {
    let fontScale: CGFloat = 0.72
    let bgImageSize = bgImage.size

    UIGraphicsBeginImageContextWithOptions(bgImageSize, false, UIScreen.main.scale)
    defer { UIGraphicsEndImageContext() }

    bgImage.draw(in: CGRect(x: 0, y: 0, width: bgImageSize.width, height: bgImageSize.height))
    UIColor.lightGray.set()

    for case let atts as NSDictionary in maskObjects {
      let text = atts["text"] as? String ?? ""
      let position = atts["position"] as? NSDictionary
      let y = CGFloat(try objcFloat(position?["y"]))
      let height = CGFloat(try objcFloat(position?["height"]))
      var rect = CGRect(x: 0, y: y, width: UIScreen.main.bounds.size.width, height: height)

      UIGraphicsGetCurrentContext()?.fill(rect)

      let lines = text.components(separatedBy: "\n")
      let lineHeight = height / CGFloat(lines.count)
      let attrs: [NSAttributedString.Key: Any] = [
        .foregroundColor: UIColor.white,
        .font: UIFont.systemFont(ofSize: lineHeight * fontScale),
      ]
      for line in lines {
        (line as NSString).draw(in: rect.integral, withAttributes: attrs)
        rect.origin.y += lineHeight
      }
    }

    return UIGraphicsGetImageFromCurrentImageContext()
  }

  @objc private func takeScreenShot() -> UIImage? {
    guard let view = getCurrentMainViewController()?.view else {
      return nil
    }
    var screenImage: UIImage?
    UIGraphicsBeginImageContextWithOptions(view.bounds.size, false, scale)
    if view.drawHierarchy(in: view.frame, afterScreenUpdates: false) {
      screenImage = UIGraphicsGetImageFromCurrentImageContext()
    }
    UIGraphicsEndImageContext()
    NSLog("Screen shot size: %@, scale: %f", describe(screenImage), scale)
    return screenImage
  }

  /// Applies the masking rules to the layout entries and converts their raw RGBA images to the
  /// screenshot format. An error stops the fixup and keeps the entries fixed so far.
  private func fixupLayoutEntries(_ controls: Any?, logicalPageName: Any, maskItems: NSMutableArray) throws -> NSMutableArray? {
    guard let controls else {
      return nil
    }
    guard let controlsArray = controls as? NSArray else {
      throw PluginException.unrecognizedSelector("mutableCopy", controls)
    }
    let newControls = NSMutableArray(array: controlsArray)

    do {
      try catchingObjCException {
        for i in 0..<newControls.count {
          guard let entry = newControls[i] as? NSDictionary else {
            continue
          }
          let newEntry = NSMutableDictionary(dictionary: entry)

          if (newEntry["masked"] as? String) == "true", let position = newEntry["position"] {
            // Use label as masking regex
            let accessibility = newEntry["accessibility"] as? NSDictionary
            let objId = newEntry["id"] as? String ?? ""
            let accId = accessibility?["id"] as? String ?? ""
            let accLabel = accessibility?["label"] as? String ?? ""
            let currentState = newEntry["currState"] as? NSDictionary
            let currentStateText = currentState?["text"] as? String

            if willMask(objId: objId, text: currentStateText, accId: accId, accLabel: accLabel, logicalPageName: logicalPageName) {
              maskItems.add(["position": position, "text": ""])
              // Remove value to mask
              if let currentState, currentState["text"] != nil {
                let mutableCurrentState = NSMutableDictionary(dictionary: currentState)
                mutableCurrentState["text"] = ""
                newEntry["currState"] = mutableCurrentState
              }
            }
          }

          if let image = newEntry["image"] {
            guard let imageDictionary = image as? NSDictionary else {
              throw PluginException.unrecognizedSelector("objectForKeyedSubscript:", image)
            }
            let newImage = NSMutableDictionary(dictionary: imageDictionary)
            // The incoming data is raw RGBA bytes; only Flutter typed data or no value reads.
            let rawValue = imageDictionary["base64Image"]
            let rawData: Data?
            switch rawValue {
            case nil:
              rawData = nil
            case let typedData as FlutterStandardTypedData:
              rawData = typedData.data
            default:
              throw PluginException.unrecognizedSelector("data", rawValue as Any)
            }
            let imageWidth = Int(try objcInt(newImage["width"]))
            let imageHeight = Int(try objcInt(newImage["height"]))

            if let tlImage = tlImage(rgba: rawData, width: imageWidth, height: imageHeight) {
              newImage["mimeExtension"] = tlImage.mimeType
              newImage["base64Image"] = tlImage.imageBase64
              newImage["value"] = tlImage.imageMd5
              newEntry["image"] = newImage
            }
          }
          newControls[i] = newEntry
        }
      }
    } catch {
      NSLog("Controls fixup caused an exception: %@", describe(error))
    }

    return newControls
  }

  /// A TlImage of raw RGBX bytes, built while the bytes are alive; nil data gives a blank image.
  private func tlImage(rgba data: Data?, width: Int, height: Int) -> TlImage? {
    guard width > 0, height > 0 else {
      return nil
    }
    let size = CGSize(width: width, height: height)
    let make: (UnsafeMutableRawPointer?) -> TlImage? = { bytes in
      guard let context = CGContext(
        data: bytes,
        width: width,
        height: height,
        bitsPerComponent: 8,
        bytesPerRow: 4 * width,
        space: CGColorSpaceCreateDeviceRGB(),
        bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue),
            let cgImage = context.makeImage() else {
        return nil
      }
      return TlImage(image: UIImage(cgImage: cgImage), size: size, config: self.imageAttributes)
    }
    guard var data else {
      return make(nil)
    }
    let (rowBytes, rowOverflow) = width.multipliedReportingOverflow(by: 4)
    let (needed, overflow) = rowBytes.multipliedReportingOverflow(by: height)
    guard !rowOverflow, !overflow, data.count >= needed else {
      return nil
    }
    return data.withUnsafeMutableBytes { make($0.baseAddress) }
  }

  private func tlLogScreenLayout(_ args: Any?) {
    DispatchQueue.main.async {
      do {
        let controller = self.getCurrentMainViewController()
        let name = try self.checkForParameter(args, "name")
        var delay: Any?

        if (args as? NSDictionary)?.count == 3 {
          delay = try self.checkForParameter(args, "delay")
        }

        let pageName = name as? String
        _ = ConnectCustomEvent.sharedInstance().logScreenViewPageName(pageName)

        if try objcFloat(delay) <= 0 {
          _ = ConnectCustomEvent.sharedInstance().logScreenLayout(with: controller, andName: pageName)
        } else {
          _ = ConnectCustomEvent.sharedInstance().logScreenLayout(with: controller, andDelay: 0.5, andName: pageName)
        }
        NSLog("ConnectFlutterPlugin - logScreenLayout: %@", describe(name))
      } catch {
        NSLog("ConnectFlutterPlugin - logScreenLayout failed: %@", describe(error))
      }
    }
  }

  private func getCurrentMainViewController() -> UIViewController? {
    var topController = EOApplicationHelper.sharedInstance()?.getUIWindow()?.rootViewController
    while let presented = topController?.presentedViewController {
      topController = presented
    }
    if let tabBarController = topController as? UITabBarController, let selected = tabBarController.selectedViewController {
      topController = selected
    }
    return topController
  }

  /// Logs a screen view context unload event for "name", reached from "referrer".
  private func tlLogScreenViewContextUnload(_ args: Any?) throws {
    let logicalPageName = try checkForParameter(args, "name")
    let referrer = try checkForParameter(args, "referrer")

    let viewClass = "Flutter_\(describe(logicalPageName))"
    _ = ConnectCustomEvent.sharedInstance().logScreenViewContext(
      logicalPageName as? String, withClass: viewClass, applicationContext: .unload, referrer: referrer as? String)
    screenOnDisplay = nil
  }

  /// CA-161164: the Connect SDK's name rule for the screen on display, which the Android plugin gets
  /// from its SDK. A LOAD or VISIT named like the last one logged in this session, case ignored, with
  /// no UNLOAD since, is refused. Any UNLOAD ends the visit, as on Android: the navigator observer
  /// UNLOADs a route under its route name, which an AutoLayout DisplayName can rename in its LOAD.
  /// Records the screen view otherwise. Main thread only.
  ///
  /// - Returns: true when the screen view must not be logged.
  private func refusesScreenview(_ type: Any?, named name: String) -> Bool {
    if (type as? String) == "UNLOAD" {
      screenOnDisplay = nil
      return false
    }
    let onDisplay = screenOnDisplay?.caseInsensitiveCompare(name) == .orderedSame
    let session = ConnectApplicationHelper.sharedInstance().currentSessionId()
    if onDisplay && session == screenOnDisplaySession {
      NSLog("Screen view not logged: %@ is already on display", name)
      return true
    }
    screenOnDisplay = name
    screenOnDisplaySession = session
    return false
  }

  /// The masking list under "key" of the page's settings, or of GlobalScreenSettings when the page
  /// has none; empty unless the settings have HasMasking true.
  private func retrieveMaskAccessibilityList(_ inputJSON: NSDictionary, logicalPageName: Any, key: String) -> NSArray {
    let pageSettings = (inputJSON.object(forKey: logicalPageName) ?? inputJSON["GlobalScreenSettings"]) as? NSDictionary
    let masking = pageSettings?["Masking"] as? NSDictionary
    if let masking, (try? objcBool(masking["HasMasking"])) == true, let list = masking[key] as? NSArray {
      return list
    }
    return []
  }

  private func willMask(objId: String?, text: String?, accId: String?, accLabel: String?, logicalPageName: Any) -> Bool {
    guard let item = EOApplicationHelper.sharedInstance().getConfigItem("AutoLayout", forModuleName: "TLFCoreModule") as? NSDictionary else {
      NSLog("Returned object is not an NSDictionary.")
      return false
    }

    let tagRegexArray = retrieveMaskAccessibilityList(item, logicalPageName: logicalPageName, key: "MaskIdList")
    let valueRegexArray = retrieveMaskAccessibilityList(item, logicalPageName: logicalPageName, key: "MaskValueList")
    let accessibilityLabelArray = retrieveMaskAccessibilityList(item, logicalPageName: logicalPageName, key: "MaskAccessibilityLabelList")
    let accessibilityIdArray = retrieveMaskAccessibilityList(item, logicalPageName: logicalPageName, key: "MaskAccessibilityIdList")

    return willMaskWithAccessibilityHelper(tagRegexArray, objId)
      || willMaskWithAccessibilityHelper(valueRegexArray, text)
      || willMaskWithAccessibilityHelper(accessibilityIdArray, accId)
      || willMaskWithAccessibilityHelper(accessibilityLabelArray, accLabel)
  }

  /// True when one of the regular expressions matches the string.
  private func willMaskWithAccessibilityHelper(_ accArray: NSArray, _ testStr: String?) -> Bool {
    guard let testStr, accArray.count > 0 else {
      return false
    }
    for case let pattern as String in accArray {
      let regExp: NSRegularExpression
      do {
        regExp = try NSRegularExpression(pattern: pattern)
      } catch {
        NSLog("Error creating NSRegularExpression: %@", error.localizedDescription)
        continue
      }
      let textRange = NSRange(location: 0, length: (testStr as NSString).length)
      if regExp.rangeOfFirstMatch(in: testStr, range: textRange).location != NSNotFound {
        return true
      }
    }
    return false
  }

  /// Logs a screen view (type 2) and its layout (type 10) with the masked screenshot.
  private func tlScreenviewAndLayout(_ screenViewType: Any, referrer: String?, layouts: Any?, logicalPageName: Any, offset: UInt64) throws {
    let referrer = referrer ?? "none"
    var maskedScreenshot: UIImage?
    let screenshot = takeScreenShot()

    let maskObjects = NSMutableArray()
    let updatedLayouts = try fixupLayoutEntries(layouts, logicalPageName: logicalPageName, maskItems: maskObjects)

    if maskObjects.count > 0, let screenshot {
      maskedScreenshot = try maskImage(screenshot, objects: maskObjects)
    }
    let tlImage = TlImage(image: screenshot, size: UIScreen.main.bounds.size, config: basicConfig)

    if let maskedScreenshot {
      tlImage.update(with: maskedScreenshot)
    }

    let hash = tlImage.imageMd5 ?? ""
    let base64ImageString = tlImage.imageBase64

    let screenContext: [String: Any] = [
      "screenview": [
        "type": screenViewType,
        "name": logicalPageName,
        "class": logicalPageName,
        "referrer": referrer,
      ],
    ]
    try tlLogMessage(screenContext, type: 2, offset: offset)

    lastScreen = base64ImageString

    // Now add the layout data
    let orientation = getOrientation()
    let width = Int(round(CGFloat(screenWidth) / scale))
    let height = Int(round(CGFloat(screenHeight) / scale))

    var layout: [String: Any] = [
      "layout": [
        "name": logicalPageName,
        "class": logicalPageName,
        // updatedLayouts is nil when the screen view sent no layout parameters; send an empty list.
        "controls": updatedLayouts ?? NSMutableArray(),
      ],
      "version": "1.0",
      "orientation": orientation,
      "deviceWidth": width,
      "deviceHeight": height,
    ]

    if let base64ImageString, !base64ImageString.isEmpty {
      layout["backgroundImage"] = [
        "base64Image": base64ImageString,
        "type": "image",
        "mimeExtension": mimeType,
        "value": hash,
      ]
    }

    try tlLogMessage(layout, type: 10, offset: offset)
  }

  private func tlSetEnvironment(_ args: Any?) throws {
    let width = try checkForParameter(args, "screenw")
    let height = try checkForParameter(args, "screenh")

    screenWidth = try objcInteger(width)
    screenHeight = try objcInteger(height)

    NSLog("Flutter screen dimensions, width: %@, height: %@", describe(width), describe(height))
  }

  private func tlException(_ args: Any?) throws {
    let name = try checkForParameter(args, "name")
    let message = try checkForParameter(args, "message")
    let stackTrace = try checkForParameter(args, "stacktrace")
    let handled = try objcBool(try checkForParameter(args, "handled"))

    let exceptionMessage: [String: Any] = [
      "exception": [
        "name": name,
        "description": message,
        "unhandled": !handled,
        "stacktrace": stackTrace,
      ],
    ]

    try tlLogMessage(exceptionMessage, type: 6)
  }

  private func tlConnection(_ args: Any?) throws {
    let url = try checkForParameter(args, "url")
    let statusCode = Int32(truncatingIfNeeded: try checkParameterStringAsInteger(args, "statusCode"))
    let responseDataSize = Int(Int32(truncatingIfNeeded: try checkParameterStringAsInteger(args, "responseDataSize")))
    let initTime = try checkParameterStringAsInteger(args, "initTime")
    let loadTime = try checkParameterStringAsInteger(args, "loadTime")
    let responseTime = try checkParameterStringAsInteger(args, "responseTime")
    let description = try checkForParameter(args, "description")

    let connectionMessage: [String: Any] = [
      "connection": [
        "url": url,
        "statusCode": statusCode,
        "responseDataSize": responseDataSize,
        "initTime": initTime,
        "responseTime": responseTime,
        "loadTime": loadTime,
        "description": description,
      ],
    ]

    try tlLogMessage(connectionMessage, type: 3)
  }

  /// The level as Obj-C cast it: any int reaches the SDK, not only the declared cases.
  private func monitoringLevel(_ value: Any?) throws -> kConnectMonitoringLevelType {
    let rawLevel = try objcInt(value)
    return kConnectMonitoringLevelType(rawValue: rawLevel) ?? unsafeBitCast(rawLevel, to: kConnectMonitoringLevelType.self)
  }

  private func tlCustomEvent(_ args: Any?) throws {
    let eventName = try checkForParameter(args, "eventname")
    let data = try checkForParameter(args, "data")
    let logLevel = (args as? NSDictionary)?["loglevel"]

    if logLevel is NSNull {
      try alternateCustomEvent(eventName, data: data)
    } else {
      let level = try monitoringLevel(logLevel)
      _ = ConnectCustomEvent.sharedInstance().logEvent(eventName as? String, values: data as? [AnyHashable: Any], level: level)
    }
  }

  private func tlLogSignal(_ args: Any?) throws {
    let data = try checkForParameter(args, "data")
    let logLevel = (args as? NSDictionary)?["loglevel"]

    if logLevel is NSNull {
      _ = ConnectCustomEvent.sharedInstance().logSignal(data as? [AnyHashable: Any])
    } else {
      let level = try monitoringLevel(logLevel)
      _ = ConnectCustomEvent.sharedInstance().logSignal(data as? [AnyHashable: Any], level: level)
    }
  }

  /// Milliseconds since the SDK session started: the offset the SDK gives its own messages. Its
  /// TLFSessionManager is not in the SDK's public headers, so it is looked up by name.
  private func sessionOffset() -> UInt64 {
    guard let manager = NSClassFromString("TLFSessionManager") as? NSObject.Type,
          manager.responds(to: NSSelectorFromString("sharedInstance")),
          let session = manager.value(forKey: "sharedInstance") as? NSObject,
          session.responds(to: NSSelectorFromString("timestampFromSessionStart")) else {
      return 0
    }
    return (session.value(forKey: "timestampFromSessionStart") as? NSNumber)?.uint64Value ?? 0
  }

  @discardableResult
  private func tlLogMessage(_ message: [String: Any], type: Int) throws -> Bool {
    try tlLogMessage(message, type: type, offset: sessionOffset())
  }

  /// Logs a message at a session offset taken earlier.
  @discardableResult
  private func tlLogMessage(_ message: [String: Any], type: Int, offset: UInt64) throws -> Bool {
    getScreenViewOffset()
    var baseMessage: [String: Any] = ["fromWeb": fromWeb, "offset": offset, "screenviewOffset": screenOffset, "type": type]
    baseMessage.merge(message) { _, new in new }

    let logMessageString = try getJSONString(baseMessage)

    NSLog("Logging Messsage: %@", logMessageString)

    return ConnectCustomEvent.sharedInstance().logJSONMessagePayloadStr(logMessageString)
  }

  /// Logs the screen view after 0.5 s, so the UI is fully rendered; an error is logged, not answered.
  private func tlScreenview(_ args: Any?) {
    let offset = sessionOffset()
    let dict = args as? NSDictionary
    if let name = dict?["logicalPageName"] as? String, !name.isEmpty, refusesScreenview(dict?["tlType"], named: name) {
      return
    }
    DispatchQueue.global(qos: .default).asyncAfter(deadline: .now() + 0.5) {
      do {
        let tlType = try self.checkForParameter(args, "tlType")
        let logicalPageName = try self.checkForParameter(args, "logicalPageName")
        guard let name = logicalPageName as? String, !name.isEmpty else {
          return
        }
        var layouts = (args as? NSDictionary)?["layoutParameters"]

        if let layoutParameters = layouts {
          if let layoutArray = layoutParameters as? NSArray {
            NSLog("layoutParameters: %@", NSStringFromClass(type(of: layoutArray)))
          } else {
            NSLog("Error in layout type")
            layouts = nil
          }
        }

        let referrer = (args as? NSDictionary)?["referrer"] as? String
        try self.tlScreenviewAndLayout(tlType, referrer: referrer, layouts: layouts, logicalPageName: logicalPageName, offset: offset)

        NSLog("Screenview, tlType: %@", describe(tlType))
      } catch {
        NSLog("Screenview failed: %@", describe(error))
      }
    }
  }

  private func tlPointerEvent(_ args: Any?) throws {
    try getPointerEvent(args)
  }

  /// The content within the first parentheses, else the first word; nil when there is neither.
  private func processString(_ inputString: String) -> String? {
    guard let regex = try? NSRegularExpression(pattern: "\\(([^)]+)\\)|(\\w+)") else {
      return nil
    }
    let string = inputString as NSString
    guard let match = regex.firstMatch(in: inputString, range: NSRange(location: 0, length: string.length)) else {
      return nil
    }
    if match.range(at: 1).location != NSNotFound {
      return string.substring(with: match.range(at: 1))
    }
    if match.range(at: 2).location != NSNotFound {
      return string.substring(with: match.range(at: 2))
    }
    return nil
  }

  /// Logs swipe, pinch and tap gestures (type 11) on a global queue at default priority; an error is logged, not answered.
  private func tlGestureEvent(_ args: Any?) throws {
    let offset = sessionOffset()
    let upArg = try lookup(args, "pointerEvent")
    let upEvent = upArg is NSDictionary ? try getPointerEvent(upArg) : lastMotionUpEvent
    DispatchQueue.global(qos: .default).async {
      do {
        try catchingObjCException { try self.logGesture(args, offset: offset, upEvent: upEvent) }
      } catch {
        NSLog("An exception occurred: %@", describe(error))
      }
    }
  }

  private func logGesture(_ args: Any?, offset: UInt64, upEvent: PointerEvent?) throws {
    let tlType = try checkForParameter(args, "tlType")
    let wid = try checkForParameter(args, "id")
    let target = try checkForParameter(args, "target")
    let layouts = (args as? NSDictionary)?["layoutParameters"]

    let isSwipe = (tlType as? String) == "swipe"
    let isPinch = (tlType as? String) == "pinch"

    var vdx: CGFloat = 0
    var vdy: CGFloat = 0
    var direction: Any?
    var pointerEvents: [PointerEvent] = []

    let data = (args as? NSDictionary)?["data"]
    var accessibility: Any? = NSDictionary()

    if !(data is NSNull) {
      accessibility = (data as? NSDictionary)?["accessibility"]
    }

    var controlId: Any = wid
    var idType = -4
    if !isSwipe && !isPinch, let accessibilityMap = accessibility as? NSDictionary,
       let semanticsId = accessibilityMap["id"] as? String, !semanticsId.isEmpty {
      controlId = semanticsId
      idType = -1
    }

    if idType == -1 && (tlType as? String) == "tap" {
      let bounds = UIScreen.main.bounds.size
      let relXY = String(format: "%.4f,%.4f",
                         upEvent.map { $0.x / bounds.width } ?? 0.5,
                         upEvent.map { $0.y / bounds.height } ?? 0.5)
      try tlLogMessage([
        "focusInOffset": 0,
        "event": ["tlEvent": "click", "type": "click"],
        "target": [
          "id": controlId,
          "idType": idType,
          "accessibility": ["id": controlId],
          "type": "FlutterView",
          "tlType": "canvas",
          "visitedCount": 1,
          "dwell": 0,
          "currState": [String: Any](),
          "prevState": [String: Any](),
          "position": [
            "x": 0,
            "y": 0,
            "width": bounds.width,
            "height": bounds.height,
            "relXY": relXY,
          ],
        ] as [String: Any],
      ], type: 4, offset: offset)
    }

    // New screenshot needed
    var maskedScreenshot: UIImage?
    let screenshot = takeScreenShot()

    let maskObjects = NSMutableArray()
    _ = try fixupLayoutEntries(layouts, logicalPageName: "", maskItems: maskObjects)

    if maskObjects.count > 0, let screenshot {
      maskedScreenshot = try maskImage(screenshot, objects: maskObjects)
    }

    let tlImage = TlImage(image: maskedScreenshot ?? screenshot, size: UIScreen.main.bounds.size, config: basicConfig)

    let base64ImageString = tlImage.imageBase64

    if let base64ImageString, !base64ImageString.isEmpty {
      lastScreen = base64ImageString
    }

    if isPinch || isSwipe {
      let data = try checkForParameter(args, "data")

      let x1 = CGFloat(try objcFloat(try checkForParameter(data, "pointer1", "dx")))
      let y1 = CGFloat(try objcFloat(try checkForParameter(data, "pointer1", "dy")))
      let ts1: Any = isPinch ? "0" : try checkForParameter(data, "pointer1", "ts")

      let pointerEvent1 = PointerEvent(action: "DOWN", x: x1, y: y1, timestamp: ts1, downTime: 0, pressure: 0, kind: 0)

      let x2 = CGFloat(try objcFloat(try checkForParameter(data, "pointer2", "dx")))
      let y2 = CGFloat(try objcFloat(try checkForParameter(data, "pointer2", "dy")))
      let ts2: Any = isPinch ? "0" : try checkForParameter(data, "pointer2", "ts")

      let pointerEvent2 = PointerEvent(action: "DOWN", x: x2, y: y2, timestamp: ts2, downTime: 0, pressure: 0, kind: 0)

      vdx = CGFloat(try objcFloat(try checkForParameter(data, "velocity", "dx")))
      vdy = CGFloat(try objcFloat(try checkForParameter(data, "velocity", "dy")))
      direction = try checkForParameter(data, "direction")

      for _ in 0..<(isPinch ? 2 : 1) {
        pointerEvents.append(pointerEvent1)
        pointerEvents.append(pointerEvent2)
      }
    } else {
      // Without an UP pointer event the Obj-C code read a position from the string "Tap", which
      // raised, so no gesture was logged.
      guard let upEvent else {
        throw PluginException.unrecognizedSelector("x", "Tap")
      }
      pointerEvents.append(upEvent)
    }

    var touches: [[Any]] = []
    var touch: [Any] = []
    let touchCount = pointerEvents.count

    for (index, pointerEvent) in pointerEvents.enumerated() {
      let x = pointerEvent.x * scale
      let y = pointerEvent.y * scale
      let relX = x / CGFloat(screenWidth)
      let relY = y / CGFloat(screenHeight)
      let xy = String(format: "%f,%f", relX, relY)

      var type = ""
      if let targetString = target as? String, !targetString.isEmpty {
        // The Obj-C code inserted nil into the touch when the target had no word, which raised.
        guard let processed = processString(targetString) else {
          throw PluginException(name: NSExceptionName.invalidArgumentException.rawValue, reason: "No control type in target \(targetString)")
        }
        type = processed
      }

      touch.append([
        "position": [
          "x": pointerEvent.x,
          "y": pointerEvent.y,
        ],
        "control": [
          "position": [
            "height": screenHeight,
            "width": screenWidth,
            "relXY": xy,
          ],
          "id": controlId,
          "idType": idType,
          "type": type,
          "subType": "FlutterViewGeneric",
          "tlType": type,
          "accessibility": accessibility ?? NSNull(),
        ] as [String: Any],
      ])
      // After two 'touch' entries, move to next element in touches arrays (for pinch and swipe)
      let count = index + 1
      if count % 2 == 0 || count >= touchCount {
        touches.append(touch)
        touch = []
      }
    }

    // A screenshot that gave no image left nil here in the Obj-C code, which raised.
    guard let base64ImageString else {
      throw PluginException(name: NSExceptionName.invalidArgumentException.rawValue, reason: "No screenshot for the gesture")
    }
    lastScreen = base64ImageString

    var gestureMessage: [String: Any] = [
      "event": [
        "type": isPinch ? "onScale" : upEvent?.action ?? "Tap",
        "tlEvent": tlType,
      ],
      "touches": touches,
      "base64Representation": base64ImageString,
    ]

    if let direction {
      gestureMessage["direction"] = direction
      gestureMessage["velocityX"] = vdx
      gestureMessage["velocityY"] = vdy
    }

    try tlLogMessage(gestureMessage, type: 11, offset: offset)

    lastDown = 0
    lastMotionUpEvent = nil
    firstMotionEvent = nil
  }

  /// Logs focus change events for widgets; an error is logged, not answered.
  private func tlFocusChanged(_ args: Any?) {
    do {
      try catchingObjCException {
        let wid = try checkForParameter(args, "widgetId")
        let focused = try checkForParameter(args, "focused")
        let type = try objcBool(focused) ? "OnFocusChange_In" : "OnFocusChange_Out"

        let focusMessage: [String: Any] = [
          "event": [
            "tlType": wid,
            "type": type,
            "tlEvent": "textChange",
          ],
        ]

        try tlLogMessage(focusMessage, type: 4)
      }
    } catch {
      NSLog("An exception occurred: %@", describe(error))
    }
  }

  private func tlLogPerformanceEvent(_ args: Any?) throws -> Bool {
    let redirectCount = try checkParameterStringAsInteger(args, "redirectCount")
    let navigationStart = try checkParameterStringAsInteger(args, "navigationStart")
    let unloadEventStart = try checkParameterStringAsInteger(args, "unloadEventStart")
    let unloadEventEnd = try checkParameterStringAsInteger(args, "unloadEventEnd")
    let redirectStart = try checkParameterStringAsInteger(args, "redirectStart")
    let redirectEnd = try checkParameterStringAsInteger(args, "redirectEnd")
    let loadEventStart = try checkParameterStringAsInteger(args, "loadEventStart")
    let loadEventEnd = try checkParameterStringAsInteger(args, "loadEventEnd")

    let performanceMessage: [String: Any] = [
      "performance": [
        "navigation": [
          "type": "NAVIGATE",
          "redirectCount": redirectCount,
        ],
        "timing": [
          "navigationStart": navigationStart,
          "unloadEventStart": unloadEventStart,
          "unloadEventEnd": unloadEventEnd,
          "redirectStart": redirectStart,
          "redirectEnd": redirectEnd,
          "loadEventStart": loadEventStart,
          "loadEventEnd": loadEventEnd,
          "fetchStart": -1,
          "domainLookupStart": -1,
          "domainLookupEnd": -1,
          "connectStart": -1,
          "connectEnd": -1,
          "secureConnectionStart": -1,
          "requestStart": -1,
          "responseStart": -1,
          "responseEnd": -1,
          "domLoading": -1,
          "domInteractive": -1,
          "domContentLoadedEventStart": -1,
          "domContentLoadedEventEnd": -1,
          "domComplete": -1,
        ],
      ] as [String: Any],
    ]

    return try tlLogMessage(performanceMessage, type: 7)
  }

  /// Routes a call from Flutter; method names match case-insensitively.
  public func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    defer {
      NSLog("MethodChannel handler, method: %@, args: %@", call.method, describe(call.arguments))
    }
    let args = call.arguments
    func isMethod(_ name: String) -> Bool {
      name.caseInsensitiveCompare(call.method) == .orderedSame
    }

    do {
      try catchingObjCException {
        if isMethod("getPlatformVersion") {
          let platformVersion = UIDevice.current.systemVersion
          NSLog("Platform Version: %@", platformVersion)
          result("iOS " + platformVersion)
        } else if isMethod("getConnectVersion") {
          let dict = try getAdvancedConfig()
          NSLog("Lib version: %@", describe(dict?["LibraryVersion"]))
          result(dict?["LibraryVersion"])
        } else if isMethod("getConnectSessionId") {
          let sessionId = ConnectApplicationHelper.sharedInstance().currentSessionId()
          NSLog("Session ID: %@", sessionId)
          result(sessionId)
        } else if isMethod("getAppKey") {
          result(basicConfig?["AppKey"])
        } else if isMethod("setEnv") {
          try tlSetEnvironment(args)
          result(nil)
        } else if isMethod("getGlobalConfiguration") {
          result(try getJSONString(layoutConfig?["AutoLayout"]))
        } else if isMethod("pointerEvent") {
          try tlPointerEvent(args)
          result(nil)
        } else if isMethod("gesture") {
          try tlGestureEvent(args)
          result(nil)
        } else if isMethod("screenView") {
          tlScreenview(args)
          result(nil)
        } else if isMethod("logScreenLayout") {
          tlLogScreenLayout(args)
          result(nil)
        } else if isMethod("logScreenViewContextUnload") {
          try tlLogScreenViewContextUnload(args)
          result(nil)
        } else if isMethod("exception") {
          try tlException(args)
          result(nil)
        } else if isMethod("connection") {
          try tlConnection(args)
          result(nil)
        } else if isMethod("customEvent") {
          try tlCustomEvent(args)
          result(nil)
        } else if isMethod("logSignal") {
          try tlLogSignal(args)
          result(nil)
        } else if isMethod("focuschanged") {
          tlFocusChanged(args)
          result(nil)
        } else if isMethod("logPerformanceEvent") {
          result(try tlLogPerformanceEvent(args))
        } else if isMethod("setBooleanConfigItemForKey") || isMethod("setStringItemForKey") || isMethod("setNumberItemForKey") {
          result(try tlSetConfigItemForKey(args))
        } else if isMethod("getBooleanConfigItemForKey") {
          result(try tlGetBooleanConfigItemForKey(args))
        } else if isMethod("getStringItemForKey") {
          try tlGetStringItemForKey(args, result: result)
        } else if isMethod("getNumberItemForKey") {
          result(try tlGetNumberItemForKey(args))
        } else {
          result(FlutterMethodNotImplemented)
        }
      }
    } catch {
      let exception = error as? PluginException
        ?? PluginException(name: String(describing: type(of: error)), reason: describe(error))
      NSLog("Exception in methodcall, request: %@, name: %@, reason: %@", call.method, exception.name, describe(exception.reason))

      result(FlutterError(code: exception.name, message: exception.reason, details: exception.callStack.joined(separator: "\n")))
    }
  }

  private func string(_ value: Any) throws -> String {
    guard let string = value as? String else {
      throw PluginException.unrecognizedSelector("length", value)
    }
    return string
  }

  /// Sets a boolean, string or number item; the SDK stores each the same way.
  private func tlSetConfigItemForKey(_ args: Any?) throws -> Bool {
    let key = try string(try checkForParameter(args, "key"))
    let value = (args as? NSDictionary)?["value"]
    let moduleName = testModuleName(try string(try checkForParameter(args, "moduleName")))
    return setConfigItem(key, value, moduleName)
  }

  private func tlGetBooleanConfigItemForKey(_ args: Any?) throws -> Bool {
    let key = try string(try checkForParameter(args, "key"))
    let moduleName = testModuleName(try string(try checkForParameter(args, "moduleName")))
    return EOApplicationHelper.sharedInstance().getBOOLconfigItem(forKey: key, withDefault: false, forModuleName: moduleName)
  }

  /// Answers the string item, else the item as JSON text; an item that is neither gets no answer.
  private func tlGetStringItemForKey(_ args: Any?, result: @escaping FlutterResult) throws {
    let key = try string(try checkForParameter(args, "key"))
    let moduleName = testModuleName(try string(try checkForParameter(args, "moduleName")))

    let helper = EOApplicationHelper.sharedInstance()
    if let stringValue = helper?.getStringItem(forKey: key, withDefault: nil, forModuleName: moduleName) {
      result(stringValue)
      return
    }
    guard let configValue = helper?.getConfigItem(key, forModuleName: moduleName),
          JSONSerialization.isValidJSONObject(configValue) else {
      return
    }
    do {
      let jsonData = try JSONSerialization.data(withJSONObject: configValue, options: .withoutEscapingSlashes)
      let jsonString = String(data: jsonData, encoding: .utf8) ?? ""
      NSLog("JSON as String: %@", jsonString)
      result(jsonString)
    } catch {
      NSLog("Error converting to JSON string: %@", error.localizedDescription)
      result("")
    }
  }

  private func tlGetNumberItemForKey(_ args: Any?) throws -> NSNumber? {
    let key = try string(try checkForParameter(args, "key"))
    let moduleName = testModuleName(try string(try checkForParameter(args, "moduleName")))
    return EOApplicationHelper.sharedInstance().getNumberItem(forKey: key, withDefault: nil, forModuleName: moduleName)
  }

  /// "Tealeaf" is the plugin's alias for the SDK's TLFCoreModule.
  private func testModuleName(_ moduleName: String) -> String {
    moduleName.caseInsensitiveCompare("Tealeaf") == .orderedSame ? "TLFCoreModule" : moduleName
  }
}
