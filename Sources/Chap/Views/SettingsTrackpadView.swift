import SwiftUI

// MARK: - Trackpad Tab

/// Settings > Trackpad. 내장 트랙패드 가장자리를 위아래로 밀어 음량·밝기를 바꾼다. 기본은 꺼짐.
/// 비공개 트랙패드 인터페이스를 쓰므로 이 Mac에서 읽을 수 없으면 켜는 줄을 막고 이유를 보여 준다.
struct TrackpadSettingsView: View {
    @ObservedObject var vm: SettingsViewModel
    let onSave: () -> Void

    /// (렌더 도구) 비공개 인터페이스가 없는 환경에서도 세부 설정까지 그린다.
    static var previewForcesAvailability = false

    private var isAvailable: Bool {
        Self.previewForcesAvailability || TrackpadEdgeController.isAvailable
    }

    private var isBrightnessAvailable: Bool {
        Self.previewForcesAvailability || TrackpadEdgeController.isBrightnessAvailable
    }

    /// 고를 수 있는 일. 내장 화면 밝기를 바꿀 수 없는 Mac에서는 Brightness를 뺀다.
    private var actions: [TrackpadEdgeAction] {
        TrackpadEdgeAction.allCases.filter { $0 != .brightness || isBrightnessAvailable }
    }

    private func binding<Value>(_ keyPath: WritableKeyPath<TrackpadEdgeSettings, Value>)
        -> Binding<Value>
    {
        Binding(
            get: { vm.trackpadEdges[keyPath: keyPath] },
            set: { newValue in
                vm.trackpadEdges[keyPath: keyPath] = newValue
                onSave()
            })
    }

    private var activationSubtitle: String {
        guard isAvailable else { return "Not available on this Mac." }
        switch vm.trackpadEdges.activation {
        case .off: return "Slide in from an edge, then up or down."
        case .always: return "Any slide in from an edge."
        case .holdingOption: return "Only while you hold ⌥ Option as you slide in."
        }
    }

    var body: some View {
        SettingsFormPage {
            Section {
                SettingsRow(
                    title: "Edge Controls",
                    subtitle: activationSubtitle,
                    help: "Start with your finger off the trackpad, slide onto the left or right "
                        + "edge, then move up or down. Touches that start in the middle, while "
                        + "typing, or with two fingers are ignored. No permission needed; "
                        + "Chap reads finger positions only and keeps nothing."
                ) {
                    Picker("Edge Controls", selection: binding(\.activation)) {
                        ForEach(TrackpadEdgeActivation.allCases, id: \.self) {
                            Text($0.title).tag($0)
                        }
                    }
                    .pickerStyle(.segmented)
                    .labelsHidden()
                    .fixedSize()
                }
                .disabled(!isAvailable)
            }

            if isAvailable {
                edgesSection
                feelSection
            }
        }
    }

    private var edgesSection: some View {
        Section {
            TrackpadEdgeDiagram(
                leftEdge: binding(\.leftEdge), rightEdge: binding(\.rightEdge),
                touchGuard: vm.trackpadEdges.touchGuard, zone: vm.trackpadEdges.zone,
                actions: actions)

            Picker("Area", selection: binding(\.zone)) {
                ForEach(TrackpadEdgeZone.allCases, id: \.self) { Text($0.title).tag($0) }
            }
            .pickerStyle(.segmented)
            .help("Where along the edge a slide may start.")
        } header: {
            SettingsSectionHeader(
                title: "Edges", systemImage: "rectangle.lefthalf.inset.filled",
                note: isBrightnessAvailable
                    ? "Click an edge to choose its job. Slide in from outside, then up or down."
                    : "Click an edge to choose its job. No built-in display here for Brightness.")
        }
        .disabled(!vm.trackpadEdges.isEnabled)
    }

    private var feelSection: some View {
        Section {
            Picker("Speed", selection: binding(\.speed)) {
                ForEach(TrackpadEdgeSpeed.allCases, id: \.self) { Text($0.title).tag($0) }
            }
            .pickerStyle(.segmented)
            .help("How far one slide goes. Standard covers the full range in one edge length.")

            Picker("Touch Guard", selection: binding(\.touchGuard)) {
                ForEach(TrackpadTouchGuard.allCases, id: \.self) { Text($0.title).tag($0) }
            }
            .pickerStyle(.segmented)
            .help(
                "The strips in the picture show how close to the edge a touch must land. "
                    + "Strong also waits longer after typing.")

            SettingsRow(title: "Feedback", subtitle: "While you slide.") {
                HStack(spacing: 14) {
                    Toggle("Level Bar", isOn: binding(\.showsHUD))
                    Toggle("Haptics", isOn: binding(\.playsHaptics))
                }
                .toggleStyle(.checkbox)
                .fixedSize()
            }
        } header: {
            SettingsSectionHeader(title: "Feel", systemImage: "hand.draw")
        }
        .disabled(!vm.trackpadEdges.isEnabled)
    }
}
