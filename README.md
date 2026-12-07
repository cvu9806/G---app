# Cozy Closet (iOS MVP)

A cozy sorting puzzle for iPhone. Each client has a messy closet and a story. Grab clothes from
the laundry basket, fold them, and stack them on shelves (one item type per stack), while
keeping the client's rules. Hidden keepsakes in the basket unlock little story moments, and each
client ends with a bonus "style the client" round.

Built with SwiftUI, iOS 17+, iPhone, portrait. In-game text is US English.

## What is in this MVP

| Area | Status |
| --- | --- |
| Core loop: basket → fold → shelf, undo, restart, stars vs. par | Done |
| Client rules (e.g. "tops on the top row"), live rule check marks | Done |
| Story mode and Zen mode (no move count) | Done |
| 15 levels, 5 clients (Chapter 1 · Maple Street), data in JSON | Done |
| Hidden keepsakes (8) with story quotes, keepsake shelf | Done |
| Style the client bonus (3 categories, hearts, rare items) | Done |
| My Closet decor (walls, rugs, decor bought with coins) | Done |
| Shop: Remove Ads $4.99, Starter Kit, coin packs, free-coin ads | Done (StoreKit 2) |
| Rewarded ads: +1 shelf, double coins, free coins, borrow rare | Done (mock ad) |
| Interstitial every 3rd level from level 4, skipped with Remove Ads | Done (mock ad) |
| Save progress on device (no backend) | Done |
| Unit tests: every level's stored solution replays to a win | Done |

### Deferred (not in the MVP)

- Real ad SDK (AdMob or AppLovin MAX). `Services/AdService.swift` has one place to plug it in.
- App Store Connect products (IDs are ready, see below), real prices for kit and coin packs.
- Custom fonts (Outfit, Nunito Sans). SF Rounded is used for now.
- Sound and ASMR fold clips for Zen mode, music.
- More chapters and levels, a hint button (each level already stores its solution), daily rewards.
- Analytics, push notifications, iCloud save, iPad layout, localization.
- App icon is a placeholder drawn by `Tools/make_icon.py`.

## Running it

You need a Mac with Xcode 16 or newer (free from the Mac App Store).

1. Download the code: on GitHub, press **Code → Download ZIP**, or `git clone` the repo.
2. Double-click `CozyCloset.xcodeproj` to open it in Xcode.
3. At the top of Xcode, pick a simulator such as **iPhone 16**, then press **Run** (▶ or ⌘R).

To run on your own iPhone: plug it in, select it at the top, open the **CozyCloset** target →
**Signing & Capabilities**, choose your Apple ID under **Team**, and change the Bundle Identifier
to something unique (e.g. `com.yourname.cozycloset`). A free Apple ID works for testing on your
own phone; publishing needs the Apple Developer Program ($99/year).

### No Mac?

- Every push to GitHub runs `.github/workflows/ios.yml` on a free macOS machine: it builds the app,
  runs the tests and takes simulator screenshots (download them from the run's **Artifacts**).
- To play it yourself without a Mac, rent a cloud Mac (e.g. MacinCloud, by the hour) or ship test
  builds to your iPhone via TestFlight using Xcode Cloud or Codemagic (needs the Apple Developer
  Program).

### Testing purchases

The scheme points at `CozyCloset.storekit`, so purchases work in the simulator without App Store
Connect. If Xcode does not pick it up: **Product → Scheme → Edit Scheme… → Run → Options →
StoreKit Configuration → CozyCloset.storekit**. If no products load at all, Debug builds grant
purchases instantly so the flows can still be tried.

Product IDs: `com.cozycloset.removeads` (non-consumable, $4.99), `com.cozycloset.starterkit`
(non-consumable), `com.cozycloset.coins1000`, `com.cozycloset.coins3000`,
`com.cozycloset.coins8000` (consumables). Kit and coin prices are placeholders.

### Jump to a screen

Add a launch argument in **Edit Scheme → Run → Arguments**: `-screen play`, `-screen win`,
`-screen style`, `-screen clients`, `-screen closet` or `-screen shop`. Debug builds also show
"unlock all" and "reset" buttons at the bottom of Home.

## Adding levels

Levels live in `CozyCloset/Resources/levels.json` and clients in `clients.json`. Levels are made
by `Tools/gen_levels.py`, which builds each level from a plan, proves it can be solved with a
breadth-first search, sets par from the shortest solution, and stores that solution:

```
python3 Tools/gen_levels.py CozyCloset/Resources/levels.json
```

Edit the `PLAN` list in the script to add levels. A new client also needs an entry in
`clients.json` (story lines, keepsakes, style options). The unit tests check that every level
loads, has full stacks of each item, and that its stored solution wins under the app's own rules.

## Code map

```
CozyCloset/
  App/        app entry, navigation (Router), theme and button styles
  Models/     Item, Level, Client and the JSON content loader
  Game/       LevelEngine (pure puzzle rules), GameSession (one play), GameStore (save data)
  Services/   AdService (mock ads), PurchaseService (StoreKit 2), Haptics
  UI/         RootView + tab bar, screens, drawing components
  Resources/  levels.json, clients.json, Assets.xcassets
CozyClosetTests/  LevelEngine and content tests
Tools/            level generator, icon generator
```
