#!/usr/bin/env python3
"""Repeatable static/regression checks for the ShopFinder project."""
from __future__ import annotations

import json
import re
import shutil
import subprocess
import sys
import xml.etree.ElementTree as ET
from pathlib import Path

import yaml

ROOT = Path(__file__).resolve().parents[1]


def fail(message: str) -> None:
    print(f"FAIL: {message}")
    raise SystemExit(1)


def run(command: list[str], cwd: Path | None = None) -> None:
    result = subprocess.run(command, cwd=cwd or ROOT, text=True)
    if result.returncode != 0:
        fail("Command failed: " + " ".join(command))


def validate_documents() -> None:
    for path in ROOT.rglob("*.json"):
        text = path.read_text(encoding="utf-8-sig", errors="ignore").strip()
        # Two legacy files are intentionally empty/comment-wrapped templates.
        if not text or text.startswith("/*"):
            continue
        try:
            json.loads(text)
        except Exception as exc:
            fail(f"Invalid JSON {path.relative_to(ROOT)}: {exc}")

    for path in (ROOT / "android").rglob("*.xml"):
        try:
            ET.parse(path)
        except Exception as exc:
            fail(f"Invalid Android XML {path.relative_to(ROOT)}: {exc}")

    for name in (
        "pubspec.yaml",
        "analysis_options.yaml",
    ):
        try:
            yaml.safe_load((ROOT / name).read_text(encoding="utf-8"))
        except Exception as exc:
            fail(f"Invalid YAML {name}: {exc}")


def validate_dart_paths_and_assets() -> None:
    local_import = re.compile(r"(?:import|export|part)\s+'([^']+)'")
    asset_patterns = (
        re.compile(r"(?:Image|SvgPicture|Lottie)\.asset\(\s*['\"]([^'\"]+)['\"]"),
        re.compile(r"AssetImage\(\s*['\"]([^'\"]+)['\"]"),
    )

    for file in (ROOT / "lib").rglob("*.dart"):
        text = file.read_text(encoding="utf-8", errors="ignore")
        for match in local_import.finditer(text):
            value = match.group(1)
            if value.startswith("package:shopfinder/"):
                target = ROOT / "lib" / value[len("package:shopfinder/") :]
                if not target.exists():
                    fail(f"Missing import {value} referenced by {file.relative_to(ROOT)}")
            elif not value.startswith(("dart:", "package:")):
                target = (file.parent / value).resolve()
                if not target.exists():
                    fail(f"Missing relative import {value} referenced by {file.relative_to(ROOT)}")

        for pattern in asset_patterns:
            for match in pattern.finditer(text):
                asset = ROOT / match.group(1)
                if not asset.exists():
                    fail(f"Missing asset {match.group(1)} referenced by {file.relative_to(ROOT)}")


def validate_controller_lifecycle_fixes() -> None:
    expectations = {
        "lib/app/modules/auth/login_screen/login_screen.dart": "Get.find<LoginScreenController>()",
        "lib/app/modules/auth/user_profile_update_screen/user_profile_update_screen.dart": "Get.find<UserProfileUpdateController>()",
        "lib/app/modules/customer/category_wise_products/category_wise_products_screen.dart": "Get.find<CategoryWiseProductsController>()",
        "lib/app/modules/customer/customer_engagement/customer_engagement_screen.dart": "Get.find<CustomerEngagementController>()",
        "lib/app/modules/shopkeeper/product_list/product_list_screen.dart": "Get.find<ProductListController>()",
    }
    for name, marker in expectations.items():
        text = (ROOT / name).read_text(encoding="utf-8", errors="ignore")
        if marker not in text:
            fail(f"Controller lifecycle regression in {name}")

    app_routes = (ROOT / "lib/app/routes/app_routes.dart").read_text(encoding="utf-8")
    if "binding: CustomerProductDetailsBinding()" in app_routes:
        fail("Product Details has both route and tagged screen controllers")

    if "binding: AddProductBinding()" in app_routes:
        fail("Add Product has both route and screen-owned controllers")


def validate_release_hardening() -> None:
    manifest = (ROOT / "android/app/src/main/AndroidManifest.xml").read_text(
        encoding="utf-8"
    )
    if 'android:value="${MAPS_API_KEY}"' not in manifest:
        fail("Android Maps key must be supplied at build time (prefer ANDROID_MAPS_API_KEY; legacy MAPS_API_KEY is supported)")
    if re.search(r"AIza[0-9A-Za-z_-]{20,}", manifest):
        fail("Android manifest contains a hard-coded Google API key")

    for path in ROOT.rglob("*.json"):
        lowered = path.name.lower()
        if ("serviceaccount" in lowered or "service_account" in lowered) and path.stat().st_size:
            fail(f"Server credential must not ship in the project: {path.relative_to(ROOT)}")


