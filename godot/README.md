# Racing Legends 3D — single-player prototype

Godot 4.3 Android arcade racer.

## Current project contents
- Procedural 3D car meshes built from layered body panels, cabin/glass, bumpers, wheels, rims, lights and trim.
- Twenty named car entries: Toyota GR Supra, BMW M4 Competition, Porsche 911 GT3 RS, Audi R8 V10 Performance, Nissan GT-R Nismo, Chevrolet Corvette Z06, Ford Mustang Shelby GT500, Mercedes-AMG GT R, McLaren 570S, Lamborghini Huracan EVO, Ferrari 488 Pista, Porsche 918 Spyder, McLaren 720S, Lamborghini Aventador SVJ, Ferrari SF90 Stradale, Bugatti Chiron, Koenigsegg Jesko, Pagani Huayra, Aston Martin Valkyrie and Rimac Nevera.
- Starter Toyota GR Supra, unlockable garage, credits and saved progress.
- Himalayan 3D road scene, traffic, touch controls, nitro and solo career race loop.
- Race-over menu instead of forcibly reloading the whole scene.
- No multiplayer.

## Asset and licensing note
The car catalogue uses real vehicle names for a personal garage theme. The current 3D car bodies are original procedural low-poly meshes, not manufacturer-supplied CAD or photorealistic licensed models. Manufacturer badges, exact brand designs and official vehicle assets are not included. Private use does not automatically grant rights to copy or redistribute third-party models, so future imported models should have a clear personal-use licence.

## Known limitations
This is not a finished commercial racing game. Vehicle bodies share a common procedural base rather than 20 individually sculpted models. The selected track names still share the Himalayan environment. Dedicated stunt physics, motorcycle driving, detailed environment packs, advanced damage, decal editor, Racing Pass and online features are not implemented. The Android APK must pass a new CI build and on-device test before it can be called stable.
