import Flutter

import UIKit



@main

@objc class AppDelegate: FlutterAppDelegate {

  private let examGuardChannelName = "org.educateyounggirls.mentorher/exam_screen_guard"

  private var secureTextField: UITextField?

  private var windowSuperlayer: CALayer?



  override func application(

    _ application: UIApplication,

    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?

  ) -> Bool {

    let didFinish = super.application(application, didFinishLaunchingWithOptions: launchOptions)



    if let controller = window?.rootViewController as? FlutterViewController {

      let channel = FlutterMethodChannel(

        name: examGuardChannelName,

        binaryMessenger: controller.binaryMessenger

      )

      channel.setMethodCallHandler { [weak self] call, result in

        switch call.method {

        case "enable":

          self?.enableScreenshotProtection()

          result(true)

        case "disable":

          self?.disableScreenshotProtection()

          result(true)

        default:

          result(FlutterMethodNotImplemented)

        }

      }

    }



    return didFinish

  }



  private func enableScreenshotProtection() {

    guard secureTextField == nil, let window else { return }



    let field = UITextField()

    field.isSecureTextEntry = true

    field.isUserInteractionEnabled = false

    field.translatesAutoresizingMaskIntoConstraints = false

    window.addSubview(field)



    NSLayoutConstraint.activate([

      field.centerXAnchor.constraint(equalTo: window.centerXAnchor),

      field.centerYAnchor.constraint(equalTo: window.centerYAnchor),

      field.widthAnchor.constraint(equalToConstant: 1),

      field.heightAnchor.constraint(equalToConstant: 1),

    ])



    windowSuperlayer = window.layer.superlayer

    window.layer.superlayer?.addSublayer(field.layer)

    if let sublayers = field.layer.sublayers, let last = sublayers.last {

      last.addSublayer(window.layer)

    }



    secureTextField = field

  }



  private func disableScreenshotProtection() {

    guard let field = secureTextField, let window else {

      secureTextField = nil

      windowSuperlayer = nil

      return

    }



    window.layer.removeFromSuperlayer()

    windowSuperlayer?.addSublayer(window.layer)



    field.removeFromSuperview()

    secureTextField = nil

    windowSuperlayer = nil

  }

}

