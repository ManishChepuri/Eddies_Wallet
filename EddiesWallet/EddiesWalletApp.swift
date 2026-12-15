import SwiftUI

@main struct EddiesWalletApp: App {
    @StateObject private var store = WalletStore()
    init() { Typography.registerBundledFonts() }
    var body: some Scene { WindowGroup { RootView().environmentObject(store) } }
}

private struct Page<Content: View>: View {
    @ViewBuilder var content: Content
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) { content }
                .frame(maxWidth: 700, alignment: .leading).padding(20).padding(.bottom, 20)
                .frame(maxWidth: .infinity)
        }
        .background(Palette.surface.ignoresSafeArea())
        .foregroundStyle(Palette.ink)
        .font(Typography.body)
    }
}
private struct Sticker: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled
    var color: Color = Palette.primary
    var text: Color = Palette.onPrimary
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.font(Typography.heading)
            .foregroundStyle(text).frame(maxWidth: .infinity).frame(minHeight: 56).padding(.horizontal, 24)
            .background(Capsule().fill(color).shadow(color: Palette.shadow, radius: 0, x: 0, y: configuration.isPressed ? 1 : 4))
            .opacity(isEnabled ? 1 : 0.5)
            .overlay(Capsule().stroke(Palette.ink, lineWidth: 2))
            .offset(y: configuration.isPressed ? 3 : 0).padding(.bottom, 4)
    }
}
private struct Card<Content: View>: View {
    @ViewBuilder var content: Content
    var body: some View {
        VStack(alignment: .leading, spacing: 12) { content }.frame(maxWidth: .infinity, alignment: .leading)
            .padding(16).background(Palette.surfaceRaised, in: RoundedRectangle(cornerRadius: 24))
            .overlay(RoundedRectangle(cornerRadius: 24).stroke(Palette.hairline, lineWidth: 2))
    }
}
private struct Notice: View {
    var text: String
    var body: some View { Text(text).font(Typography.body).foregroundStyle(Palette.ink).frame(maxWidth: .infinity, alignment: .leading).padding(16)
        .background(Palette.choreSoft, in: RoundedRectangle(cornerRadius: 16)) }
}
private struct Pretend: View {
    var body: some View { Text("PRETEND MONEY").font(Typography.caption).padding(.horizontal, 12).padding(.vertical, 5).overlay(Capsule().stroke(Palette.ink, lineWidth: 2)) }
}
private struct Title: View {
    var text: String
    var font: Font = Typography.displayLG
    var body: some View { Text(text).font(font).fixedSize(horizontal: false, vertical: true).accessibilityAddTraits(.isHeader) }
}
private struct Balance: View {
    var child: Child
    private var debt: Int { child.loans.last(where: { $0.remaining > 0 })?.remaining ?? 0 }
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Available").font(Typography.heading)
            HStack { Text("$").font(Typography.title).foregroundStyle(Palette.ink).frame(width: 48, height: 48).background(Palette.surfaceRaised, in: Circle()).overlay(Circle().stroke(Palette.ink, lineWidth: 2)); Text(dollars(child.balance)).font(Typography.moneyXL).minimumScaleFactor(0.6).lineLimit(1) }
            HStack(alignment: .top, spacing: 8) {
                balanceRow("In goals", dollars(child.goals.reduce(0) { $0 + $1.saved }), Palette.primaryText)
                balanceRow("Owed", debt == 0 ? dollars(0) : dollars(-debt), Palette.loanText)
            }
            Text("Interest is not calculated yet.").font(Typography.small)
        }.foregroundStyle(Palette.onCoin).padding(20).frame(maxWidth: .infinity, alignment: .leading)
            .background(RoundedRectangle(cornerRadius: 32).fill(Palette.coin).shadow(color: Palette.shadow, radius: 0, x: 0, y: 4))
            .overlay(RoundedRectangle(cornerRadius: 32).stroke(Palette.ink, lineWidth: 2)).padding(.bottom, 4)
    }
    private func balanceRow(_ title: String, _ value: String, _ color: Color) -> some View {
        VStack(alignment: .leading, spacing: 3) { Text(title).font(Typography.small).foregroundStyle(Palette.ink); Text(value).font(Typography.money).foregroundStyle(color).minimumScaleFactor(0.7).lineLimit(1) }
            .frame(maxWidth: .infinity, alignment: .leading).padding(12).background(Palette.surfaceRaised, in: RoundedRectangle(cornerRadius: 16))
    }
}

