# Dots Skydive Meter

Dots Skydive Meter is a **native macOS menu bar app** that turns your weekly Codex usage into a skydiving animation. Every percentage point of weekly Codex quota spent sends a Dot skydiving across your Mac desktop. After the fourth landing, the plane flies off and the crew waits for the next flight.

<p align="center"><img src="docs/demo.gif" width="320" alt="Four Dots parachuting from a blue plane and landing above the Dock"></p>

[**Download the Mac app (v2.2)**](https://github.com/cerealbox39/dots-skydive-meter/actions/runs/50116064446/artifacts/17197957231) · [Watch the demo with sound](docs/demo.mp4)

## Install on your Mac

The prebuilt app runs on **Apple silicon (M1 or newer) with macOS 14 Sonoma or later**. You don't need Xcode to use it. For Intel Macs, see [Build from source](#build-from-source).

1. Sign in to GitHub and click **Download the Mac app** above. You can also open the [verified build](https://github.com/cerealbox39/dots-skydive-meter/actions/runs/50116064446) and click **SkydiveMeter-macOS** under **Artifacts**.
2. In Finder, unzip `SkydiveMeter-macOS.zip`, then unzip `SkydiveMeter.zip` inside it. Safari may already have unpacked the first ZIP.
3. Quit any running copy, drag **Skydive Meter Dots.app** into **Applications**, then open it.
4. Look for **🪂** in the menu bar. The app runs there without a Dock icon or main window.

The app is ad hoc signed and hasn't been notarized by Apple. If macOS blocks the first launch and you trust the download, go to **System Settings → Privacy & Security**, choose **Open Anyway** for Skydive Meter Dots, and confirm.

GitHub Actions downloads expire. If the link has expired, open the [macOS build history](https://github.com/cerealbox39/dots-skydive-meter/actions/workflows/mac.yml) and select a successful run with an available artifact.

## Connect Codex

You can [try a flight](#try-a-flight) in Demo Mode without Codex. For live readings, install the [Codex CLI](https://github.com/openai/codex) and run `codex login` in Terminal if you haven't signed in yet. Turn off **Demo Mode** in the 🪂 menu and choose **Refresh Usage**. You can close Terminal while the app checks your quota in the background.

## Try a flight

Click 🪂 in the menu bar. A dash means there is no reading yet. Enable Demo Mode to start at 100%. Press ⇧⌘D once to send Blue out of the plane. Choose Drop 3 Points to send Green, Yellow and Pink in formation. The plane departs after the fourth landing. A fifth drop starts a new flight. Jump to 50% sets a fresh demo baseline. Jump to 0% skips ahead to the final flight, where all four rest until reset. Reset restores the simulated 100%. Leaving Demo Mode restores the latest live reading.

| Shortcut | Action |
| --- | --- |
| ⇧⌘S | Hide or show |
| ⇧⌘D | Simulate one drop during demo |

Global shortcuts can take precedence over shortcuts in other apps while running. Registration conflicts appear in the menu. The overlay follows the pointer's display. Sound starts off. Reduce Motion uses the macOS Accessibility setting.

Always On keeps the display visible. Prompt Pulse Only fades after three seconds. Dots finishes active jumps before fading in pulse mode. In Always On, landed characters wait above the Dock for their friends.

Auto-hide checks mirrored displays, some sharing process/window names and foreground windows covering the entire display. It can hide during other full-screen apps and miss third-party sharing. Use ⇧⌘S before presenting if visibility matters. Turn off auto-hide for full-screen demo recording.

## Data and estimates

Every 25 seconds and on refresh, the app starts a local Codex app-server and requests account/rateLimits/read. It selects the 10,080-minute window. The displayed pool depends on the account and limits returned by Codex. The app also checks the eight most recently modified rollout files in today's and yesterday's ~/.codex/sessions folders each second, reading up to 512 KiB of new data per file. It extracts token_count rate limits locally. It does not read auth files or send session content anywhere.

One percentage point equals 100 feet. Changes are rounded to whole points. A live update can include multiple prompts or none. Impact extrapolates up to six changed readings and can be unreliable during irregular use. Dots starts with the first reading as its baseline. Each subsequent point spent triggers one jump. The quota rail updates immediately, even if several flights are queued. A new week clears queued flights. If refresh fails, check the last-known status in the menu.

## Build from source

For local development or an Intel Mac, use macOS 14 or later and Xcode 15+ or the corresponding Command Line Tools.

```sh
git clone https://github.com/cerealbox39/dots-skydive-meter.git
cd dots-skydive-meter
bash build-app.sh
open "dist/Skydive Meter Dots.app"
```

To build and launch a demo instead, run `bash start-dots.sh`. To install in your user Applications folder, quit the app and run `bash "Install Dots.command"`. The installer backs up an existing Dots installation.

## Verification

Run `swift test` for quota tests. The included GitHub Actions workflow builds the Mac app and archives it on pushes and pull requests. For a desktop smoke test, check Dots at 100%, 50% and 0%, verify clicks pass through, then repeat with Reduce Motion and a full-screen app. Check that switching out of demo restores the account reading.

## License

[MIT](LICENSE). This is an independent project.
