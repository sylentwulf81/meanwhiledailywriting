import SwiftUI

struct ContentView: View {
    @State private var output = "Hello, world!"
    @State private var writingDestination = WritingDestination.stdout

    var body: some View {
        VStack(spacing: 20) {
            Text(output)
                .padding()

            Button("Write to Destination") {
                writeText("Hello, Swift!", to: writingDestination)
            }

            Picker("Destination:", selection: $writingDestination) {
                Text("Standard Output").tag(WritingDestination.stdout)
                Text("File").tag(WritingDestination.file)
            }
            .pickerStyle(SegmentedPickerStyle())
            .padding()
        }
        .padding()
    }

    func writeText(_ text: String, to destination: WritingDestination) {
        switch destination {
        case .stdout:
            print(text)
            output = "Written to stdout: \(text)"
        case .file:
            let filename = getDocumentsDirectory().appendingPathComponent("output.txt")
            do {
                try text.write(to: filename, atomically: true, encoding: .utf8)
                output = "Written to file: \(filename.path)"
            } catch {
                output = "Failed to write to file: \(error.localizedDescription)"
            }
        }
    }

    func getDocumentsDirectory() -> URL {
        FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
    }
}

enum WritingDestination: String, CaseIterable, Identifiable, Hashable {
    case stdout
    case file

    var id: String { self.rawValue }
}