def validate_backend_js() -> None:
    node = shutil.which("node")
    npm = shutil.which("npm")
    if not node:
        print("SKIP: node is not installed; Cloud Functions syntax/tests not run")
        return

    for file in (ROOT / "functions").rglob("*.js"):
        run([node, "--check", str(file)])
    print("PASS: Cloud Functions JavaScript syntax")

    if npm:
        run([npm, "test"], cwd=ROOT / "functions")
        print("PASS: Cloud Functions tests")
    else:
        print("SKIP: npm is not installed; Cloud Functions tests not run")


def validate_single_app() -> None:
    forbidden = (
        "lib/main_play.dart", "lib/main_direct.dart",
        "lib/app/config/distribution_config.dart",
        "lib/app/routes/direct_app_routes.dart",
        "lib/app/update/direct_update_service.dart",
        "lib/app/modules/customer/customer_widgets/shopkeeper_platform_dialog.dart",
        "pubspec.play.yaml", "pubspec.direct.yaml",
        "android/app/src/play", "android/app/src/direct",
        "android/app/src/main/java/com/codenest/shopfinder/BaseMainActivity.java",
        "hosting/shopfinder/downloads/version.json",
    )
    for name in forbidden:
        if (ROOT / name).exists():
            fail(f"Distribution-specific file must be absent: {name}")

    for path in (ROOT / "lib").rglob("*.dart"):
        text = path.read_text(encoding="utf-8")
        if re.search(r"DistributionConfig|DirectUpdateService|DirectAppRoutes|ShopkeeperPlatformDialog", text):
            fail(f"Distribution-specific reference remains: {path.relative_to(ROOT)}")

    gradle = (ROOT / "android/app/build.gradle.kts").read_text(encoding="utf-8")
    if re.search(r"productFlavors|flavorDimensions|directImplementation|PLAY_VERSION_CODE|DIRECT_VERSION_CODE", gradle):
        fail("Android build still contains split distribution configuration")

    routes = (ROOT / "lib/app/routes/app_routes.dart").read_text(encoding="utf-8")
    for marker in (
        "CreateShopScreen()", "ShopDashboardScreen()", "AddProductScreen()",
        "ProductListScreen()", "CollectionManagementScreen()",
        "ShopTimingScreen()", "ShopLocationScreen()", "ShopSettingsScreen()",
        "ShopGalleryScreen()", "ShopInsightScreen()", "OrderRequestsScreen()",
        "ProductEnquiriesScreen()", "ProductEnquiryAnalyticsScreen()",
        "CustomerEngagementScreen()", "DiscoveryConfigurationScreen()",
    ):
        if marker not in routes:
            fail(f"Missing unified route: {marker}")

    profile = (ROOT / "lib/app/modules/customer/customer_profile_view/customer_profile_controller.dart").read_text(encoding="utf-8")
    if "Get.to(BecomeShopkeeperScreen())" not in profile or "Get.offAndToNamed(AppRoutes.shopDashboard)" not in profile:
        fail("Original in-app shopkeeper navigation was not preserved")

    native = ROOT / "android/app/src/main/java/com/codenest/shopfinder/MainActivity.java"
    if not native.is_file() or "extends FlutterActivity" not in native.read_text(encoding="utf-8"):
        fail("Missing single native MainActivity")

    pubspec = yaml.safe_load((ROOT / "pubspec.yaml").read_text(encoding="utf-8"))
    for name in ("firebase_core",):
        if name not in pubspec["dependencies"]:
            fail(f"Missing single-app dependency: {name}")
    if "razorpay_flutter" in pubspec["dependencies"]:
        fail("The Android app must not contain the Razorpay SDK")
    print("PASS: single app, unified routes and native activity")


def main() -> int:
    validate_single_app()
    validate_documents()
    validate_dart_paths_and_assets()
    validate_controller_lifecycle_fixes()
    validate_release_hardening()
    validate_backend_js()
    print("PASS: project static/regression audit")
    print("Flutter analyze/test and Android builds must also be run with the Flutter/Android SDKs.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
