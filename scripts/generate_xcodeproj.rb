#!/usr/bin/env ruby
# Regenerates NezhaCyberDevToolKit.xcodeproj from the source tree.
# The checked-in project is authoritative for day-to-day work; this script
# keeps it reproducible after files move.

require "xcodeproj"

ROOT = File.expand_path("..", __dir__)
PROJECT_PATH = File.join(ROOT, "NezhaCyberDevToolKit.xcodeproj")
SOURCES_ROOT = File.join(ROOT, "Sources/NezhaCyberDevToolKit")
TARGET_NAME = "NezhaCyberDevToolKit"
SOURCE_TARGET = "NezhaCyberDevToolKit"
BUNDLE_ID = "dev.nezha.cyber.devtoolkit"

def add_sources(group, directory, target)
  Dir.children(directory).sort.each do |entry|
    full = File.join(directory, entry)
    if File.directory?(full)
      add_sources(group.new_group(entry, entry), full, target)
    elsif entry.end_with?(".swift")
      reference = group.new_file(entry)
      target.source_build_phase.add_file_reference(reference)
    end
  end
end

project = Xcodeproj::Project.new(PROJECT_PATH)

project.build_configurations.each do |config|
  debug = config.name == "Debug"
  settings = config.build_settings
  settings["MACOSX_DEPLOYMENT_TARGET"] = "13.0"
  settings["SDKROOT"] = "macosx"
  settings["SWIFT_VERSION"] = "5.0"
  settings["CLANG_ENABLE_MODULES"] = "YES"
  settings["CLANG_ENABLE_OBJC_ARC"] = "YES"
  settings["CLANG_ENABLE_OBJC_WEAK"] = "YES"
  settings["ALWAYS_SEARCH_USER_PATHS"] = "NO"
  settings["ENABLE_STRICT_OBJC_MSGSEND"] = "YES"
  settings["GCC_C_LANGUAGE_STANDARD"] = "gnu11"
  settings["SWIFT_OPTIMIZATION_LEVEL"] = debug ? "-Onone" : "-O"
  settings["SWIFT_COMPILATION_MODE"] = debug ? "singlefile" : "wholemodule"
  settings["DEBUG_INFORMATION_FORMAT"] = debug ? "dwarf" : "dwarf-with-dsym"
  settings["GCC_OPTIMIZATION_LEVEL"] = debug ? "0" : "s"
  settings["COPY_PHASE_STRIP"] = "NO"
  settings["ENABLE_NS_ASSERTIONS"] = debug ? "YES" : "NO"
  settings["DEAD_CODE_STRIPPING"] = "YES"
  settings["ONLY_ACTIVE_ARCH"] = "YES" if debug
  settings["SWIFT_ACTIVE_COMPILATION_CONDITIONS"] = "DEBUG" if debug
  settings["ENABLE_TESTABILITY"] = "YES" if debug
end

target = project.new_target(:application, TARGET_NAME, :osx, "13.0")

target.build_configurations.each do |config|
  settings = config.build_settings
  settings["PRODUCT_NAME"] = TARGET_NAME
  settings["PRODUCT_BUNDLE_IDENTIFIER"] = BUNDLE_ID
  settings["INFOPLIST_FILE"] = "Resources/Info.plist"
  settings["CODE_SIGN_ENTITLEMENTS"] = "Resources/NezhaCyberDevToolKit.entitlements"
  settings["CODE_SIGN_STYLE"] = "Automatic"
  settings["CODE_SIGN_IDENTITY"] = "-"
  settings["DEVELOPMENT_TEAM"] = ""
  settings["ENABLE_HARDENED_RUNTIME"] = "YES"
  settings["ENABLE_APP_SANDBOX"] = "NO"
  settings["GENERATE_INFOPLIST_FILE"] = "NO"
  settings["MARKETING_VERSION"] = "1.1.0"
  settings["CURRENT_PROJECT_VERSION"] = "2"
  settings["COMBINE_HIDPI_IMAGES"] = "YES"
  settings["SWIFT_EMIT_LOC_STRINGS"] = "NO"
  settings["ENABLE_USER_SCRIPT_SANDBOXING"] = "NO"
  settings["LD_RUNPATH_SEARCH_PATHS"] = ["$(inherited)", "@executable_path/../Frameworks"]
end

sources_group = project.main_group.new_group("Sources", "Sources")
app_group = sources_group.new_group(SOURCE_TARGET, SOURCE_TARGET)
add_sources(app_group, SOURCES_ROOT, target)

resources_group = project.main_group.new_group("Resources", "Resources")
resources_group.new_file("Info.plist")
resources_group.new_file("NezhaCyberDevToolKit.entitlements")
icon = resources_group.new_file("AppIcon.icns")
target.add_resources([icon])

project.save

scheme = Xcodeproj::XCScheme.new
scheme.add_build_target(target)
scheme.set_launch_target(target)
scheme.save_as(PROJECT_PATH, TARGET_NAME, true)

puts "Generated #{PROJECT_PATH}"
puts "  targets: #{project.targets.map(&:name).join(', ')}"
puts "  sources: #{target.source_build_phase.files.count}"
