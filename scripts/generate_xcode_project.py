#!/usr/bin/env python3
"""Generate Tempani.xcodeproj/project.pbxproj for the Tempani iOS app."""

from __future__ import annotations

import os
import uuid
from pathlib import Path

ROOT = Path("/workspace/Tempani")
SRC = ROOT / "Tempani"
PROJECT = ROOT / "Tempani.xcodeproj"
PROJECT.mkdir(parents=True, exist_ok=True)

def uid() -> str:
    return uuid.uuid4().hex[:24].upper()

# Collect source files
swift_files = sorted(SRC.rglob("*.swift"))
font_files = sorted((SRC / "Resources" / "Fonts").glob("*.ttf"))
asset_dirs = [SRC / "Resources" / "Assets.xcassets"]
plist = SRC / "Info.plist"
entitlements = SRC / "Tempani.entitlements"
xcconfig_files = [
    ROOT / "Config" / "Debug.xcconfig",
    ROOT / "Config" / "Release.xcconfig",
    ROOT / "Config" / "Shared.xcconfig",
]
test_files = sorted((ROOT / "TempaniTests").rglob("*.swift")) if (ROOT / "TempaniTests").exists() else []

# IDs
project_id = uid()
main_group = uid()
products_group = uid()
sources_group = uid()
resources_group = uid()
fonts_group = uid()
config_group = uid()
tests_group = uid()
app_target = uid()
tests_target = uid()
app_product = uid()
tests_product = uid()
sources_phase = uid()
resources_phase = uid()
frameworks_phase = uid()
test_sources_phase = uid()
test_frameworks_phase = uid()
project_config_list = uid()
target_config_list = uid()
tests_config_list = uid()
debug_project = uid()
release_project = uid()
debug_target = uid()
release_target = uid()
debug_tests = uid()
release_tests = uid()
target_attr = uid()

file_refs: dict[Path, str] = {}
build_files: dict[Path, str] = {}

for f in swift_files + font_files + asset_dirs + [plist, entitlements] + xcconfig_files + test_files:
    if f and f.exists():
        file_refs[f] = uid()
        build_files[f] = uid()

# Build hierarchical groups for Swift under Tempani/
def rel(p: Path) -> str:
    return str(p.relative_to(ROOT))

# Create folder groups
folder_groups: dict[str, str] = {}
folder_children: dict[str, list[str]] = {}

def ensure_group(parts: tuple[str, ...]) -> str:
    key = "/".join(parts)
    if key in folder_groups:
        return folder_groups[key]
    gid = uid()
    folder_groups[key] = gid
    folder_children[key] = []
    if len(parts) > 1:
        parent = ensure_group(parts[:-1])
        parent_key = "/".join(parts[:-1])
        folder_children[parent_key].append(gid)
    return gid

# Root source group "Tempani"
tempani_group_key = "Tempani"
folder_groups[tempani_group_key] = sources_group
folder_children[tempani_group_key] = []

for f in swift_files:
    rel_path = f.relative_to(SRC)
    parts = ("Tempani",) + rel_path.parts[:-1]
    if len(parts) > 1:
        gid = ensure_group(parts)
        folder_children["/".join(parts)].append(file_refs[f])
    else:
        folder_children["Tempani"].append(file_refs[f])

# Resources group
folder_children["Tempani"].append(resources_group)

lines: list[str] = []
lines.append("// !$*UTF8*$!")
lines.append("{")
lines.append("\tarchiveVersion = 1;")
lines.append("\tclasses = {};")
lines.append("\tobjectVersion = 56;")
lines.append("\tobjects = {")
lines.append("")

# PBXBuildFile
lines.append("/* Begin PBXBuildFile section */")
for f in swift_files:
    lines.append(f"\t\t{build_files[f]} /* {f.name} in Sources */ = {{isa = PBXBuildFile; fileRef = {file_refs[f]} /* {f.name} */; }};")
for f in font_files:
    lines.append(f"\t\t{build_files[f]} /* {f.name} in Resources */ = {{isa = PBXBuildFile; fileRef = {file_refs[f]} /* {f.name} */; }};")
