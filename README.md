# Eli Elliott Mobile App

A collection of Flutter apps built while learning mobile development — small, focused exercises alongside a couple of larger ones.

| Project | Description |
|---|---|
| [`ephesians_journey`](./ephesians_journey) | A game-like, cartoon-parchment journey through the book of Ephesians (web-first, no APIs) |
| [`favorite_places_app`](./favorite_places_app) | Save and browse favorite locations with photos and a map picker |
| [`Meals_App`](./Meals_App) | Recipe browser with category filtering and favoriting |
| [`Quiz_App`](./Quiz_App) | Multiple-choice quiz with score tracking |
| [`Expense_App`](./Expense_App) | Expense tracker with categories and running totals |
| [`shopping_list_app`](./shopping_list_app) | Shared shopping list with add/check-off/remove |
| [`todo_app`](./todo_app) | Basic to-do list |
| [`Dice_App`](./Dice_App) | Two-dice roller |
| [`login_app`](./login_app) / [`login_page`](./login_page) | Firebase-authenticated login flow exercises |

Each subdirectory is an independent Flutter project with its own `pubspec.yaml`. To run one:

```bash
cd <project_name>
flutter pub get
flutter run -d <device>
```

Some of the Firebase-backed apps (`login_app`, `login_page`) ship with a working `firebase_options.dart` for a demo project; point them at your own Firebase project via `flutterfire configure` if you want persistent data.
