#!/usr/bin/env python3
"""Generate SouthernCross.xcodeproj from the Swift sources on disk."""
from __future__ import annotations

import hashlib
import os
from collections import defaultdict

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
SRC = os.path.join(ROOT, "SouthernCross")
PROJ = os.path.join(ROOT, "SouthernCross.xcodeproj")


def xid(name: str) -> str:
    return hashlib.md5(name.encode()).hexdigest()[:24].upper()


def collect():
    swift = []
    for dirpath, _, files in os.walk(SRC):
        for name in files:
            if name.endswith(".swift"):
                rel = os.path.relpath(os.path.join(dirpath, name), SRC)
                swift.append(rel.replace("\\", "/"))
    swift.sort()
    resources = ["Assets.xcassets", "Resources/AppleWWDRCAG4.cer"]
    extras = [
        "Info.plist",
        "SouthernCross.entitlements",
        "SouthernCross-CarPlay.entitlements",
    ]
    return swift, resources, extras


def main():
    swift, resources, extras = collect()
    groups = defaultdict(list)
    for rel in swift:
        folder = os.path.dirname(rel) or "."
        groups[folder].append(rel)

    file_refs = {}
    build_files = {}
    for rel in swift + resources + extras:
        file_refs[rel] = xid("ref:" + rel)
        if rel in swift or rel in resources:
            build_files[rel] = xid("build:" + rel)

    target_id = xid("target")
    project_id = xid("project")
    sources_phase = xid("sources")
    resources_phase = xid("resources")
    product_ref = xid("product")
    main_group = xid("mainGroup")
    products_group = xid("products")
    src_group = xid("srcGroup")
    proj_debug = xid("projDebug")
    proj_release = xid("projRelease")
    tgt_debug = xid("tgtDebug")
    tgt_release = xid("tgtRelease")
    proj_configs = xid("projConfigs")
    tgt_configs = xid("tgtConfigs")

    lines = [
        "// !$*UTF8*$!",
        "{",
        "	archiveVersion = 1;",
        "	classes = {",
        "	};",
        "	objectVersion = 77;",
        "	objects = {",
        "",
        "/* Begin PBXBuildFile section */",
    ]
    for rel in swift:
        lines.append(f"		{build_files[rel]} /* {os.path.basename(rel)} in Sources */ = {{isa = PBXBuildFile; fileRef = {file_refs[rel]} /* {os.path.basename(rel)} */; }};")
    for rel in resources:
        lines.append(f"		{build_files[rel]} /* {os.path.basename(rel)} in Resources */ = {{isa = PBXBuildFile; fileRef = {file_refs[rel]} /* {os.path.basename(rel)} */; }};")
    lines += ["/* End PBXBuildFile section */", "", "/* Begin PBXFileReference section */"]
    lines.append(f"		{product_ref} /* SouthernCross.app */ = {{isa = PBXFileReference; includeInIndex = 0; lastKnownFileType = wrapper.application; path = SouthernCross.app; sourceTree = BUILT_PRODUCTS_DIR; }};")
    for rel in swift:
        lines.append(f"		{file_refs[rel]} /* {os.path.basename(rel)} */ = {{isa = PBXFileReference; lastKnownFileType = sourcecode.swift; path = {os.path.basename(rel)}; sourceTree = \"<group>\"; }};")
    lines.append(f"		{file_refs['Assets.xcassets']} /* Assets.xcassets */ = {{isa = PBXFileReference; lastKnownFileType = folder.assetcatalog; path = Assets.xcassets; sourceTree = \"<group>\"; }};")
    lines.append(f"		{file_refs['Resources/AppleWWDRCAG4.cer']} /* AppleWWDRCAG4.cer */ = {{isa = PBXFileReference; lastKnownFileType = file; path = AppleWWDRCAG4.cer; sourceTree = \"<group>\"; }};")
    lines.append(f"		{file_refs['Info.plist']} /* Info.plist */ = {{isa = PBXFileReference; lastKnownFileType = text.plist.xml; path = Info.plist; sourceTree = \"<group>\"; }};")
    lines.append(f"		{file_refs['SouthernCross.entitlements']} /* SouthernCross.entitlements */ = {{isa = PBXFileReference; lastKnownFileType = text.plist.entitlements; path = SouthernCross.entitlements; sourceTree = \"<group>\"; }};")
    lines.append(f"		{file_refs['SouthernCross-CarPlay.entitlements']} /* SouthernCross-CarPlay.entitlements */ = {{isa = PBXFileReference; lastKnownFileType = text.plist.entitlements; path = \"SouthernCross-CarPlay.entitlements\"; sourceTree = \"<group>\"; }};")
    lines += ["/* End PBXFileReference section */", "", "/* Begin PBXGroup section */"]

    folder_ids = {folder: xid("group:" + folder) for folder in groups}
    resources_group = xid("group:Resources")

    lines.append(f"		{main_group} = {{")
    lines.append("			isa = PBXGroup;")
    lines.append("			children = (")
    lines.append(f"				{src_group} /* SouthernCross */,")
    lines.append(f"				{products_group} /* Products */,")
    lines.append("			);")
    lines.append("			sourceTree = \"<group>\";")
    lines.append("		};")

    lines.append(f"		{products_group} /* Products */ = {{")
    lines.append("			isa = PBXGroup;")
    lines.append("			children = (")
    lines.append(f"				{product_ref} /* SouthernCross.app */,")
    lines.append("			);")
    lines.append("			name = Products;")
    lines.append("			sourceTree = \"<group>\";")
    lines.append("		};")

    lines.append(f"		{src_group} /* SouthernCross */ = {{")
    lines.append("			isa = PBXGroup;")
    lines.append("			children = (")
    lines.append(f"				{file_refs['Assets.xcassets']} /* Assets.xcassets */,")
    lines.append(f"				{resources_group} /* Resources */,")
    for folder in sorted(groups):
        if folder != ".":
            lines.append(f"				{folder_ids[folder]} /* {folder} */,")
    for rel in extras:
        lines.append(f"				{file_refs[rel]} /* {os.path.basename(rel)} */,")
    lines.append("			);")
    lines.append("			path = SouthernCross;")
    lines.append("			sourceTree = \"<group>\";")
    lines.append("		};")

    lines.append(f"		{resources_group} /* Resources */ = {{")
    lines.append("			isa = PBXGroup;")
    lines.append("			children = (")
    lines.append(f"				{file_refs['Resources/AppleWWDRCAG4.cer']} /* AppleWWDRCAG4.cer */,")
    lines.append("			);")
    lines.append("			path = Resources;")
    lines.append("			sourceTree = \"<group>\";")
    lines.append("		};")

    for folder, rels in sorted(groups.items()):
        if folder == ".":
            continue
        lines.append(f"		{folder_ids[folder]} /* {folder} */ = {{")
        lines.append("			isa = PBXGroup;")
        lines.append("			children = (")
        for rel in rels:
            lines.append(f"				{file_refs[rel]} /* {os.path.basename(rel)} */,")
        lines.append("			);")
        lines.append(f"			path = {folder};")
        lines.append("			sourceTree = \"<group>\";")
        lines.append("		};")

    lines += [
        "/* End PBXGroup section */",
        "",
        "/* Begin PBXNativeTarget section */",
        f"		{target_id} /* SouthernCross */ = {{",
        "			isa = PBXNativeTarget;",
        f"			buildConfigurationList = {tgt_configs} /* Build configuration list for PBXNativeTarget \"SouthernCross\" */;",
        "			buildPhases = (",
        f"				{sources_phase} /* Sources */,",
        f"				{resources_phase} /* Resources */,",
        "			);",
        "			buildRules = (",
        "			);",
        "			dependencies = (",
        "			);",
        "			name = SouthernCross;",
        "			packageProductDependencies = (",
        "			);",
        "			productName = SouthernCross;",
        f"			productReference = {product_ref} /* SouthernCross.app */;",
        "			productType = \"com.apple.product-type.application\";",
        "		};",
        "/* End PBXNativeTarget section */",
        "",
        "/* Begin PBXProject section */",
        f"		{project_id} /* Project object */ = {{",
        "			isa = PBXProject;",
        "			attributes = {",
        "				BuildIndependentTargetsInParallel = YES;",
        "				LastUpgradeCheck = 1600;",
        "				TargetAttributes = {",
        f"					{target_id} = {{",
        "						DevelopmentTeam = \"\";",
        "					};",
        "				};",
        "			};",
        f"			buildConfigurationList = {proj_configs} /* Build configuration list for PBXProject \"SouthernCross\" */;",
        "			developmentRegion = en;",
        "			hasScannedForEncodings = 0;",
        "			knownRegions = (",
        "				Base,",
        "				en,",
        "			);",
        f"			mainGroup = {main_group};",
        "			minimizedProjectReferenceProxies = 1;",
        "			preferredProjectObjectVersion = 77;",
        f"			productRefGroup = {products_group} /* Products */;",
        "			projectDirPath = \"\";",
        "			projectRoot = \"\";",
        "			targets = (",
        f"				{target_id} /* SouthernCross */,",
        "			);",
        "		};",
        "/* End PBXProject section */",
        "",
        "/* Begin PBXResourcesBuildPhase section */",
        f"		{resources_phase} /* Resources */ = {{",
        "			isa = PBXResourcesBuildPhase;",
        "			buildActionMask = 2147483647;",
        "			files = (",
    ]
    for rel in resources:
        lines.append(f"				{build_files[rel]} /* {os.path.basename(rel)} in Resources */,")
    lines += [
        "			);",
        "			runOnlyForDeploymentPostprocessing = 0;",
        "		};",
        "/* End PBXResourcesBuildPhase section */",
        "",
        "/* Begin PBXSourcesBuildPhase section */",
        f"		{sources_phase} /* Sources */ = {{",
        "			isa = PBXSourcesBuildPhase;",
        "			buildActionMask = 2147483647;",
        "			files = (",
    ]
    for rel in swift:
        lines.append(f"				{build_files[rel]} /* {os.path.basename(rel)} in Sources */,")
    lines += [
        "			);",
        "			runOnlyForDeploymentPostprocessing = 0;",
        "		};",
        "/* End PBXSourcesBuildPhase section */",
        "",
        "/* Begin XCBuildConfiguration section */",
    ]

    target_settings = """
				ASSETCATALOG_COMPILER_APPICON_NAME = AppIcon;
				ASSETCATALOG_COMPILER_GLOBAL_ACCENT_COLOR_NAME = AccentColor;
				CODE_SIGNING_ALLOWED = NO;
				CODE_SIGNING_REQUIRED = NO;
				CODE_SIGN_IDENTITY = "";
				CODE_SIGN_ENTITLEMENTS = SouthernCross/SouthernCross.entitlements;
				CURRENT_PROJECT_VERSION = 1;
				DEVELOPMENT_TEAM = "";
				GENERATE_INFOPLIST_FILE = NO;
				INFOPLIST_FILE = SouthernCross/Info.plist;
				LD_RUNPATH_SEARCH_PATHS = (
					"$(inherited)",
					"@executable_path/Frameworks",
				);
				MARKETING_VERSION = 0.1.0;
				OTHER_LDFLAGS = (
					"$(inherited)",
					"-weak_framework",
					CarPlay,
					"-framework",
					PassKit,
					"-framework",
					Contacts,
					"-framework",
					ContactsUI,
					"-framework",
					LocalAuthentication,
					"-framework",
					Security,
					"-framework",
					Charts,
				);
				PRODUCT_BUNDLE_IDENTIFIER = com.dylanlang.southerncross;
				PRODUCT_NAME = SouthernCross;
				SDKROOT = iphoneos;
				SUPPORTS_XR_DESIGNED_FOR_IPHONE_IPAD = NO;
				SWIFT_STRICT_CONCURRENCY = minimal;
				TARGETED_DEVICE_FAMILY = 1;
"""

    def target_block(cid, name):
        out = [f"		{cid} /* {name} */ = {{", "			isa = XCBuildConfiguration;", "			buildSettings = {"]
        out.append(target_settings.rstrip())
        out += ["			};", f"			name = {name};", "		};"]
        return out

    project_common = """
				ALWAYS_SEARCH_USER_PATHS = NO;
				CLANG_ENABLE_MODULES = YES;
				CLANG_ENABLE_OBJC_ARC = YES;
				ENABLE_USER_SCRIPT_SANDBOXING = YES;
				IPHONEOS_DEPLOYMENT_TARGET = 16.0;
				PRODUCT_NAME = "$(TARGET_NAME)";
				SDKROOT = iphoneos;
				SWIFT_VERSION = 5.0;
				TARGETED_DEVICE_FAMILY = 1;
"""
    lines += [
        f"		{proj_debug} /* Debug */ = {{",
        "			isa = XCBuildConfiguration;",
        "			buildSettings = {",
        project_common.rstrip(),
        "				DEBUG_INFORMATION_FORMAT = dwarf;",
        "				ENABLE_TESTABILITY = YES;",
        "				GCC_OPTIMIZATION_LEVEL = 0;",
        "				ONLY_ACTIVE_ARCH = YES;",
        "				SWIFT_ACTIVE_COMPILATION_CONDITIONS = DEBUG;",
        "				SWIFT_OPTIMIZATION_LEVEL = \"-Onone\";",
        "			};",
        "			name = Debug;",
        "		};",
        f"		{proj_release} /* Release */ = {{",
        "			isa = XCBuildConfiguration;",
        "			buildSettings = {",
        project_common.rstrip(),
        "				DEBUG_INFORMATION_FORMAT = \"dwarf-with-dsym\";",
        "				SWIFT_COMPILATION_MODE = wholemodule;",
        "				SWIFT_OPTIMIZATION_LEVEL = \"-O\";",
        "			};",
        "			name = Release;",
        "		};",
    ]
    lines += target_block(tgt_debug, "Debug")
    lines += target_block(tgt_release, "Release")
    lines += [
        "/* End XCBuildConfiguration section */",
        "",
        "/* Begin XCConfigurationList section */",
        f"		{proj_configs} /* Build configuration list for PBXProject \"SouthernCross\" */ = {{",
        "			isa = XCConfigurationList;",
        "			buildConfigurations = (",
        f"				{proj_debug} /* Debug */,",
        f"				{proj_release} /* Release */,",
        "			);",
        "			defaultConfigurationIsVisible = 0;",
        "			defaultConfigurationName = Debug;",
        "		};",
        f"		{tgt_configs} /* Build configuration list for PBXNativeTarget \"SouthernCross\" */ = {{",
        "			isa = XCConfigurationList;",
        "			buildConfigurations = (",
        f"				{tgt_debug} /* Debug */,",
        f"				{tgt_release} /* Release */,",
        "			);",
        "			defaultConfigurationIsVisible = 0;",
        "			defaultConfigurationName = Debug;",
        "		};",
        "/* End XCConfigurationList section */",
        "	};",
        f"	rootObject = {project_id} /* Project object */;",
        "}",
        "",
    ]

    os.makedirs(os.path.join(PROJ, "xcshareddata", "xcschemes"), exist_ok=True)
    with open(os.path.join(PROJ, "project.pbxproj"), "w") as f:
        f.write("\n".join(lines))

    scheme = f"""<?xml version="1.0" encoding="UTF-8"?>
<Scheme LastUpgradeVersion = "1600" version = "1.7">
   <BuildAction parallelizeBuildables = "YES" buildImplicitDependencies = "YES">
      <BuildActionEntries>
         <BuildActionEntry buildForTesting = "YES" buildForRunning = "YES" buildForProfiling = "YES" buildForArchiving = "YES" buildForAnalyzing = "YES">
            <BuildableReference BuildableIdentifier = "primary" BlueprintIdentifier = "{target_id}" BuildableName = "SouthernCross.app" BlueprintName = "SouthernCross" ReferencedContainer = "container:SouthernCross.xcodeproj"/>
         </BuildActionEntry>
      </BuildActionEntries>
   </BuildAction>
   <LaunchAction buildConfiguration = "Debug" selectedDebuggerIdentifier = "Xcode.DebuggerFoundation.Debugger.LLDB" selectedLauncherIdentifier = "Xcode.DebuggerFoundation.Launcher.LLDB" launchStyle = "0" useCustomWorkingDirectory = "NO" ignoresPersistentStateOnLaunch = "NO" debugDocumentVersioning = "YES" debugServiceExtension = "internal" allowLocationSimulation = "YES">
      <BuildableProductRunnable runnableDebuggingMode = "0">
         <BuildableReference BuildableIdentifier = "primary" BlueprintIdentifier = "{target_id}" BuildableName = "SouthernCross.app" BlueprintName = "SouthernCross" ReferencedContainer = "container:SouthernCross.xcodeproj"/>
      </BuildableProductRunnable>
   </LaunchAction>
   <ArchiveAction buildConfiguration = "Release" revealArchiveInOrganizer = "YES"/>
</Scheme>
"""
    with open(os.path.join(PROJ, "xcshareddata", "xcschemes", "SouthernCross.xcscheme"), "w") as f:
        f.write(scheme)
    print(f"Wrote project with {len(swift)} Swift files")


if __name__ == "__main__":
    main()
