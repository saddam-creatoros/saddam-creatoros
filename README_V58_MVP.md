# CreatorOS V58 — MVP Consolidation

CreatorOS is now treated as one product instead of a sequence of isolated version demos.

Run the Flutter app from `flutter/`.

### Services
```bash
cd render-service
npm install
npm start                 # video service :8080
npm run audio             # if configured by the audio server entrypoint
npm run collaboration    # collaboration :8092
```

The audio service remains available as its existing `audio-server.mjs` entrypoint on port 8091.

### Important
The repository is a consolidation baseline. Flutter compilation has not been performed in this environment because the Flutter SDK is unavailable. Node syntax and archive integrity are checked before release of the archive.
