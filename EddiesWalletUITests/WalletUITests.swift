import XCTest

final class WalletUITests: XCTestCase {
    func testParentAndChildDemo() throws {
        let app = XCUIApplication()
        app.launch()
        XCTAssertTrue(app.buttons["I'm a grown-up"].waitForExistence(timeout: 10))
        screenshot("Welcome", app)
        app.buttons["I'm a grown-up"].tap()
        app.textFields["username"].tap(); app.textFields["username"].typeText("parent@example.com")
        app.secureTextFields["password"].tap(); app.secureTextFields["password"].typeText("demo")
        app.buttons["sign-in"].tap()
        XCTAssertTrue(app.staticTexts["Your family"].waitForExistence(timeout: 5))
        screenshot("Family", app)
        app.buttons.matching(NSPredicate(format: "label CONTAINS 'Alex'")).firstMatch.tap()
        XCTAssertTrue(app.buttons["Add money"].waitForExistence(timeout: 5))
        screenshot("Parent wallet", app)
        app.buttons["Add money"].tap()
        app.textFields["amount"].tap(); app.textFields["amount"].typeText("10")
        app.buttons["confirm-amount"].tap()
        XCTAssertTrue(app.staticTexts["$10.00"].waitForExistence(timeout: 5))
    }
    func testChildLearning() throws {
        let app = XCUIApplication(); app.launch()
        app.buttons["I'm a kid"].tap()
        app.textFields["username"].tap(); app.textFields["username"].typeText("alex")
        app.secureTextFields["password"].tap(); app.secureTextFields["password"].typeText("demo")
        app.buttons["sign-in"].tap()
        XCTAssertTrue(app.staticTexts["Hi, Alex!"].waitForExistence(timeout: 5))
        screenshot("Child wallet", app)
        app.buttons.matching(NSPredicate(format: "label CONTAINS 'Explore a credit card'")).firstMatch.tap()
        XCTAssertTrue(app.staticTexts["Lesson only. There is no card, credit account or spending in this app."].waitForExistence(timeout: 5))
        screenshot("Credit lesson", app)
    }
    private func screenshot(_ name: String, _ app: XCUIApplication) {
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = name; attachment.lifetime = .keepAlways
        add(attachment)
    }
}
