import SwiftUI

struct ContentView: View {
    @State private var taps = 0

    var body: some View {
        VStack(spacing: 20) {
            Text("It works.")
                .font(.largeTitle.bold())
            Text("Real SwiftUI. Built in the cloud.\nInstalled through siboot.")
                .multilineTextAlignment(.center)
                .foregroundStyle(.secondary)
            Button("Tap me: \(taps)") {
                taps += 1
            }
            .buttonStyle(.borderedProminent)
            Text(UIDevice.current.systemName + " " + UIDevice.current.systemVersion)
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
        .padding()
    }
}

#Preview {
    ContentView()
}
