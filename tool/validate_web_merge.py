#!/usr/bin/env python3
"""Static project checks and Node backend regression suite.

This is not a replacement for ``flutter analyze`` and ``flutter test``.
The checks are intentionally independent of Android/iOS SDKs.
"""
from __future__ import annotations

import json
import re
import shutil
import subprocess
import sys
from pathlib import Path

import yaml

ROOT = Path(__file__).resolve().parents[1]


def check_dart_syntax(file: Path) -> list[str]:
    s = file.read_text(encoding="utf-8", errors="replace")
    issues = []
    pairs = {')': '(', '}': '{', ']': '['}
    stack = []
    pos = 0
    line = 1
    while pos < len(s):
        ch = s[pos]
        prefix = s[pos:pos+2]
        if ch == '\n':
            line += 1
        if prefix == '//':
            end = s.find('\n', pos+2)
            if end < 0:
                break
            pos = end
            continue
        if prefix == '/*':
            start = line
            depth = 1
            pos += 2
            while pos < len(s) and depth > 0:
                if s[pos] == '\n':
                    line += 1
                if s[pos:pos+2] == '/*':
                    depth += 1
                    pos += 2
                elif s[pos:pos+2] == '*/':
                    depth -= 1
                    pos += 2
                else:
                    pos += 1
            if depth:
                issues.append(f'unterminated block comment near line {start}')
            continue
        raw = (ch in 'rR' and pos+1 < len(s) and s[pos+1] in "\"'"
               and (pos == 0 or not (s[pos-1].isalnum() or s[pos-1] == '_')))
        if ch in "\"'" or raw:
            if raw:
                pos += 1
            quote = s[pos]
            triple = s[pos:pos+3] == quote*3
            pos += 3 if triple else 1
            while pos < len(s):
                if s[pos] == '\n':
                    line += 1
                if s[pos] == '\\' and not raw:
                    pos += 2
                    continue
                if triple and s[pos:pos+3] == quote*3:
                    pos += 3
                    break
                if not triple and s[pos] == quote:
                    pos += 1
                    break
                pos += 1
            else:
                issues.append(f'unterminated string near line {line}')
            continue
        if ch in '({[':
            stack.append((ch, line))
        elif ch in ')}]':
            if not stack or stack[-1][0] != pairs[ch]:
                issues.append(f'unexpected delimiter {ch} at line {line}')
            else:
                stack.pop()
        pos += 1
    if stack:
        issues.append(f'unclosed delimiters near line {stack[-1][1]}')
    return issues


