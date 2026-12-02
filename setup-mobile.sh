#!/bin/bash
# ═══════════════════════════════════════════════════════════
#  Smart Riyal — Mobile App Setup Script
#  Run once: bash setup-mobile.sh
# ═══════════════════════════════════════════════════════════

set -e  # stop on any error

BOLD="\033[1m"
GREEN="\033[32m"
YELLOW="\033[33m"
RED="\033[31m"
RESET="\033[0m"

log()  { echo -e "${GREEN}✓${RESET} $1"; }
warn() { echo -e "${YELLOW}⚠${RESET}  $1"; }
err()  { echo -e "${RED}✗${RESET} $1"; exit 1; }
hdr()  { echo -e "\n${BOLD}── $1 ──${RESET}"; }

# ── 1. Check for Homebrew ────────────────────────────────────────────────────
hdr "Step 1/7: Homebrew"
if ! command -v brew &>/dev/null; then
    echo "Installing Homebrew..."
    /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
    eval "$(/opt/homebrew/bin/brew shellenv)" 2>/dev/null || eval "$(/usr/local/bin/brew shellenv)" 2>/dev/null
    log "Homebrew installed"
else
    log "Homebrew already installed ($(brew --version | head -1))"
fi

# ── 2. Check for Node.js ─────────────────────────────────────────────────────
hdr "Step 2/7: Node.js"
if ! command -v node &>/dev/null; then
    echo "Installing Node.js 20 LTS..."
    brew install node@20
    export PATH="/opt/homebrew/opt/node@20/bin:$PATH"
    echo 'export PATH="/opt/homebrew/opt/node@20/bin:$PATH"' >> ~/.zshrc
    log "Node.js installed ($(node --version))"
else
    log "Node.js already installed ($(node --version))"
fi

# ── 3. Check for Java (Android Studio needs it) ───────────────────────────────
hdr "Step 3/7: Java"
if ! command -v java &>/dev/null; then
    echo "Installing Java 17..."
    brew install --cask temurin@17
    log "Java 17 installed"
else
    log "Java already installed ($(java --version 2>&1 | head -1))"
fi

# ── 4. Install Capacitor dependencies ───────────────────────────────────────
hdr "Step 4/7: Capacitor dependencies"
cd "$(dirname "$0")"
echo "Installing npm packages..."
npm install
log "npm packages installed"

# ── 5. Initialize Capacitor ─────────────────────────────────────────────────
hdr "Step 5/7: Capacitor init"
if [ ! -f "capacitor.config.json" ]; then
    err "capacitor.config.json not found — please run this from the project root"
fi

# Add Android
if [ ! -d "android" ]; then
    echo "Adding Android platform..."
    npx cap add android
    log "Android platform added"
else
    log "Android platform already exists"
fi

# Add iOS (Mac only, requires Xcode)
if [[ "$OSTYPE" == "darwin"* ]]; then
    if ! command -v xcodebuild &>/dev/null; then
        warn "Xcode not found — skipping iOS setup. Install Xcode from App Store and re-run."
    elif [ ! -d "ios" ]; then
        echo "Adding iOS platform..."
        npx cap add ios
        log "iOS platform added"
    else
        log "iOS platform already exists"
    fi
fi

# ── 6. Install native SMS plugin ─────────────────────────────────────────────
hdr "Step 6/7: Native SMS plugin"
node mobile/install-plugins.js
log "SMS plugin installed"

# ── 7. Sync web assets ──────────────────────────────────────────────────────
hdr "Step 7/7: Sync"
npx cap sync
log "Capacitor sync complete"

# ── Done ─────────────────────────────────────────────────────────────────────
echo ""
echo "═══════════════════════════════════════════════════════"
echo -e "${GREEN}${BOLD} Smart Riyal Mobile App — Setup Complete! ✅${RESET}"
echo "═══════════════════════════════════════════════════════"
echo ""
echo "  📱 To open in Android Studio:"
echo "     npx cap open android"
echo ""
echo "  🍎 To open in Xcode (iOS):"
echo "     npx cap open ios"
echo ""
echo "  🔄 After any frontend change:"
echo "     npx cap sync"
echo ""
echo "  📦 Build Android APK:"
echo "     Open Android Studio → Build → Build APK"
echo ""
echo "  ⚙️  Don't forget to set your server URL!"
echo "     In app Settings → update API URL to your server IP"
echo "     e.g. http://192.168.1.100:8000 (local) or"
echo "          https://api.smartriyal.com (production)"
echo ""
