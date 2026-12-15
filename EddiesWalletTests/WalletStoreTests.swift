import XCTest
@testable import EddiesWallet

@MainActor final class WalletStoreTests: XCTestCase {
    func testConnectedStoryAndPermissions() throws {
        let store = WalletStore()
        XCTAssertTrue(store.signInParent(email: "parent@example.com", password: "demo"))
        let id = try XCTUnwrap(store.selected?.id)
        try store.money(id, amount: 1000, deposit: true)
        store.signOut()
        XCTAssertTrue(store.signInChild(username: "alex", password: "demo"))
        XCTAssertThrowsError(try store.money(id, amount: 100, deposit: true))
        try store.saveGoal(id, goalID: nil, name: "Soccer ball", target: 1000)
        let goal = try XCTUnwrap(store.selected?.goals.first)
        try store.move(id, goalID: goal.id, amount: 500, into: true)
        XCTAssertThrowsError(try store.move(id, goalID: goal.id, amount: 501, into: true))
        XCTAssertEqual(store.selected?.balance, 500)
        store.signOut()
        XCTAssertTrue(store.signInParent(email: "parent@example.com", password: "demo"))
        XCTAssertThrowsError(try store.money(id, amount: 800, deposit: false))
        XCTAssertThrowsError(try store.move(id, goalID: goal.id, amount: 100, into: true))
        try store.assignLoan(id, amount: 1000, rate: "5")
        XCTAssertThrowsError(try store.assignLoan(id, amount: 100, rate: "5"))
        try store.repay(id, amount: 400)
        XCTAssertEqual(store.selected?.balance, 1100)
        XCTAssertEqual(store.selected?.loans.last?.remaining, 600)
        XCTAssertThrowsError(try store.repay(id, amount: 601))
        try store.repay(id, amount: 600)
        XCTAssertEqual(store.selected?.loans.last?.remaining, 0)
        try store.assignLoan(id, amount: 100, rate: "0")
        XCTAssertEqual(store.selected?.loans.count, 2)
        try store.addChore(id, name: "Set the table", reward: 0)
        let chore = try XCTUnwrap(store.selected?.chores.first)
        let before = store.selected?.balance
        try store.completeChore(id, choreID: chore.id)
        XCTAssertEqual(store.selected?.balance, before)
        XCTAssertThrowsError(try store.completeChore(id, choreID: chore.id))
        store.signOut()
        XCTAssertTrue(store.signInChild(username: "alex", password: "demo"))
        let beforeRemoval = try XCTUnwrap(store.selected?.balance)
        try store.removeGoal(id, goalID: goal.id)
        XCTAssertEqual(store.selected?.balance, beforeRemoval + 500)
        XCTAssertTrue(store.selected?.activity.first?.text.contains("returned") == true)
    }

    func testChildrenAreScopedAndAmountsAreExact() throws {
        let store = WalletStore()
        XCTAssertTrue(store.signInParent(email: "parent@example.com", password: "demo"))
        try store.addChild(name: "Sam", username: "sam", password: "demo")
        let sam = try XCTUnwrap(store.children.last?.id)
        store.signOut()
        XCTAssertTrue(store.signInChild(username: "alex", password: "demo"))
        XCTAssertFalse(store.canView(sam))
        XCTAssertThrowsError(try store.saveGoal(sam, goalID: nil, name: "Other", target: 100))
        XCTAssertEqual(cents("1.23"), 123)
        XCTAssertNil(cents("1.234"))
        XCTAssertNil(cents("-1"))
    }
}
