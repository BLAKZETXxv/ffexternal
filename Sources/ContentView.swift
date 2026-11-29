import SwiftUI
import UIKit
import Combine

// MARK: - Palette
enum Palette {
    static let bg      = Color(hex: 0x0A0B10)
    static let surface = Color(hex: 0x14161F)
    static let stroke  = Color.white.opacity(0.08)
    static let cyan    = Color(hex: 0x22E1FF)
    static let violet  = Color(hex: 0xA855F7)
    static let magenta = Color(hex: 0xFF2E93)
    static let lime    = Color(hex: 0x9DFF3C)
    static let amber   = Color(hex: 0xFFC24B)
    static let text    = Color.white
    static let muted   = Color.white.opacity(0.55)
}

extension Color {
    init(hex: UInt32) {
        self.init(.sRGB,
                  red:   Double((hex >> 16) & 0xFF) / 255,
                  green: Double((hex >> 8)  & 0xFF) / 255,
                  blue:  Double(hex & 0xFF) / 255,
                  opacity: 1)
    }
}

// MARK: - Background
struct GridLines: View {
    var body: some View {
        Canvas { ctx, size in
            var p = Path()
            let step: CGFloat = 28
            var x: CGFloat = 0
            while x < size.width { p.move(to: .init(x: x, y: 0)); p.addLine(to: .init(x: x, y: size.height)); x += step }
            var y: CGFloat = 0
            while y < size.height { p.move(to: .init(x: 0, y: y)); p.addLine(to: .init(x: size.width, y: y)); y += step }
            ctx.stroke(p, with: .color(.white.opacity(0.035)), lineWidth: 0.6)
        }
    }
}

struct AppBackground: View {
    var body: some View {
        ZStack {
            Palette.bg
            RadialGradient(colors: [Palette.cyan.opacity(0.16), .clear],
                           center: .topTrailing, startRadius: 10, endRadius: 520)
            RadialGradient(colors: [Palette.violet.opacity(0.14), .clear],
                           center: .bottomLeading, startRadius: 10, endRadius: 520)
            GridLines().opacity(0.5)
        }
        .ignoresSafeArea()
    }
}

// MARK: - Components
struct GlassCard<Content: View>: View {
    var padding: CGFloat = 16
    @ViewBuilder var content: Content

    var body: some View {
        content
            .padding(padding)
            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
            .background(RoundedRectangle(cornerRadius: 22, style: .continuous).fill(Palette.surface.opacity(0.55)))
            .overlay(RoundedRectangle(cornerRadius: 22, style: .continuous).stroke(Palette.stroke, lineWidth: 1))
    }
}

struct NeonToggleStyle: ToggleStyle {
    func makeBody(configuration: Configuration) -> some View {
        HStack {
            configuration.label
            Spacer()
            ZStack(alignment: configuration.isOn ? .trailing : .leading) {
                Capsule()
                    .fill(configuration.isOn ? Palette.cyan.opacity(0.9) : Color.white.opacity(0.12))
                    .frame(width: 52, height: 31)
                Circle()
                    .fill(.white)
                    .frame(width: 25, height: 25)
                    .padding(.horizontal, 3)
                    .shadow(color: configuration.isOn ? Palette.cyan.opacity(0.8) : .clear, radius: 6)
            }
            .onTapGesture {
                Haptic.tap()
                withAnimation(.spring(response: 0.28, dampingFraction: 0.7)) { configuration.isOn.toggle() }
            }
        }
    }
}

struct SectionLabel: View {
    let text: String
    var body: some View {
        Text(text)
            .font(.system(size: 12, weight: .semibold))
            .tracking(1.4)
            .foregroundStyle(Palette.muted)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 4)
    }
}

enum Haptic {
    static func tap() { UIImpactFeedbackGenerator(style: .light).impactOccurred() }
    static func heavy() { UIImpactFeedbackGenerator(style: .medium).impactOccurred() }
    static func success() { UINotificationFeedbackGenerator().notificationOccurred(.success) }
}

// MARK: - Models
enum ServerState { case disconnected, connecting, connected }

