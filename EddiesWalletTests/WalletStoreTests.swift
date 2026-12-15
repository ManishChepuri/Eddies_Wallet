import UIKit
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
        try store.assignLoan(id, amount: 1000, rate: 500)
        XCTAssertThrowsError(try store.assignLoan(id, amount: 100, rate: 500))
        try store.repay(id, amount: 400)
        XCTAssertEqual(store.selected?.balance, 1100)
        XCTAssertEqual(store.selected?.loans.last?.remaining, 600)
        XCTAssertThrowsError(try store.repay(id, amount: 601))
        try store.repay(id, amount: 600)
        XCTAssertEqual(store.selected?.loans.last?.remaining, 0)
        try store.assignLoan(id, amount: 100, rate: 0)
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
        XCTAssertEqual(hundredths("1.23"), 123)
        XCTAssertNil(hundredths("1.234"))
        XCTAssertNil(hundredths("-1"))
    }

    func testTypedAmountsAreReadStrictlyInTheDeviceLocale() {
        let germany = Locale(identifier: "de_DE"), us = Locale(identifier: "en_US")
        XCTAssertEqual(hundredths("10,50", locale: germany), 1050)
        XCTAssertEqual(hundredths("10.50", locale: germany), 1050)
        XCTAssertEqual(hundredths("10.5", locale: us), 1050)
        XCTAssertEqual(hundredths(".5", locale: us), 50)
        XCTAssertEqual(hundredths("7", locale: us), 700)
        XCTAssertEqual(hundredths("1000000", locale: us), 100_000_000)
        XCTAssertEqual(hundredths("\u{0661}\u{0662}", locale: Locale(identifier: "ar_EG")), 1200)
        for rejected in ["", ".", "12abc", "abc", "10,50", "1,000", "1.2.3", "1.234", " 5", "5 ", "-1", "+1", "1e2", "1000000.01"] {
            XCTAssertNil(hundredths(rejected, locale: us), rejected)
        }
        XCTAssertNil(hundredths("1,2,3", locale: germany))
        XCTAssertEqual(amountText(1050, locale: germany), "10,50")
        XCTAssertEqual(amountText(700, locale: us), "7.00")
        XCTAssertEqual(hundredths(amountText(1050, locale: germany), locale: germany), 1050)
        XCTAssertEqual(percent(550), "5.50%")
    }

    func testLoanRateIsStoredAsTheParsedNumber() throws {
        let store = WalletStore()
        XCTAssertTrue(store.signInParent(email: "parent@example.com", password: "demo"))
        let id = try XCTUnwrap(store.selected?.id)
        XCTAssertThrowsError(try store.assignLoan(id, amount: 100, rate: -1))
        XCTAssertTrue(store.selected?.loans.isEmpty == true)
        try store.assignLoan(id, amount: 100, rate: try XCTUnwrap(hundredths("5,5", locale: Locale(identifier: "fr_FR"))))
        XCTAssertEqual(store.selected?.loans.last.map { percent($0.rate) }, "5.50%")
    }

    func testDesignSystemFontsAreBundledAndRegistered() {
        for name in ["Fredoka-Bold", "Fredoka-SemiBold", "Nunito-SemiBold", "Nunito-ExtraBold"] {
            XCTAssertNotNil(UIFont(name: name, size: 16), name)
        }
        XCTAssertNotNil(Bundle.main.url(forResource: "Fredoka-OFL", withExtension: "txt"))
        XCTAssertNotNil(Bundle.main.url(forResource: "Nunito-OFL", withExtension: "txt"))
    }
}
