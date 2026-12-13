# Regenerates Loki.xcodeproj (maintainer tool; needs `gem install xcodeproj`).
# Usage: ruby scripts/generate-project.rb .
require 'xcodeproj'
root = ARGV[0] || File.expand_path('..', __dir__)
Dir.chdir(root)
path = 'Loki.xcodeproj'
FileUtils.rm_rf(path)
project = Xcodeproj::Project.new(path)
project.root_object.attributes['LastSwiftUpdateCheck'] = '1600'
project.root_object.attributes['LastUpgradeCheck'] = '1600'
project.root_object.development_region = 'en'
project.root_object.known_regions = ['en', 'Base']

app = project.new_target(:application, 'Loki', :ios, '17.0')
tests = project.new_target(:unit_test_bundle, 'LokiTests', :ios, '17.0')
tests.add_dependency(app)
widgets = project.new_target(:app_extension, 'LokiWidgets', :ios, '17.0')
app.add_dependency(widgets)

project.root_object.attributes['TargetAttributes'] = {
  app.uuid => { 'CreatedOnToolsVersion' => '16.0' },
  tests.uuid => { 'CreatedOnToolsVersion' => '16.0', 'TestTargetID' => app.uuid },
  widgets.uuid => { 'CreatedOnToolsVersion' => '16.0' },
}

def add_dir(project, parent_group, dir, target, skip_resources: false)
  group = parent_group.new_group(File.basename(dir), File.basename(dir))
  Dir.children(dir).sort.each do |child|
    full = File.join(dir, child)
    if child.end_with?('.xcassets')
      ref = group.new_reference(child)
      target.resources_build_phase.add_file_reference(ref)
    elsif File.directory?(full)
      add_dir(project, group, full, target)
    elsif child.end_with?('.swift')
      ref = group.new_reference(child)
      target.source_build_phase.add_file_reference(ref)
    elsif child.end_with?('.gpx')
      ref = group.new_reference(child)
      target.resources_build_phase.add_file_reference(ref)
    elsif child == 'Info.plist'
      group.new_reference(child)
    end
  end
  group
end

add_dir(project, project.main_group, 'Loki', app)
add_dir(project, project.main_group, 'LokiTests', tests)
add_dir(project, project.main_group, 'LokiWidgets', widgets)

# The Live Activity attributes are compiled into both the app and the widget.
shared = project.main_group['Loki']['Shared']
shared.files.each { |f| widgets.source_build_phase.add_file_reference(f) }

# Embed the widget extension in the app.
embed = app.new_copy_files_build_phase('Embed Foundation Extensions')
embed.symbol_dst_subfolder_spec = :plug_ins
bf = embed.add_file_reference(widgets.product_reference)
bf.settings = { 'ATTRIBUTES' => ['RemoveHeadersOnCopy'] }

# Signing comes from Config/Signing.xcconfig (+ the git-ignored Config/Local.xcconfig).
config_group = project.main_group.new_group('Config', 'Config')
signing_ref = config_group.new_reference('Signing.xcconfig')
config_group.new_reference('Local.xcconfig.example')
[app, tests, widgets].each do |t|
  t.build_configurations.each { |c| c.base_configuration_reference = signing_ref }
end
project.main_group.new_reference('README.md')

app.build_configurations.each do |c|
  s = c.build_settings
  s['PRODUCT_NAME'] = '$(TARGET_NAME)'
  s['PRODUCT_BUNDLE_IDENTIFIER'] = '$(LOKI_BUNDLE_ID)'
  s['INFOPLIST_FILE'] = 'Loki/Info.plist'
  s['GENERATE_INFOPLIST_FILE'] = 'NO'
  s['ASSETCATALOG_COMPILER_APPICON_NAME'] = 'AppIcon'
  s['ASSETCATALOG_COMPILER_GLOBAL_ACCENT_COLOR_NAME'] = 'AccentColor'
  s['TARGETED_DEVICE_FAMILY'] = '1'
  s['IPHONEOS_DEPLOYMENT_TARGET'] = '17.0'
  s['SWIFT_VERSION'] = '5.0'
  s['SWIFT_STRICT_CONCURRENCY'] = 'minimal'
  s['MARKETING_VERSION'] = '1.0'
  s['CURRENT_PROJECT_VERSION'] = '1'
  s['ENABLE_PREVIEWS'] = 'YES'
  s['SUPPORTED_PLATFORMS'] = 'iphoneos iphonesimulator'
  s['SUPPORTS_MACCATALYST'] = 'NO'
  s['SUPPORTS_MAC_DESIGNED_FOR_IPHONE_IPAD'] = 'NO'
  s['LD_RUNPATH_SEARCH_PATHS'] = ['$(inherited)', '@executable_path/Frameworks']
  # idevice (whole-iPhone engine). Absent folders only produce a warning; the
  # Swift code compiles the engine out when the module can't be imported.
  s['SWIFT_INCLUDE_PATHS'] = ['$(inherited)', '$(PROJECT_DIR)/Vendor/idevice/include']
  s['HEADER_SEARCH_PATHS'] = ['$(inherited)', '$(PROJECT_DIR)/Vendor/idevice/include']
  s['LIBRARY_SEARCH_PATHS[sdk=iphoneos*]'] = ['$(inherited)', '$(PROJECT_DIR)/Vendor/idevice/ios']
  s['LIBRARY_SEARCH_PATHS[sdk=iphonesimulator*]'] = ['$(inherited)', '$(PROJECT_DIR)/Vendor/idevice/sim']
  s['EXCLUDED_ARCHS[sdk=iphonesimulator*]'] = 'x86_64'