enum ESPColor: String, CaseIterable, Identifiable {
    case cyan, magenta, lime, amber, white
    var id: String { rawValue }
    var color: Color {
        switch self {
        case .cyan: Palette.cyan
        case .magenta: Palette.magenta
        case .lime: Palette.lime
        case .amber: Palette.amber
        case .white: .white
        }
    }
}

final class AppState: ObservableObject {
    @Published var serverState: ServerState = .connected
    @Published var latency: Int = 12
    @Published var serverIP: String = "192.168.1.44"
    @Published var serverPort: String = "8080"

    @Published var espEnabled: Bool = true
    @Published var showBoxes: Bool = true
    @Published var showSkeleton: Bool = true
    @Published var showDistance: Bool = true
    @Published var showNames: Bool = true
    @Published var showWeapons: Bool = true
    @Published var espColor: ESPColor = .cyan
    @Published var lineWidth: Double = 2.0
    @Published var boxSize: Double = 1.0
    @Published var maxDistance: Double = 150

    @Published var fov: Double = 90
    @Published var instantApply: Bool = true

    @Published var log: [String] = ["تم الاتصال بالسيرفر المحلي", "تحميل بروفايل: افتراضي"]

    private var ticker: AnyCancellable?

    init() {
        ticker = Timer.publish(every: 2.2, on: .main, in: .common)
            .autoconnect()
            .sink { [weak self] _ in
                guard let self, self.serverState == .connected else { return }
                self.latency = Int.random(in: 8...34)
            }
    }

    func connect() {
        Haptic.heavy()
        serverState = .connecting
        addLog("محاولة اتصال \(serverIP):\(serverPort)")
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.1) {
            self.serverState = .connected
            Haptic.success()
            self.addLog("الاتصال ناجح")
        }
    }

    func disconnect() {
        Haptic.tap()
        serverState = .disconnected
        addLog("تم قطع الاتصال")
    }

    func resetDefaults() {
        Haptic.tap()
        fov = 90
        espColor = .cyan
        lineWidth = 2
        boxSize = 1
        maxDistance = 150
        addLog("استعادة الإعدادات الافتراضية")
    }

    func addLog(_ s: String) {
        log.insert(s, at: 0)
        if log.count > 40 { log.removeLast() }
    }
}

struct MockTarget: Identifiable {
    let id = UUID()
    var name: String
    var distance: Int
    var x: Double
    var y: Double
}

// MARK: - Root
struct ContentView: View {
    @StateObject private var state = AppState()
    @State private var tab = 0

    var body: some View {
        ZStack {
            AppBackground()
            TabView(selection: $tab) {
                HomeView().tag(0)
                    .tabItem { Label("الرئيسية", systemImage: "bolt.horizontal.circle") }
                ESPView().tag(1)
                    .tabItem { Label("ESP", systemImage: "square.dashed") }
                FOVView().tag(2)
                    .tabItem { Label("FOV", systemImage: "camera.metering.center.weighted") }
                SettingsView().tag(3)
                    .tabItem { Label("الإعدادات", systemImage: "slider.horizontal.3") }
            }
            .tint(Palette.cyan)
        }
        .environmentObject(state)
        .environment(\.layoutDirection, .rightToLeft)
        .preferredColorScheme(.dark)
    }
}

