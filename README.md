<p align="center"><img src="docs/icon.png" width="96" alt="Vista"></p>
<h1 align="center">Vista</h1>
<p align="center">A free wallpaper browser and typography studio for macOS.</p>
<p align="center"><a href="https://github.com/Angell1l/Vista/releases/latest/download/Vista-macOS.zip"><strong>Download Vista for Mac</strong></a> · <a href="https://github.com/Angell1l/Vista/releases/latest">Release notes</a> · <a href="docs/README.he.md">מדריך בעברית</a></p>

![Solstice, Vision and Quiet Money from the included wallpaper collection](docs/collection.jpg)

**macOS 26 or later** · Apple Silicon and Intel · Free and open source · Works offline

Browse 33 built-in wallpapers, including two silent video loops. Add your own photos and videos, make a 6K poster, or switch backgrounds from the menu bar. Vista requires no account, subscription or API key.

## Install

1. [Download Vista-macOS.zip](https://github.com/Angell1l/Vista/releases/latest/download/Vista-macOS.zip) from this repository's releases.
2. Open the ZIP and move **Vista.app** to Applications before launching it. Keep it there so macOS can find the bundled wallpapers.
3. Open Vista. Choose a wallpaper and click **Set Wallpaper** to apply it to all connected displays.

The release is ad hoc signed and has not been notarized by Apple. macOS may block the first launch. See [Apple's guidance on safely opening apps](https://support.apple.com/en-us/102445). You can also review the source and [build locally](#build-from-source).

To verify the ZIP, run `shasum -a 256 ~/Downloads/Vista-macOS.zip` and compare the result with the checksum on the release page.

## Using Vista

| Goal | How |
| --- | --- |
| Browse | Open **Explore** for the Top 10 or scroll down to a collection. **Library** has search, filters and a thumbnail size slider. |
| Preview | Click a card, then press Space in Explore. Pinch or use the zoom slider, drag to pan, and press Escape to return. Zoom affects the preview only. |
| Save favorites | Click the heart on a wallpaper. Find your picks in **Favorites**. |
| Import | Open the sliders at the top right and choose **Import**. Select JPG, PNG, HEIC, TIFF, MP4 or MOV files. Video playback depends on Mac codec support. |
| Make a poster | Choose **Type Studio** under the sliders. Enter up to 48 characters, pick a palette and choose **Save 6K**. Find your 6144 × 3840 PNG under **Type**. |
| Rotate wallpapers | Set **Shuffle every** to 15 minutes, one hour or one day. Shuffle uses favorites when available, otherwise the whole library. |
| Use the menu bar | Click the mountains to browse, preview or set a wallpaper. Use the three dots to stop live playback or quit. |

The Top 10 starts with curated picks and adapts to manual wallpaper changes on your Mac. Previews and scheduled shuffles do not affect the ranking.

### Shortcuts

| Keys | Action |
| --- | --- |
| ← / → | Previous or next wallpaper in Explore |
| Space / Esc | Enter or leave preview |
| ⌘O | Show the gallery |
| ⌥⌘P | Toggle the wallpaper panel while Vista is active |
| ⌘W or ⌘Q | Close the gallery and keep Vista running |
| ⌥⌘Q | Quit Vista completely |

Static wallpapers stay set after quitting. Live wallpapers and scheduled shuffle need Vista to keep running. If another wallpaper app changes your background, pause its automatic rotation before setting a wallpaper in Vista.

## Privacy and removal

Vista stores imports, posters and custom collections in `~/Library/Application Support/Vista/`. Imports are copies. Favorites and ranking counts stay in local preferences. The app has no analytics or cloud sync.

To uninstall, select a different wallpaper in macOS, quit Vista completely and move the app to the Trash. Back up any posters or imports you want to keep before removing the local data folder.

## Build from source

Use macOS 26 or later with Xcode 26 or later and the macOS 26 SDK. The build uses Apple's frameworks and tools with no third-party packages.

```sh
git clone https://github.com/Angell1l/Vista.git
cd Vista
./build.sh
./test.sh
open .build/Vista.app
```

The test checks the app signature, both CPU architectures, bundled images, video playback support and ranking. Copy the built app to Applications for regular use. The universal build was tested on Apple Silicon. Intel hardware was not available for runtime testing.

## License

[MIT](LICENSE). The included collection contains original typography, procedural landscapes and loops, plus three AI-generated illustrations. You can use Vista for free. Your own imports remain yours and are never published by the app.

[Report a bug or suggest a feature](https://github.com/Angell1l/Vista/issues)
