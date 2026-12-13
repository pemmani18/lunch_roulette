# Lunch Roulette

A Flutter mock app for helping a group decide where to eat and what to order.

## Try it

1. Choose **Create a group** and enter a group name, restaurants, and comma-separated dishes.
2. Share the generated six-character invite code.
3. Join the group with a name and code, then vote for a restaurant and one of its dishes.
4. Review the current restaurant and dish tallies. A member can change their vote or let another person vote.

This prototype keeps groups and votes in memory on the current device. Invite codes do not sync across devices and data is lost when the app restarts.

## Run

```sh
flutter pub get
flutter run
```

Run the widget and store tests with `flutter test`.
