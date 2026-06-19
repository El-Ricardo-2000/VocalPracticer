# VocalPracticer

A simple iOS app (Swift + SwiftUI) that plays piano tones across the full 88-key range for
vocal-range practice and warm-ups, with a live pitch-contour visualization, a count-in, and
five practice patterns.

This is the **public source mirror**, published so anyone can verify the app's behaviour —
in particular the [privacy policy](PRIVACY.md): VocalPracticer collects no data, never accesses
the Internet, and does not use the microphone.

## Building

Open `VocalWarmup.xcodeproj` in Xcode and run.

The app normally plays through the **YDP Grand Piano** SoundFont (Yamaha Disklavier Pro samples,
FreePats, CC BY 3.0). That ~118 MB `.sf2` is **not** included in this source mirror; without it
the app falls back to the system sampler's built-in voice, so it still builds and runs. To use
the real piano, download the SoundFont from
<https://freepats.zenvoid.org/Piano/acoustic-grand-piano.html> and add it to the `VocalWarmup`
group as `YDP-GrandPiano.sf2`. See `YDP-GrandPiano-LICENSE.txt` for the attribution terms.

## Privacy

See [PRIVACY.md](PRIVACY.md).
