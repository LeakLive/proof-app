PROOF APP - first real IPA test

What this proves:
I write SwiftUI, GitHub's Mac compiles it, you install the IPA on your 17e.
No Mac at home. No fake clone.

How it runs:
1. This folder goes to a GitHub repo.
2. GitHub Actions (macos-latest) runs XcodeGen + xcodebuild, signing off.
3. It uploads ProofApp.ipa as a downloadable artifact.
4. You download the IPA on your phone.
5. Install it in siboot with Custom .ipa, same way Delta went on.
6. Free Apple ID rules still apply: 7 days, then refresh. 3 sideloaded apps max.

After this works, any SwiftUI app I write drops into this same pipeline.
