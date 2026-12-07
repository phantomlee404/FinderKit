#!/usr/bin/env python3
"""Generate the committed Xcode project. Python 3 standard library only."""
import hashlib
import json
import os
import plistlib
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
PROJECT = ROOT / "FinderKit.xcodeproj"
objects = {}


def uid(name):
    return hashlib.sha256(name.encode()).hexdigest()[:24].upper()


def obj(identity, isa, **fields):
    key = uid(identity)
    objects[key] = {"isa": isa, **fields}
    return key


def write(path, content):
    """Atomic replacement, retaining previous content only when it actually changes."""
    path.parent.mkdir(parents=True, exist_ok=True)
    data = content.encode() if isinstance(content, str) else content
    if path.exists() and path.read_bytes() == data:
        return
    if path.exists():
        backup = ROOT / "build" / "project-backups" / path.relative_to(ROOT)
        backup.parent.mkdir(parents=True, exist_ok=True)
        backup.write_bytes(path.read_bytes())
    temporary = path.with_suffix(path.suffix + ".tmp")
    temporary.write_bytes(data)
    os.replace(temporary, path)


def encode(value):
    if isinstance(value, dict):
        return "{\n" + "\n".join(f"{json.dumps(k)} = {encode(v)};" for k, v in value.items()) + "\n}"
    if isinstance(value, list):
        return "(" + ", ".join(encode(v) for v in value) + ")"
    return json.dumps(str(value))


app_files = sorted((ROOT / "App").glob("*.swift"))
ext_files = sorted((ROOT / "Extension").glob("*.swift"))
core_files = sorted((ROOT / "Sources/FinderKitCore").glob("*.swift"))
support_files = sorted((ROOT / "Sources/FinderKitAppSupport").glob("*.swift"))
refs = {}
groups = []
for label, files in [("App", app_files), ("Extension", ext_files), ("FinderKitCore", core_files), ("FinderKitAppSupport", support_files),
                     ("Assets", sorted((ROOT / "Assets").glob("*.icns"))),
                     ("Configuration", sorted((ROOT / "Configuration").glob("*")))]:
    children = []
    for file in files:
        relative = str(file.relative_to(ROOT))
        kind = "sourcecode.swift" if file.suffix == ".swift" else ("image.icns" if file.suffix == ".icns" else "text.plist.xml")
        reference = obj(relative, "PBXFileReference", lastKnownFileType=kind, path=relative, sourceTree="SOURCE_ROOT")
        refs[relative] = reference
        children.append(reference)
    groups.append(obj("group/" + label, "PBXGroup", name=label, children=children, sourceTree="<group>"))

app_product = obj("product/app", "PBXFileReference", explicitFileType="wrapper.application", path="FinderKit.app", sourceTree="BUILT_PRODUCTS_DIR")
ext_product = obj("product/extension", "PBXFileReference", explicitFileType="wrapper.app-extension", path="FinderKitExtension.appex", sourceTree="BUILT_PRODUCTS_DIR")
products = obj("products", "PBXGroup", name="Products", children=[app_product, ext_product], sourceTree="<group>")
main_group = obj("main-group", "PBXGroup", children=groups + [products], sourceTree="<group>")

common = {
    "MACOSX_DEPLOYMENT_TARGET": "13.0", "SDKROOT": "macosx", "SWIFT_VERSION": "5.0",
    "CLANG_ENABLE_MODULES": "YES", "CLANG_ENABLE_OBJC_ARC": "YES",
    "CODE_SIGN_STYLE": "Manual", "CODE_SIGN_IDENTITY": "-", "COMBINE_HIDPI_IMAGES": "YES",
    "CURRENT_PROJECT_VERSION": "3", "MARKETING_VERSION": "1.0.2",
    "SWIFT_STRICT_CONCURRENCY": "targeted",
}


def configs(name, settings):
    entries = []
    for config in ["Debug", "Release"]:
        values = dict(settings)
        values.update({"SWIFT_OPTIMIZATION_LEVEL": "-Onone" if config == "Debug" else "-O",
                       "DEBUG_INFORMATION_FORMAT": "dwarf" if config == "Debug" else "dwarf-with-dsym",
                       "SWIFT_ACTIVE_COMPILATION_CONDITIONS": "DEBUG" if config == "Debug" else "",
                       "ENABLE_TESTABILITY": "YES" if config == "Debug" else "NO"})
        entries.append(obj(name + "/" + config, "XCBuildConfiguration", name=config, buildSettings=values))
    return obj(name + "/configs", "XCConfigurationList", buildConfigurations=entries,
               defaultConfigurationIsVisible="0", defaultConfigurationName="Release")


project_configs = configs("project", common)
app_id, ext_id = uid("target/app"), uid("target/extension")
proxy = obj("extension-proxy", "PBXContainerItemProxy", containerPortal=uid("project"), proxyType="1", remoteGlobalIDString=ext_id, remoteInfo="FinderKitExtension")
dependency = obj("extension-dependency", "PBXTargetDependency", target=ext_id, targetProxy=proxy)
embed_file = obj("extension-embed", "PBXBuildFile", fileRef=ext_product, settings={"ATTRIBUTES": ["RemoveHeadersOnCopy"]})
embed = obj("embed-phase", "PBXCopyFilesBuildPhase", buildActionMask="2147483647", dstPath="", dstSubfolderSpec="13", files=[embed_file], name="Embed App Extensions", runOnlyForDeploymentPostprocessing="0")

