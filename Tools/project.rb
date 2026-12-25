# Optional regeneration only. Requires xcodeproj 1.27.0.
require 'xcodeproj'
Dir.chdir File.expand_path('..', __dir__)
project = Xcodeproj::Project.new('RoadMuse.xcodeproj', false, 56)
project.root_object.development_region = 'zh-Hans'
project.root_object.known_regions = ['zh-Hans', 'en', 'Base']
app = project.new_target(:application, 'RoadMuse', :ios, '17.0')
widget = project.new_target(:app_extension, 'RoadMuseWidget', :ios, '17.0')
# Never retain the SDK version from xcodeproj's template.
project.files.select { |ref| ref.path.to_s.end_with?('Foundation.framework') }.each do |ref|
  ref.source_tree = 'SDKROOT'
  ref.path = 'System/Library/Frameworks/Foundation.framework'
end
app.add_dependency(widget)
embed = app.new_copy_files_build_phase('Embed App Extensions')
embed.symbol_dst_subfolder_spec = :plug_ins
embed.add_file_reference(widget.product_reference, true).settings = { 'ATTRIBUTES' => ['RemoveHeadersOnCopy'] }

config = project.main_group.new_group('Config', 'Config')
base = config.new_file('Base.xcconfig')
%w[App.plist Widget.plist RoadMuse.entitlements].each { |f| config.new_file(f) }
project.build_configurations.each do |cfg|
  cfg.base_configuration_reference = base
  cfg.build_settings.update('SDKROOT'=>'iphoneos', 'IPHONEOS_DEPLOYMENT_TARGET'=>'17.0',
                            'SWIFT_VERSION'=>'5.0', 'CLANG_ENABLE_MODULES'=>'YES',
                            'ENABLE_USER_SCRIPT_SANDBOXING'=>'YES')
end

[app, widget].each do |target|
  main = target == app
  target.build_configurations.each do |cfg|
    cfg.build_settings.update({
      'SWIFT_VERSION'=>'5.0', 'SDKROOT'=>'iphoneos', 'SUPPORTED_PLATFORMS'=>'iphoneos iphonesimulator',
      'SUPPORTS_MACCATALYST'=>'NO', 'TARGETED_DEVICE_FAMILY'=>'1', 'IPHONEOS_DEPLOYMENT_TARGET'=>'17.0',
      'PRODUCT_NAME'=>'$(TARGET_NAME)', 'CODE_SIGN_STYLE'=>'Automatic',
      'PRODUCT_BUNDLE_IDENTIFIER'=>main ? '$(ROAD_BUNDLE_ID)' : '$(ROAD_BUNDLE_ID).widget',
      'CODE_SIGN_ENTITLEMENTS'=>'Config/RoadMuse.entitlements',
      'INFOPLIST_FILE'=>main ? 'Config/App.plist' : 'Config/Widget.plist',
      'MARKETING_VERSION'=>'0.1.0', 'CURRENT_PROJECT_VERSION'=>'1',
      'GENERATE_INFOPLIST_FILE'=>'NO', 'SKIP_INSTALL'=>main ? 'NO' : 'YES',
      'LD_RUNPATH_SEARCH_PATHS'=>main ? ['$(inherited)', '@executable_path/Frameworks'] :
        ['$(inherited)', '@executable_path/Frameworks', '@executable_path/../../Frameworks']
    })
    cfg.build_settings['APPLICATION_EXTENSION_API_ONLY'] = 'YES' unless main
    cfg.build_settings['ASSETCATALOG_COMPILER_APPICON_NAME'] = 'AppIcon' if main
  end
end

{'App'=>[app], 'Shared'=>[app,widget], 'Widget'=>[widget]}.each do |dir, targets|
  group = project.main_group.new_group(dir,dir)
  Dir.glob("#{dir}/*.swift").sort.each do |path|
    ref = group.new_file(File.basename(path))
    targets.each { |target| target.source_build_phase.add_file_reference(ref) }
  end
end

resources = project.main_group.new_group('Resources', 'Resources')
['Assets.xcassets', 'PrivacyInfo.xcprivacy'].each do |file|
  app.resources_build_phase.add_file_reference(resources.new_file(file))
end
%w[Artwork Sounds].each do |dir|
  group = resources.new_group(dir,dir)
  Dir.glob("Resources/#{dir}/*").sort.each do |path|
    ref = group.new_file(File.basename(path))
    app.resources_build_phase.add_file_reference(ref)
    widget.resources_build_phase.add_file_reference(ref) if dir == 'Artwork' && !path.end_with?('/icon.png')
  end
end
project.root_object.attributes['TargetAttributes'] = [app, widget].map { |target|
  [target.uuid, { 'ProvisioningStyle'=>'Automatic', 'SystemCapabilities'=>{
    'com.apple.ApplicationGroups.iOS'=>{'enabled'=>1}
  }}]
}.to_h
ui = project.new_target(:ui_test_bundle, 'RoadMuseUITests', :ios, '17.0')
ui.add_dependency(app)
ui.source_build_phase.add_file_reference(project.main_group.new_group('Tests','Tests').new_file('RoadMuseUITests.swift'))
ui.build_configurations.each do |cfg|
  cfg.build_settings.update('TEST_TARGET_NAME'=>'RoadMuse','GENERATE_INFOPLIST_FILE'=>'YES',
    'PRODUCT_BUNDLE_IDENTIFIER'=>'$(ROAD_BUNDLE_ID).uitests', 'SWIFT_VERSION'=>'5.0',
    'TARGETED_DEVICE_FAMILY'=>'1', 'CODE_SIGN_STYLE'=>'Automatic')
end
project.files.select { |ref| ref.path.to_s.end_with?('Foundation.framework') }.each do |ref|
  ref.source_tree = 'SDKROOT'
  ref.path = 'System/Library/Frameworks/Foundation.framework'
end
project.save
scheme = Xcodeproj::XCScheme.new
scheme.configure_with_targets(app, ui, launch_target: true)
scheme.save_as(project.path, 'RoadMuse', true)
