# Saved friends and direct invitations

Play → Play with friends restores the existing Firebase Google session. Choose
one unique chess username, add a friend's username and accept their request.
Invite sends a persistent in-app request; Join opens the two-player game directly.
The sender's waiting lobby opens the match after acceptance. Returning players
keep their friends and can resume an accepted, unexpired match on another device.

The secondary private-room-code/link flow is preserved. The lobby is bounded and
scrollable on phones, with separate request, invitation and friend rows. It never
renders remote usernames as HTML. Tutorials, narration and computer play are
unchanged. Standing-facing changes are documented separately.

See [server source, schema, tests and activation](../online/README.md).
The browser feature must remain unpublished until the new authenticated player
service is deployed and checked. Native/fixture tests alone are not production
account-permission evidence.
