#!/usr/bin/env python3
"""Turn on app blocking in the generated project.

App blocking uses Apple's Screen Time API (Family Controls). Apple has to approve
that permission before a build can go to TestFlight, so the normal build leaves it
out. Run this before `xcodegen generate` to add the shield extension and the
Family Controls entitlement. The cloud build always runs it for the simulator
compile, and for TestFlight only when the repository variable MU_BLOCKING is "true".
"""
import plistlib, pathlib

root = pathlib.Path(__file__).resolve().parent.parent

spec = (root / "project.yml").read_text()
if "MuShield" not in spec:
    spec = spec.replace(
        "    dependencies:\n      - target: MuWidget\n",
        "    dependencies:\n      - target: MuWidget\n      - target: MuShield\n",
    )
    spec += """
  MuShield:
    type: app-extension
    platform: iOS
    sources:
      - Shield
    entitlements:
      path: Shield/MuShield.entitlements
      properties:
        com.apple.developer.family-controls: true
    info:
      path: Shield/Info.plist
      properties:
        CFBundleDisplayName: Mu
        CFBundleVersion: "$(CURRENT_PROJECT_VERSION)"
        CFBundleShortVersionString: "$(MARKETING_VERSION)"
        NSExtension:
          NSExtensionPointIdentifier: com.apple.ManagedSettingsUI.shield-configuration-service
          NSExtensionPrincipalClass: $(PRODUCT_MODULE_NAME).ShieldConfigurationExtension
    settings:
      base:
        PRODUCT_BUNDLE_IDENTIFIER: com.mosurabeats.mu.shield
        SKIP_INSTALL: YES
"""
    (root / "project.yml").write_text(spec)

ent_path = root / "App" / "Mu.entitlements"
ent = plistlib.loads(ent_path.read_bytes())
ent["com.apple.developer.family-controls"] = True
ent_path.write_bytes(plistlib.dumps(ent))
print("App blocking enabled")
