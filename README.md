# Clash Assistant

Flutter Android app, Arabic-first with English toggle. The app stores player settings, upgrade timers, saved layout links, clan cards, daily tasks and local notes on the device.

## App icon
The approved royal-purple-and-gold image is included at `assets/icon/app_icon.png` and generated as the Android launcher icon during the workflow.

## Build APK with GitHub Actions
1. Create a GitHub repository and upload the contents of this folder to its root.
2. Push to the default branch, or open **Actions → Build Clash Assistant APK → Run workflow**.
3. Download the `clash-assistant-apk` artifact from the completed workflow.

## Important integration limits
- The app does not connect to Supercell's private game data. Live player/clan lookup and official join requests require a valid Clash of Clans API token and a secure backend proxy; never embed that token in a public mobile app.
- Clan pages and messages in this initial build are device-local, not a shared online community. Cross-device sync and real-time chat require a backend (for example Supabase) and user authentication.
- Upgrade durations are entered by the player; the app estimates completion from the entered timers and builder count. It does not claim to know the live in-game upgrade catalog.
- Layout links are user-supplied. The app can copy, share and open links; official in-game deep links work only when the user enters a valid link supplied by the game.
- Reminder notifications are scheduled locally on the device. Android may defer inexact notifications to conserve battery.