for f in asset_dirs:
    lines.append(f"\t\t{build_files[f]} /* Assets.xcassets in Resources */ = {{isa = PBXBuildFile; fileRef = {file_refs[f]} /* Assets.xcassets */; }};")
for f in test_files:
    lines.append(f"\t\t{build_files[f]} /* {f.name} in Sources */ = {{isa = PBXBuildFile; fileRef = {file_refs[f]} /* {f.name} */; }};")
lines.append("/* End PBXBuildFile section */")
lines.append("")

# PBXFileReference
lines.append("/* Begin PBXFileReference section */")
lines.append(f"\t\t{app_product} /* Tempani.app */ = {{isa = PBXFileReference; explicitFileType = wrapper.application; includeInIndex = 0; path = Tempani.app; sourceTree = BUILT_PRODUCTS_DIR; }};")
lines.append(f"\t\t{tests_product} /* TempaniTests.xctest */ = {{isa = PBXFileReference; explicitFileType = wrapper.cfbundle; includeInIndex = 0; path = TempaniTests.xctest; sourceTree = BUILT_PRODUCTS_DIR; }};")
for f in swift_files + test_files:
    lines.append(f"\t\t{file_refs[f]} /* {f.name} */ = {{isa = PBXFileReference; lastKnownFileType = sourcecode.swift; path = {f.name}; sourceTree = \"<group>\"; }};")
for f in font_files:
    lines.append(f"\t\t{file_refs[f]} /* {f.name} */ = {{isa = PBXFileReference; lastKnownFileType = file; path = {f.name}; sourceTree = \"<group>\"; }};")
for f in asset_dirs:
    lines.append(f"\t\t{file_refs[f]} /* Assets.xcassets */ = {{isa = PBXFileReference; lastKnownFileType = folder.assetcatalog; path = Assets.xcassets; sourceTree = \"<group>\"; }};")
if plist.exists():
    lines.append(f"\t\t{file_refs[plist]} /* Info.plist */ = {{isa = PBXFileReference; lastKnownFileType = text.plist.xml; path = Info.plist; sourceTree = \"<group>\"; }};")
if entitlements.exists():
    lines.append(f"\t\t{file_refs[entitlements]} /* Tempani.entitlements */ = {{isa = PBXFileReference; lastKnownFileType = text.plist.entitlements; path = Tempani.entitlements; sourceTree = \"<group>\"; }};")
for f in xcconfig_files:
    if f.exists():
        lines.append(f"\t\t{file_refs[f]} /* {f.name} */ = {{isa = PBXFileReference; lastKnownFileType = text.xcconfig; path = {f.name}; sourceTree = \"<group>\"; }};")
lines.append("/* End PBXFileReference section */")
lines.append("")

# Frameworks placeholders
lines.append("/* Begin PBXFrameworksBuildPhase section */")
lines.append(f"\t\t{frameworks_phase} /* Frameworks */ = {{")
lines.append("\t\t\tisa = PBXFrameworksBuildPhase;")
lines.append("\t\t\tbuildActionMask = 2147483647;")
lines.append("\t\t\tfiles = (")
lines.append("\t\t\t);")
lines.append("\t\t\trunOnlyForDeploymentPostprocessing = 0;")
lines.append("\t\t};")
lines.append(f"\t\t{test_frameworks_phase} /* Frameworks */ = {{")
lines.append("\t\t\tisa = PBXFrameworksBuildPhase;")
lines.append("\t\t\tbuildActionMask = 2147483647;")
lines.append("\t\t\tfiles = (")
lines.append("\t\t\t);")
lines.append("\t\t\trunOnlyForDeploymentPostprocessing = 0;")
lines.append("\t\t};")
lines.append("/* End PBXFrameworksBuildPhase section */")
lines.append("")

# Groups - need nested structure with correct paths
# Rebuild: map directory -> list of (child_id, is_group)
# For file refs in nested dirs, path should be just filename and group path is the folder name.

