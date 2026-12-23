//
// Copyright (C) 2026 Acoustic, L.P. All rights reserved.
//
// NOTICE: This file contains material that is confidential and proprietary to
// Acoustic, L.P. and/or other developers. No license is granted under any intellectual or
// industrial property rights of Acoustic, L.P. except as may be provided in an agreement with
// Acoustic, L.P. Any unauthorized copying or distribution of content from this file is
// prohibited.
//

import CryptoKit
import UIKit

final class TlImage {
  private(set) var isUpdated = false
  private(set) var imageBase64: String?
  private(set) var imageMd5: String?
  private(set) var uiImage: UIImage?
  let config: NSDictionary?
  let size: CGSize

  init(image: UIImage?, size: CGSize, config: NSDictionary?) {
    self.config = config
    self.size = size
    setImage(image)
  }

  var mimeType: Any? {
    config?["mimeType"]
  }

  func update(with newImage: UIImage) {
    isUpdated = true
    setImage(newImage)
  }

  // A failed conversion keeps the previous base64 and hash.
  private func setImage(_ image: UIImage?) {
    if let data = imageData(image) {
      imageBase64 = data.base64EncodedString()
      imageMd5 = Insecure.MD5.hash(data: data).map { String(format: "%02x", $0) }.joined()
    }
    uiImage = image
  }

  private func scaleImage(_ image: UIImage, size: CGSize) -> UIImage? {
    UIGraphicsBeginImageContext(size)
    defer { UIGraphicsEndImageContext() }
    guard let context = UIGraphicsGetCurrentContext() else {
      return nil
    }
    context.translateBy(x: 0, y: size.height)
    context.scaleBy(x: 1, y: -1)
    if let cgImage = image.cgImage {
      context.draw(cgImage, in: CGRect(origin: .zero, size: size))
    }
    return UIGraphicsGetImageFromCurrentImageContext()
  }

  private func imageData(_ image: UIImage?) -> Data? {
    guard let image else {
      return nil
    }
    // The Obj-C code cast the PercentOfScreenshotsSize object itself to an integer, so any value
    // gave 100 % and no value gave 50 %.
    let percent: CGFloat = config?["PercentOfScreenshotsSize"] != nil ? 100 : 50
    let size = CGSize(width: self.size.width * percent * 0.01, height: self.size.height * percent * 0.01)
    let data: Data?
    if config?["isJpg"] != nil {
      let compress = CGFloat((try? objcFloat(config?["%compress"])) ?? 0)
      data = scaleImage(image, size: size)?.jpegData(compressionQuality: compress)
      NSLog("converted image to jpeg data of size: %ld", data?.count ?? 0)
    } else {
      data = scaleImage(image, size: size)?.pngData()
      NSLog("converted image data to png of size: %ld", data?.count ?? 0)
    }
    return data
  }
}
