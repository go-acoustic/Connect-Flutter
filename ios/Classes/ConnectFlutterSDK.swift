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

// ConnectSDK.enable's steps, split: its defaults overwrite earlier keys and its kill-switch check reads them.
@objc(ConnectFlutterSDK)
public final class ConnectFlutterSDK: NSObject {
  @MainActor
  @objc public static func enable(appKey: Any?, postURL: Any?, config: [String: Any]?) {
    guard !ConnectSDK.shared.isEnabled else { return }
    let helper = ConnectApplicationHelper._connectSharedInstance()
    helper._connectApplyBundleDefaults()
    for key in ["KillSwitchEnabled", "KillSwitchMaxNumberOfTries", "KillSwitchTimeInterval", "KillSwitchTimeout"] {
      if let value = config?[key] {
        helper._connectSetConfigItem(key, value: value)
      }
    }
    helper._connectEnable(withAppKey: appKey as? String ?? "", postURL: postURL as? String ?? "")
  }
}
