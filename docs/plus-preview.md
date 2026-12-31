# PixelPerch Plus — experimental Windows preview

This is an independent MIT-licensed fork of PixelPerch. The upstream main branch and its licence remain intact.

## Portable test

Use the ZIP artifact from the successful **PixelPerch Plus - Windows Preview** run. It is unsigned and not a production release. Close any running PixelPerch first; extract into a new folder, never an installed copy. Do not use the original setup, Store registration or updater to distribute the test build. The supplied config disables start with Windows, retains the Windows taskbar and selects Vietnamese. The build's `plus_preview` feature blocks upstream update checks and cleanup, the installer/uninstaller, and startup registry writes independently of config. The additional `plus_notifications` feature provides a separate opt-in notification identity (see below). It leaves the original app's startup setting untouched. Clipboard capture/history and notifications start disabled, including when a config is missing. Copy-only prompt tiles still work on explicit click. Do not enable private clipboard capture while using work data.

The three theme names are `plus-obsidian`, `plus-pearl`, and `plus-jade`. Choose them in Appearance or change the root `theme` key in `data/config.toml`. The AI tab includes four optional commerce shortcuts; they simply open public service homepages in your browser. They do not sign in, read account data or call AI APIs.

## Optional Windows notifications (Plus identity)

Close any previous copy of PixelPerch, then keep this portable copy in its own stable writable folder and keep its executable named `pixelperch.exe`. Open the bell tab and click **Set up**. Windows will ask for administrator consent to trust the **PixelPerch Plus Preview** self-signed code-signing certificate in the local machine's Trusted People store, then the application registers its own sparse package `PixelPerchPlus.Personal` and restarts. Windows separately controls permission to read notifications. Approve only if you trust the build; declining leaves notification access unavailable. Do not bypass Windows security policy. The certificate and signed MSIX are included for review; the signing key is not included and was destroyed after signing.

The EXE itself remains unsigned. The package identity, publisher and app ID are distinct from upstream PixelPerch, and the setup does not remove other packages or certificates or rewrite the EXE. Notification history and app access start disabled; a successful explicit setup enables the notification preference locally. Existing Windows notifications remain local. If another Plus folder/version is already registered, use it or remove only that Plus package in Windows Settings before registering the new folder; do not remove the original PixelPerch. You can disable notification access in Windows Settings > Privacy & security > Notifications. To remove the package, use Windows Settings > Apps > Installed apps (PixelPerch Plus Preview); if desired, an administrator can remove only the matching certificate from Trusted People after checking its thumbprint. Do not remove upstream certificates.

Windows 10 2004 or later / Windows 11 x64 are targeted. The CI verifies package construction and unit tests; consent and real desktop behavior still need a manual smoke test.

## Offline AI prompt shortcuts

The preview adds three **Copy** tiles to the AI tab: caption, report and customer care. Clicking one copies a generic Vietnamese template to the local clipboard, excluded from Windows clipboard history/cloud sync where supported. It does not open an AI service, paste automatically, read your account or send data. Open your preferred assistant separately, review the template and supply only information you are authorized to share. Disable or remove the three `prompt:` entries in the preset if not wanted. Unknown prompt IDs are not displayed.

## Local dashboard

The optional `[widgets] dashboard = true` flag opens a two-by-two dashboard in the Widgets tab. **Back** reveals the unchanged original weather, drives and timer; reopening Widgets returns to the dashboard. Set the flag to false to keep the original view.

The dashboard reads `data/dashboard.json` beside the executable (never the repository) only when opening the tab or pressing Try again. Copy `dashboard.example.json` there and replace the placeholder timestamp with the real source timestamp. Supply 1–4 metrics; values are strings or null, rendered as an em dash when unavailable. The timestamp must be RFC 3339, and the file is limited to 16 KiB. A malformed or missing file is shown as unavailable, not as zero. The example is a schema demonstration, not real sales data. Never place private business data, credentials or API tokens in the public fork.

For manual updates on Windows, open PowerShell in the extracted portable folder and run `.\Set-Dashboard.ps1`. Enter the source's actual timestamp and four values. Leave missing values blank. The writer validates input, uses a local atomic file replacement and never transmits the data. If Windows blocks the unsigned script, inspect it first and use your normal trusted-script policy; do not disable system-wide script security. The direct authenticated data exporter is a separate integration task. Do not treat the dashboard as live until an authorized local exporter writes the file. The app never uploads the snapshot, initiates commerce requests or collects credentials.

## Verification

CI runs the existing non-ignored tests, builds Windows x64 and packages the portable artifact. Actual desktop interaction, DPI and performance need a Windows smoke test before release.
