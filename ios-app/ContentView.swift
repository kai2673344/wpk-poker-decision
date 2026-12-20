import SwiftUI

// MARK: - App 入口
@main
struct PokerDecisionApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
        }
    }
}

// MARK: - 主界面
struct ContentView: View {
    @State private var hero: [Card?] = [nil, nil]
    @State private var board: [Card?] = Array(repeating: nil, count: 5)
    @State private var potText: String = "300"
    @State private var toCallText: String = "100"
    @State private var stackText: String = "2000"
    @State private var decision: Decision?
    @State private var calculating = false

    private let allCards: [Card] = {
        var arr: [Card] = []
        for r in 0..<13 { for s in Suit.allCases { arr.append(Card(r, s)) } }
        return arr
    }()

    var body: some View {
        NavigationView {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    section("我的手牌") {
                        HStack(spacing: 12) {
                            ForEach(0..<2, id: \.self) { i in
                                CardPicker(selected: $hero[i], allCards: allCards)
                            }
                        }
                    }

                    section("公共牌 (翻牌/转牌/河牌)") {
                        HStack(spacing: 8) {
                            ForEach(0..<5, id: \.self) { i in
                                CardPicker(selected: $board[i], allCards: allCards, compact: true)
                            }
                        }
                    }

                    section("底池信息") {
                        VStack(spacing: 10) {
                            field("底池 Pot", text: $potText)
                            field("需跟注 To Call", text: $toCallText)
                            field("我的筹码 Stack", text: $stackText)
                        }
                    }

                    Button(action: calculate) {
                        Text(calculating ? "计算中…" : "计算胜率与建议")
                            .font(.headline)
                            .frame(maxWidth: .infinity)
                            .padding()
                            .background(Color.blue)
                            .foregroundColor(.white)
                            .cornerRadius(12)
                    }
                    .disabled(calculating || hero.compactMap{$0}.count < 2)

                    if let d = decision {
                        resultView(d)
                    }
                }
                .padding()
            }
            .navigationTitle("WePoker 决策助手")
        }
    }

    private func section<Content: View>(_ title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title).font(.headline)
            content()
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func field(_ label: String, text: Binding<String>) -> some View {
        HStack {
            Text(label).frame(width: 120, alignment: .leading)
            TextField("0", text: text)
                .keyboardType(.numberPad)
                .textFieldStyle(RoundedBorderTextFieldStyle())
        }
    }

    private func resultView(_ d: Decision) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("胜率").foregroundColor(.secondary)
                Spacer()
                Text(String(format: "%.1f%%", d.winRate * 100)).bold()
            }
            HStack {
                Text("平局率").foregroundColor(.secondary)
                Spacer()
                Text(String(format: "%.1f%%", d.tieRate * 100))
            }
            Divider()
            HStack {
                Text("建议").font(.title3)
                Spacer()
                Text(d.action.rawValue)
                    .font(.title2).bold()
                    .foregroundColor(actionColor(d.action))
            }
            if d.action == .raise {
                HStack {
                    Text("加注额").foregroundColor(.secondary)
                    Spacer()
                    Text("≈ \(d.amount)").bold()
                }
            }
        }
        .padding()
        .background(Color(.secondarySystemBackground))
        .cornerRadius(12)
    }

    private func actionColor(_ a: DecisionAction) -> Color {
        switch a {
        case .fold: return .red
        case .call: return .orange
        case .raise: return .green
        }
    }

    private func calculate() {
        guard hero.compactMap({$0}).count == 2 else { return }
        calculating = true
        let h = hero.compactMap { $0 }
        let b = board.compactMap { $0 }
        let pot = Int(potText) ?? 0
        let toCall = Int(toCallText) ?? 0
        let stack = Int(stackText) ?? 2000

        DispatchQueue.global(qos: .userInitiated).async {
            let d = PokerBrain.decide(hero: h, board: b, pot: pot, toCall: toCall, stack: stack)
            DispatchQueue.main.async {
                decision = d
                calculating = false
            }
        }
    }
}

// MARK: - 单张牌选择器
struct CardPicker: View {
    @Binding var selected: Card?
    let allCards: [Card]
    var compact: Bool = false

    var body: some View {
        Menu {
            Button("清除", role: .destructive) { selected = nil }
            Divider()
            ForEach(allCards, id: \.self) { c in
                Button(c.label) { selected = c }
            }
        } label: {
            ZStack {
                RoundedRectangle(cornerRadius: 8)
                    .fill(Color(.systemBackground))
                    .frame(width: compact ? 52 : 64, height: compact ? 76 : 88)
                    .overlay(RoundedRectangle(cornerRadius: 8).stroke(Color.gray.opacity(0.4)))
                if let c = selected {
                    VStack(spacing: 4) {
                        Text(c.rankLabel).font(compact ? .title3 : .title).bold()
                        Text(c.suit.symbol).font(compact ? .title3 : .title)
                    }
                    .foregroundColor(c.suit == .heart || c.suit == .diamond ? .red : .black)
                } else {
                    Image(systemName: "plus").foregroundColor(.gray)
                }
            }
        }
    }
}
