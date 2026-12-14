require 'json'

#
# To learn more about a Podspec see http://guides.cocoapods.org/syntax/podspec.html.
# Run `pod lib lint connect_flutter_plugin.podspec` to validate before publishing.
#

# Load and parse package and Connect configuration
# package = JSON.parse(File.read('package.json'))
# Load and parse pubspec.yaml configuration
pubspec = YAML.load_file('../pubspec.yaml')
connectConfig = JSON.parse(File.read('../automation/ConnectConfig.json'))

# Extract values from configurations
repository = pubspec["repository"]
useRelease = connectConfig["Connect"]["useRelease"]
dependencyName = useRelease ? 'AcousticConnect' : 'AcousticConnectDebug'
iOSVersion = connectConfig["Connect"]["iOSVersion"]

# 2.1.51 floor: same floor as the React Native bridge. The Tealeaf framework in
# 2.1.51 already ships TLFPublicDefinitions.h with the kConfigurableItem* keys
# that ConnectFlutterPlugin.m imports. Open-ended: 2.2.x and newer satisfy it.
# AcousticConnectDebug has 2.1.51; the lowest AcousticConnect (release) match is
# 2.2.2. Connect.iOSVersion in ConnectConfig.json adds a second constraint, so
# an override below the floor fails at `pod install`.
sdkFloor = '>= 2.1.51'
dependencyRequirements = iOSVersion.to_s.empty? ? [sdkFloor] : [sdkFloor, iOSVersion]

# Podspec definition starts here
Pod::Spec.new do |s|
  s.name             = 'connect_flutter_plugin' # Updated name to target
  s.version          = pubspec["version"] # Version from pubspec.yaml
  s.summary          = 'Connect flutter plugin project.' # Keeping target summary
  s.description      = <<-DESC
A new flutter plugin project uses native SDKs and Flutter code to capture user experience.
                       DESC
  s.homepage         = pubspec["homepage"] # Homepage from pubspec.yaml
  s.license          = { :file => '../LICENSE' } # License file location
  s.author           = { 'Your Company' => 'email@example.com' }
  s.platforms        = { :ios => '15.1', :visionos => '1.0' }
  
  # Source configuration with dynamic version tag
  # s.source           = { :git => repository, :tag => s.version }
  s.source           = { :path => '.' }
  # s.preserve_paths   = 'ConnectConfig/**/*'

  # Define source files and preserve paths
  s.source_files     = 'Classes/**/*'
  s.public_header_files = 'Classes/**/*.*h'
  
  # Dependencies
  s.dependency 'Flutter' # Flutter dependency
  s.dependency dependencyName, *dependencyRequirements
  # Optional: Add any additional dependencies here
  
  # AcousticConnectConfig.json holds the defaults ({}). The bundle target builds it before
  # this target; the script then writes the app's ConnectConfig.json into that built
  # bundle, which is later copied into the framework (use_frameworks!) or the app.
  # TARGET_BUILD_DIR, not CONFIGURATION_BUILD_DIR: in an archive the latter holds only a
  # symlink to the bundle.
  s.resource_bundle = {
    'AcousticConnectConfig' => ['AcousticConnectConfig.json'],
  }
  s.script_phase = {
    :name => 'Build Config',
    :script => %("${PODS_TARGET_SRCROOT}/ConnectConfig/Build_Config.rb" "${PODS_ROOT}" "ConnectConfig.json" "${TARGET_BUILD_DIR}/AcousticConnectConfig.bundle/AcousticConnectConfig.json"),
    :execution_position => :before_compile,
    :input_files => ['${TARGET_BUILD_DIR}/AcousticConnectConfig.bundle/AcousticConnectConfig.json'],
    :always_out_of_date => '1',
  }

  # Custom script phase for build config.  Don't think we need it, use launch.json prelaunch task instead
  # s.script_phase = {
  #   name: 'Build Config',
  #   script: %(
  #     "${PODS_TARGET_SRCROOT}/ios/connectConfig/Build_Config.rb" "$PODS_ROOT" "connectConfig.json"
  #   ), 
  #   execution_position: :before_compile,
  # }
end
