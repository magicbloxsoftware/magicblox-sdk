require "json"

package = JSON.parse(File.read(File.join(__dir__, "package.json")))

Pod::Spec.new do |s|
  s.name         = "MagicBloxReaderRN"
  s.version      = package["version"]
  s.summary      = package["description"]
  s.homepage     = "https://github.com/magicbloxsoftware/magicblox-sdk"
  s.license      = { :type => "Commercial", :text => "See LICENSE.md in the magicblox-sdk repository." }
  s.authors      = "MagicBlox Inc."

  s.platforms    = { :ios => min_ios_version_supported }
  s.source       = { :git => "https://github.com/magicbloxsoftware/magicblox-sdk.git", :tag => "react-native-#{s.version}" }

  s.source_files  = "ios/**/*.{h,m,mm,swift}"
  s.swift_version = "5.0"

  # The native iOS reader. It is not on the CocoaPods registry, so the app's
  # Podfile has to say where it comes from (see README.md).
  s.dependency "MagicBloxSwift"

  # React Native's own dependencies and compiler settings for native modules.
  install_modules_dependencies(s)
end
