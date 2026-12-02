# TestFlight Launch Guide (No Mac Needed)

Your SwiftUI app (`ios/ShortcutsAI`) is configured with **XcodeGen** (`ios/project.yml`) and a **GitHub Actions macOS workflow** (`.github/workflows/ios-testflight.yml`) that archives and uploads directly to TestFlight.

## 5-Minute Setup Checklist

### 1. Create the App in App Store Connect
1. Go to [App Store Connect](https://appstoreconnect.apple.com) → **Apps** → **+** → **New App**.
2. Pick **iOS**, Name: **Shortcuts AI**, Bundle ID: `com.shortcutsai.app` (or your own Bundle ID registered in Apple Developer → Identifiers).

### 2. Create an App Store Connect API Key
1. In App Store Connect → **Users and Access** → **Integrations** → **App Store Connect API** → **+**.
2. Give it **App Manager** role, download the `.p8` file, and note:
   - **Key ID** (`ASC_API_KEY_ID`)
   - **Issuer ID** (`ASC_ISSUER_ID`)
   - **Team ID** (`APPLE_TEAM_ID` — from Apple Developer Membership page)

### 3. Push `ios-agent-shortcuts` to a GitHub Repo & Add 4 Secrets
In GitHub → **Settings → Secrets and variables → Actions**, add:
- `APPLE_TEAM_ID` — your 10-character Apple Team ID
- `IOS_BUNDLE_ID` — your Bundle ID (e.g. `com.shortcutsai.app`)
- `ASC_API_KEY_ID` — your Key ID
- `ASC_ISSUER_ID` — your Issuer ID
- `ASC_API_KEY_P8_BASE64` — base64 of your `.p8` key (in PowerShell: `[Convert]::ToBase64String([IO.File]::ReadAllBytes("AuthKey_XXXX.p8"))`)

### 4. Trigger TestFlight Upload
1. Open GitHub → **Actions** → **Build & Upload iOS to TestFlight** → **Run workflow**.
2. In ~6–10 minutes, the build appears in **App Store Connect → TestFlight** (Internal Testers can install immediately after ~10–15 min of Apple processing).

### 5. Optional: Enable Cloud Gemini / Claude Mode
Deploy `backend/` (using `backend/Dockerfile` on Render, Railway, or Fly.io), set `GEMINI_API_KEY` or `ANTHROPIC_API_KEY`, and paste the HTTPS URL into **Settings → AI Planner Engine** inside the app.
