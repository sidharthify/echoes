// SPDX-License-Identifier: GPL-3.0-or-later

import XCTest

// goes through the app against a real llama-server on this machine, the way someone would
// on the first day. the screenshots it leaves behind are the ones in the README.
@MainActor
final class EchoesUITests: XCTestCase {
    private let app = XCUIApplication()
    private let server = "127.0.0.1:8099"

    override func setUp() async throws {
        continueAfterFailure = false
        XCUIDevice.shared.appearance = .light
    }

    func testFirstDay() {
        app.launch()
        connect()
        chat()
        editAndRetry()
        look()
        survivesRestart()
    }

    private func connect() {
        let address = app.textFields["my-pc.example.ts.net"]
        XCTAssert(address.waitForExistence(timeout: 20))
        let keyboardTip = app.buttons["Continue"]
        if keyboardTip.waitForExistence(timeout: 5) {
            keyboardTip.tap()
        }
        shoot("connect")

        address.typeText("127.0.0.1:1\n")
        XCTAssert(text(containing: "Can't connect").waitForExistence(timeout: 20))
        shoot("connect-problem")

        address.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: 11))
        address.typeText(server)
        app.buttons["Connect"].tap()
        XCTAssert(app.staticTexts["No chats yet"].waitForExistence(timeout: 20))
        shoot("no-chats")
    }

    private func chat() {
        app.buttons["New chat"].firstMatch.tap()
        XCTAssert(
            app.staticTexts["Messages go straight to your own computer."].waitForExistence(
                timeout: 5))
        shoot("new-chat")

        ask("Why do ripples in water spread out in circles? Answer in two short sentences.")
        XCTAssert(app.buttons["Stop"].waitForExistence(timeout: 5))
        sleep(2)
        shoot("waiting")
        waitForReply()
        shoot("reply")

        ask("Write a short C function that reverses a string in place, then list two edge cases.")
        waitForReply()
        shoot("code")
    }

    private func editAndRetry() {
        app.staticTexts[
            "Write a short C function that reverses a string in place, then list two edge cases."
        ]
        .press(forDuration: 1)
        app.buttons["Edit"].tap()
        XCTAssert(
            app.staticTexts["Sending this replaces everything after it."].waitForExistence(
                timeout: 5))
        shoot("edit")
        app.buttons["Cancel"].tap()

        app.buttons["Try again"].firstMatch.tap()
        XCTAssert(app.buttons["Stop"].waitForExistence(timeout: 5))
        app.buttons["Stop"].tap()
        XCTAssert(app.buttons["Send"].waitForExistence(timeout: 10))
    }

    private func look() {
        let title = app.navigationBars.firstMatch.buttons.matching(
            NSPredicate(format: "label CONTAINS 'lfm'")
        ).firstMatch
        title.tap()
        XCTAssert(app.buttons["Think before answering"].waitForExistence(timeout: 5))
        shoot("models")
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.7)).tap()

        both("chat")
        app.navigationBars.buttons.firstMatch.tap()
        XCTAssert(app.navigationBars["Echoes"].waitForExistence(timeout: 5))
        both("chats")
        app.buttons["Settings"].tap()
        XCTAssert(app.staticTexts["Backup"].waitForExistence(timeout: 5))
        both("settings")
    }

    private func survivesRestart() {
        app.terminate()
        app.launch()
        XCTAssert(text(containing: "Why do ripples").waitForExistence(timeout: 20))
        XCUIDevice.shared.press(.home)
        sleep(2)
        shoot("home-screen", of: XCUIApplication(bundleIdentifier: "com.apple.springboard"))
    }

    private func ask(_ question: String) {
        let field =
            app.textViews.firstMatch.exists ? app.textViews.firstMatch : app.textFields.firstMatch
        field.tap()
        field.typeText(question)
        app.buttons["Send"].tap()
    }

    // a small model on a CI machine can take a while to think.
    private func waitForReply() {
        XCTAssert(app.buttons["Stop"].waitForNonExistence(timeout: 400))
        XCTAssert(app.buttons["Try again"].firstMatch.waitForExistence(timeout: 5))
    }

    private func text(containing part: String) -> XCUIElement {
        app.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", part)).firstMatch
    }

    private func both(_ name: String) {
        shoot("\(name)-light")
        XCUIDevice.shared.appearance = .dark
        sleep(1)
        shoot("\(name)-dark")
        XCUIDevice.shared.appearance = .light
    }

    private func shoot(_ name: String, of source: XCUIApplication? = nil) {
        let attachment = XCTAttachment(screenshot: (source ?? app).screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
