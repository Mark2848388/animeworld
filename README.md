# AnimeWorld

Flutter Android app for anime discovery, personal library and native playback.

## Included in this build
- Anime-style dark UI with pink/violet accents.
- AniList GraphQL integration for trending/popular titles and fallback search.
- AnimeGO public catalogue search (`/search/all?q=...`) with title, page URL and poster extraction.
- Poster rendering with loading state and branded fallback when an image is unavailable.
- AniList poster fallback for AnimeGO search results that do not expose a usable image.
- Anime details, local favorites and AnimeGO page hand-off.
- Native Android playback using `video_player` (ExoPlayer underneath), accepting only a direct authorized HLS/DASH/MP4 URL.
- GitHub Actions release APK workflow.

## AnimeGO integration limits
AnimeGO currently has no documented public third-party API available in this project. The app reads public search-result HTML and image URLs; this is markup-dependent and may need adjustment if AnimeGO changes its page structure or rate-limits requests. The canonical site currently redirects `animego.org` to `animego.me`.

The native player cannot play an AnimeGO page URL or an iframe URL. It needs a direct media stream and any required playback headers/API that the provider explicitly authorizes for external apps. This project does not bypass player signatures, access controls, or advertising restrictions. Until an authorized external playback interface is provided, users can open the corresponding AnimeGO page from the anime details/player screen.

## Run locally
1. Install Flutter stable and Android SDK.
2. In this folder run `flutter pub get`.
3. Run `flutter run` or `flutter build apk --release`.

## Build APK on GitHub
Push the project to a GitHub repository. The workflow `.github/workflows/build-apk.yml` builds on pushes to `main`/`master` and can also be started manually from Actions. Download the `AnimeWorld-android-release` artifact from the completed workflow.
