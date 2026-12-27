import AppKit
import SwiftUI

/// 노치 Text Tools 칸. 입력칸에 시각이나 JSON을 붙여 넣으면(⌘V) 바꾼 결과를 늘어놓고, 결과를 누르면 복사한다.
/// 사용자가 직접 붙여 넣으므로 Chap은 클립보드를 읽지 않는다. 인터넷을 쓰지 않고, 아무것도 저장하지 않는다.
/// 판별 규칙은 `TextInspector`(ChapCore), 시간대는 Settings → Tools → Text Tools에서만 고른다.
struct NotchTextToolsView: View {
    let palette: NotchWidgetPalette

    /// 시간을 보여 줄 시간대 ID. AppDelegate가 config에서 채운다.
    static var timeZoneIdentifiersProvider: () -> [String] = {
        TextToolsTimeZones.defaultIdentifiers
    }

    /// 이름 열 폭: `Unix`·`Pretty`·`KST`가 들어가는 만큼. 더 긴 이름은 끝을 줄인다.
    private static let labelWidth: CGFloat = 36
    /// 결과 값 글꼴. 다른 칸 본문(12pt)보다 한 단계 작게 해 칸을 좁힌다.
    static let valueFont = Font.system(size: 11).monospacedDigit()
    /// 칸 폭: 날짜 한 줄(`2026-12-26 14:00`)이 잘리지 않는 가장 좁은 폭. JSON은 가운데를 줄여 보인다.
    static var columnWidth: CGFloat {
        // 숫자는 고정폭(monospacedDigit)으로 그리므로 가장 넓은 숫자 0으로 잰다.
        let font = NSFont.monospacedDigitSystemFont(ofSize: 11, weight: .regular)
        let value =
            ceil(("0000-00-00 00:00" as NSString).size(withAttributes: [.font: font]).width) + 6
        let row = 6 + labelWidth + 6 + value + 6
        let header =
            NotchTextMetrics.headerWidth(title: "Text Tools") + 8
            + NotchTextMetrics.metaWidth("Unix Time") + 6
        return ceil(max(row, header))
    }

    /// (렌더 도구) 첫 프레임의 입력. 앱 실행 중에는 nil이다.
    static var previewInput: String?

    @State private var input = NotchTextToolsView.previewInput ?? ""
    @State private var copiedValue: String?
    @State private var copiedToken = 0
    @FocusState private var isFocused: Bool

    private struct Row: Identifiable {
        let id: Int
        let label: String
        let value: String
    }

    private var inspections: [TextInspector.Inspection] {
        let zones = Self.timeZoneIdentifiersProvider().compactMap(TimeZone.init(identifier:))
        return TextInspector.inspect(input, timeZones: zones)
    }

