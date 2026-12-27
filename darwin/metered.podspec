Pod::Spec.new do |s|
  s.name             = 'metered'
  s.version          = '1.0.0'
  s.summary          = 'Know when the internet connection costs money.'
  s.homepage         = 'https://github.com/HassamTalha/metered'
  s.license          = { :file => '../LICENSE' }
  s.author           = 'Hassam Talha'
  s.source           = { :path => '.' }
  s.source_files     = 'metered/Sources/metered/**/*.swift'
  s.ios.dependency 'Flutter'
  s.osx.dependency 'FlutterMacOS'
  s.ios.deployment_target = '13.0'
  s.osx.deployment_target = '10.15'
  s.swift_version = '5.0'
end
