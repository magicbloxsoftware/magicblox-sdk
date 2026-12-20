# The iOS reader for CocoaPods. CocoaPods needs this file at the repository
# root; the sources live in ios/MagicBloxSwift.
Pod::Spec.new do |spec|

  spec.name         = "MagicBloxSwift"

  spec.version      = "1.40.0"

  spec.summary      = "MagicBlox Swift library"

  spec.homepage     = "http://magicblox.com"

  spec.license      = { :type => "Commercial", :file => "LICENSE.md" }

  spec.authors      = { "Agustin Roldan" => "agustin@magicblox.com" }

  spec.platform     = :ios, "15.0"

  spec.ios.deployment_target = "15.0"

  spec.source       = { :git => "https://github.com/magicbloxsoftware/magicblox-sdk.git", :tag => spec.version.to_s }

  spec.source_files = "ios/MagicBloxSwift/**/*.swift"

  spec.dependency "TinyConstraints", "~> 4.0"
  spec.dependency "SDWebImage", "~> 5.21"

  spec.resource_bundle = { "MBIcons" => ["ios/MagicBloxSwift/*.xcassets"] }

  spec.swift_version = "5.0"

end
