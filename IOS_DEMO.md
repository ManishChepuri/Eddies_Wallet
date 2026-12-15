# iOS UI demo

Open `EddiesWallet.xcodeproj` in Xcode and run the `EddiesWallet` scheme on an iPhone or iPad simulator.
`project.yml` is the XcodeGen source for the generated project.
To regenerate it, run `xcodegen generate` from the repository root.

## Demo accounts

Use `parent@example.com` and `demo` for the grown-up or `alex` and `demo` for the child.
The grown-up can create additional synthetic accounts during the current app process.
Sign out to use a different account.
These are local fixtures, not real authentication or secure storage.
All changes disappear when the app process ends and do not sync between simulators.
Do not enter real personal information.

The wallet, goal, loan and chore actions exercise an in-memory model only.
They do not connect to Supabase, move real money or enforce authorization on a server.
The allowance and credit-card screens are examples only.
Password recovery, offline caching and synchronization are not implemented.

## Design system

The SwiftUI views use the Eddie's Wallet design system's color tokens, type styles, radii and sticker shadows.
Colors follow the device appearance, using the design system's light and dark themes.
Headings and amounts use Fredoka and other text uses Nunito, both scaled with Dynamic Type.
The fonts are bundled in `EddiesWallet/Fonts` from the official Google Fonts repository (https://github.com/google/fonts) under the SIL Open Font License 1.1, whose text ships beside each font.
Amount and interest-rate fields accept digits with at most one decimal separator and two decimal places.
Either a dot or the device region's decimal separator works, so "10,50" is $10.50 on a device set to Germany.

## Tests

Run the `EddiesWallet` scheme's test action on an iOS simulator, or use `xcodebuild test -project EddiesWallet.xcodeproj -scheme EddiesWallet -destination 'platform=iOS Simulator,name=iPhone 18 Pro'` with an available simulator.
The unit tests cover the connected wallet story and mock role restrictions.
UI tests exercise demo sign-in, a deposit and credit-card learning, and attach simulator screenshots to the test result.