end

tests.build_configurations.each do |c|
  s = c.build_settings
  s['PRODUCT_NAME'] = '$(TARGET_NAME)'
  s['PRODUCT_BUNDLE_IDENTIFIER'] = '$(LOKI_BUNDLE_ID).tests'
  s['GENERATE_INFOPLIST_FILE'] = 'YES'
  s['IPHONEOS_DEPLOYMENT_TARGET'] = '17.0'
  s['SWIFT_VERSION'] = '5.0'
  s['SWIFT_STRICT_CONCURRENCY'] = 'minimal'
  s['TARGETED_DEVICE_FAMILY'] = '1'
  s['TEST_HOST'] = '$(BUILT_PRODUCTS_DIR)/Loki.app/$(BUNDLE_EXECUTABLE_FOLDER_PATH)/Loki'
  s['BUNDLE_LOADER'] = '$(TEST_HOST)'
  s['SWIFT_INCLUDE_PATHS'] = ['$(inherited)', '$(PROJECT_DIR)/Vendor/idevice/include']
  s['EXCLUDED_ARCHS[sdk=iphonesimulator*]'] = 'x86_64'
end

widgets.build_configurations.each do |c|
  s = c.build_settings
  s['PRODUCT_NAME'] = '$(TARGET_NAME)'
  s['PRODUCT_BUNDLE_IDENTIFIER'] = '$(LOKI_BUNDLE_ID).widgets'
  s['INFOPLIST_FILE'] = 'LokiWidgets/Info.plist'
  s['GENERATE_INFOPLIST_FILE'] = 'NO'
  s['IPHONEOS_DEPLOYMENT_TARGET'] = '17.0'
  s['SWIFT_VERSION'] = '5.0'
  s['SWIFT_STRICT_CONCURRENCY'] = 'minimal'
  s['TARGETED_DEVICE_FAMILY'] = '1'
  s['MARKETING_VERSION'] = '1.0'
  s['CURRENT_PROJECT_VERSION'] = '1'
  s['SKIP_INSTALL'] = 'YES'
  s['APPLICATION_EXTENSION_API_ONLY'] = 'YES'
  s['ENABLE_PREVIEWS'] = 'YES'
  s['LD_RUNPATH_SEARCH_PATHS'] = ['$(inherited)', '@executable_path/Frameworks', '@executable_path/../../Frameworks']
  s['EXCLUDED_ARCHS[sdk=iphonesimulator*]'] = 'x86_64'
end

project.build_configurations.each do |c|
  c.build_settings['SWIFT_VERSION'] = '5.0'
  c.build_settings['IPHONEOS_DEPLOYMENT_TARGET'] = '17.0'
end

[app, tests, widgets].each do |t|
  t.frameworks_build_phase.files.to_a.each { |bf| ref = bf.file_ref; bf.remove_from_project; ref.remove_from_project if ref && ref.referrers.empty? }
end
project.files.select { |f| f.path.to_s.include?('.sdk/') }.each(&:remove_from_project)
fw = project.main_group.children.find { |g| g.display_name == 'Frameworks' }
fw.remove_from_project if fw
project.save

scheme = Xcodeproj::XCScheme.new
scheme.configure_with_targets(app, tests, launch_target: true)
scheme.launch_action.allow_location_simulation = true
scheme.test_action.code_coverage_enabled = true
scheme.save_as(path, 'Loki', true)
puts "ok"
