# Private online rooms — November 29, 2026

Play → Play with a friend → Create private room → Copy invite link. Open on a separate browser/device and join. No accounts, ratings, matchmaking, clocks, chat, spectators, or permanent match archive.

Creator is White/Saffron; guest is Black/Emerald. Seat credentials remain in that browser's local storage. Refresh and reconnect with the same browser; clearing storage loses the seat. Rooms expire after 12 hours and are removed by hourly cleanup (up to 500 per sweep). Reopening an invite retains an existing seat. Only invite links, not seat credentials, are shared.

Server: isolated `shatranj-rooms` Firebase functions codebase in the existing project. Dedicated collections `shatranjRoomsV1` and `shatranjRoomLimits`; no changes to other projects or Firestore rules. Server validates every move with chess.js; transactions serialize turns. Domain HTTP 409 errors are returned outside the transaction callback, preventing the Firestore SDK from retrying them as database conflicts. Active state polls every 3 seconds, hidden tabs every 10; heartbeat writes are limited to 20-second intervals. Max two server instances, 12 room creations per IP per hour. Firebase usage charges follow the existing project billing; no cost guarantee.

Confirmed moves alone animate. Reconnect replays full UCI history, preserving castling, en passant, promotions and draw counters. Same move request IDs safely retry after lost responses. Undo and local reset cannot alter a live match. Home/Academy stops polling; reconnect remains available. Existing lessons, narration and computer play are preserved.

Verified:
- Backend unit tests: private seats, expiry, legal moves, stale revision, duplicate requests including checkmate, resignation, draw claims, castling, en passant, underpromotion.
- Independent client harness: join, browser storage refresh, lost move-response retry without duplicate moves, stop.
- Godot integration: no optimistic mutation, confirmed animation, queued opponent move, duplicate snapshots, history replay, black perspective, local reset/undo guards, finished match, home exit.
- Live deployed API: concurrent joins and duplicate moves, third-player and wrong-turn rejection, checkmate, reconnect, CORS, unauthenticated direct Firestore read denied.
- Real Chrome host and independent in-app browser guest: e2-e4 and e7-e5 synchronized in both directions with animations.
- Browser portrait 390×844 and landscape 844×390 (loaded at those sizes): invite dialog, reconnect and restored board position. Browser emulation is not testing on a physical phone. Resizing the active embedded test browser distorted the canvas until reload; device rotation needs a real-phone check.
- Existing rules, computer, loader and PWA tests passed. Godot headless teardown reports the pre-existing resource cleanup warning.

No actual two-phone network test has been performed. Background browser throttling can delay animations; polling catches up upon return. Do not interpret first-release verification as a load test.

To deploy server from online/: npm ci --prefix functions; firebase deploy --only functions:shatranj-rooms --project life-by-adichimp --config firebase.json. Never deploy or delete unrelated codebases.
