import Foundation
import Vision

let screenshot = URL(fileURLWithPath: CommandLine.arguments[1])
let recognition = VNRecognizeTextRequest()
try VNImageRequestHandler(url: screenshot).perform([recognition])
let indicators = ["Example Domain", "example.com", "Safari", "Welcome", "Allow", "Privacy", "Keychain"]
let text = recognition.results?.compactMap { $0.topCandidates(1).first?.string } ?? []
for line in text where indicators.contains(where: { line.localizedCaseInsensitiveContains($0) }) {
    print("Safari screen: \(line)")
}
