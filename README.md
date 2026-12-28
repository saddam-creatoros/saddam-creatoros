# CreatorOS V57 — Professional Audio Studio Production Collaboration

V57 builds on V56 with production collaboration reliability: autosave, offline queueing, role-aware write protection, reconnect-aware synchronization and the existing realtime presence/conflict workflow.

Start the collaboration server:

```bash
cd render-service
npm install
npm run collaboration
```

Default port: `8092`.

Flutter app:

```bash
cd flutter
flutter pub get
flutter run
```

The Flutter build must be verified in an environment with the Flutter SDK installed.