// MARK: - Home
struct HomeView: View {
    @EnvironmentObject var state: AppState
    @State private var showPreview = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 18) {
                    header
                    statusCard
                    mainToggle
                    quickStats
                    Button { showPreview = true } label: {
                        Label("معاينة التراكب", systemImage: "eye.fill")
                            .font(.system(size: 15, weight: .semibold))
                            .frame(maxWidth: .infinity).padding(.vertical, 15)
                            .background(Palette.violet.opacity(0.18), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                            .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).stroke(Palette.violet.opacity(0.5), lineWidth: 1))
                            .foregroundStyle(Palette.text)
                    }
                    logCard
                }
                .padding(20)
            }
            .scrollIndicators(.hidden)
            .background(AppBackground())
            .fullScreenCover(isPresented: $showPreview) {
                PreviewView().environmentObject(state)
            }
        }
    }

    private var header: some View {
        HStack {
            Text("FF EXTERNAL")
                .font(.system(size: 13, weight: .heavy)).tracking(1.6)
                .padding(.horizontal, 12).padding(.vertical, 7)
                .background(Palette.cyan.opacity(0.14), in: Capsule())
                .overlay(Capsule().stroke(Palette.cyan.opacity(0.45), lineWidth: 1))
                .foregroundStyle(Palette.cyan)
            Spacer()
            statusPill
        }
    }

    private var statusPill: some View {
        HStack(spacing: 7) {
            Circle().fill(state.serverState == .connected ? Palette.lime : Palette.magenta)
                .frame(width: 7, height: 7)
                .shadow(color: state.serverState == .connected ? Palette.lime : Palette.magenta, radius: 5)
            Text(state.serverState == .connected ? "متصل" : state.serverState == .connecting ? "جارٍ..." : "غير متصل")
                .font(.system(size: 12, weight: .bold))
            Text("\(state.latency)ms").font(.system(size: 11, design: .monospaced)).foregroundStyle(Palette.muted)
        }
        .padding(.horizontal, 12).padding(.vertical, 7)
        .background(Palette.surface, in: Capsule())
        .overlay(Capsule().stroke(Palette.stroke, lineWidth: 1))
    }

    private var statusCard: some View {
        GlassCard {
            VStack(spacing: 16) {
                ZStack {
                    Circle().stroke(Palette.stroke, lineWidth: 1).frame(width: 132, height: 132)
                    Circle().stroke(Palette.cyan.opacity(0.35), style: StrokeStyle(lineWidth: 2, dash: [6, 8]))
                        .frame(width: 104, height: 104)
                    Circle().fill(Palette.cyan.opacity(0.12)).frame(width: 62, height: 62)
                    Image(systemName: "antenna.radiowaves.left.and.right")
                        .font(.system(size: 24, weight: .semibold))
                        .foregroundStyle(Palette.cyan)
                }
                .padding(.top, 6)

                HStack(spacing: 8) {
                    field("IP", text: $state.serverIP, numeric: false)
                    field("PORT", text: $state.serverPort, numeric: true)
                }

                Button {
                    state.serverState == .connected ? state.disconnect() : state.connect()
                } label: {
                    Text(state.serverState == .connected ? "قطع الاتصال" : "إعادة الاتصال")
                        .font(.system(size: 15, weight: .bold))
                        .frame(maxWidth: .infinity).padding(.vertical, 13)
                        .background(state.serverState == .connected ? Color.white.opacity(0.07) : Palette.cyan.opacity(0.9),
                                    in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                        .foregroundStyle(state.serverState == .connected ? Palette.text : .black)
                }
            }
        }
    }

    private func field(_ title: String, text: Binding<String>, numeric: Bool) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(title).font(.system(size: 10, weight: .bold)).foregroundStyle(Palette.muted)
            TextField("", text: text)
                .keyboardType(numeric ? .numberPad : .URL)
                .font(.system(size: 15, weight: .semibold, design: .monospaced))
                .padding(.horizontal, 12).padding(.vertical, 10)
                .background(Palette.bg, in: RoundedRectangle(cornerRadius: 11, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 11, style: .continuous).stroke(Palette.stroke, lineWidth: 1))
        }
    }

    private var mainToggle: some View {
        GlassCard {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("ESP").font(.system(size: 24, weight: .heavy))
                    Text(state.espEnabled ? "التراكب يعمل" : "التراكب متوقف")
                        .font(.system(size: 12)).foregroundStyle(Palette.muted)
                }
                Spacer()
                Toggle("", isOn: $state.espEnabled).labelsHidden().toggleStyle(NeonToggleStyle())
            }
        }
    }

    private var quickStats: some View {
        HStack(spacing: 12) {
            stat("6", "أهداف")
            stat("\(Int(state.fov))°", "FOV")
            stat("\(Int(state.maxDistance))m", "أقصى مدى")
        }
    }

    private func stat(_ v: String, _ t: String) -> some View {
        GlassCard(padding: 14) {
            VStack(spacing: 3) {
                Text(v).font(.system(size: 20, weight: .heavy, design: .rounded)).foregroundStyle(Palette.cyan)
                Text(t).font(.system(size: 11)).foregroundStyle(Palette.muted)
            }
            .frame(maxWidth: .infinity)
        }
    }

    private var logCard: some View {
        GlassCard {
            VStack(alignment: .leading, spacing: 9) {
                SectionLabel(text: "السجل")
                ForEach(Array(state.log.prefix(4).enumerated()), id: \.offset) { _, line in
                    HStack(spacing: 8) {
                        Rectangle().fill(Palette.cyan.opacity(0.6)).frame(width: 2, height: 12)
                        Text(line).font(.system(size: 12, design: .monospaced)).foregroundStyle(Palette.muted)
                        Spacer()
                    }
                }
            }
        }
    }
}

