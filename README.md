# Wardrobe (Flutter)

Photograph your clothes, dress a model in the Mirror, and plan outfits on a calendar.
This is the Flutter version of the app; `../Wardrobe` (Expo) and `../WardrobeBlazor` work the same way.

## Screens

- **Closet** (`lib/screens/closet_screen.dart`): all your pieces, filterable by category. Tap **Add** to take a
  photo (or choose one), pick a category (Hats, Tops, Outerwear, Dresses, Bottoms, Shoes, Accessories), and save.
  Long press (or right-click) an item to delete it.
- **Mirror** (`lib/screens/mirror_screen.dart`): put an outfit together on a model. Pick a category with the chips
  or by tapping the body (tap the same spot again to cycle, for example Top → Outerwear → Dress), then tap items in
  the rack to put them on or take them off. A dress replaces a top and bottoms, and the reverse. Save it as a named outfit.
- **Outfits** (`lib/screens/outfits_screen.dart`): a month calendar. Select a day, then tap a saved outfit to plan it.
  Days with a plan show a dot. From a planned day you can try it on in the Mirror or unschedule it.

## Data

Everything stays on the device. Photos are saved to the app's documents folder (`wardrobe_photos/`); on web they are
stored inline as data URIs. Items, outfits, and the schedule are JSON in `shared_preferences`.

## Run

```bash
flutter pub get
flutter run            # pick a device: Android, iOS, Chrome, or Windows
```

The camera button appears on Android, iOS, and web. On Windows you can choose a photo from disk.
Building for Windows requires Developer Mode (`start ms-settings:developers`) for plugin symlinks.
