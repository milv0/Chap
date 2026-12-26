import Foundation
import Testing

@testable import Chap

@Suite("Notch slots board and CPU line")
struct NotchSlotsBoardTests {
    private let full: [NotchWidget] = [
        .screenshots, .downloads, .launchers, .apps, .awake, .todo,
    ]

    @Test("swapping two placed widgets keeps both")
    func swapKeepsBoth() throws {
        let next = try #require(NotchSlotsBoard.assigning(.launchers, to: 4, in: full))
        #expect(next[2] == .awake)
        #expect(next[4] == .launchers)
        #expect(NotchSlotsBoard.assigning(.launchers, to: 0, in: full) == nil)
    }

    @Test("clearing a slot sends its widget to the Add row")
    func clearingSendsToAdd() throws {
        let cleared = try #require(NotchSlotsBoard.assigning(.none, to: 5, in: full))
        #expect(NotchSlotsBoard.unplaced(in: cleared) == [.todo, .textTools])
        #expect(NotchSlotsBoard.unplaced(in: full) == [.textTools])
    }

    @Test("the CPU line is on by default and its off state is saved")
    func cpuLineDefaultsOnAndSaves() throws {
        #expect(Config(sites: []).notchSystemBar)
        let missing = try JSONDecoder().decode(Config.self, from: Data(#"{"sites":[]}"#.utf8))
        #expect(missing.notchSystemBar)
        let data = try JSONEncoder().encode(Config(notchSystemBar: false, sites: []))
        let json = try JSONSerialization.jsonObject(with: data) as? [String: Any]
        #expect(json?["notchSystemBar"] as? Bool == false)
        #expect(try !JSONDecoder().decode(Config.self, from: data).notchSystemBar)
    }

    @Test("Settings tracks the CPU line as a change and imports it")
    func viewModelTracksCPULine() {
        let vm = SettingsViewModel(config: Config(sites: []))
        #expect(vm.notchSystemBar)
        vm.notchSystemBar = false
        #expect(vm.hasChanges)
        #expect(!vm.config.notchSystemBar)
        vm.markGlobalsSaved()
        #expect(!vm.hasChanges)
        vm.applyImportedConfig(Config(notchSystemBar: true, sites: []))
        #expect(vm.notchSystemBar)
    }
}