lines.append("/* Begin PBXGroup section */")
lines.append(f"\t\t{main_group} = {{")
lines.append("\t\t\tisa = PBXGroup;")
lines.append("\t\t\tchildren = (")
lines.append(f"\t\t\t\t{sources_group} /* Tempani */,")
lines.append(f"\t\t\t\t{tests_group} /* TempaniTests */,")
lines.append(f"\t\t\t\t{config_group} /* Config */,")
lines.append(f"\t\t\t\t{products_group} /* Products */,")
lines.append("\t\t\t);")
lines.append("\t\t\tsourceTree = \"<group>\";")
lines.append("\t\t};")

lines.append(f"\t\t{products_group} /* Products */ = {{")
lines.append("\t\t\tisa = PBXGroup;")
lines.append("\t\t\tchildren = (")
lines.append(f"\t\t\t\t{app_product} /* Tempani.app */,")
lines.append(f"\t\t\t\t{tests_product} /* TempaniTests.xctest */,")
lines.append("\t\t\t);")
lines.append("\t\t\tname = Products;")
lines.append("\t\t\tsourceTree = \"<group>\";")
lines.append("\t\t};")

# Emit all folder groups
for key, gid in sorted(folder_groups.items(), key=lambda x: x[0]):
    name = key.split("/")[-1]
    path = name
    children = folder_children.get(key, [])
    # Also add plist/entitlements/assets/fonts to Resources
    if key == "Tempani/Resources":
        children = list(children)
        children.append(fonts_group)
        if asset_dirs[0] in file_refs:
            children.append(file_refs[asset_dirs[0]])
    if key == "Tempani":
        children = list(children)
        if plist.exists():
            children.append(file_refs[plist])
        if entitlements.exists():
            children.append(file_refs[entitlements])

    lines.append(f"\t\t{gid} /* {name} */ = {{")
    lines.append("\t\t\tisa = PBXGroup;")
    lines.append("\t\t\tchildren = (")
    for child in children:
        # find comment
        comment = child
        for f, fid in file_refs.items():
            if fid == child:
                comment = f"{child} /* {f.name} */"
                break
        for k2, gid2 in folder_groups.items():
            if gid2 == child:
                comment = f"{child} /* {k2.split('/')[-1]} */"
                break
        if child == fonts_group:
            comment = f"{fonts_group} /* Fonts */"
        if child == resources_group:
            comment = f"{resources_group} /* Resources */"
        lines.append(f"\t\t\t\t{comment},")
    lines.append("\t\t\t);")
    lines.append(f"\t\t\tpath = {path};")
    lines.append("\t\t\tsourceTree = \"<group>\";")
    lines.append("\t\t};")

# Fonts group
lines.append(f"\t\t{fonts_group} /* Fonts */ = {{")
lines.append("\t\t\tisa = PBXGroup;")
lines.append("\t\t\tchildren = (")
for f in font_files:
    lines.append(f"\t\t\t\t{file_refs[f]} /* {f.name} */,")
lines.append("\t\t\t);")
lines.append("\t\t\tpath = Fonts;")
lines.append("\t\t\tsourceTree = \"<group>\";")
lines.append("\t\t};")

# Resources group if not already created via folder_groups
if "Tempani/Resources" not in folder_groups:
    lines.append(f"\t\t{resources_group} /* Resources */ = {{")
    lines.append("\t\t\tisa = PBXGroup;")
    lines.append("\t\t\tchildren = (")
    lines.append(f"\t\t\t\t{fonts_group} /* Fonts */,")
    if asset_dirs[0] in file_refs:
        lines.append(f"\t\t\t\t{file_refs[asset_dirs[0]]} /* Assets.xcassets */,")
    lines.append("\t\t\t);")
    lines.append("\t\t\tpath = Resources;")
    lines.append("\t\t\tsourceTree = \"<group>\";")
    lines.append("\t\t};")

# Config group
lines.append(f"\t\t{config_group} /* Config */ = {{")
lines.append("\t\t\tisa = PBXGroup;")
lines.append("\t\t\tchildren = (")
for f in xcconfig_files:
    if f.exists():
        lines.append(f"\t\t\t\t{file_refs[f]} /* {f.name} */,")
lines.append("\t\t\t);")
lines.append("\t\t\tpath = Config;")
lines.append("\t\t\tsourceTree = \"<group>\";")
lines.append("\t\t};")

