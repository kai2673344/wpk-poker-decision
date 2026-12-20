import Foundation

// MARK: - 牌面表示
enum Suit: Int, CaseIterable, Hashable {
    case club = 0, diamond, heart, spade
    var symbol: String {
        switch self {
        case .club: return "♣"
        case .diamond: return "♦"
        case .heart: return "♥"
        case .spade: return "♠"
        }
    }
    var color: String { (self == .heart || self == .diamond) ? "红" : "黑" }
}

struct Card: Hashable {
    let rank: Int   // 0=2 ... 12=A
    let suit: Suit

    var rankLabel: String {
        let labels = ["2","3","4","5","6","7","8","9","T","J","Q","K","A"]
        return labels[rank]
    }
    var label: String { rankLabel + suit.symbol }

    init(_ rank: Int, _ suit: Suit) { self.rank = rank; self.suit = suit }
}

// MARK: - 手牌评估 (7 选 5)
enum HandEval {
    static func eval5(_ cards: [Card]) -> (category: Int, tiebreak: [Int]) {
        let ranks = cards.map { $0.rank }.sorted(by: >)
        let flush = Set(cards.map { $0.suit }).count == 1

        let uniq = Array(Set(ranks)).sorted(by: >)
        var straight = false, straightHigh = 0
        if uniq.count == 5 {
            if uniq[0] - uniq[4] == 4 { straight = true; straightHigh = uniq[0] }
            else if uniq == [12, 3, 2, 1, 0] { straight = true; straightHigh = 3 } // A-5
        }

        var cnt: [Int: Int] = [:]
        for r in ranks { cnt[r, default: 0] += 1 }
        let groups = cnt.sorted { $0.value != $1.value ? $0.value > $1.value : $0.key > $1.key }
        let shape = groups.map { $0.value }

        if flush && straight { return (8, [straightHigh]) }
        if shape == [4, 1] { return (7, [groups[0].key, groups[1].key]) }
        if shape == [3, 2] { return (6, [groups[0].key, groups[1].key]) }
        if flush { return (5, ranks) }
        if straight { return (4, [straightHigh]) }
        if shape == [3, 1, 1] {
            let kick = groups.dropFirst().map { $0.key }.sorted(by: >)
            return (3, [groups[0].key] + kick)
        }
        if shape == [2, 2, 1] {
            let pairs = groups.prefix(2).map { $0.key }.sorted(by: >)
            return (2, pairs + [groups[2].key])
        }
        if shape == [2, 1, 1, 1] {
            let kick = groups.dropFirst().map { $0.key }.sorted(by: >)
            return (1, [groups[0].key] + kick)
        }
        return (0, ranks)
    }

    static func eval7(_ cards: [Card]) -> (category: Int, tiebreak: [Int]) {
        var best: (category: Int, tiebreak: [Int]) = (-1, [])
        let idx = Array(cards.indices)
        for a in 0..<idx.count {
            for b in (a+1)..<idx.count {
                for c in (b+1)..<idx.count {
                    for d in (c+1)..<idx.count {
                        for e in (d+1)..<idx.count {
                            let v = eval5([cards[a], cards[b], cards[c], cards[d], cards[e]])
                            if compare(v, best) > 0 { best = v }
                        }
                    }
                }
            }
        }
        return best
    }

    static func compare(_ x: (category: Int, tiebreak: [Int]),
                        _ y: (category: Int, tiebreak: [Int])) -> Int {
        if x.category != y.category { return x.category > y.category ? 1 : -1 }
        for i in 0..<min(x.tiebreak.count, y.tiebreak.count) {
            if x.tiebreak[i] != y.tiebreak[i] { return x.tiebreak[i] > y.tiebreak[i] ? 1 : -1 }
        }
        return 0
    }
}

// MARK: - 蒙特卡洛胜率
struct EquityResult {
    let win: Double
    let tie: Double
    var equity: Double { win + tie * 0.5 }
}

enum MonteCarlo {
    static func makeDeck(excluding known: Set<Card>) -> [Card] {
        var deck: [Card] = []
        for r in 0..<13 {
            for s in Suit.allCases {
                let c = Card(r, s)
                if !known.contains(c) { deck.append(c) }
            }
        }
        return deck
    }

    static func equity(hero: [Card], board: [Card], iters: Int = 20000, opponents: Int = 1) -> EquityResult {
        let known = Set(hero + board)
        var deck = makeDeck(excluding: known)
        var wins = 0, ties = 0
        for _ in 0..<iters {
            deck.shuffle()
            var i = 0
            var fullBoard = board
            let need = 5 - board.count
            if need > 0 { fullBoard += deck[i..<(i+need)]; i += need }

            var oppBest: (category: Int, tiebreak: [Int]) = (-1, [])
            for _ in 0..<opponents {
                if i + 2 > deck.count { break }
                let oh = [deck[i], deck[i+1]]; i += 2
                let v = HandEval.eval7(oh + fullBoard)
                if HandEval.compare(v, oppBest) > 0 { oppBest = v }
            }

            let heroV = HandEval.eval7(hero + fullBoard)
            let cmp = HandEval.compare(heroV, oppBest)
            if cmp > 0 { wins += 1 }
            else if cmp == 0 { ties += 1 }
        }
        return EquityResult(win: Double(wins) / Double(iters),
                            tie: Double(ties) / Double(iters))
    }
}

// MARK: - 决策
enum DecisionAction: String {
    case fold = "弃牌 FOLD"
    case call = "跟注 CALL"
    case raise = "加注 RAISE"
}

struct Decision {
    let action: DecisionAction
    let amount: Int
    let winRate: Double
    let tieRate: Double
}

enum PokerBrain {
    static func decide(hero: [Card], board: [Card], pot: Int, toCall: Int,
                       stack: Int = 2000, iters: Int = 20000) -> Decision {
        let eq = MonteCarlo.equity(hero: hero, board: board, iters: iters)
        let potOdds = toCall > 0 ? Double(toCall) / Double(pot + toCall) : 0.0

        if eq.equity > potOdds + 0.10 {
            var size = Double(pot) * (0.6 + 0.4 * (eq.equity - potOdds))
            if stack > 0 { size = min(size, Double(stack)) }
            size = max(size, Double(toCall))
            return Decision(action: .raise, amount: Int(size.rounded()),
                            winRate: eq.win, tieRate: eq.tie)
        } else if eq.equity > potOdds {
            return Decision(action: .call, amount: toCall,
                            winRate: eq.win, tieRate: eq.tie)
        } else {
            return Decision(action: .fold, amount: 0,
                            winRate: eq.win, tieRate: eq.tie)
        }
    }
}
