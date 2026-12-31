// SPDX-License-Identifier: GPL-3.0-or-later

import XCTest

// goes through the app against a real llama-server on this machine, the way someone would.
// the tests build on each other, so the workflow runs them one at a time in this order.
@MainActor
final class EchoesUITests: XCTestCase {
    private let app = XCUIApplication()

    override func setUp() async throws {
        continueAfterFailure = false
    }

    func testFirstDay() {
        app.launch()
        showProblemWithAddress()
        connect()
        shoot("no-chats")

        startChat("What can I cook with red lentils and spinach? Answer in two short sentences.")
        waitForReply()
        shoot("reply")
        goBack()

        startChat(
            "Write a short C function that reverses a string in place, then list two edge cases.")
        sleep(2)
        shoot("waiting")
        waitForReply()
        shoot("code-end")
        app.swipeDown(velocity: .slow)
        shoot("code")
        cancelEdit(of: "Write a short C function")
        showModels()
        goBack()

        startChat("Count to one hundred.")
        stopAndDelete("Count to one hundred.")
        backUp()

        app.terminate()
        app.launch()
        XCTAssert(text("Write a short C function").waitForExistence(timeout: 20))
        shoot("chats")
    }

    func testDarkMode() {
        app.launch()
        XCTAssert(text("Write a short C function").waitForExistence(timeout: 20))
        shoot("chats-dark")
        text("Write a short C function").tap()
        XCTAssert(app.buttons["Try again"].waitForExistence(timeout: 10))
        app.swipeDown(velocity: .slow)
        shoot("code-dark")
        goBack()
        app.buttons["Settings"].tap()
        XCTAssert(app.staticTexts["Backup"].waitForExistence(timeout: 5))
        shoot("settings-dark")
    }

    // the workflow deletes the app before this one.
    func testNewPhone() {
        app.launch()
        connect()
        app.buttons["Settings"].tap()
        pickBackupFolder()
        XCTAssert(text("Restored: 2.").waitForExistence(timeout: 20))
        shoot("restored")
        app.buttons["Close"].tap()
        XCTAssert(text("Write a short C function").waitForExistence(timeout: 5))
        XCTAssert(text("What can I cook").exists)
    }

    private func showProblemWithAddress() {
        let address = addressField()
        address.typeText("127.0.0.1:1\n")
        XCTAssert(text("Can't connect").waitForExistence(timeout: 20))
        shoot("connect-problem")
        address.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: 11))
    }

    private func connect() {
        addressField().typeText("127.0.0.1:8099")
        shoot("connect")
        app.buttons["Connect"].tap()
        XCTAssert(app.staticTexts["No chats yet"].waitForExistence(timeout: 20))
    }

    private func addressField() -> XCUIElement {
        let address = app.textFields["my-pc.example.ts.net"]
        XCTAssert(address.waitForExistence(timeout: 20))
        // the keyboard introduces itself on a new simulator.
        let tip = app.buttons["Continue"]
        if tip.waitForExistence(timeout: 3) {
            tip.tap()
        }
        return address
    }

    private func startChat(_ question: String) {
        app.buttons["New chat"].firstMatch.tap()
        let field = app.textFields["Message"]
        XCTAssert(field.waitForExistence(timeout: 5))
        field.tap()
        field.typeText(question)
        app.buttons["Send"].tap()
        XCTAssert(app.buttons["Stop"].waitForExistence(timeout: 5))
    }

    // a small model on a CI machine can take a while to think.
    private func waitForReply() {
        XCTAssert(app.buttons["Stop"].waitForNonExistence(timeout: 400))
        XCTAssert(app.buttons["Try again"].waitForExistence(timeout: 5))
    }

    private func cancelEdit(of question: String) {
        app.swipeDown()
        text(question).press(forDuration: 1)
        app.buttons["Edit"].tap()
        XCTAssert(text("Sending this replaces everything").waitForExistence(timeout: 5))
        shoot("edit")
        app.buttons["Cancel"].tap()
    }

    private func showModels() {
        app.navigationBars.buttons.matching(NSPredicate(format: "label CONTAINS 'lfm'")).firstMatch
            .tap()
        XCTAssert(app.buttons["Think before answering"].waitForExistence(timeout: 5))
        shoot("models")
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.7)).tap()
    }

    private func stopAndDelete(_ question: String) {
        app.buttons["Stop"].tap()
        XCTAssert(app.buttons["Send"].waitForExistence(timeout: 10))
        goBack()
        text(question).swipeLeft()
        shoot("swipe")
        app.buttons["Delete"].tap()
        app.buttons["Delete chat"].tap()
        XCTAssert(text(question).waitForNonExistence(timeout: 5))
    }

    private func backUp() {
        app.buttons["Settings"].tap()
        XCTAssert(app.staticTexts["Backup"].waitForExistence(timeout: 5))
        shoot("settings")
        pickBackupFolder()
        XCTAssert(text("Your chats are backed up.").waitForExistence(timeout: 20))
        shoot("backed-up")
    }

    // the workflow puts this folder on the simulator.
    private func pickBackupFolder() {
        app.buttons["Choose a folder"].tap()
        sleep(3)
        shoot("picker")
        if !text("Chat backup").exists {
            app.buttons["Browse"].firstMatch.tap()
            app.cells.containing(NSPredicate(format: "label CONTAINS 'On My iPhone'")).firstMatch
                .tap()
        }
        text("Chat backup").tap()
        app.buttons["Open"].tap()
    }

    private func goBack() {
        app.navigationBars.buttons.firstMatch.tap()
        XCTAssert(app.navigationBars["Echoes"].waitForExistence(timeout: 5))
    }

    private func text(_ start: String) -> XCUIElement {
        app.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", start)).firstMatch
    }

    private func shoot(_ name: String) {
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