# Tests group
lines.append(f"\t\t{tests_group} /* TempaniTests */ = {{")
lines.append("\t\t\tisa = PBXGroup;")
lines.append("\t\t\tchildren = (")
for f in test_files:
    lines.append(f"\t\t\t\t{file_refs[f]} /* {f.name} */,")
lines.append("\t\t\t);")
lines.append("\t\t\tpath = TempaniTests;")
lines.append("\t\t\tsourceTree = \"<group>\";")
lines.append("\t\t};")

lines.append("/* End PBXGroup section */")
lines.append("")

# Native targets
lines.append("/* Begin PBXNativeTarget section */")
lines.append(f"\t\t{app_target} /* Tempani */ = {{")
lines.append("\t\t\tisa = PBXNativeTarget;")
lines.append("\t\t\tbuildConfigurationList = " + target_config_list + " /* Build configuration list for PBXNativeTarget \"Tempani\" */;")
lines.append("\t\t\tbuildPhases = (")
lines.append(f"\t\t\t\t{sources_phase} /* Sources */,")
lines.append(f"\t\t\t\t{frameworks_phase} /* Frameworks */,")
lines.append(f"\t\t\t\t{resources_phase} /* Resources */,")
lines.append("\t\t\t);")
lines.append("\t\t\tbuildRules = (")
lines.append("\t\t\t);")
lines.append("\t\t\tdependencies = (")
lines.append("\t\t\t);")
lines.append("\t\t\tname = Tempani;")
lines.append("\t\t\tproductName = Tempani;")
lines.append(f"\t\t\tproductReference = {app_product} /* Tempani.app */;")
lines.append("\t\t\tproductType = \"com.apple.product-type.application\";")
lines.append("\t\t};")
lines.append(f"\t\t{tests_target} /* TempaniTests */ = {{")
lines.append("\t\t\tisa = PBXNativeTarget;")
lines.append("\t\t\tbuildConfigurationList = " + tests_config_list + " /* Build configuration list for PBXNativeTarget \"TempaniTests\" */;")
lines.append("\t\t\tbuildPhases = (")
lines.append(f"\t\t\t\t{test_sources_phase} /* Sources */,")
lines.append(f"\t\t\t\t{test_frameworks_phase} /* Frameworks */,")
lines.append("\t\t\t);")
lines.append("\t\t\tbuildRules = (")
lines.append("\t\t\t);")
lines.append("\t\t\tdependencies = (")
lines.append("\t\t\t);")
lines.append("\t\t\tname = TempaniTests;")
lines.append("\t\t\tproductName = TempaniTests;")
lines.append(f"\t\t\tproductReference = {tests_product} /* TempaniTests.xctest */;")
lines.append("\t\t\tproductType = \"com.apple.product-type.bundle.unit-test\";")
lines.append("\t\t};")
lines.append("/* End PBXNativeTarget section */")
lines.append("")

# Project
lines.append("/* Begin PBXProject section */")
lines.append(f"\t\t{project_id} /* Project object */ = {{")
lines.append("\t\t\tisa = PBXProject;")
lines.append("\t\t\tattributes = {")
lines.append("\t\t\t\tBuildIndependentTargetsInParallel = 1;")
lines.append("\t\t\t\tLastSwiftUpdateCheck = 1600;")
lines.append("\t\t\t\tLastUpgradeCheck = 1600;")
lines.append("\t\t\t\tTargetAttributes = {")
lines.append(f"\t\t\t\t\t{app_target} = {{")
lines.append("\t\t\t\t\t\tCreatedOnToolsVersion = 16.0;")
lines.append("\t\t\t\t\t};")
lines.append(f"\t\t\t\t\t{tests_target} = {{")
lines.append("\t\t\t\t\t\tCreatedOnToolsVersion = 16.0;")
lines.append("\t\t\t\t\t\tTestTargetID = " + app_target + ";")
lines.append("\t\t\t\t\t};")
lines.append("\t\t\t\t};")
lines.append("\t\t\t};")
lines.append(f"\t\t\tbuildConfigurationList = {project_config_list} /* Build configuration list for PBXProject \"Tempani\" */;")
lines.append("\t\t\tcompatibilityVersion = \"Xcode 15.0\";")
lines.append("\t\t\tdevelopmentRegion = en;")
lines.append("\t\t\thasScannedForEncodings = 0;")
lines.append("\t\t\tknownRegions = (")
lines.append("\t\t\t\ten,")
lines.append("\t\t\t\tBase,")
lines.append("\t\t\t);")
lines.append(f"\t\t\tmainGroup = {main_group};")
lines.append(f"\t\t\tproductRefGroup = {products_group} /* Products */;")
lines.append("\t\t\tprojectDirPath = \"\";")
lines.append("\t\t\tprojectRoot = \"\";")
lines.append("\t\t\ttargets = (")
lines.append(f"\t\t\t\t{app_target} /* Tempani */,")
lines.append(f"\t\t\t\t{tests_target} /* TempaniTests */,")
lines.append("\t\t\t);")
lines.append("\t\t};")
lines.append("/* End PBXProject section */")
lines.append("")

