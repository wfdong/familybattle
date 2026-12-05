require "xcodeproj"
folder = File.dirname(__FILE__)
project_path = File.join(folder, "FamilyBattle.xcodeproj")
project = Xcodeproj::Project.open(project_path)
app = project.targets.find { |target| target.name == "FamilyBattle" }
tests = project.new_target(:unit_test_bundle, "LocalStoreKitTests", :ios, "15.0")
tests.add_dependency(app)
group = project.main_group.new_group("LocalStoreKitTests", "LocalStoreKitTests")
tests.source_build_phase.add_file_reference(group.new_file("LocalStoreKitTests.swift"))
tests.resources_build_phase.add_file_reference(group.new_file("FamilyBattle.storekit"))
tests.build_configurations.each do |config|
  config.build_settings["GENERATE_INFOPLIST_FILE"] = "YES"
  config.build_settings["PRODUCT_BUNDLE_IDENTIFIER"] = "com.roger.familybattle.localstoretests"
  config.build_settings["SWIFT_VERSION"] = "5.0"
  config.build_settings["PRODUCT_NAME"] = "LocalStoreKitTests"
  config.build_settings["ENABLE_TESTING_SEARCH_PATHS"] = "YES"
  config.build_settings["TEST_HOST"] = "$(BUILT_PRODUCTS_DIR)/FamilyBattle.app/FamilyBattle"
  config.build_settings["BUNDLE_LOADER"] = "$(TEST_HOST)"
end
project.save
scheme = Xcodeproj::XCScheme.new
scheme.add_build_target(app)
scheme.add_test_target(tests)
scheme.set_launch_target(app)
scheme.save_as(project_path, "FamilyBattleLocalStoreKit", true)