for name, files, product, bundle, plist, is_ext in [
    ("app", app_files + core_files + support_files, app_product, "com.phantomlee404.FinderKit", "App-Info.plist", False),
    ("extension", ext_files + core_files, ext_product, "com.phantomlee404.FinderKit.FinderSync", "Extension-Info.plist", True),
]:
    target_name = "FinderKitExtension" if is_ext else "FinderKit"
    builds = [obj(name + "/source/" + str(f.relative_to(ROOT)), "PBXBuildFile", fileRef=refs[str(f.relative_to(ROOT))]) for f in files]
    sources = obj(name + "/sources", "PBXSourcesBuildPhase", buildActionMask="2147483647", files=builds, runOnlyForDeploymentPostprocessing="0")
    frameworks = obj(name + "/frameworks", "PBXFrameworksBuildPhase", buildActionMask="2147483647", files=[], runOnlyForDeploymentPostprocessing="0")
    resource_files = [] if is_ext else [obj("app/icon", "PBXBuildFile", fileRef=refs["Assets/AppIcon.icns"])]
    resources = obj(name + "/resources", "PBXResourcesBuildPhase", buildActionMask="2147483647", files=resource_files, runOnlyForDeploymentPostprocessing="0")
    settings = {
        "PRODUCT_NAME": "$(TARGET_NAME)", "PRODUCT_BUNDLE_IDENTIFIER": bundle,
        "INFOPLIST_FILE": "Configuration/" + plist, "GENERATE_INFOPLIST_FILE": "NO",
        "LD_RUNPATH_SEARCH_PATHS": ["$(inherited)", "@executable_path/../Frameworks"],
        "ENABLE_HARDENED_RUNTIME": "YES", "ENABLE_APP_SANDBOX": "YES" if is_ext else "NO",
        "SKIP_INSTALL": "YES" if is_ext else "NO",
    }
    if is_ext:
        settings.update({"CODE_SIGN_ENTITLEMENTS": "Configuration/Extension.entitlements", "APPLICATION_EXTENSION_API_ONLY": "YES"})
    obj("target/" + name, "PBXNativeTarget", name=target_name, productName=target_name,
        productReference=product, productType="com.apple.product-type.app-extension" if is_ext else "com.apple.product-type.application",
        buildConfigurationList=configs(name, settings), buildPhases=[sources, frameworks, resources] + ([] if is_ext else [embed]),
        buildRules=[], dependencies=[] if is_ext else [dependency])

obj("project", "PBXProject", attributes={"BuildIndependentTargetsInParallel": "YES", "LastUpgradeCheck": "1600"},
    buildConfigurationList=project_configs, compatibilityVersion="Xcode 14.0", developmentRegion="zh-Hans", knownRegions=["zh-Hans", "en", "Base"],
    mainGroup=main_group, productRefGroup=products, projectDirPath="", projectRoot="", targets=[app_id, ext_id])
write(PROJECT / "project.pbxproj", "// !$*UTF8*$!\n" + encode({"archiveVersion": "1", "classes": {}, "objectVersion": "56", "objects": objects, "rootObject": uid("project")}) + "\n")
write(PROJECT / "xcshareddata/xcschemes/FinderKit.xcscheme", f'''<?xml version="1.0" encoding="UTF-8"?>
<Scheme LastUpgradeVersion="1600" version="1.3">
 <BuildAction parallelizeBuildables="YES" buildImplicitDependencies="YES"><BuildActionEntries>
  <BuildActionEntry buildForTesting="YES" buildForRunning="YES" buildForProfiling="YES" buildForArchiving="YES" buildForAnalyzing="YES">
   <BuildableReference BuildableIdentifier="primary" BlueprintIdentifier="{app_id}" BuildableName="FinderKit.app" BlueprintName="FinderKit" ReferencedContainer="container:FinderKit.xcodeproj"/>
  </BuildActionEntry>
 </BuildActionEntries></BuildAction>
 <LaunchAction buildConfiguration="Debug" selectedDebuggerIdentifier="Xcode.DebuggerFoundation.Debugger.LLDB" selectedLauncherIdentifier="Xcode.IDEFoundation.Launcher.LLDB" launchStyle="0" useCustomWorkingDirectory="NO" ignoresPersistentStateOnLaunch="NO" debugDocumentVersioning="YES" debugServiceExtension="internal" allowLocationSimulation="YES">
  <BuildableProductRunnable runnableDebuggingMode="0"><BuildableReference BuildableIdentifier="primary" BlueprintIdentifier="{app_id}" BuildableName="FinderKit.app" BlueprintName="FinderKit" ReferencedContainer="container:FinderKit.xcodeproj"/></BuildableProductRunnable>
 </LaunchAction>
 <ProfileAction buildConfiguration="Release" shouldUseLaunchSchemeArgsEnv="YES" useCustomWorkingDirectory="NO" debugDocumentVersioning="YES"><BuildableProductRunnable runnableDebuggingMode="0"><BuildableReference BuildableIdentifier="primary" BlueprintIdentifier="{app_id}" BuildableName="FinderKit.app" BlueprintName="FinderKit" ReferencedContainer="container:FinderKit.xcodeproj"/></BuildableProductRunnable></ProfileAction>
 <AnalyzeAction buildConfiguration="Debug"/>
 <ArchiveAction buildConfiguration="Release" revealArchiveInOrganizer="YES"/>
</Scheme>
''')
print("Generated FinderKit.xcodeproj (2 targets, shared FinderKit scheme)")