# Resources
lines.append("/* Begin PBXResourcesBuildPhase section */")
lines.append(f"\t\t{resources_phase} /* Resources */ = {{")
lines.append("\t\t\tisa = PBXResourcesBuildPhase;")
lines.append("\t\t\tbuildActionMask = 2147483647;")
lines.append("\t\t\tfiles = (")
for f in font_files:
    lines.append(f"\t\t\t\t{build_files[f]} /* {f.name} in Resources */,")
for f in asset_dirs:
    lines.append(f"\t\t\t\t{build_files[f]} /* Assets.xcassets in Resources */,")
lines.append("\t\t\t);")
lines.append("\t\t\trunOnlyForDeploymentPostprocessing = 0;")
lines.append("\t\t};")
lines.append("/* End PBXResourcesBuildPhase section */")
lines.append("")

# Sources
lines.append("/* Begin PBXSourcesBuildPhase section */")
lines.append(f"\t\t{sources_phase} /* Sources */ = {{")
lines.append("\t\t\tisa = PBXSourcesBuildPhase;")
lines.append("\t\t\tbuildActionMask = 2147483647;")
lines.append("\t\t\tfiles = (")
for f in swift_files:
    lines.append(f"\t\t\t\t{build_files[f]} /* {f.name} in Sources */,")
lines.append("\t\t\t);")
lines.append("\t\t\trunOnlyForDeploymentPostprocessing = 0;")
lines.append("\t\t};")
lines.append(f"\t\t{test_sources_phase} /* Sources */ = {{")
lines.append("\t\t\tisa = PBXSourcesBuildPhase;")
lines.append("\t\t\tbuildActionMask = 2147483647;")
lines.append("\t\t\tfiles = (")
for f in test_files:
    lines.append(f"\t\t\t\t{build_files[f]} /* {f.name} in Sources */,")
lines.append("\t\t\t);")
lines.append("\t\t\trunOnlyForDeploymentPostprocessing = 0;")
lines.append("\t\t};")
lines.append("/* End PBXSourcesBuildPhase section */")
lines.append("")

# XCBuildConfiguration
shared_target_settings = f"""
				ASSETCATALOG_COMPILER_APPICON_NAME = AppIcon;
				ASSETCATALOG_COMPILER_GLOBAL_ACCENT_COLOR_NAME = AccentColor;
				CODE_SIGN_ENTITLEMENTS = Tempani/Tempani.entitlements;
				CODE_SIGN_STYLE = Automatic;
				CURRENT_PROJECT_VERSION = 1;
				DEVELOPMENT_TEAM = "";
				ENABLE_PREVIEWS = YES;
				GENERATE_INFOPLIST_FILE = NO;
				INFOPLIST_FILE = Tempani/Info.plist;
				INFOPLIST_KEY_CFBundleDisplayName = Tempani;
				INFOPLIST_KEY_UIApplicationSceneManifest_Generation = YES;
				INFOPLIST_KEY_UILaunchScreen_Generation = YES;
				INFOPLIST_KEY_UISupportedInterfaceOrientations = UIInterfaceOrientationPortrait;
				LD_RUNPATH_SEARCH_PATHS = (
					"$(inherited)",
					"@executable_path/Frameworks",
				);
				MARKETING_VERSION = 1.0.0;
				PRODUCT_BUNDLE_IDENTIFIER = com.tempani.ios;
				PRODUCT_NAME = "$(TARGET_NAME)";
				SUPPORTED_PLATFORMS = "iphoneos iphonesimulator";
				SUPPORTS_MACCATALYST = NO;
				SWIFT_EMIT_LOC_STRINGS = YES;
				SWIFT_VERSION = 5.0;
				TARGETED_DEVICE_FAMILY = "1,2";
"""

