import SwiftUI
import AppKit

@main
struct HusnimukhridaynApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView().frame(width: 560, height: 650).preferredColorScheme(.dark)
        }.windowStyle(.hiddenTitleBar).windowResizability(.contentSize)
    }
}

struct ContentView: View {
    @State private var model = "Pro"
    @State private var ram = "16 ГБ"
    @State private var storage = "1 ТБ"
    @State private var serial = "000000000000"
    @State private var cycles = "1"
    @State private var health = "100"
    @State private var statusText = "Система готова к настройке"
    @State private var isBusy = false
    @State private var sipDisabled = true
    @State private var ssvDisabled = true
    @State private var showRecoveryAlert = false
    @State private var showChipAnim = false
    @State private var chipPulse = false
    @State private var chipRotate = false
    @State private var chipProgress: CGFloat = 0.0
    @State private var chipPhaseText = "ИНИЦИАЛИЗАЦИЯ APPLE SILICON..."
    @State private var chipDone = false
    let rams = ["8 ГБ", "16 ГБ"]
    let storages = ["256 ГБ", "512 ГБ", "1 ТБ"]
    let bgDark = Color(red: 0.06, green: 0.07, blue: 0.10)
    let cardDark = Color(red: 0.11, green: 0.12, blue: 0.17)
    var body: some View {
        ZStack {
            LinearGradient(colors: [bgDark, Color(red: 0.08, green: 0.10, blue: 0.16), Color(red: 0.05, green: 0.06, blue: 0.09)], startPoint: .topLeading, endPoint: .bottomTrailing).ignoresSafeArea()
            VStack(spacing: 14) {
                HStack(spacing: 14) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .fill(LinearGradient(colors: [Color(red: 0.0, green: 0.55, blue: 1.0), Color(red: 0.0, green: 0.85, blue: 0.90)], startPoint: .topLeading, endPoint: .bottomTrailing))
                            .frame(width: 52, height: 52).shadow(color: Color.cyan.opacity(0.45), radius: 10, y: 3)
                        Image(systemName: "cpu.fill").font(.system(size: 24, weight: .bold)).foregroundColor(.white)
                    }
                    VStack(alignment: .leading, spacing: 3) {
                        Text("HUSNIMUKHRIDAYN").font(.system(size: 16, weight: .heavy, design: .rounded)).foregroundColor(.white)
                        Text("REGENERATIVE PROGRAM • SONOMA & SEQUOIA").font(.system(size: 10, weight: .semibold)).foregroundColor(Color.cyan.opacity(0.85))
                    }
                    Spacer()
                    HStack(spacing: 6) {
                        Circle().fill((sipDisabled && ssvDisabled) ? Color(red: 0.15, green: 0.90, blue: 0.55) : Color.orange).frame(width: 8, height: 8)
                        Text((sipDisabled && ssvDisabled) ? "SIP/SSV OFF" : "Recovery").font(.system(size: 11, weight: .bold))
                            .foregroundColor((sipDisabled && ssvDisabled) ? Color(red: 0.25, green: 0.95, blue: 0.65) : .orange)
                    }.padding(.horizontal, 10).padding(.vertical, 5).background(cardDark, in: Capsule()).overlay(Capsule().stroke(Color.white.opacity(0.12), lineWidth: 1))
                }.padding(.horizontal, 20).padding(.top, 16)
                HStack(spacing: 14) {
                    Image(systemName: model == "Pro" ? "laptopcomputer" : "macbook").font(.system(size: 30, weight: .light))
                        .foregroundStyle(LinearGradient(colors: [.cyan, .blue], startPoint: .top, endPoint: .bottom))
                    VStack(alignment: .leading, spacing: 3) {
                        Text(model == "Pro" ? "MacBook Pro (13-inch, M1, 2020)" : "MacBook Air (M1, 2020)").font(.system(size: 13, weight: .bold)).foregroundColor(.white)
                        Text("Apple M1 • \(ram) • SSD \(storage) • S/N \(serial)").font(.system(size: 11, design: .monospaced)).foregroundColor(Color.white.opacity(0.65))
                    }
                    Spacer()
                }.padding(12).background(cardDark.opacity(0.92), in: RoundedRectangle(cornerRadius: 13)).overlay(RoundedRectangle(cornerRadius: 13).stroke(Color.cyan.opacity(0.35), lineWidth: 1)).padding(.horizontal, 20)
                VStack(spacing: 12) {
                    HStack {
                        Label("Модель Mac", systemImage: "laptopcomputer").font(.system(size: 12, weight: .semibold)).foregroundColor(.white.opacity(0.9))
                        Spacer()
                        Picker("", selection: $model) { Text("MacBook Pro M1").tag("Pro"); Text("MacBook Air M1").tag("Air") }.pickerStyle(.segmented).frame(width: 250)
                    }
                    Divider().background(Color.white.opacity(0.1))
                    HStack {
                        Label("Объём ОЗУ", systemImage: "memorychip").font(.system(size: 12, weight: .semibold)).foregroundColor(.white.opacity(0.9))
                        Spacer()
                        Picker("", selection: $ram) { ForEach(rams, id: \.self) { Text($0).tag($0) } }.pickerStyle(.segmented).frame(width: 250)
                    }
                    Divider().background(Color.white.opacity(0.1))
                    HStack {
                        Label("Накопитель SSD", systemImage: "internaldrive").font(.system(size: 12, weight: .semibold)).foregroundColor(.white.opacity(0.9))
                        Spacer()
                        Picker("", selection: $storage) { ForEach(storages, id: \.self) { Text($0).tag($0) } }.pickerStyle(.segmented).frame(width: 250)
                    }
                    Divider().background(Color.white.opacity(0.1))
                    HStack {
                        Label("Серийный номер", systemImage: "number").font(.system(size: 12, weight: .semibold)).foregroundColor(.white.opacity(0.9))
                        Spacer()
                        TextField("", text: $serial).textFieldStyle(.roundedBorder).font(.system(size: 12, design: .monospaced)).frame(width: 175)
                        Button(action: { serial = "000000000000" }) { Image(systemName: "arrow.counterclockwise") }
                    }
                }.padding(14).background(cardDark.opacity(0.88), in: RoundedRectangle(cornerRadius: 14)).overlay(RoundedRectangle(cornerRadius: 14).stroke(Color.white.opacity(0.10), lineWidth: 1)).padding(.horizontal, 20)
                VStack(spacing: 12) {
                    HStack {
                        Label("Циклы перезарядки", systemImage: "arrow.triangle.2.circlepath").font(.system(size: 12, weight: .semibold)).foregroundColor(.white.opacity(0.9))
                        Spacer()
                        TextField("", text: $cycles).textFieldStyle(.roundedBorder).multilineTextAlignment(.trailing).frame(width: 80)
                    }
                    Divider().background(Color.white.opacity(0.1))
                    HStack {
                        Label("Максимальная ёмкость (%)", systemImage: "battery.100").font(.system(size: 12, weight: .semibold)).foregroundColor(.white.opacity(0.9))
                        Spacer()
                        TextField("", text: $health).textFieldStyle(.roundedBorder).multilineTextAlignment(.trailing).frame(width: 80)
                    }
                    Divider().background(Color.white.opacity(0.1))
                    HStack {
                        Label("Состояние аккумулятора", systemImage: "checkmark.seal.fill").font(.system(size: 12, weight: .semibold)).foregroundColor(.white.opacity(0.9))
                        Spacer()
                        Text("Обычное").font(.system(size: 12, weight: .bold)).foregroundColor(Color(red: 0.25, green: 0.95, blue: 0.65))
                            .padding(.horizontal, 10).padding(.vertical, 3).background(Color.green.opacity(0.18), in: Capsule())
                    }
                }.padding(14).background(cardDark.opacity(0.88), in: RoundedRectangle(cornerRadius: 14)).overlay(RoundedRectangle(cornerRadius: 14).stroke(Color.white.opacity(0.10), lineWidth: 1)).padding(.horizontal, 20)
                Text(statusText).font(.system(size: 11, weight: .medium)).foregroundColor(Color.cyan.opacity(0.85))
                HStack(spacing: 12) {
                    Button(action: applyConfig) { Label("Применить параметры", systemImage: "checkmark.circle.fill").frame(maxWidth: .infinity) }
                        .buttonStyle(.borderedProminent).tint(Color(red: 0.0, green: 0.58, blue: 1.0)).controlSize(.large).disabled(isBusy)
                    Button(action: patchSystemRoot) { Label("Патч системы (1 раз)", systemImage: "wrench.and.screwdriver.fill").frame(maxWidth: .infinity) }
                        .buttonStyle(.bordered).controlSize(.large).disabled(isBusy)
                }.padding(.horizontal, 20).padding(.bottom, 16)
            }.blur(radius: showChipAnim ? 8 : 0)
            if showChipAnim {
                ZStack {
                    Color.black.opacity(0.76).ignoresSafeArea()
                    VStack(spacing: 22) {
                        ZStack {
                            Circle()
                                .stroke(LinearGradient(colors: [.cyan, .blue, .purple, .cyan], startPoint: .topLeading, endPoint: .bottomTrailing), lineWidth: 3)
                                .frame(width: 190, height: 190)
                                .rotationEffect(.degrees(chipRotate ? 360 : 0))
                                .animation(.linear(duration: 3.0).repeatForever(autoreverses: false), value: chipRotate)
                            Circle()
                                .stroke(Color.cyan.opacity(chipPulse ? 0.05 : 0.45), lineWidth: 2)
                                .frame(width: chipPulse ? 235 : 140, height: chipPulse ? 235 : 140)
                                .animation(.easeOut(duration: 1.3).repeatForever(autoreverses: false), value: chipPulse)
                            RoundedRectangle(cornerRadius: 24, style: .continuous)
                                .fill(LinearGradient(colors: [Color(red: 0.08, green: 0.11, blue: 0.18), Color(red: 0.14, green: 0.18, blue: 0.28)], startPoint: .topLeading, endPoint: .bottomTrailing))
                                .frame(width: 126, height: 126)
                                .overlay(RoundedRectangle(cornerRadius: 24).stroke(LinearGradient(colors: [chipDone ? .green : .cyan, .blue], startPoint: .topLeading, endPoint: .bottomTrailing), lineWidth: 2.5))
                                .shadow(color: (chipDone ? Color.green : Color.cyan).opacity(0.65), radius: chipPulse ? 26 : 12)
                                .scaleEffect(chipPulse ? 1.04 : 0.97)
                                .animation(.easeInOut(duration: 0.85).repeatForever(autoreverses: true), value: chipPulse)
                            VStack(spacing: 4) {
                                Image(systemName: chipDone ? "checkmark.seal.fill" : "cpu.fill").font(.system(size: 26, weight: .bold)).foregroundStyle(chipDone ? Color.green : Color.cyan)
                                Text("M1").font(.system(size: 28, weight: .black, design: .rounded)).foregroundColor(.white)
                                Text("8-CORE SILICON").font(.system(size: 8, weight: .bold, design: .monospaced)).foregroundColor(Color.cyan.opacity(0.85))
                            }
                        }
                        VStack(spacing: 8) {
                            Text(chipPhaseText).font(.system(size: 12, weight: .heavy, design: .monospaced)).foregroundColor(chipDone ? Color(red: 0.25, green: 0.95, blue: 0.65) : .cyan)
                            ZStack(alignment: .leading) {
                                Capsule().fill(Color.white.opacity(0.12)).frame(width: 280, height: 6)
                                Capsule().fill(LinearGradient(colors: chipDone ? [.green, .mint] : [.cyan, .blue], startPoint: .leading, endPoint: .trailing))
                                    .frame(width: 280 * chipProgress, height: 6).shadow(color: .cyan.opacity(0.8), radius: 6)
                            }
                            Text("\(model == "Pro" ? "MacBook Pro" : "MacBook Air") • \(ram) • \(storage)").font(.system(size: 11, design: .monospaced)).foregroundColor(.white.opacity(0.6))
                        }
                    }
                    .padding(30).background(cardDark.opacity(0.95), in: RoundedRectangle(cornerRadius: 24)).overlay(RoundedRectangle(cornerRadius: 24).stroke(Color.cyan.opacity(0.3), lineWidth: 1))
                }.transition(.opacity.combined(with: .scale(scale: 0.94)))
            }
        }
        .onAppear { loadConfig(); checkSecurityStatus() }
        .alert("Требуется отключение защиты в Recovery", isPresented: $showRecoveryAlert) {
            Button("Перезагрузить в Recovery") { rebootToRecovery() }
            Button("Продолжить без перезагрузки", role: .cancel) {}
        } message: {
            Text("В Recovery (Cmd+R) откройте Утилиты → Терминал и выполните:\ncsrutil disable\ncsrutil authenticated-root disable\nПосле чего перезагрузите Mac.")
        }
    }
    func shellOut(_ cmd: String) -> String {
        let p = Process(); p.executableURL = URL(fileURLWithPath: "/bin/bash"); p.arguments = ["-c", cmd]
        let pipe = Pipe(); p.standardOutput = pipe; p.standardError = pipe; try? p.run(); p.waitUntilExit()
        return String(data: pipe.fileHandleForReading.readDataToEndOfFile(), encoding: .utf8) ?? ""
    }
    func checkSecurityStatus() {
        sipDisabled = shellOut("csrutil status").lowercased().contains("disabled")
        ssvDisabled = shellOut("csrutil authenticated-root status").lowercased().contains("disabled")
        if !sipDisabled || !ssvDisabled { showRecoveryAlert = true }
    }
    func rebootToRecovery() { runAdmin("nvram \"recovery-boot-mode=unused\" && shutdown -r now", okMsg: "Перезагрузка в Recovery...") }
    func loadConfig() {
        if let d = NSDictionary(contentsOfFile: "/Library/Application Support/Apple/SystemProfiler/m1_config.plist") {
            model = (d["model"] as? String) ?? "Pro"; ram = (d["ram"] as? String) ?? "16 ГБ"
            storage = (d["storage"] as? String) ?? "1 ТБ"; serial = (d["serial"] as? String) ?? "000000000000"
            cycles = (d["cycles"] as? String) ?? "1"; health = (d["health"] as? String) ?? "100"
        }
    }
    @discardableResult
    func runAdmin(_ cmd: String, okMsg: String) -> Bool {
        isBusy = true
        let script = "do shell script \"\(cmd.replacingOccurrences(of: "\"", with: "\\\""))\" with administrator privileges"
        var err: NSDictionary?; var ok = false
        if let s = NSAppleScript(source: script) {
            s.executeAndReturnError(&err)
            if err != nil { statusText = "Ошибка: \(err![NSAppleScript.errorMessage] ?? "отменено")" }
            else { statusText = okMsg; ok = true }
        }
        isBusy = false; return ok
    }
    func triggerChipAnimation() {
        chipDone = false; chipProgress = 0.12; chipPhaseText = "КОМПИЛЯЦИЯ ЯДРА APPLE M1..."
        withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) { showChipAnim = true }
        chipPulse = true; chipRotate = true
        withAnimation(.easeInOut(duration: 0.7)) { chipProgress = 0.48 }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.65) { chipPhaseText = "КАЛИБРОВКА ОЗУ \(ram) И SSD \(storage)..."; withAnimation(.easeInOut(duration: 0.7)) { chipProgress = 0.85 } }
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.35) { chipDone = true; chipPhaseText = "APPLE M1 REGENERATED • УСПЕШНО"; withAnimation(.easeOut(duration: 0.35)) { chipProgress = 1.0 } }
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.35) { withAnimation(.easeOut(duration: 0.35)) { showChipAnim = false }; chipPulse = false; chipRotate = false }
    }
    func applyConfig() {
        let dir = "/Library/Application Support/Apple/SystemProfiler", res = Bundle.main.resourcePath ?? "/tmp"
        let cmd = "mkdir -p \"\(dir)\" /usr/local/lib && cp \"\(res)/m1_spoof.m\" \"\(dir)/m1_spoof.m\" && defaults write \"\(dir)/m1_config.plist\" model -string \"\(model)\" && defaults write \"\(dir)/m1_config.plist\" ram -string \"\(ram)\" && defaults write \"\(dir)/m1_config.plist\" storage -string \"\(storage)\" && defaults write \"\(dir)/m1_config.plist\" serial -string \"\(serial)\" && defaults write \"\(dir)/m1_config.plist\" cycles -string \"\(cycles)\" && defaults write \"\(dir)/m1_config.plist\" health -string \"\(health)\" && chmod 644 \"\(dir)/m1_config.plist\" && clang -dynamiclib -arch x86_64 -framework Foundation -framework AppKit -framework IOKit -F/System/Library/PrivateFrameworks -framework AppleSystemInfo \"\(dir)/m1_spoof.m\" -o /usr/local/lib/m1_spoof.dylib && codesign -f -s - /usr/local/lib/m1_spoof.dylib && cp /usr/local/lib/m1_spoof.dylib \"\(dir)/m1_spoof.dylib\" && codesign -f -s - \"\(dir)/m1_spoof.dylib\" && killall -9 AboutExtension \"System Settings\" \"System Information\" system_profiler 2>/dev/null || true"
        if runAdmin(cmd, okMsg: "Готово! Применено: MacBook \(model) M1, \(ram), SSD \(storage)") { triggerChipAnimation() }
    }
    func patchSystemRoot() {
        let dir = "/Library/Application Support/Apple/SystemProfiler", res = Bundle.main.resourcePath ?? "/tmp", uh = NSHomeDirectory()
        let cmd = "mkdir -p \"\(dir)\" /usr/local/lib \"\(uh)/Library/LaunchAgents\" && cp \"\(res)/m1_spoof.m\" \"\(dir)/m1_spoof.m\" && cp \"\(res)/patch_macho.py\" \"\(dir)/patch_macho.py\" && cp \"\(res)/com.user.m1env.plist\" \"\(uh)/Library/LaunchAgents/com.user.m1env.plist\" && U=$(stat -f%Su /dev/console) && chown $U \"\(uh)/Library/LaunchAgents/com.user.m1env.plist\" && su - $U -c \"launchctl load -w ~/Library/LaunchAgents/com.user.m1env.plist; launchctl setenv DYLD_INSERT_LIBRARIES /usr/local/lib/m1_spoof.dylib\" && DEV=$(mount | grep ' on / ' | awk '{print $1}' | sed 's/s[0-9]*$//') && mkdir -p /System/Volumes/Update/mnt1 && mount -o nobrowse -t apfs \"$DEV\" /System/Volumes/Update/mnt1 && APPEX=$(find /System/Volumes/Update/mnt1/System/Library -name \"AboutExtension.appex\" -maxdepth 4 | head -n 1) && BIN=\"$APPEX/Contents/MacOS/AboutExtension\" && lipo -thin x86_64 \"$BIN\" -output /tmp/AboutExt_thin && python3 \"\(dir)/patch_macho.py\" /tmp/AboutExt_thin && cp /tmp/AboutExt_thin \"$BIN\" && codesign -f -s - --preserve-metadata=entitlements --deep \"$APPEX\" && bless --folder /System/Volumes/Update/mnt1/System/Library/CoreServices --bootefi --create-snapshot"
        if runAdmin(cmd, okMsg: "Системный патч установлен! Нажмите Применить и перезагрузите Mac.") { triggerChipAnimation() }
    }
}
