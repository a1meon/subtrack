# CocoaPods fallback; the app builds plugins with Swift Package Manager.
Pod::Spec.new do |s|
  s.name             = 'system_proxy'
  s.version          = '0.0.1'
  s.summary          = 'System proxy settings via CFNetwork for SubTrack.'
  s.description      = 'System proxy settings via CFNetwork for SubTrack.'
  s.homepage         = 'http://example.com'
  s.license          = { :file => '../LICENSE' }
  s.author           = { 'SubTrack' => 'dev@example.com' }
  s.source           = { :path => '.' }
  s.source_files = 'system_proxy/Sources/system_proxy/**/*'
  s.ios.deployment_target = '17.0'
  s.osx.deployment_target = '14.0'
  s.ios.dependency 'Flutter'
  s.osx.dependency 'FlutterMacOS'
  s.frameworks = 'CFNetwork'
  s.ios.pod_target_xcconfig = { 'DEFINES_MODULE' => 'YES', 'EXCLUDED_ARCHS[sdk=iphonesimulator*]' => 'i386' }
  s.osx.pod_target_xcconfig = { 'DEFINES_MODULE' => 'YES' }
  s.swift_version = '5.0'
end
