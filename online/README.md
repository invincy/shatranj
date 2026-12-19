# Shatranj rooms and friends

`online/` on `editable-godot` is the maintained server source. It imports the
existing room service formerly archived on `main` under
`source/private-rooms/online/`. The two-seat room protocol and chess.js move
validation stay compatible with existing clients and games.

## Friends

Players sign in with the existing Firebase Google provider, then claim one
case-insensitive username (3–20 letters/numbers/underscores, initial letter).
The server verifies the Firebase ID token, including revocation, and takes the
owner UID only from that verified identity. No password, email address or phone
number is stored in chess profiles or returned in friend lists.

`shatranjPlayersV1/{uid}` stores that player's username, mutual friends, bounded
pending requests, invitations, per-account rate buckets and current room ID.
`shatranjUsernamesV1/{username}` enforces unique claims transactionally. These are
server-only collections; no Firestore rules are changed or opened. A pending
friend request requires acceptance. Removing a friend cancels pending invites;
it does not destroy a game already accepted.

Friend requests expire after seven days; game invitations after ten minutes.
Accepting an invitation atomically creates and joins the existing room with two
distinct private seat credentials, and stores each credential only in its own
account's server record. The public response returns only the caller's seat,
and only after acceptance. Account game credentials are never copied into the
anonymous room credential store. Refresh restores the signed-in player's seat;
account changes invalidate pending responses and room joins.

The friend limit is 100. There are at most 40 pending requests and 20 invitations
per account, with 30 new friend requests and 12 game invitations per hour.
Existing room expiry remains 12 hours; friends and usernames persist.

The lobby polls every ten seconds while open, every thirty seconds while closed,
and suspends polling while the document is hidden. Existing room move polling is
unchanged. Google sign-in requires an online browser that supports its popup.
Private room codes and links remain available as the secondary guest option.

## Checks

```sh
npm ci --prefix online/functions --ignore-scripts
npm --prefix online/functions test
npm exec --prefix online/functions -- playwright install chromium
node online/functions/friends-browser.cjs
npx --yes firebase-tools@13.24.1 emulators:exec --only firestore \
  --project demo-shatranj-friends --config online/firebase.test.json \
  'node online/functions/emulator-test.cjs'
```

Unit checks cover ownership, consent, expiry, quotas, retries and HTTP identity
validation. The real Firestore emulator checks concurrent claims/acceptance and
closed direct-client reads. Independent Chromium contexts exercise account
registration, direct invitation, confirmed moves, reload, delayed account changes
and 320/390/1280 layouts. Those fixtures do not establish production IAM or a
real Google sign-in.

## Targeted activation

After the tested source is committed and Firebase CLI authentication is available:

```sh
firebase deploy --project life-by-adichimp --config online/firebase.json \
  --only functions:shatranj-rooms:shatranjPlayers
```

Deploy only this new function. Do not deploy/delete unrelated codebases or rules,
and do not replace the original room/cleanup functions as part of this release.
Verify unauthenticated/invalid-token rejection, then a real signed-in username,
friend acceptance and two-seat game before publishing the friend-enabled client.
Keep Firebase tokens and seat credentials out of logs and public CI inputs.

Prepared and locally verified on 13 December 2026. Production authentication,
function deployment and real Google-account acceptance remain pending until an
authenticated project deployment session is available.