    /// 판별한 유형들의 결과를 한 목록으로. 첫 유형이 아닌 결과는 이름 앞에 유형을 붙여 헷갈리지 않게 한다.
    private var rows: [Row] {
        var rows: [Row] = []
        for (index, inspection) in inspections.enumerated() {
            for conversion in inspection.conversions {
                let prefix =
                    index == 0 ? "" : "\(inspection.kind.title) · "
                rows.append(
                    Row(id: rows.count, label: prefix + conversion.label, value: conversion.value))
            }
        }
        return rows
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            header
            VStack(alignment: .leading, spacing: NotchAppIconTile.listRowSpacing) {
                field
                if input.isEmpty || rows.isEmpty {
                    Text(
                        input.isEmpty
                            ? "Click a result to copy."
                            : "Not a time or JSON."
                    )
                    .font(DS.notchMeta)
                    .foregroundColor(palette.secondary.opacity(0.8))
                    .padding(.horizontal, 6)
                    .padding(.top, 4)
                } else {
                    // 결과가 3줄을 넘으면 스크롤한다. 스크롤바는 숨긴다(다른 선반과 같다).
                    ScrollView(.vertical) {
                        LazyVStack(alignment: .leading, spacing: NotchAppIconTile.listRowSpacing) {
                            ForEach(rows) { row in
                                ResultRow(
                                    label: row.label, value: row.value, palette: palette,
                                    labelWidth: Self.labelWidth, isCopied: copiedValue == row.value
                                ) { copy(row.value) }
                            }
                        }
                    }
                    .scrollIndicators(.never)
                    .frame(
                        height: NotchAppIconTile.listBodyHeight - NotchAppIconTile.listRowHeight
                            - NotchAppIconTile.listRowSpacing, alignment: .top)
                }
            }
            .frame(height: NotchAppIconTile.listBodyHeight, alignment: .top)
        }
        .onReceive(
            NotificationCenter.default.publisher(for: NotchLauncherController.willHidePanel)
        ) { _ in
            isFocused = false
        }
    }

    private var header: some View {
        HStack(spacing: 5) {
            NotchWidgetHeader(symbol: "textformat", title: "Text Tools", palette: palette)
            Spacer(minLength: 0)
            if let kind = inspections.first?.kind, !input.isEmpty {
                Text(copiedValue == nil ? kind.title : "Copied")
                    .font(DS.notchMeta.weight(.semibold))
                    .foregroundColor(copiedValue == nil ? palette.secondary : palette.accent)
                    .lineLimit(1)
                    .padding(.trailing, 6)
                    .animation(.easeOut(duration: 0.15), value: copiedValue)
            }
        }
        .frame(height: DS.notchHeaderHeight + 5, alignment: .top)
    }

    private var field: some View {
        HStack(spacing: 6) {
            Image(systemName: "doc.on.clipboard")
                .font(DS.notchMeta)
                .foregroundColor(palette.secondary)
                .accessibilityHidden(true)
            TextField("Paste a time or JSON", text: $input)
                .textFieldStyle(.plain)
                .font(Self.valueFont)
                .foregroundColor(palette.primary)
                .focused($isFocused)
                .onChange(of: input) { _, _ in copiedValue = nil }
            if !input.isEmpty {
                Button {
                    input = ""
                    isFocused = true
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(DS.notchMeta)
                        .foregroundColor(palette.secondary)
                }
                .buttonStyle(.plain)
                .help("Clear")
                .accessibilityLabel("Clear")
            }
        }
        .padding(.horizontal, 6)
        .frame(height: NotchAppIconTile.listRowHeight)
        // 채운 상자 대신 밑줄 하나: 도커의 다른 칸처럼 가볍게 보이고, 입력 중이면 액센트로 바뀐다.
        .overlay(alignment: .bottom) {
            Rectangle()
                .fill(isFocused ? palette.accent.opacity(0.7) : palette.subtleSurface)
                .frame(height: 1)
                .padding(.horizontal, 4)
        }
        .contentShape(Rectangle())
        .onTapGesture { isFocused = true }
    }

    private func copy(_ value: String) {
        let pasteboard = NSPasteboard.general
        pasteboard.clearContents()
        pasteboard.setString(value, forType: .string)
        copiedToken += 1
        let token = copiedToken
        copiedValue = value
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.6) {
            if copiedToken == token { copiedValue = nil }
        }
    }
}

/// 결과 한 줄: 왼쪽 이름, 오른쪽 값(한 줄로 보이고 복사는 원래 값 그대로). 누르면 복사.
private struct ResultRow: View {
    let label: String
    let value: String
    let palette: NotchWidgetPalette
    let labelWidth: CGFloat
    let isCopied: Bool
    let action: () -> Void
    @State private var isHovered = false

    /// 여러 줄(정리한 JSON 등)은 한 줄로 이어 보여 준다.
    private var preview: String {
        let oneLine = value.split(whereSeparator: \.isNewline)
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .joined(separator: " ")
        // 초가 0인 날짜(`2026-12-26 14:00:00`)는 `:00`을 빼 보여 준다. 복사는 원래 값 그대로.
        let wholeMinute = #"^\d{4}-\d{2}-\d{2} \d{2}:\d{2}:00$"#
        guard oneLine.range(of: wholeMinute, options: .regularExpression) != nil else {
            return oneLine
        }
        return String(oneLine.dropLast(3))
    }

    var body: some View {
        Button(action: action) {
            HStack(spacing: 6) {
                Text(label)
                    .font(DS.notchMeta)
                    .foregroundColor(palette.secondary)
                    .lineLimit(1)
                    .truncationMode(.tail)
                    .frame(width: labelWidth, alignment: .leading)
                Text(preview)
                    .font(NotchTextToolsView.valueFont)
                    .foregroundColor(palette.primary)
                    .lineLimit(1)
                    .truncationMode(.middle)
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 6)
            .frame(height: NotchAppIconTile.listRowHeight)
            .background(
                RoundedRectangle(cornerRadius: DS.radiusSmall, style: .continuous)
                    // 복사한 줄은 잠깐 액센트로 물든다(아이콘 자리를 두지 않아 칸이 좁다).
                    .fill(
                        isCopied
                            ? palette.accent.opacity(0.18)
                            : isHovered ? palette.hoverBackground : .clear)
            )
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .onHover { isHovered = $0 }
        .help("Copy \(label)")
        .accessibilityLabel(label)
        .accessibilityValue(preview)
        .accessibilityHint("Copies this value")
    }
}