struct RootView: View {
    @EnvironmentObject private var store: WalletStore
    var body: some View {
        Group { if store.role == nil { EntryView() } else { MainTabs() } }
            .tint(Palette.primary)
    }
}
private struct EntryView: View {
    @EnvironmentObject private var store: WalletStore
    @State private var kind: String?
    @State private var user = ""
    @State private var password = ""
    @State private var error = false
    var body: some View {
        NavigationStack {
            Page {
                if let kind {
                    Title(text: "\(kind) sign in")
                    Notice(text: "Demo only: accounts and changes stay on this device until the app closes. This is not real sign-in or sync.")
                    if kind == "Grown-up" { Text("Demo: parent@example.com / demo").font(Typography.small) }
                    else { Text("Demo: alex / demo").font(Typography.small) }
                    TextField(kind == "Grown-up" ? "Email" : "Username", text: $user).textInputAutocapitalization(.never).autocorrectionDisabled().textFieldStyle(.roundedBorder).accessibilityIdentifier("username")
                    SecureField("Password", text: $password).textFieldStyle(.roundedBorder).accessibilityIdentifier("password")
                    if error { Notice(text: "Those details don't match a demo account. Try again.") }
                    Button("Sign in") {
                        let email = user, secret = password
                        // Clear the form before the role switch removes it, so iOS does not offer to save these synthetic demo credentials.
                        user = ""; password = ""
                        error = !(kind == "Grown-up" ? store.signInParent(email: email, password: secret) : store.signInChild(username: email, password: secret))
                        if error { user = email; password = secret }
                    }.buttonStyle(Sticker(color: kind == "Kid" ? Palette.coin : Palette.primary, text: kind == "Kid" ? Palette.onCoin : Palette.onPrimary)).accessibilityIdentifier("sign-in")
                    if kind == "Kid" { Notice(text: "Forgot your password? Ask your grown-up. Password recovery is not available in this demo.") }
                    Button("Back") { self.kind = nil; user = ""; password = ""; error = false }
                } else {
                    Spacer(minLength: 24)
                    Title(text: "Eddie's Wallet", font: Typography.displayXL)
                    Text("Practice saving, borrowing and chores with pretend money.").font(Typography.bodyLarge)
                    Pretend()
                    Notice(text: "A local demo with synthetic accounts. No real money moves and nothing syncs.")
                    Button("I'm a kid") { kind = "Kid" }.buttonStyle(Sticker(color: Palette.coin, text: Palette.onCoin))
                    Button("I'm a grown-up") { kind = "Grown-up" }.buttonStyle(Sticker(color: Palette.surfaceRaised, text: Palette.ink))
                }
            }.navigationBarHidden(true)
        }
    }
}
private struct MainTabs: View {
    @EnvironmentObject private var store: WalletStore
    var body: some View {
        TabView {
            if store.role == .parent {
                NavigationStack { FamilyView() }.tabItem { Label("Family", systemImage: "person.2") }
                NavigationStack { ParentWallet() }.tabItem { Label("Wallet", systemImage: "wallet.pass") }
                NavigationStack { ActivityView() }.tabItem { Label("Activity", systemImage: "clock.arrow.circlepath") }
            } else {
                NavigationStack { ChildHome() }.tabItem { Label("Wallet", systemImage: "wallet.pass") }
                NavigationStack { GoalsView() }.tabItem { Label("Goals", systemImage: "target") }
                NavigationStack { ChoresView() }.tabItem { Label("Chores", systemImage: "checkmark.circle") }
                NavigationStack { LearnView() }.tabItem { Label("Learn", systemImage: "book") }
            }
        }
    }
}
private struct FamilyView: View {
    @EnvironmentObject private var store: WalletStore
    var body: some View {
        Page {
            HStack { Title(text: "Your family"); Spacer(); Pretend() }
            Text("Pick a child to see their wallet.")
            ForEach(store.children) { child in
                NavigationLink { ParentWallet(childID: child.id) } label: {
                    Card { HStack { Image(systemName: "person.crop.circle.fill").font(.title).foregroundStyle(Palette.primaryText); VStack(alignment: .leading) { Text(child.name).font(Typography.heading); Text("Wallet \(dollars(child.balance))").font(Typography.small) }; Spacer(); Image(systemName: "chevron.right") } }
                }.buttonStyle(.plain)
            }
            NavigationLink("Add a child") { AddChildView() }.buttonStyle(Sticker())
            Button("Sign out") { store.signOut() }.frame(maxWidth: .infinity, minHeight: 44)
        }.navigationBarHidden(true)
    }
}
private struct AddChildView: View {
    @EnvironmentObject private var store: WalletStore
    @Environment(\.dismiss) private var dismiss
    @State private var name = ""; @State private var username = ""; @State private var password = ""; @State private var error = ""
    var body: some View { Page {
        Title(text: "Add a child")
        Notice(text: "Demo account only. It will be cleared when the app closes.")
        TextField("Name", text: $name).textFieldStyle(.roundedBorder)
        TextField("Username", text: $username).textInputAutocapitalization(.never).autocorrectionDisabled().textFieldStyle(.roundedBorder)
        SecureField("Password", text: $password).textFieldStyle(.roundedBorder)
        if !error.isEmpty { Notice(text: error) }
        Button("Create demo account") { do { try store.addChild(name: name, username: username, password: password); dismiss() } catch { self.error = error.localizedDescription } }.buttonStyle(Sticker())
    } }
}
private struct ParentWallet: View {
    @EnvironmentObject private var store: WalletStore
    var childID: UUID? = nil
    private var child: Child? { if let childID { return store.children.first { $0.id == childID && store.canView($0.id) } }; return store.selected }
    var body: some View {
        Page {
            if let child {
                HStack { Title(text: "\(child.name)'s wallet"); Spacer(); Pretend() }
                Balance(child: child)
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 140))], spacing: 12) {
                    NavigationLink("Add money") { AmountAction(childID: child.id, action: .deposit) }.buttonStyle(Sticker())
                    NavigationLink("Take out") { AmountAction(childID: child.id, action: .withdraw) }.buttonStyle(Sticker(color: Palette.surfaceRaised, text: Palette.ink))
                    if child.loans.contains(where: { $0.remaining > 0 }) {
                        NavigationLink("Repay loan") { AmountAction(childID: child.id, action: .repay) }.buttonStyle(Sticker(color: Palette.loan, text: Palette.onLoan))
                    } else { NavigationLink("Set up a loan") { AmountAction(childID: child.id, action: .loan) }.buttonStyle(Sticker(color: Palette.loan, text: Palette.onLoan)) }
                    NavigationLink("Chores") { ChoresView(childID: child.id) }.buttonStyle(Sticker(color: Palette.chore, text: Palette.onChore))
                }
                NavigationLink("Loan details & history") { LoanView(childID: child.id) }.frame(minHeight: 44)
                Text("\(child.name)'s goals · View only").font(Typography.title)
                if child.goals.isEmpty { Notice(text: "No goals yet. Your child can make one in their account.") }
                ForEach(child.goals) { goal in GoalSummary(goal: goal) }
                NavigationLink { AllowanceView() } label: { Card { Label("Explore allowance", systemImage: "calendar").font(Typography.heading); Text("Just exploring. Nothing is scheduled or paid.").font(Typography.small) } }.buttonStyle(.plain)
            } else { Title(text: "Wallet"); Notice(text: "Choose a child in Family first.") }
        }.onAppear { if let childID, store.canView(childID) { store.selectedID = childID } }
    }
}
private struct ChildHome: View {
    @EnvironmentObject private var store: WalletStore
    var body: some View { Page { if let child = store.selected {
        HStack { Title(text: "Hi, \(child.name)!"); Spacer(); Pretend() }
        Balance(child: child)
        Text("My goals").font(Typography.title)
        if let goal = child.goals.first { NavigationLink { GoalDetail(goalID: goal.id) } label: { GoalSummary(goal: goal) }.buttonStyle(.plain) }
        else { Notice(text: "No goals yet. Visit Goals to make one.") }
        NavigationLink { LoanView(childID: child.id) } label: { Card { Label("My loan", systemImage: "banknote").font(Typography.heading); Text("See what is owed and learn about loans.").font(Typography.small) } }.buttonStyle(.plain)
        NavigationLink { LessonView(topic: "Credit cards") } label: { Card { Label("Explore a credit card", systemImage: "creditcard").font(Typography.heading); Text("Lesson only. No spending or card account.").font(Typography.small) } }.buttonStyle(.plain)
        NavigationLink("My activity") { ActivityView() }.frame(minHeight: 44)
        Button("Sign out") { store.signOut() }.frame(maxWidth: .infinity, minHeight: 44)
    } } }
}
private struct GoalSummary: View {
    var goal: Goal
    var body: some View { Card {
        HStack { Image(systemName: "target").font(.title).foregroundStyle(Palette.primaryText); VStack(alignment: .leading, spacing: 4) { Text(goal.name).font(Typography.heading); Text("\(dollars(goal.saved)) of \(dollars(goal.target)) saved"); if goal.saved >= goal.target { Text("Goal met!").font(Typography.small).foregroundStyle(Palette.primaryText) } }; Spacer() }
        ProgressView(value: Double(min(goal.saved, goal.target)), total: Double(max(goal.target, 1))).tint(Palette.primary).accessibilityLabel("Goal progress")
    } }
}
private struct GoalsView: View {
    @EnvironmentObject private var store: WalletStore
    var body: some View { Page { Title(text: "My goals"); if let child = store.selected {
        if child.goals.isEmpty { Notice(text: "Save for something special. Make your first goal to get started.") }
        ForEach(child.goals) { goal in NavigationLink { GoalDetail(goalID: goal.id) } label: { GoalSummary(goal: goal) }.buttonStyle(.plain) }
        NavigationLink("New goal") { GoalEditor(childID: child.id) }.buttonStyle(Sticker())
    } } }
}
private struct GoalDetail: View {
    @EnvironmentObject private var store: WalletStore
    @Environment(\.dismiss) private var dismiss
    var goalID: UUID
    @State private var confirmRemove = false; @State private var error = ""
    var body: some View { Page { if let child = store.selected, let goal = child.goals.first(where: { $0.id == goalID }) {
        Title(text: goal.name); GoalSummary(goal: goal)
        Text("Move money between your wallet and this goal.")
        NavigationLink("Move into goal") { AmountAction(childID: child.id, action: .moveIn(goal.id)) }.buttonStyle(Sticker())
        NavigationLink("Move back to wallet") { AmountAction(childID: child.id, action: .moveOut(goal.id)) }.buttonStyle(Sticker(color: Palette.surfaceRaised, text: Palette.ink))
        NavigationLink("Edit goal") { GoalEditor(childID: child.id, goal: goal) }.frame(minHeight: 44)
        Button("Remove goal") { confirmRemove = true }.frame(minHeight: 44)
        if !error.isEmpty { Notice(text: error) }
    } }.confirmationDialog("Remove this goal? Its saved money returns to your wallet.", isPresented: $confirmRemove, titleVisibility: .visible) {
        Button("Remove goal", role: .destructive) { if let id = store.selected?.id { do { try store.removeGoal(id, goalID: goalID); dismiss() } catch { self.error = error.localizedDescription } } }
    } }
}
private struct GoalEditor: View {
    @EnvironmentObject private var store: WalletStore
    @Environment(\.dismiss) private var dismiss
    var childID: UUID; var goal: Goal?
    @State private var name = ""; @State private var target = ""; @State private var error = ""
    var body: some View { Page {
        Title(text: goal == nil ? "New goal" : "Edit goal")
        Text("What are you saving for?"); TextField("Goal name", text: $name).textFieldStyle(.roundedBorder)
        Text("Target amount in dollars"); TextField("10.00", text: $target).keyboardType(.decimalPad).textFieldStyle(.roundedBorder)
        if !error.isEmpty { Notice(text: error) }
        Button("Save goal") { do { try store.saveGoal(childID, goalID: goal?.id, name: name, target: hundredths(target) ?? 0); dismiss() } catch { self.error = error.localizedDescription } }.buttonStyle(Sticker())
    }.onAppear { if let goal { name = goal.name; target = amountText(goal.target) } } }
}

