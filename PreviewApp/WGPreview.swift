// WGPreview.swift — 不用越狱也能预览液态玻璃气泡
// 放到一个普通 Xcode App 里就能跑：SwiftUI + iOS 26 .glassEffect()
// iOS 26 以下自动降级为毛玻璃。
import SwiftUI
import UniformTypeIdentifiers

struct ThemeBox: Codable {
    var name: String = "液态海洋"
    var incomingTint: String = "#7DD3FC"
    var outgoingTint: String = "#34D399"
}

@available(iOS 26.0, *)
struct GlassBubble: View {
    var text: String
    var tint: Color
    var outgoing: Bool
    var body: some View {
        Text(text)
            .font(.system(size: 15))
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            // 苹果官方 Liquid Glass：.glassEffect() 默认 regular + 胶囊形，
            // 着色用 .tint()，圆角用 in: .rect(cornerRadius:)
            .glassEffect(.regular.tint(tint).interactive(), in: .rect(cornerRadius: 18))
            .frame(maxWidth: .infinity, alignment: outgoing ? .trailing : .leading)
    }
}

struct GlassBubbleFallback: View {
    var text: String
    var body: some View {
        Text(text)
            .font(.system(size: 15))
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 18))
    }
}

struct WGPreviewView: View {
    @State private var showImporter = false
    @State private var importedName: String?

    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 16) {
                // 多个玻璃放一起要包 GlassEffectContainer，性能和变形都更好
                if #available(iOS 26.0, *) {
                    GlassEffectContainer(spacing: 20) {
                        GlassBubble(text: "对方发来的消息", tint: .blue.opacity(0.35), outgoing: false)
                        GlassBubble(text: "我发出去的消息", tint: .green.opacity(0.35), outgoing: true)
                    }
                } else {
                    GlassBubbleFallback(text: "对方发来的消息")
                    GlassBubbleFallback(text: "我发出去的消息")
                }
                Button("导入气泡盒子 / 主题盒子") { showImporter = true }
                    .buttonStyle(.glassProminent)
                if let name = importedName {
                    Text("已导入：\(name)").foregroundStyle(.secondary)
                }
                Spacer()
            }
            .padding()
            .navigationTitle("WeChatGlass 预览")
            .fileImporter(isPresented: $showImporter,
                          allowedContentTypes: [.json],
                          allowsMultipleSelection: false) { result in
                if case .success(let urls) = result,
                   let url = urls.first,
                   let data = try? Data(contentsOf: url),
                   let box = try? JSONDecoder().decode(ThemeBox.self, from: data) {
                    importedName = box.name
                }
            }
        }
    }
}

#Preview {
    WGPreviewView()
}
