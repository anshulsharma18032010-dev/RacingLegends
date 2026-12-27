# Racing Legends 3D (Godot)

A single-player 3D arcade-racing prototype for Android, built with Godot 4.3.

## Current build features
- 3D low-poly Himalayan mountain road, chase camera, traffic and touch driving controls.
- Career race loop with race completion, credits and locally saved progression.
- Garage catalogue with named example cars from BMW, Porsche, Audi, Nissan, Chevrolet, Ford, McLaren, Lamborghini, Ferrari, Bugatti and Koenigsegg.
- Motorcycle catalogue entries including Ducati, BMW Motorrad, Kawasaki and KTM.
- Vehicle unlocks using earned credits.
- Engine, tires, drivetrain, suspension and PRO upgrade levels.
- Selectable World Tour destination labels: Himalayan Pass, Tokyo Neon Run, Venice Coastline, Iceland Ring and Nevada Desert.
- Solo event menu: Time Trial, Drift Attack, Nitro Challenge, Stunt Run and Car Mastery.
- Drift score, daily credit reward, racer profile and achievement display.
- No multiplayer.

## Important asset and gameplay status
This is an early playable prototype, not a finished Asphalt-scale game. The current 3D vehicle mesh is a procedural placeholder; the catalogue names are examples and are not official licensed vehicle models. No manufacturer licences are claimed. The motorcycle entries are catalogue placeholders and do not yet have dedicated motorcycle driving physics/models. The five World Tour choices are currently menu selections; the 3D environment is still the Himalayan prototype map. Special-event entries currently launch the shared race loop; unique stunt ramps, barrel-roll/360 mechanics, fully implemented perfect-nitro timing, decals, paint editor, Racing Pass, real leaderboards and hundreds of detailed 3D vehicle assets remain future work.

Only add external 3D models when their download and redistribution licences explicitly permit use in this game. Manufacturer names and vehicle names are used descriptively; this project is not endorsed by those brands.

## Build
The Android APK is built by GitHub Actions using `.github/workflows/godot-android.yml`. Open the repository Actions tab and download the `RacingLegends-3D-Android` artifact from a successful run.