private enum MoneyAction {
    case deposit, withdraw, loan, repay, moveIn(UUID), moveOut(UUID)
    var title: String {
        switch self { case .deposit: return "Add money"; case .withdraw: return "Take money out"; case .loan: return "Set up a loan"; case .repay: return "Repay loan"; case .moveIn: return "Move into goal"; case .moveOut: return "Move back to wallet" }
    }
}
private struct AmountAction: View {
    @EnvironmentObject private var store: WalletStore
    @Environment(\.dismiss) private var dismiss
    var childID: UUID; var action: MoneyAction
    @State private var amount = ""; @State private var rate = ""; @State private var error = ""
    var body: some View { Page { if let child = store.children.first(where: { $0.id == childID && store.canView($0.id) }) {
        Title(text: action.title)
        switch action {
        case .loan: Notice(text: "Talk it over in person first. The principal goes into the wallet. Interest is not calculated yet.")
        case .repay: Notice(text: "Only available wallet money can be used. Interest is not calculated yet.")
        case .withdraw: Notice(text: "The wallet cannot go below zero. If there isn't enough, consider talking about a parent-assigned loan.")
        default: Text("This is pretend money.")
        }
        Card {
            Text("Available: \(dollars(child.balance))")
            if case .repay = action { Text("Owed: \(dollars(-(child.loans.last(where: { $0.remaining > 0 })?.remaining ?? 0)))"); Text("Interest is not calculated yet.").font(Typography.small) }
            if case .moveIn(let id) = action, let goal = child.goals.first(where: { $0.id == id }) { Text("In \(goal.name): \(dollars(goal.saved))") }
            if case .moveOut(let id) = action, let goal = child.goals.first(where: { $0.id == id }) { Text("In \(goal.name): \(dollars(goal.saved))") }
        }
        Text("Amount in dollars").font(Typography.heading)
        TextField("0.00", text: $amount).keyboardType(.decimalPad).textFieldStyle(.roundedBorder).accessibilityIdentifier("amount")
        if case .loan = action { Text("Interest rate in percent (information only)").font(Typography.heading); TextField("Percent", text: $rate).keyboardType(.decimalPad).textFieldStyle(.roundedBorder) }
        if let value = hundredths(amount), value > sourceLimit(child) {
            Notice(text: "Only \(dollars(sourceLimit(child))) is available for this action. Nothing will change.\(withdrawalSuggestion)")
        }
        if case .repay = action, let value = hundredths(amount), value > 0, let loan = child.loans.last(where: { $0.remaining > 0 }), value <= min(child.balance, loan.remaining) {
            Card { Text("After repayment").font(Typography.heading); Text("Wallet: \(dollars(child.balance - value))"); Text("Owed: \(dollars(-(loan.remaining - value)))"); Text("Interest is not calculated yet.").font(Typography.small) }
        }
        if !error.isEmpty { Notice(text: error) }
        Button(action.title) {
            guard let value = hundredths(amount) else { error = "Enter an amount with up to two decimal places. Nothing changed."; return }
            do {
                switch action {
                case .deposit: try store.money(childID, amount: value, deposit: true)
                case .withdraw: try store.money(childID, amount: value, deposit: false)
                case .loan:
                    guard let rateValue = hundredths(rate) else { error = "Enter an interest rate with up to two decimal places. Nothing changed."; return }
                    try store.assignLoan(childID, amount: value, rate: rateValue)
                case .repay: try store.repay(childID, amount: value)
                case .moveIn(let id): try store.move(childID, goalID: id, amount: value, into: true)
                case .moveOut(let id): try store.move(childID, goalID: id, amount: value, into: false)
                }
                dismiss()
            } catch { self.error = error.localizedDescription }
        }.buttonStyle(Sticker()).disabled(hundredths(amount).map { $0 <= 0 || $0 > sourceLimit(child) } ?? true).accessibilityIdentifier("confirm-amount")
    } } }
    private var withdrawalSuggestion: String {
        if case .withdraw = action { return " Consider talking about a loan." }
        return ""
    }
    private func sourceLimit(_ child: Child) -> Int {
        switch action {
        case .withdraw, .moveIn: return child.balance
        case .moveOut(let id): return child.goals.first(where: { $0.id == id })?.saved ?? 0
        case .repay: return min(child.balance, child.loans.last(where: { $0.remaining > 0 })?.remaining ?? 0)
        case .deposit, .loan: return 100_000_000
        }
    }
}
private struct ChoresView: View {
    @EnvironmentObject private var store: WalletStore
    var childID: UUID? = nil
    @State private var error = ""
    private var child: Child? { if let childID { return store.children.first { $0.id == childID && store.canView($0.id) } }; return store.selected }
    var body: some View { Page { if let child {
        Title(text: store.role == .parent ? "\(child.name)'s chores" : "My chores")
        Notice(text: store.role == .parent ? "Chores are one-time. If one was marked done by mistake, correct the wallet separately and add it again." : "Do your chore, then your grown-up marks it done.")
        if child.chores.isEmpty { Text("No chores yet.") }
        ForEach(child.chores) { chore in Card {
            HStack { VStack(alignment: .leading) { Text(chore.name).font(Typography.heading); Text(chore.reward == 0 ? "No reward" : "Reward: \(dollars(chore.reward))"); Text(chore.done ? "Done" : "To do").font(Typography.small) }; Spacer() }
            if store.role == .parent && !chore.done { Button("Mark done") { do { try store.completeChore(child.id, choreID: chore.id) } catch { self.error = error.localizedDescription } }.buttonStyle(Sticker()) }
        } }
        if !error.isEmpty { Notice(text: error) }
        if store.role == .parent { NavigationLink("New chore") { ChoreEditor(childID: child.id) }.buttonStyle(Sticker(color: Palette.chore, text: Palette.onChore)) }
    } } }
}
private struct ChoreEditor: View {
    @EnvironmentObject private var store: WalletStore
    @Environment(\.dismiss) private var dismiss
    var childID: UUID
    @State private var name = ""; @State private var reward = "0"; @State private var error = ""
    var body: some View { Page {
        Title(text: "New chore")
        TextField("Chore name", text: $name).textFieldStyle(.roundedBorder)
        Text("Reward in dollars (zero is okay)")
        TextField("0.00", text: $reward).keyboardType(.decimalPad).textFieldStyle(.roundedBorder)
        if !error.isEmpty { Notice(text: error) }
        Button("Create chore") { guard let amount = hundredths(reward) else { error = "Enter a valid reward. Nothing changed."; return }; do { try store.addChore(childID, name: name, reward: amount); dismiss() } catch { self.error = error.localizedDescription } }.buttonStyle(Sticker(color: Palette.chore, text: Palette.onChore))
    } }
}
private struct LoanView: View {
    @EnvironmentObject private var store: WalletStore
    var childID: UUID
    var body: some View { Page { if let child = store.children.first(where: { $0.id == childID && store.canView($0.id) }) {
        Title(text: "Loan history")
        Notice(text: "Interest is not calculated yet. Debt is principal less repayments.")
        if child.loans.isEmpty { Text("No loans yet.") }
        ForEach(child.loans.reversed()) { loan in Card {
            Text(loan.remaining == 0 ? "Paid off" : "Still owed: \(dollars(-loan.remaining))").font(Typography.money).foregroundStyle(Palette.loanText)
            Text("Principal: \(dollars(loan.principal)) · Paid back: \(dollars(loan.principal - loan.remaining))")
            Text("Rate: \(percent(loan.rate)) · Interest is not calculated yet.")
        } }
        NavigationLink("How do loans work?") { LessonView(topic: "Loans") }.buttonStyle(Sticker(color: Palette.chore, text: Palette.onChore))
    } } }
}
private struct ActivityView: View {
    @EnvironmentObject private var store: WalletStore
    var body: some View { Page { Title(text: "Activity"); if let child = store.selected {
        Text("\(child.name)'s pretend wallet")
        if child.activity.isEmpty { Notice(text: "No activity yet. Changes to this demo wallet will appear here.") }
        ForEach(child.activity) { item in Card { HStack { Text(item.text); Spacer(); if let amount = item.amount { Text(dollars(amount)).font(Typography.heading) } } } }
    } else { Notice(text: "Choose a child in Family first.") } } }
}
private struct AllowanceView: View {
    @State private var example = "5"
    var body: some View { Page {
        Title(text: "Explore allowance")
        Notice(text: "Just exploring. Nothing is saved, scheduled or paid.")
        Text("Imagine an amount each week")
        TextField("Dollars", text: $example).keyboardType(.decimalPad).textFieldStyle(.roundedBorder)
        if let value = hundredths(example) { Card { Text("Four weeks at \(dollars(value)) per week would be \(dollars(value * 4))."); Text("This is only an example.").font(Typography.small) } }
    } }
}
private struct LearnView: View {
    var body: some View { Page {
        Title(text: "Learn")
        Text("Ideas to explore with pretend money.")
        ForEach(["Loans", "Credit cards", "Saving goals", "Chores"], id: \.self) { topic in
            NavigationLink { LessonView(topic: topic) } label: { Card { HStack { Image(systemName: "book.closed").foregroundStyle(Palette.choreText); Text(topic).font(Typography.heading); Spacer(); Image(systemName: "chevron.right") } } }.buttonStyle(.plain)
        }
    } }
}
private struct LessonView: View {
    var topic: String
    var body: some View { Page {
        Title(text: topic)
        switch topic {
        case "Loans":
            Card { Text("Borrow, then pay back").font(Typography.title); Text("A loan gives you money now, but it is still owed. Paying back from your wallet makes the debt smaller.") }
            Notice(text: "Real loans can have interest. In this demo, interest is not calculated yet.")
        case "Credit cards":
            Card { Label("Example only", systemImage: "creditcard").font(Typography.title); Text("Imagine a $20.00 limit. If $6.00 is used, $14.00 is left and $6.00 is owed back.") }
            Notice(text: "Lesson only. There is no card, credit account or spending in this app.")
        case "Saving goals": Card { Text("A goal is a separate pot").font(Typography.title); Text("Move money from your wallet into a goal, or move it back when you need it.") }
        default: Card { Text("Chores").font(Typography.title); Text("Your grown-up can mark a chore done. Some chores have a pretend reward.") }
        }
    } }
}
