import SwiftUI
import CoreBluetooth

struct ContentView: View {
    @StateObject private var ble = TurnyBLEManager()
    @State private var showLog = false
    @Environment(\.scenePhase) private var scenePhase

    var isConnected: Bool { ble.connState == .connected }

    var body: some View {
        GeometryReader { geo in
            ZStack {
                Color(UIColor.systemBackground).ignoresSafeArea()

                VStack(spacing: 0) {
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Sitz")
                                .font(.system(size: 13, weight: .medium))
                                .foregroundColor(Color(UIColor.tertiaryLabel))
                                .kerning(0.5)
                            Text(headlineText)
                                .font(.system(size: 28, weight: .bold))
                                .foregroundColor(Color(UIColor.label))
                                .animation(.easeInOut(duration: 0.2), value: headlineText)
                        }
                        Spacer()
                        connPill
                    }
                    .padding(.horizontal, 24)
                    .padding(.top, 20)
                    .padding(.bottom, 8)

                    // Seat position bar
                    if ble.connState == .connected {
                        VStack(spacing: 4) {
                            HStack(spacing: 6) {
                                Text("Rein").font(.system(size: 11)).foregroundColor(Color(UIColor.tertiaryLabel))
                                GeometryReader { g in
                                    ZStack(alignment: .leading) {
                                        RoundedRectangle(cornerRadius: 3).fill(Color(UIColor.secondarySystemBackground)).frame(height: 6)
                                        RoundedRectangle(cornerRadius: 3).fill(Color.orange).frame(width: g.size.width * ble.seatPosition, height: 6)
                                    }
                                }
                                .frame(height: 6)
                                Text("Raus").font(.system(size: 11)).foregroundColor(Color(UIColor.tertiaryLabel))
                            }
                        }
                        .padding(.horizontal, 24)
                        .padding(.bottom, 8)
                        .animation(.easeInOut(duration: 0.3), value: ble.seatPosition)
                    }

                    GeometryReader { geo in
                        VStack(spacing: 10) {
                            HStack(spacing: 10) {
                                moveCard(label: "Raus", icon: "arrow.left",  dir: .in)
                                moveCard(label: "Rein", icon: "arrow.right", dir: .out)
                            }
                            .frame(height: geo.size.height * 2/3 - 5)

                            HStack(spacing: 10) {
                                holdCard(label: "Vor",    icon: "arrow.up",   dir: .forward)
                                holdCard(label: "Zurück", icon: "arrow.down", dir: .backward)
                            }
                            .frame(height: geo.size.height * 1/3 - 5)
                        }
                    }
                    .padding(.horizontal, 16)

                    Button(action: { ble.fullStop() }) {
                        Text("Stopp")
                            .font(.system(size: 17, weight: .semibold))
                            .foregroundColor(ble.moving != .none ? Color(UIColor.label) : Color(UIColor.tertiaryLabel))
                            .frame(maxWidth: .infinity).frame(height: 50)
                            .background(RoundedRectangle(cornerRadius: 14)
                                .fill(ble.moving != .none ? Color(UIColor.secondarySystemBackground) : Color.clear))
                    }
                    .disabled(ble.moving == .none || !isConnected)
                    .padding(.horizontal, 16).padding(.top, 8)
                    .animation(.easeInOut(duration: 0.15), value: ble.moving)

                    Spacer()

                    Text("designed by andré m. bajorat  ·  build 70")
                        .font(.system(size: 17, weight: .bold))
                        .foregroundColor(Color(UIColor.label))
                        .kerning(0.3)
                        .padding(.bottom, 6)

                    if !ble.logLines.isEmpty {
                        VStack(spacing: 4) {
                            HStack {
                                Button(action: { withAnimation { showLog.toggle() } }) {
                                    HStack(spacing: 4) {
                                        Image(systemName: showLog ? "chevron.down" : "chevron.right").font(.system(size: 10))
                                        Text("Log").font(.system(size: 12))
                                    }
                                    .foregroundColor(Color(UIColor.tertiaryLabel))
                                }
                                Spacer()
                                Button(action: { showLastLog() }) {
                                    Image(systemName: "doc.text")
                                        .font(.system(size: 12))
                                        .foregroundColor(Color(UIColor.tertiaryLabel))
                                }
                                Button(action: { shareLog() }) {
                                    Image(systemName: "square.and.arrow.up")
                                        .font(.system(size: 12))
                                        .foregroundColor(Color(UIColor.tertiaryLabel))
                                }
                            }
                            .padding(.horizontal, 20)

                            if showLog {
                                ScrollViewReader { proxy in
                                    ScrollView {
                                        VStack(alignment: .leading, spacing: 2) {
                                            ForEach(Array(ble.logLines.enumerated()), id: \.offset) { i, line in
                                                Text(line).font(.system(size: 11, design: .monospaced))
                                                    .foregroundColor(Color(UIColor.tertiaryLabel)).id(i)
                                            }
                                        }
                                        .frame(maxWidth: .infinity, alignment: .leading).padding(10)
                                    }
                                    .frame(height: 70).background(Color(UIColor.secondarySystemBackground))
                                    .cornerRadius(10).padding(.horizontal, 16)
                                    .onChange(of: ble.logLines.count) { proxy.scrollTo(ble.logLines.count - 1) }
                                }
                            }
                        }.padding(.bottom, 8)
                    }
                    Color.clear.frame(height: 16)
                }
            }
        }
        .onAppear { ble.checkPendingCommand() }
        .onChange(of: scenePhase) { _, phase in ble.scenePhaseChanged(phase) }
    }

    func moveCard(label: String, icon: String, dir: _MoveDir) -> some View {
        let isActive   = ble.moving == dir
        let isDisabled = !isConnected
        let activeColor: Color = (dir == .in || dir == .out)
            ? Color(red: 1.0, green: 0.4, blue: 0.0)   // Orange für Rein/Raus
            : Color(red: 0.0, green: 0.5, blue: 1.0)   // Blau für Vor/Zurück
        let bg = isActive
            ? activeColor
            : Color(UIColor.secondarySystemBackground)

        return Button(action: { ble.startMoving(dir) }) {
            VStack(spacing: 10) {
                Spacer()
                Image(systemName: icon)
                    .font(.system(size: 52, weight: .medium))
                    .foregroundColor(isActive ? .white : (isDisabled ? Color(UIColor.tertiaryLabel) : Color(UIColor.label)))
                Text(label)
                    .font(.system(size: 24, weight: .semibold))
                    .foregroundColor(isActive ? .white : (isDisabled ? Color(UIColor.tertiaryLabel) : Color(UIColor.label)))
                Spacer()
            }
            .frame(maxWidth: .infinity).frame(maxHeight: .infinity)
            .background(RoundedRectangle(cornerRadius: 20).fill(bg))
            .scaleEffect(isActive ? 0.97 : 1.0)
            .animation(.spring(response: 0.2, dampingFraction: 0.75), value: isActive)
        }
        .disabled(isDisabled)
    }


    func holdCard(label: String, icon: String, dir: _MoveDir) -> some View {
        let isActive   = ble.moving == dir
        let isDisabled = !isConnected
        let bg = isActive
            ? Color(red: 0.0, green: 0.5, blue: 1.0)
            : Color(UIColor.secondarySystemBackground)

        return Color.clear
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(RoundedRectangle(cornerRadius: 20).fill(bg))
            .overlay(
                VStack(spacing: 8) {
                    Image(systemName: icon)
                        .font(.system(size: 36, weight: .medium))
                        .foregroundColor(isActive ? .white : (isDisabled ? Color(UIColor.tertiaryLabel) : Color(UIColor.label)))
                    Text(label)
                        .font(.system(size: 20, weight: .semibold))
                        .foregroundColor(isActive ? .white : (isDisabled ? Color(UIColor.tertiaryLabel) : Color(UIColor.label)))
                }
            )
            .scaleEffect(isActive ? 0.97 : 1.0)
            .animation(.spring(response: 0.2, dampingFraction: 0.75), value: isActive)
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { _ in
                        if !isDisabled && ble.moving != dir {
                            ble.fullStop()
                            DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                                if !isDisabled { ble.startMoving(dir) }
                            }
                        }
                    }
                    .onEnded { _ in
                        if ble.moving == dir { ble.fullStop() }
                    }
            )
            .disabled(isDisabled)
    }

    func showLastLog() {
        ble.flushLogs()
        let text = ble.logLines.suffix(50).joined(separator: "\n")
        let alert = UIAlertController(title: "Letzter Log", message: text, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "Teilen", style: .default) { _ in self.shareLog() })
        alert.addAction(UIAlertAction(title: "OK", style: .cancel))
        if let scene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
           let vc = scene.windows.first?.rootViewController {
            vc.present(alert, animated: true)
        }
    }

    func shareLog() {
        ble.flushLogs()
        let text = ble.logLines.joined(separator: "\n")
        let av = UIActivityViewController(activityItems: [text], applicationActivities: nil)
        if let scene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
           let vc = scene.windows.first?.rootViewController {
            vc.present(av, animated: true)
        }
    }

    var connPill: some View {
        Button(action: {
            if isConnected { ble.disconnect(byUser: true) }
            else if ble.connState == .disconnected { ble.connect() }
        }) {
            HStack(spacing: 6) {
                Circle().fill(dotColor).frame(width: 7, height: 7)
                Text(pillLabel).font(.system(size: 12, weight: .medium)).foregroundColor(Color(UIColor.secondaryLabel))
                if ble.reconnectCount > 0 {
                    Text("·").foregroundColor(Color(UIColor.tertiaryLabel)).font(.system(size: 12))
                    Text("\(ble.reconnectCount)×").font(.system(size: 12, weight: .medium)).foregroundColor(.orange)
                }
            }
            .padding(.horizontal, 14).padding(.vertical, 7)
            .background(Color(UIColor.secondarySystemBackground)).clipShape(Capsule())
        }
    }

    var headlineText: String {
        switch ble.connState {
        case .disconnected: return "Nicht verbunden"
        case .scanning:     return "Suche..."
        case .connecting:   return "Verbinde..."
        case .connected:
            switch ble.moving {
            case .none:     return "Bereit"
            case .in:       return "Fährt raus"
            case .out:      return "Fährt rein"
            case .forward:  return "Fährt vor"
            case .backward: return "Fährt zurück"
            }
        }
    }

    var pillLabel: String {
        switch ble.connState {
        case .connected:    return "Verbunden"
        case .scanning:     return "Suche…"
        case .connecting:   return "Verbinde…"
        case .disconnected: return "Verbinden"
        }
    }

    var dotColor: Color {
        switch ble.connState {
        case .connected:             return .green
        case .scanning, .connecting: return .orange
        case .disconnected:          return Color(UIColor.quaternaryLabel)
        }
    }
}
