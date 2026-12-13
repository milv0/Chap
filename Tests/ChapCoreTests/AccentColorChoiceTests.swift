import Foundation
import Testing

@testable import Chap

@Suite("Accent color")
struct AccentColorChoiceTests {
    private func luminance(_ hex: String) -> Double {
        NotchContrastPolicy.relativeLuminance(hex: hex)
    }

    private func ratio(_ hex: String, against background: String) -> Double {
        NotchContrastPolicy.contrastRatio(
            luminance: luminance(hex), against: luminance(background))
    }

    @Test("the default stays Chap's original blue")
    func defaultIsOriginalBlue() {
        #expect(AccentColorChoice.default == .blue)
        #expect(AccentColorChoice.blue.hex == "#3664FF")
        #expect(AccentColorChoice.blue.lightHex == "#89A3FF")
        #expect(NotchContrastPolicy.accentHex == "#3664FF")
    }

    @Test("Settings offers seven colors, blue first")
    func sevenColorsBlueFirst() {
        #expect(AccentColorChoice.allCases.count == 7)
        #expect(AccentColorChoice.allCases.first == .blue)
    }

    @Test(
        "every accent stays readable as an icon on white Settings and the black notch",
        arguments: AccentColorChoice.allCases)
    func accentContrast(choice: AccentColorChoice) {
        #expect(ratio(choice.hex, against: "#FFFFFF") >= NotchContrastPolicy.nonTextMinimumRatio)
        #expect(ratio(choice.hex, against: "#000000") >= NotchContrastPolicy.nonTextMinimumRatio)
        #expect(
            ratio(choice.lightHex, against: "#000000") >= NotchContrastPolicy.nonTextMinimumRatio)
        // 밝은 변형은 어두운 바탕용이라 기본색보다 밝아야 한다.
        #expect(luminance(choice.lightHex) > luminance(choice.hex))
    }

    @Test("the contrast check uses the accent it is given")
    func contrastCheckUsesGivenAccent() {
        // 노치 기본 패널(검정)에서는 모든 색을 쓸 수 있다.
        for choice in AccentColorChoice.allCases {
            #expect(
                NotchContrastPolicy.usesAccentForeground(
                    backgroundHex: "#000000", accentHex: choice.hex))
        }
        // 같은 색 바탕에서는 쓰지 않는다.
        #expect(
            !NotchContrastPolicy.usesAccentForeground(
                backgroundHex: AccentColorChoice.green.hex,
                accentHex: AccentColorChoice.green.hex))
    }

    @Test("crimson stays clearly apart from the danger red")
    func crimsonIsNotDangerRed() {
        // 위험 빨강(#EB4444)보다 확실히 어둡다: 휘도 차이가 대비 1.5:1 이상.
        #expect(ratio(AccentColorChoice.red.hex, against: "#EB4444") >= 1.5)
        #expect(AccentColorChoice.red.rawValue == "red")
    }

    @Test("a missing or unknown accent reads as blue")
    func missingOrUnknownIsBlue() throws {
        let missing = try JSONDecoder().decode(Config.self, from: Data(#"{"sites":[]}"#.utf8))
        #expect(missing.accentColor == .blue)
        let unknown = try JSONDecoder().decode(
            Config.self, from: Data(#"{"accentColor":"teal-from-the-future","sites":[]}"#.utf8))
        #expect(unknown.accentColor == .blue)
    }

    @Test("the chosen accent is saved and read back")
    func roundTrips() throws {
        let data = try JSONEncoder().encode(Config(accentColor: .orange, sites: []))
        let json = try JSONSerialization.jsonObject(with: data) as? [String: Any]
        #expect(json?["accentColor"] as? String == "orange")
        #expect(try JSONDecoder().decode(Config.self, from: data).accentColor == .orange)
    }

    @Test("Settings tracks an accent change as unsaved until saved")
    func viewModelTracksAccent() {
        let vm = SettingsViewModel(config: Config(sites: []))
        #expect(!vm.hasChanges)
        vm.accentColor = .green
        #expect(vm.hasChanges)
        #expect(vm.config.accentColor == .green)
        vm.markGlobalsSaved()
        #expect(!vm.hasChanges)
        vm.applyImportedConfig(Config(accentColor: .pink, sites: []))
        #expect(vm.accentColor == .pink)
    }
}