// MARK: - ESP
struct ESPView: View {
    @EnvironmentObject var state: AppState

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 18) {
                    SectionLabel(text: "العناصر")
                    GlassCard {
                        VStack(spacing: 4) {
                            Toggle("مربعات الهيت بوكس", isOn: $state.showBoxes)
                            divider
                            Toggle("الهيكل العظمي", isOn: $state.showSkeleton)
                            divider
                            Toggle("المسافة بالمتر", isOn: $state.showDistance)
                            divider
                            Toggle("أسماء اللاعبين", isOn: $state.showNames)
                            divider
                            Toggle("الأسلحة", isOn: $state.showWeapons)
                        }
                        .font(.system(size: 15))
                        .toggleStyle(NeonToggleStyle())
                    }

                    SectionLabel(text: "اللون")
                    GlassCard {
                        HStack(spacing: 12) {
                            ForEach(ESPColor.allCases) { c in
                                Circle()
                                    .fill(c.color)
                                    .frame(width: 34, height: 34)
                                    .overlay(Circle().stroke(.white, lineWidth: state.espColor == c ? 2.5 : 0))
                                    .overlay(Circle().stroke(.white.opacity(0.15), lineWidth: 1))
                                    .scaleEffect(state.espColor == c ? 1.08 : 1)
                                    .onTapGesture { Haptic.tap(); state.espColor = c }
                            }
                            Spacer()
                        }
                    }

                    SectionLabel(text: "الأبعاد")
                    GlassCard {
                        VStack(spacing: 20) {
                            sliderRow("سُمك الخط", value: $state.lineWidth, range: 1...6, fmt: "%.1f")
                            sliderRow("حجم المربع", value: $state.boxSize, range: 0.6...1.8, fmt: "%.2f")
                            sliderRow("أقصى مسافة (م)", value: $state.maxDistance, range: 30...300, fmt: "%.0f")
                        }
                    }
                }
                .padding(20)
            }
            .scrollIndicators(.hidden)
            .background(AppBackground())
            .navigationTitle("إعدادات ESP")
            .navigationBarTitleDisplayMode(.inline)
        }
    }

    private var divider: some View {
        Rectangle().fill(Palette.stroke).frame(height: 1).padding(.vertical, 4)
    }

    private func sliderRow(_ title: String, value: Binding<Double>, range: ClosedRange<Double>, fmt: String) -> some View {
        VStack(spacing: 8) {
            HStack {
                Text(title).font(.system(size: 14))
                Spacer()
                Text(String(format: fmt, value.wrappedValue))
                    .font(.system(size: 13, weight: .bold, design: .monospaced))
                    .foregroundStyle(Palette.cyan)
                    .padding(.horizontal, 9).padding(.vertical, 3)
                    .background(Palette.cyan.opacity(0.12), in: Capsule())
            }
            Slider(value: value, in: range).tint(Palette.cyan)
        }
    }
}