def main() -> int:
    issues = []
    for f in sorted(ROOT.rglob('*.dart')):
        # The lightweight scanner does not parse Dart's nested string
        # interpolation in the branding generator. Dart SDK checks it instead.
        if f.relative_to(ROOT).as_posix() != 'tool/sync_app_name.dart':
            for problem in check_dart_syntax(f):
                issues.append(f'{f.relative_to(ROOT)}: {problem}')
        if (ROOT / 'lib') in f.parents:
            for m in re.finditer(r"^\s*import\s+'([^']+)'", f.read_text(), re.M):
                name = m.group(1)
                if name.startswith('package:shopfinder/'):
                    target = ROOT / 'lib' / name.removeprefix('package:shopfinder/')
                elif name.startswith('dart:') or name.startswith('package:'):
                    continue
                else:
                    target = f.parent / name
                if not target.exists():
                    issues.append(f'{f.relative_to(ROOT)}: missing import {name}')
    print(f'Checked {len(list(ROOT.rglob("*.dart")))} Dart files for delimiters and local imports')

    for f in ROOT.rglob('*.json'):
        raw = f.read_text(encoding='utf-8-sig', errors='replace').strip()
        if not raw or raw.startswith('/*'):
            continue  # Pre-existing blank/comment-only JSON placeholders
        try:
            json.loads(raw)
        except Exception as exc:
            issues.append(f'{f.relative_to(ROOT)}: invalid JSON: {exc}')
    for name in ('pubspec.yaml', 'analysis_options.yaml'):
        try:
            yaml.safe_load((ROOT / name).read_text(encoding='utf-8'))
        except Exception as exc:
            issues.append(f'{name}: invalid YAML: {exc}')

    # Explicitly check high-risk integration points, rather than merely
    # checking that files exist.
    checks = {
        'Monomart is the Flutter brand': ('lib/app/config/app_branding.dart', "name = 'Monomart'"),
        'Monomart PWA manifest': ('web/manifest.json', '"name": "Monomart"'),
        'Union Bank verification is exported': ('functions/index.js', 'exports.adminGenerateUnionVerificationBatch'),
        'Union payout queue is selectable': ('functions/wallet_withdraw_union_bulk_patch.js', "settings.verificationProvider === 'union_bank_manual'"),
        'Union verification does not run if disabled': ('lib/app/modules/customer/wallet_debit/wallet_debit_controller.dart', 'unionManualVerification'),
        'Real enquiry is enabled': ('lib/app/modules/customer/customer_product_details_screen/customer_product_details_screen.dart', 'onPressed: () => _openEnquiryAndOrderSheet(context, _controller)'),
        'Product details wishlist active': ('lib/app/modules/customer/customer_product_details_screen/customer_product_details_screen.dart', 'WishlistHeartButton(product: product, size: 29)'),
        'Browser geolocation workaround preserved': ('lib/app/modules/customer/customer_map_view/customer_map_view_controller.dart', 'if (kIsWeb) return true'),
        'Browser web-sharing fallback preserved': ('lib/app/data/services/product_sharing_service.dart', 'await copyLink(context, product.productId)'),
        'Cloud Function is exported': ('functions/index.js', 'exports.createShopProduct'),
        'Product creation uses server callable': ('lib/app/data/services/firestore_service.dart', "httpsCallable('createShopProduct')"),
        'Rules reject direct product writes': ('firestore.rules', 'allow create: if false;'),
        'Catalog uses active recharge filtering': ('lib/app/data/services/firestore_service.dart', 'filterCustomerVisibleProducts'),
        'Web Google login uses browser popup': ('lib/app/data/services/firebase_auth_service.dart', 'signInWithPopup'),
        'Web QR download retained': ('lib/app/modules/customer/referral_services_screen/referral_download_card.dart', 'download'),
        'Web share landing exported': ('functions/index.js', 'exports.productShareLanding'),
        'Dedicated web map loader retained': ('web/index.html', 'shopfinder_config.js'),
        # App -> Web sync (25 Oct 2026). Do not regress these when editing
        # browser-only implementations of deep links, file upload or sharing.
        'Updated app shop product card imported': (
            'lib/app/modules/customer/customers_shop_details/customers_shop_details_screen.dart',
            'customerShopDetailProductCard('),
        'Updated shop product card shows price': (
            'lib/app/modules/customer/customers_shop_details/widget/customer_shop_detail_productcard.dart',
            "product.generalAttributes?['sellingPrice']"),
        'Updated notifications compact layout': (
            'lib/app/modules/customer/notification_screen/notification_screen.dart',
            'ULTRA COMPACT NOTIFICATION BUTTONS'),
        'Product details strip analytics counters from attributes': (
            'lib/app/modules/customer/customer_product_details_screen/customer_product_details_screen.dart',
            "'analyticsUpdatedAt'"),
        'Recharge site has a tappable link': (
            'lib/app/modules/shop_recharge/recharge_page.dart',
            'onPressed: _openRechargePortal'),
        'Recharge link is visibly labeled with the requested domain': (
            'lib/app/modules/shop_recharge/recharge_page.dart',
            "'Shopfinder.web.app'"),
        'Recharge uses an HTTPS destination': (
            'lib/app/modules/shop_recharge/recharge_page.dart',
            "'https://shopfinder.web.app/'"),
    }
    for label, (path, marker) in checks.items():
        if marker not in (ROOT / path).read_text():
            issues.append(f'Missing integration: {label}')

    if issues:
        for issue in issues:
            print('FAIL', issue)
        return 1
    print('PASS: static Dart/import, JSON/YAML, and feature integration checks')

    node = shutil.which('node')
    if not node:
        print('SKIP: Node is unavailable (backend tests not run)')
        return 0
    js_files = sorted((ROOT / 'functions').rglob('*.js'))
    for file in js_files:
        if subprocess.run([node, '--check', str(file)]).returncode:
            return 1
    print(f'PASS: {len(js_files)} Cloud Functions JS syntax checks')
    result = subprocess.run([node, '--test', *map(str, sorted((ROOT/'functions'/'test').glob('*.test.js')))], cwd=ROOT/'functions')
    if result.returncode:
        return result.returncode
    print('PASS: Cloud Functions backend regression suite')
    print('NEXT: Run flutter pub get; flutter analyze; flutter test; flutter build web in a Flutter SDK environment.')
    return 0


if __name__ == '__main__':
    raise SystemExit(main())