lines.append("/* Begin XCBuildConfiguration section */")
lines.append(f"\t\t{debug_project} /* Debug */ = {{")
lines.append("\t\t\tisa = XCBuildConfiguration;")
if (ROOT / "Config" / "Debug.xcconfig").exists():
    lines.append(f"\t\t\tbaseConfigurationReference = {file_refs[ROOT / 'Config' / 'Debug.xcconfig']} /* Debug.xcconfig */;")
lines.append("\t\t\tbuildSettings = {")
lines.append("\t\t\t\tALWAYS_SEARCH_USER_PATHS = NO;")
lines.append("\t\t\t\tCLANG_ENABLE_MODULES = YES;")
lines.append("\t\t\t\tCLANG_ENABLE_OBJC_ARC = YES;")
lines.append("\t\t\t\tCOPY_PHASE_STRIP = NO;")
lines.append("\t\t\t\tDEBUG_INFORMATION_FORMAT = dwarf;")
lines.append("\t\t\t\tENABLE_TESTABILITY = YES;")
lines.append("\t\t\t\tGCC_DYNAMIC_NO_PIC = NO;")
lines.append("\t\t\t\tIPHONEOS_DEPLOYMENT_TARGET = 17.0;")
lines.append("\t\t\t\tONLY_ACTIVE_ARCH = YES;")
lines.append("\t\t\t\tSDKROOT = iphoneos;")
lines.append("\t\t\t\tSWIFT_ACTIVE_COMPILATION_CONDITIONS = \"DEBUG $(inherited)\";")
lines.append("\t\t\t\tSWIFT_OPTIMIZATION_LEVEL = \"-Onone\";")
lines.append("\t\t\t};")
lines.append("\t\t\tname = Debug;")
lines.append("\t\t};")

lines.append(f"\t\t{release_project} /* Release */ = {{")
lines.append("\t\t\tisa = XCBuildConfiguration;")
if (ROOT / "Config" / "Release.xcconfig").exists():
    lines.append(f"\t\t\tbaseConfigurationReference = {file_refs[ROOT / 'Config' / 'Release.xcconfig']} /* Release.xcconfig */;")
lines.append("\t\t\tbuildSettings = {")
lines.append("\t\t\t\tALWAYS_SEARCH_USER_PATHS = NO;")
lines.append("\t\t\t\tCLANG_ENABLE_MODULES = YES;")
lines.append("\t\t\t\tCLANG_ENABLE_OBJC_ARC = YES;")
lines.append("\t\t\t\tCOPY_PHASE_STRIP = NO;")
lines.append("\t\t\t\tDEBUG_INFORMATION_FORMAT = \"dwarf-with-dsym\";")
lines.append("\t\t\t\tIPHONEOS_DEPLOYMENT_TARGET = 17.0;")
lines.append("\t\t\t\tSDKROOT = iphoneos;")
lines.append("\t\t\t\tSWIFT_COMPILATION_MODE = wholemodule;")
lines.append("\t\t\t\tVALIDATE_PRODUCT = YES;")
lines.append("\t\t\t};")
lines.append("\t\t\tname = Release;")
lines.append("\t\t};")

for cfg_id, name in [(debug_target, "Debug"), (release_target, "Release")]:
    lines.append(f"\t\t{cfg_id} /* {name} */ = {{")
    lines.append("\t\t\tisa = XCBuildConfiguration;")
    lines.append("\t\t\tbuildSettings = {" + shared_target_settings)
    lines.append("\t\t\t};")
    lines.append(f"\t\t\tname = {name};")
    lines.append("\t\t};")