// MARK: - FOV
struct FOVView: View {
    @EnvironmentObject var state: AppState
    private let presets: [(String, Double)] = [("قريب", 60), ("افتراضي", 80), ("واسع", 103), ("أقصى", 120)]

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    dial
                    presetRow
                    warning
                    GlassCard {
                        Toggle("تطبيق فوري", isOn: $state.instantApply)
                            .font(.system(size: 15))
                            .toggleStyle(NeonToggleStyle())
                    }
                    Button { state.resetDefaults() } label: {
                        Text("استعادة الافتراضي")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(Palette.muted)
                    }
                }
                .padding(20)
            }
            .scrollIndicators(.hidden)
            .background(AppBackground())
            .navigationTitle("ضبط FOV")
            .navigationBarTitleDisplayMode(.inline)
        }
    }

    private var dial: some View {
        VStack(spacing: 22) {
            ZStack {
                Circle().stroke(Palette.stroke, lineWidth: 8).frame(width: 230, height: 230)
                Circle()
                    .trim(from: 0, to: (state.fov - 40) / 100)
                    .stroke(AngularGradient(colors: [Palette.cyan, Palette.violet, Palette.magenta], center: .center),
                            style: StrokeStyle(lineWidth: 8, lineCap: .round))
                    .frame(width: 230, height: 230)
                    .rotationEffect(.degrees(-90))
                    .shadow(color: Palette.cyan.opacity(0.5), radius: 12)
                VStack(spacing: 2) {
                    Text("\(Int(state.fov))")
                        .font(.system(size: 62, weight: .heavy, design: .rounded))
                        .contentTransition(.numericText())
                    Text("درجة").font(.system(size: 12)).foregroundStyle(Palette.muted)
                }
            }
         .gesture(
    DragGesture(minimumDistance: 0).onChanged { g in
        let dx = Double(g.location.x) - 115.0
        let dy = Double(g.location.y) - 115.0
        let angle = atan2(dy, dx) * 180.0 / .pi + 90.0
        let norm = angle < 0 ? angle + 360.0 : angle
        state.fov = min(max(40.0 + norm / 360.0 * 100.0, 40.0), 140.0)
    }
)


            HStack(spacing: 30) {
                stepButton("minus", -1)
                Text("المدى 40° – 140°").font(.system(size: 12)).foregroundStyle(Palette.muted)
                stepButton("plus", 1)
            }
        }
        .padding(.vertical, 12)
    }

    private func stepButton(_ icon: String, _ dir: Double) -> some View {
        Button {
            Haptic.tap()
            state.fov = min(max(state.fov + dir * 5, 40), 140)
        } label: {
            Image(systemName: icon)
                .font(.system(size: 16, weight: .bold))
                .frame(width: 42, height: 42)
                .background(Palette.surface, in: Circle())
                .overlay(Circle().stroke(Palette.stroke, lineWidth: 1))
        }
    }

    private var presetRow: some View {
        HStack(spacing: 10) {
            ForEach(presets, id: \.1) { p in
                Button {
                    Haptic.tap()
                    state.fov = p.1
                } label: {
                    VStack(spacing: 2) {
                        Text(p.0).font(.system(size: 12, weight: .semibold))
                        Text("\(Int(p.1))°").font(.system(size: 10, design: .monospaced)).foregroundStyle(Palette.muted)
                    }
                    .frame(maxWidth: .infinity).padding(.vertical, 11)
                    .background(state.fov == p.1 ? Palette.cyan.opacity(0.16) : Palette.surface,
                                in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .stroke(state.fov == p.1 ? Palette.cyan.opacity(0.6) : Palette.stroke, lineWidth: 1))
                    .foregroundStyle(state.fov == p.1 ? Palette.cyan : Palette.text)
                }
            }
        }
    }

    private var warning: some View {
        HStack(spacing: 11) {
            Image(systemName: "exclamationmark.triangle.fill").foregroundStyle(Palette.amber)
            Text("القيم فوق 120° قد تسبب تقطيعًا على الأجهزة الضعيفة")
                .font(.system(size: 12)).foregroundStyle(Palette.muted)
            Spacer()
        }
        .padding(14)
        .background(Palette.amber.opacity(0.1), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(Palette.amber.opacity(0.3), lineWidth: 1))
    }
}

