class_name SecurityConfig
extends RefCounted

const PACKAGE_NAME: String = "com.ashypanda.driftordie"

# Play Console -> Setup -> App signing -> App signing key certificate SHA-256 (hex, no colons).
const EXPECTED_PLAY_CERT_SHA256: String = "2E9019C97CD2F014E1175C8E4B582D02840AB348A7EEF40418BEF0A7EC73B2CB"

# Paste Play Console -> Monetize -> Monetization setup -> Licensing Base64-encoded RSA public key
# once Google Play unlocks monetization after the 14-day closed test.
const PLAY_BILLING_PUBLIC_KEY_B64: String = ""

# Enforced on Android release builds (Play Store installs only).
const REQUIRE_PLAY_STORE_INSTALLER: bool = true

const MAX_COINS: int = 1000000
const LEGACY_MIGRATION_MAX_COINS: int = 25000
const SHOP_AD_COOLDOWN_SEC: int = 120
const SHOP_AD_DAILY_LIMIT: int = 10
const SHOP_AD_WINDOW_SEC: int = 86400
