//
// Copyright (C) 2026 Acoustic, L.P. All rights reserved.
//
// NOTICE: This file contains material that is confidential and proprietary to
// Acoustic, L.P. and/or other developers. No license is granted under any intellectual or
// industrial property rights of Acoustic, L.P. except as may be provided in an agreement with
// Acoustic, L.P. Any unauthorized copying or distribution of content from this file is
// prohibited.
//

import CoreGraphics

final class PointerEvent {
  let action: String
  let x: CGFloat
  let y: CGFloat
  let timestamp: Any
  let downTime: Int
  let pressure: Float
  let kind: Int32

  init(action: String, x: CGFloat, y: CGFloat, timestamp: Any, downTime: Int, pressure: Float, kind: Int32) {
    self.action = "ACTION_\(action)"
    self.x = x
    self.y = y
    self.timestamp = timestamp
    self.downTime = downTime
    self.pressure = pressure
    self.kind = kind
  }
}