// MARK: - Settings
struct SettingsView: View {
    @EnvironmentObject var state: AppState
    @State private var showReset = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 18) {
                    SectionLabel(text: "المظهر")
                    GlassCard {
                        HStack {
                            Text("الاتجاه").font(.system(size: 15))
                            Spacer()
                            Text("عربي (RTL)").font(.system(size: 13)).foregroundStyle(Palette.muted)
                        }
                    }

                    SectionLabel(text: "البروفايل")
                    GlassCard {
                        VStack(spacing: 14) {
                            row("تصدير الإعدادات", "square.and.arrow.up")
                            Rectangle().fill(Palette.stroke).frame(height: 1)
                            row("استيراد الإعدادات", "square.and.arrow.down")
                            Rectangle().fill(Palette.stroke).frame(height: 1)
                            row("مشاركة الكود", "qrcode")
                        }
                    }

                    SectionLabel(text: "منطقة الخطر")
                    Button { showReset = true } label: {
                        HStack {
                            Text("استعادة ضبط المصنع").font(.system(size: 15, weight: .semibold))
                            Spacer()
                            Image(systemName: "arrow.counterclockwise")
                        }
                        .foregroundStyle(Palette.magenta)
                        .padding(16)
                        .background(Palette.magenta.opacity(0.1), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                        .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).stroke(Palette.magenta.opacity(0.3), lineWidth: 1))
                    }

                    Text("FF External · v1.0 · بدون باك اند")
                        .font(.system(size: 11)).foregroundStyle(Palette.muted).padding(.top, 8)
                }
                .padding(20)
            }
            .scrollIndicators(.hidden)
            .background(AppBackground())
            .navigationTitle("الإعدادات")
            .navigationBarTitleDisplayMode(.inline)
            .alert("تأكيد", isPresented: $showReset) {
                Button("إلغاء", role: .cancel) {}
                Button("استعادة", role: .destructive) { state.resetDefaults() }
            } message: { Text("سيتم حذف كل الإعدادات المحفوظة.") }
        }
    }

    private func row(_ title: String, _ icon: String) -> some View {
        HStack {
            Text(title).font(.system(size: 15))
            Spacer()
            Image(systemName: icon).foregroundStyle(Palette.cyan)
        }
        .contentShape(Rectangle())
        .onTapGesture { Haptic.tap(); state.addLog(title) }
    }
}

// MARK: - Fake Scene
struct FakeScene: View {
    var body: some View {
        ZStack {
            LinearGradient(colors: [Color(hex: 0x16202C), Color(hex: 0x33422F)],
                           startPoint: .top, endPoint: .center)
            Canvas { ctx, size in
                let horizon = size.height * 0.55
                ctx.fill(Path(CGRect(x: 0, y: horizon, width: size.width, height: size.height - horizon)),
                         with: .color(Color(hex: 0x1F2A1B)))

                var x: CGFloat = -20
                var i = 0
                while x < size.width {
                    let w = CGFloat(38 + (i * 41) % 66)
                    let h = CGFloat(46 + (i * 57) % 150)
                    ctx.fill(Path(CGRect(x: x, y: horizon - h, width: w, height: h)),
                             with: .color(Color(hex: 0x141C26).opacity(0.92)))
                    x += w + 16
                    i += 1
                }

                var ch = Path()
                ch.move(to: CGPoint(x: size.width / 2 - 15, y: size.height / 2))
                ch.addLine(to: CGPoint(x: size.width / 2 + 15, y: size.height / 2))
                ch.move(to: CGPoint(x: size.width / 2, y: size.height / 2 - 15))
                ch.addLine(to: CGPoint(x: size.width / 2, y: size.height / 2 + 15))
                ctx.stroke(ch, with: .color(.white.opacity(0.45)), lineWidth: 1.5)
            }
        }
        .ignoresSafeArea()
    }
}