for cfg_id, name in [(debug_tests, "Debug"), (release_tests, "Release")]:
    lines.append(f"\t\t{cfg_id} /* {name} */ = {{")
    lines.append("\t\t\tisa = XCBuildConfiguration;")
    lines.append("\t\t\tbuildSettings = {")
    lines.append("\t\t\t\tBUNDLE_LOADER = \"$(TEST_HOST)\";")
    lines.append("\t\t\t\tCODE_SIGN_STYLE = Automatic;")
    lines.append("\t\t\t\tCURRENT_PROJECT_VERSION = 1;")
    lines.append("\t\t\t\tGENERATE_INFOPLIST_FILE = YES;")
    lines.append("\t\t\t\tIPHONEOS_DEPLOYMENT_TARGET = 17.0;")
    lines.append("\t\t\t\tMARKETING_VERSION = 1.0;")
    lines.append("\t\t\t\tPRODUCT_BUNDLE_IDENTIFIER = com.tempani.ios.tests;")
    lines.append("\t\t\t\tPRODUCT_NAME = \"$(TARGET_NAME)\";")
    lines.append("\t\t\t\tSWIFT_VERSION = 5.0;")
    lines.append("\t\t\t\tTARGETED_DEVICE_FAMILY = \"1,2\";")
    lines.append(f"\t\t\t\tTEST_HOST = \"$(BUILT_PRODUCTS_DIR)/Tempani.app/$(BUNDLE_EXECUTABLE_FOLDER_PATH)/Tempani\";")
    lines.append("\t\t\t};")
    lines.append(f"\t\t\tname = {name};")
    lines.append("\t\t};")

lines.append("/* End XCBuildConfiguration section */")
lines.append("")

lines.append("/* Begin XCConfigurationList section */")
lines.append(f"\t\t{project_config_list} /* Build configuration list for PBXProject \"Tempani\" */ = {{")
lines.append("\t\t\tisa = XCConfigurationList;")
lines.append("\t\t\tbuildConfigurations = (")
lines.append(f"\t\t\t\t{debug_project} /* Debug */,")
lines.append(f"\t\t\t\t{release_project} /* Release */,")
lines.append("\t\t\t);")
lines.append("\t\t\tdefaultConfigurationIsVisible = 0;")
lines.append("\t\t\tdefaultConfigurationName = Release;")
lines.append("\t\t};")
lines.append(f"\t\t{target_config_list} /* Build configuration list for PBXNativeTarget \"Tempani\" */ = {{")
lines.append("\t\t\tisa = XCConfigurationList;")
lines.append("\t\t\tbuildConfigurations = (")
lines.append(f"\t\t\t\t{debug_target} /* Debug */,")
lines.append(f"\t\t\t\t{release_target} /* Release */,")
lines.append("\t\t\t);")
lines.append("\t\t\tdefaultConfigurationIsVisible = 0;")
lines.append("\t\t\tdefaultConfigurationName = Release;")
lines.append("\t\t};")
lines.append(f"\t\t{tests_config_list} /* Build configuration list for PBXNativeTarget \"TempaniTests\" */ = {{")
lines.append("\t\t\tisa = XCConfigurationList;")
lines.append("\t\t\tbuildConfigurations = (")
lines.append(f"\t\t\t\t{debug_tests} /* Debug */,")
lines.append(f"\t\t\t\t{release_tests} /* Release */,")
lines.append("\t\t\t);")
lines.append("\t\t\tdefaultConfigurationIsVisible = 0;")
lines.append("\t\t\tdefaultConfigurationName = Release;")
lines.append("\t\t};")
lines.append("/* End XCConfigurationList section */")
lines.append("\t};")
lines.append(f"\trootObject = {project_id} /* Project object */;")
lines.append("}")

out = PROJECT / "project.pbxproj"
out.write_text("\n".join(lines) + "\n")
print(f"Wrote {out}")
print(f"Swift sources: {len(swift_files)}")
print(f"Fonts: {len(font_files)}")
print(f"Tests: {len(test_files)}")
