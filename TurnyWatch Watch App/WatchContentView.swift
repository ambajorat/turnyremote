import SwiftUI
import CoreBluetooth

struct WatchContentView: View {
    @StateObject private var ble = TurnyBLEManager()

    var isConnected: Bool { ble.connState == .connected }

    // Gleiche Farben wie iOS-App
    let orange = Color(red: 1.0, green: 0.4, blue: 0.0)
    let blue   = Color(red: 0.0, green: 0.5, blue: 1.0)

    var body: some View {
        GeometryReader { geo in
            VStack(spacing: 8) {
                // Kopfzeile: Status + Verbindungspunkt
                HStack(spacing: 5) {
                    Text(headlineText)
                        .font(.system(size: 15, weight: .bold))
                        .foregroundColor(.primary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                    Spacer()
                    Circle().fill(dotColor).frame(width: 8, height: 8)
                }
                .padding(.horizontal, 4)

                // Positionsbalken (wie iOS)
                if isConnected {
                    HStack(spacing: 4) {
                        Text("Rein").font(.system(size: 9)).foregroundColor(.secondary)
                        GeometryReader { g in
                            ZStack(alignment: .leading) {
                                RoundedRectangle(cornerRadius: 2).fill(Color.gray.opacity(0.3)).frame(height: 4)
                                RoundedRectangle(cornerRadius: 2).fill(orange).frame(width: g.size.width * ble.seatPosition, height: 4)
                            }
                        }
                        .frame(height: 4)
                        Text("Raus").font(.system(size: 9)).foregroundColor(.secondary)
                    }
                    .padding(.horizontal, 4)
                    .animation(.easeInOut(duration: 0.3), value: ble.seatPosition)
                }

                if !isConnected {
                    Spacer()
                    Button(action: { ble.connect() }) {
                        Text(ble.connState == .scanning ? "Suche…" : "Verbinden")
                            .font(.system(size: 15, weight: .semibold))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 10)
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(blue)
                    // Mini-Log auch im nicht-verbundenen Zustand
                    if !ble.logLines.isEmpty {
                        ScrollView {
                            VStack(alignment: .leading, spacing: 1) {
                                ForEach(Array(ble.logLines.suffix(30).enumerated()), id: \.offset) { i, line in
                                    Text(line)
                                        .font(.system(size: 8, design: .monospaced))
                                        .foregroundColor(.secondary)
                                        .lineLimit(1)
                                }
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                        }
                        .frame(height: 80)
                    }
                    Spacer()
                } else {
                    // Rein/Raus - grosse Toggle-Buttons
                    HStack(spacing: 8) {
                        toggleCard(label: "Raus", icon: "arrow.left",  dir: .in,  color: orange)
                        toggleCard(label: "Rein", icon: "arrow.right", dir: .out, color: orange)
                    }
                    .frame(height: geo.size.height * 0.44)

                    // Vor/Zurück - Halte-Buttons
                    HStack(spacing: 8) {
                        holdCard(label: "Vor",    icon: "arrow.up",   dir: .forward,  color: blue)
                        holdCard(label: "Zurück", icon: "arrow.down", dir: .backward, color: blue)
                    }
                    .frame(height: geo.size.height * 0.28)

                    // Stopp
                    Button(action: { ble.fullStop() }) {
                        Text("Stopp")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundColor(ble.moving != .none ? .primary : .secondary)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 6)
                            .background(
                                RoundedRectangle(cornerRadius: 10)
                                    .fill(ble.moving != .none ? Color.gray.opacity(0.3) : Color.clear)
                            )
                    }
                    .buttonStyle(.plain)
                    .disabled(ble.moving == .none)
                    .animation(.easeInOut(duration: 0.15), value: ble.moving)

                    // Diagnosezeile — bitte ablesen
                    Text("S\(ble.diagServices) C\(ble.diagChars) \(ble.diagWriteType) ↑\(ble.diagSent) ↓\(ble.diagRecv)")
                        .font(.system(size: 11, weight: .semibold, design: .monospaced))
                        .foregroundColor(ble.diagSent > 0 ? .green : .red)
                }
            }
            .padding(.horizontal, 4)
            .padding(.vertical, 2)
        }
        .onAppear { ble.connect() }
    }

    // Toggle-Button (Rein/Raus)
    func toggleCard(label: String, icon: String, dir: _MoveDir, color: Color) -> some View {
        let isActive = ble.moving == dir
        return Button(action: {
            if isActive { ble.fullStop() } else { ble.startMoving(dir) }
        }) {
            VStack(spacing: 3) {
                Image(systemName: icon)
                    .font(.system(size: 26, weight: .medium))
                Text(label)
                    .font(.system(size: 13, weight: .semibold))
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .foregroundColor(isActive ? .white : .primary)
            .background(
                RoundedRectangle(cornerRadius: 14)
                    .fill(isActive ? color : Color.gray.opacity(0.25))
            )
            .scaleEffect(isActive ? 0.97 : 1.0)
            .animation(.spring(response: 0.2, dampingFraction: 0.75), value: isActive)
        }
        .buttonStyle(.plain)
    }

    // Halte-Button (Vor/Zurück)
    func holdCard(label: String, icon: String, dir: _MoveDir, color: Color) -> some View {
        let isActive = ble.moving == dir
        return VStack(spacing: 2) {
            Image(systemName: icon)
                .font(.system(size: 20, weight: .medium))
            Text(label)
                .font(.system(size: 11, weight: .semibold))
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .foregroundColor(isActive ? .white : .primary)
        .background(
            RoundedRectangle(cornerRadius: 14)
                .fill(isActive ? color : Color.gray.opacity(0.25))
        )
        .scaleEffect(isActive ? 0.97 : 1.0)
        .animation(.spring(response: 0.2, dampingFraction: 0.75), value: isActive)
        .gesture(
            DragGesture(minimumDistance: 0)
                .onChanged { _ in
                    if ble.moving != dir {
                        ble.fullStop()
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                            ble.startMoving(dir)
                        }
                    }
                }
                .onEnded { _ in
                    if ble.moving == dir { ble.fullStop() }
                }
        )
    }

    var dotColor: Color {
        switch ble.connState {
        case .connected:    return .green
        case .scanning:     return .orange
        case .connecting:   return .orange
        case .disconnected: return .gray
        }
    }

    var headlineText: String {
        switch ble.moving {
        case .in:       return "Fährt raus"
        case .out:      return "Fährt rein"
        case .forward:  return "Fährt vor"
        case .backward: return "Fährt zurück"
        case .none:
            switch ble.connState {
            case .connected:    return "Bereit"
            case .scanning:     return "Suche…"
            case .connecting:   return "Verbinde…"
            case .disconnected: return "Getrennt"
            }
        }
    }
}