// MARK: - Preview
struct PreviewView: View {
    @EnvironmentObject var state: AppState
    @Environment(\.dismiss) private var dismiss
    @State private var targets: [MockTarget] = []
    @State private var timer: Timer?
    private let names = ["Ahmed", "R7", "SniperX", "Layla", "N0va", "Zaid"]

    var body: some View {
        ZStack {
            FakeScene()

            GeometryReader { geo in
                ZStack {
                    if state.espEnabled {
                        fovArc(in: geo.size)
                        ForEach(targets) { t in box(for: t, in: geo.size) }
                    }
                }
            }
            .ignoresSafeArea()

            VStack {
                HStack {
                    Text("معاينة حية")
                        .font(.system(size: 13, weight: .bold))
                        .padding(.horizontal, 12).padding(.vertical, 7)
                        .background(.ultraThinMaterial, in: Capsule())
                    Spacer()
                    Button { dismiss() } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 14, weight: .bold))
                            .frame(width: 38, height: 38)
                            .background(.ultraThinMaterial, in: Circle())
                    }
                }
                .padding(.horizontal, 18)
                .padding(.top, 56)

                Spacer()

                HStack(spacing: 12) {
                    Text("أهداف: \(targets.count)")
                    Text("FOV: \(Int(state.fov))°")
                    Text("\(state.latency)ms")
                }
                .font(.system(size: 11, design: .monospaced))
                .padding(.horizontal, 14).padding(.vertical, 8)
                .background(.ultraThinMaterial, in: Capsule())
                .padding(.bottom, 30)
            }
        }
        .onAppear { spawn(); startLoop() }
        .onDisappear { timer?.invalidate() }
    }

    private func fovArc(in size: CGSize) -> some View {
        let inset = size.width * (1 - state.fov / 140) / 2
        return HStack {
            Rectangle().fill(Palette.magenta.opacity(0.35)).frame(width: 2)
            Spacer()
            Rectangle().fill(Palette.magenta.opacity(0.35)).frame(width: 2)
        }
        .padding(.horizontal, max(inset, 0))
    }

    private func box(for t: MockTarget, in size: CGSize) -> some View {
        let w = size.width * 0.13 * state.boxSize
        let h = size.height * 0.20 * state.boxSize
        return ZStack(alignment: .top) {
            Rectangle()
                .strokeBorder(state.espColor.color, lineWidth: state.lineWidth)
                .frame(width: w, height: h)
                .overlay(alignment: .bottom) {
                    if state.showSkeleton {
                        Rectangle().fill(state.espColor.color.opacity(0.7)).frame(width: 1, height: h * 0.35)
                    }
                }
            if state.showNames || state.showDistance {
                VStack(spacing: 1) {
                    if state.showNames { Text(t.name).font(.system(size: 10, weight: .bold)) }
                    if state.showDistance { Text("\(t.distance)m").font(.system(size: 9, design: .monospaced)) }
                }
                .foregroundStyle(state.espColor.color)
                .padding(.horizontal, 4).padding(.vertical, 2)
                .background(.black.opacity(0.55), in: RoundedRectangle(cornerRadius: 4))
                .offset(y: -24)
            }
        }
        .position(x: t.x * size.width, y: t.y * size.height)
    }

    private func spawn() {
        targets = (0..<5).map { _ in
            MockTarget(name: names.randomElement() ?? "Player",
                       distance: Int.random(in: 18...140),
                       x: Double.random(in: 0.15...0.85),
                       y: Double.random(in: 0.35...0.65))
        }
    }

    private func startLoop() {
        timer = Timer.scheduledTimer(withTimeInterval: 1.6, repeats: true) { _ in
            withAnimation(.easeInOut(duration: 1.4)) {
                targets = targets.map { t in
                    var t = t
                    t.x = min(max(t.x + .random(in: -0.04...0.04), 0.1), 0.9)
                    t.distance = max(8, t.distance + Int.random(in: -6...6))
                    return t
                }
            }
            if targets.count < 6 && Bool.random() { spawn() }
        }
    }
}

// MARK: - Entry Point
@main
struct FFExternalApp: App {
    var body: some Scene {
        WindowGroup { ContentView() }
    }
}
