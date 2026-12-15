import Foundation
import SwiftUI

// A local, reset-on-launch demonstration. This is not authentication or a security boundary.
enum DemoRole: Equatable { case parent, child(UUID) }
struct Goal: Identifiable { let id = UUID(); var name: String; var target: Int; var saved = 0 }
struct Chore: Identifiable { let id = UUID(); var name: String; var reward: Int; var done = false }
struct Loan: Identifiable { let id = UUID(); var principal: Int; var remaining: Int; var rate: Int }
struct Activity: Identifiable { let id = UUID(); var text: String; var amount: Int? }
struct Child: Identifiable {
    let id = UUID()
    var name: String
    var username: String
    var password: String
    var balance = 0
    var goals: [Goal] = []
    var chores: [Chore] = []
    var loans: [Loan] = []
    var activity: [Activity] = []
}

enum DemoError: LocalizedError {
    case unavailable, invalidAmount, insufficient, activeLoan, invalidInput
    var errorDescription: String? {
        switch self {
        case .unavailable: return "That action is not available for this account. Nothing changed."
        case .invalidAmount: return "Enter a positive amount. Nothing changed."
        case .insufficient: return "There isn't enough available for that amount. Nothing changed."
        case .activeLoan: return "There is already an active loan. Nothing changed."
        case .invalidInput: return "Check the information and try again. Nothing changed."
        }
    }
}

@MainActor final class WalletStore: ObservableObject {
    @Published private(set) var children: [Child] = [Child(name: "Alex", username: "alex", password: "demo")]
    @Published private(set) var role: DemoRole?
    @Published var selectedID: UUID?

    func signInParent(email: String, password: String) -> Bool {
        guard email.lowercased() == "parent@example.com", password == "demo" else { return false }
        role = .parent; selectedID = children.first?.id; return true
    }
    func signInChild(username: String, password: String) -> Bool {
        guard let child = children.first(where: { $0.username.lowercased() == username.lowercased() && $0.password == password }) else { return false }
        role = .child(child.id); selectedID = child.id; return true
    }
    func signOut() { role = nil; selectedID = nil }
    var selected: Child? {
        guard let id = selectedID, canView(id) else { return nil }
        return children.first { $0.id == id }
    }
    func canView(_ id: UUID) -> Bool {
        switch role { case .parent: return true; case .child(let own): return own == id; case nil: return false }
    }
    private func index(_ id: UUID, parent: Bool) throws -> Int {
        guard canView(id), (!parent || role == .parent),
              (parent || role == .child(id)), let index = children.firstIndex(where: { $0.id == id }) else { throw DemoError.unavailable }
        return index
    }
    func addChild(name: String, username: String, password: String) throws {
        guard role == .parent else { throw DemoError.unavailable }
        let name = name.trimmingCharacters(in: .whitespacesAndNewlines)
        let username = username.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty, !username.isEmpty, !password.isEmpty, !children.contains(where: { $0.username.lowercased() == username.lowercased() }) else { throw DemoError.invalidInput }
        children.append(Child(name: name, username: username, password: password))
    }
    func money(_ id: UUID, amount: Int, deposit: Bool) throws {
        let i = try index(id, parent: true)
        guard amount > 0 else { throw DemoError.invalidAmount }
        guard deposit || amount <= children[i].balance else { throw DemoError.insufficient }
        children[i].balance += deposit ? amount : -amount
        children[i].activity.insert(Activity(text: deposit ? "Added by grown-up" : "Taken out by grown-up", amount: deposit ? amount : -amount), at: 0)
    }
    func saveGoal(_ id: UUID, goalID: UUID?, name: String, target: Int) throws {
        let i = try index(id, parent: false)
        let name = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty, target > 0 else { throw DemoError.invalidInput }
        if let goalID {
            guard let j = children[i].goals.firstIndex(where: { $0.id == goalID }) else { throw DemoError.unavailable }
            children[i].goals[j].name = name; children[i].goals[j].target = target
        } else { children[i].goals.append(Goal(name: name, target: target)) }
    }
    func move(_ id: UUID, goalID: UUID, amount: Int, into: Bool) throws {
        let i = try index(id, parent: false)
        guard let j = children[i].goals.firstIndex(where: { $0.id == goalID }) else { throw DemoError.unavailable }
        guard amount > 0 else { throw DemoError.invalidAmount }
        guard amount <= (into ? children[i].balance : children[i].goals[j].saved) else { throw DemoError.insufficient }
        children[i].balance += into ? -amount : amount
        children[i].goals[j].saved += into ? amount : -amount
        children[i].activity.insert(Activity(text: "Moved \(into ? "into" : "back from") \(children[i].goals[j].name)", amount: into ? -amount : amount), at: 0)
    }
    func removeGoal(_ id: UUID, goalID: UUID) throws {
        let i = try index(id, parent: false)
        guard let j = children[i].goals.firstIndex(where: { $0.id == goalID }) else { throw DemoError.unavailable }
        let goal = children[i].goals.remove(at: j)
        children[i].balance += goal.saved
        children[i].activity.insert(Activity(text: "Removed \(goal.name); returned to wallet", amount: goal.saved), at: 0)
    }
    func assignLoan(_ id: UUID, amount: Int, rate: Int) throws {
        let i = try index(id, parent: true)
        guard amount > 0 else { throw DemoError.invalidAmount }
        guard rate >= 0 else { throw DemoError.invalidInput }
        guard !children[i].loans.contains(where: { $0.remaining > 0 }) else { throw DemoError.activeLoan }
        children[i].balance += amount
        children[i].loans.append(Loan(principal: amount, remaining: amount, rate: rate))
        children[i].activity.insert(Activity(text: "Loan assigned", amount: amount), at: 0)
    }
    func repay(_ id: UUID, amount: Int) throws {
        let i = try index(id, parent: true)
        guard amount > 0 else { throw DemoError.invalidAmount }
        guard let j = children[i].loans.lastIndex(where: { $0.remaining > 0 }) else { throw DemoError.unavailable }
        guard amount <= children[i].balance, amount <= children[i].loans[j].remaining else { throw DemoError.insufficient }
        children[i].balance -= amount; children[i].loans[j].remaining -= amount
        children[i].activity.insert(Activity(text: "Loan repayment", amount: -amount), at: 0)
    }
    func addChore(_ id: UUID, name: String, reward: Int) throws {
        let i = try index(id, parent: true)
        let name = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty, reward >= 0 else { throw DemoError.invalidInput }
        children[i].chores.append(Chore(name: name, reward: reward))
    }
    func completeChore(_ id: UUID, choreID: UUID) throws {
        let i = try index(id, parent: true)
        guard let j = children[i].chores.firstIndex(where: { $0.id == choreID }), !children[i].chores[j].done else { throw DemoError.unavailable }
        children[i].chores[j].done = true
        let chore = children[i].chores[j]
        children[i].balance += chore.reward
        children[i].activity.insert(Activity(text: "Chore done: \(chore.name)", amount: chore.reward == 0 ? nil : chore.reward), at: 0)
    }
}

func dollars(_ cents: Int) -> String {
    let magnitude = abs(cents)
    return "\(cents < 0 ? "−" : "")$\(magnitude / 100).\(String(format: "%02d", magnitude % 100))"
}
func percent(_ hundredths: Int) -> String {
    "\(hundredths / 100).\(String(format: "%02d", hundredths % 100))%"
}
private func decimalSeparators(_ locale: Locale) -> [Character] {
    ["."] + (locale.decimalSeparator.flatMap { $0.count == 1 ? [Character($0)] : nil } ?? [])
}
func hundredths(_ text: String, locale: Locale = .current) -> Int? {
    let parts = text.split(omittingEmptySubsequences: false, whereSeparator: decimalSeparators(locale).contains)
    guard parts.count <= 2 else { return nil }
    let whole = parts[0], fraction = parts.count == 2 ? parts[1] : ""
    guard whole.count + fraction.count > 0, whole.count <= 9, fraction.count <= 2 else { return nil }
    var value = 0
    for character in whole + fraction + String(repeating: "0", count: 2 - fraction.count) {
        guard character.unicodeScalars.count == 1, character.unicodeScalars.first?.properties.numericType == .decimal,
              let digit = character.wholeNumberValue else { return nil }
        value = value * 10 + digit
    }
    return value <= 100_000_000 ? value : nil
}
func amountText(_ hundredths: Int, locale: Locale = .current) -> String {
    "\(hundredths / 100)\(decimalSeparators(locale).last ?? ".")\(String(format: "%02d", hundredths % 100))"
}
