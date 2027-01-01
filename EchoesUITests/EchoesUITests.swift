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

    // photographs every screen. the workflow repeats it in dark mode and with large text.
    func testTour() {
        app.launch()
        _ = addressField()
        shoot("01-first-launch")
        connect(to: "127.0.0.1:8098")
        shoot("02-greeting")
        app.textFields["Message"].tap()
        sleep(1)
        shoot("03-greeting-keyboard")
        app.textFields["Message"].typeText(
            "Write some code that reverses a string,\nthen explain\nhow it works.")
        shoot("04-typing")
        app.buttons["Send"].tap()
        XCTAssert(text("Thinking").waitForExistence(timeout: 10))
        shoot("05-thinking")
        waitForReply()
        shoot("06-code")
        text("Thought for").tap()
        sleep(1)
        shoot("07-thoughts")
        app.swipeUp()
        app.swipeUp()
        shoot("08-end-of-reply")
        app.buttons["More"].firstMatch.tap()
        sleep(1)
        shoot("09-more")
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.2)).tap()
        sleep(1)
        app.textFields["Message"].tap()
        sleep(1)
        shoot("10-keyboard-at-the-end")

        ask("Now some math.")
        waitForReply()
        shoot("11-math")
        let retries = app.buttons.matching(identifier: "Try again")
        retries.element(boundBy: retries.count - 1).tap()
        sleep(1)
        waitForReply()
        shoot("12-versions")

        text("Now some math.").press(forDuration: 1)
        sleep(1)
        shoot("13-message-menu")
        app.buttons["Edit"].tap()
        sleep(1)
        shoot("14-editing")
        app.buttons["Cancel"].tap()

        app.navigationBars.buttons["New chat"].tap()
        app.buttons["Attach"].tap()
        sleep(1)
        shoot("15-attach-menu")
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.2)).tap()
        sleep(1)

        openTitleMenu()
        shoot("16-models")
        // a tap on the keyboard wouldn't close the menu.
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.52)).tap()
        sleep(1)
        searchTheWeb()
        lookAtSidebar()

        app.launch()
        app.buttons["Attach"].tap()
        app.buttons["Files"].tap()
        pick("notes")
        XCTAssert(app.buttons["Remove notes.md"].waitForExistence(timeout: 10))
        ask("What's in this?")
        waitForReply()
        shoot("28-file")
    }

    private func searchTheWeb() {
        openSettings()
        shoot("17-settings")
        app.swipeUp()
        sleep(1)
        shoot("18-settings-end")
        app.swipeDown()
        app.buttons.matching(NSPredicate(format: "label CONTAINS 'Web search'")).firstMatch.tap()
        sleep(1)
        shoot("19-search-form")
        let address = app.textFields["my-pc.example.ts.net:8888"]
        address.tap()
        address.typeText(
            String(repeating: XCUIKeyboardKey.delete.rawValue, count: 20) + "127.0.0.1:8098\n")
        sleep(2)
        app.buttons["Close"].firstMatch.tap()
        sleep(1)
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.95, dy: 0.5)).tap()
        sleep(1)
        app.navigationBars.buttons["New chat"].tap()
        app.buttons["Search the web"].tap()
        sleep(1)
        shoot("20-look-something-up")
        app.textFields["Message"].typeText("How many lighthouses are there?")
        app.buttons["Send"].tap()
        sleep(1)
        waitForReply()
        shoot("21-searched")
    }

    private func lookAtSidebar() {
        app.swipeRight()
        sleep(1)
        shoot("22-chats")
        let chat = app.buttons.matching(NSPredicate(format: "label CONTAINS 'Write some code'"))
            .firstMatch
        chat.press(forDuration: 1)
        sleep(1)
        shoot("23-chat-menu")
        app.buttons["Pin"].tap()
        sleep(1)
        shoot("24-pinned")
        chat.press(forDuration: 1)
        app.buttons["Rename"].tap()
        sleep(1)
        shoot("25-rename")
        app.buttons["Cancel"].tap()
        chat.press(forDuration: 1)
        app.buttons["Delete"].tap()
        sleep(1)
        shoot("26-delete")
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.95)).tap()
        sleep(1)
        app.searchFields.firstMatch.tap()
        app.searchFields.firstMatch.typeText("math")
        sleep(1)
        shoot("27-search")
    }

    // a fast model that thinks for long used to send the layout into a loop.
    func testFastModel() {
        app.launch()
        connect(to: "127.0.0.1:8098")
        for round in 1...2 {
            ask("Go.")
            sleep(6)
            shoot("fast-\(round)-writing")
            waitForReply()
            shoot("fast-\(round)-done")
        }
        app.swipeDown()
        XCTAssert(app.buttons["Scroll to the end"].waitForExistence(timeout: 5))
    }

    // replies of every length, so the chat can't guess how long it is from the part on the screen.
    func testLongChat() {
        app.launch()
        connect(to: "127.0.0.1:8098")
        for round in 1...5 {
            for topic in ["math", "soup", "code"] {
                let question = "Round \(round) of \(topic)."
                ask(question)
                waitForReply()
                XCTAssertLessThan(
                    text(question).frame.minY, app.navigationBars.firstMatch.frame.maxY + 40)
            }
        }
        shoot("long-asked")
        scrollToEnd()
        shoot("long-end")

        for _ in 1...12 {
            app.swipeDown(velocity: .fast)
        }
        XCTAssert(text("Round 1 of math.").isHittable)
        scrollToEnd()
        shoot("long-end-from-start")

        app.terminate()
        app.launch()
        XCTAssert(app.textFields["Message"].waitForExistence(timeout: 20))
        sleep(2)
        checkEnd()
        shoot("long-reopened")
        app.textFields["Message"].tap()
        sleep(1)
        checkEnd()
        shoot("long-keyboard")
    }

    private func scrollToEnd() {
        app.buttons["Scroll to the end"].tap()
        sleep(2)
        checkEnd()
    }

    // the last thing in a chat is the row of buttons under the newest reply.
    private func checkEnd() {
        XCTAssertFalse(app.buttons["Scroll to the end"].exists)
        let buttons = app.buttons.matching(identifier: "More")
        let end = buttons.element(boundBy: buttons.count - 1).frame.maxY
        let field = app.textFields["Message"].frame.minY
        XCTAssertLessThan(end, field)
        XCTAssertGreaterThan(end, field - 60)
    }

    func testFirstDay() {
        // the small model can think for ten minutes on a CI machine.
        app.launchArguments = ["-thinking", "NO"]
        app.launch()
        showProblemWithAddress()
        connect(to: "127.0.0.1:8099")
        shoot("greeting")

        ask("What can I cook with red lentils and spinach? Answer in two short sentences.")
        waitForReply()
        shoot("reply")

        app.navigationBars.buttons["New chat"].tap()
        ask("Write a short C function that reverses a string in place, then list two edge cases.")
        sleep(2)
        shoot("waiting")
        waitForReply()
        shoot("code-end")
        app.swipeDown(velocity: .slow)
        shoot("code")
        cancelEdit(of: "Write a short C function")
        goBackAndForth()
        showModels()

        app.navigationBars.buttons["New chat"].tap()
        askAboutFile()
        deleteChat("What is the password")
        backUp()

        app.terminate()
        app.launch()
        app.swipeRight()
        XCTAssert(text("Write a short C function").waitForExistence(timeout: 20))
    }

    func testDarkMode() {
        app.launch()
        XCTAssert(app.buttons["Chats"].waitForExistence(timeout: 20))
        shoot("greeting-dark")
        app.swipeRight()
        XCTAssert(text("Write a short C function").waitForExistence(timeout: 5))
        shoot("chats-dark")
        text("Write a short C function").tap()
        XCTAssert(app.buttons["Try again"].waitForExistence(timeout: 10))
        app.swipeDown(velocity: .slow)
        shoot("code-dark")
        openSettings()
        shoot("settings-dark")
    }

    // the workflow deletes the app before this one.
    func testNewPhone() {
        app.launch()
        connect(to: "127.0.0.1:8099")
        openSettings()
        app.buttons["Choose a folder"].tap()
        pick("Chat backup")
        XCTAssert(text("Restored: 2.").waitForExistence(timeout: 20))
        shoot("restored")
        app.buttons["Close"].tap()
        XCTAssert(text("Write a short C function").waitForExistence(timeout: 5))
        XCTAssert(text("What can I cook").exists)
    }

    private func showProblemWithAddress() {
        let address = addressField()
        shoot("first-launch")
        address.typeText("127.0.0.1:1\n")
        XCTAssert(text("Can't connect").waitForExistence(timeout: 20))
        shoot("connect-problem")
        address.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: 11))
    }

    private func connect(to server: String) {
        addressField().typeText(server)
        app.buttons["Connect"].tap()
        XCTAssert(app.buttons["Chats"].waitForExistence(timeout: 20))
        sleep(1)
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

    private func ask(_ question: String) {
        let field = app.textFields["Message"]
        XCTAssert(field.waitForExistence(timeout: 5))
        field.tap()
        field.typeText(question)
        app.buttons["Send"].tap()
        XCTAssert(app.buttons["Stop"].waitForExistence(timeout: 5))
        // it used to stay as tall as the message that was just sent.
        XCTAssertLessThan(app.textFields["Message"].frame.height, 60)
    }

    // a small model on a CI machine can take a while to think.
    private func waitForReply() {
        XCTAssert(app.buttons["Stop"].waitForNonExistence(timeout: 400))
        XCTAssert(app.buttons["Try again"].firstMatch.waitForExistence(timeout: 5))
    }

    private func cancelEdit(of question: String) {
        app.swipeDown()
        text(question).press(forDuration: 1)
        app.buttons["Edit"].tap()
        XCTAssert(text("Editing your message").waitForExistence(timeout: 5))
        shoot("edit")
        app.buttons["Cancel"].tap()
    }

    private func goBackAndForth() {
        app.swipeUp(velocity: .fast)
        app.buttons["Try again"].firstMatch.tap()
        XCTAssert(app.buttons["Stop"].waitForExistence(timeout: 5))
        sleep(4)
        app.buttons["Stop"].tap()
        XCTAssert(text("2 of 2").waitForExistence(timeout: 10))
        app.buttons["Previous version"].tap()
        app.swipeUp(velocity: .fast)
        XCTAssert(text("1 of 2").waitForExistence(timeout: 5))
        shoot("versions")
    }

    // the title is a button named after the model.
    private func openTitleMenu() {
        app.navigationBars.buttons.matching(NSPredicate(format: "label CONTAINS 'b'"))
            .matching(NSPredicate(format: "label MATCHES '.*[0-9]b.*'")).firstMatch.tap()
        XCTAssert(app.buttons["Think before answering"].waitForExistence(timeout: 5))
    }

    private func showModels() {
        openTitleMenu()
        shoot("models")
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.7)).tap()
    }

    // the workflow puts the file and the backup folder on the simulator.
    private func askAboutFile() {
        app.buttons["Attach"].tap()
        app.buttons["Files"].tap()
        pick("notes")
        XCTAssert(app.buttons["Remove notes.md"].waitForExistence(timeout: 10))
        shoot("attached")
        ask("What is the password in this file? Answer with one word.")
        waitForReply()
        XCTAssert(text("ighthouse").exists)
        shoot("file")
    }

    private func deleteChat(_ name: String) {
        app.buttons["Chats"].tap()
        sleep(1)
        shoot("chats")
        let row = app.buttons.matching(NSPredicate(format: "label CONTAINS %@", name))
            .firstMatch
        row.press(forDuration: 1)
        app.buttons["Delete"].tap()
        app.buttons["Delete chat"].tap()
        XCTAssert(row.waitForNonExistence(timeout: 5))
        XCTAssert(app.textFields["Message"].waitForExistence(timeout: 5))
    }

    private func openSettings() {
        app.buttons["Chats"].tap()
        app.buttons["Settings"].tap()
        XCTAssert(app.staticTexts["Backup"].waitForExistence(timeout: 5))
    }

    private func backUp() {
        openSettings()
        shoot("settings")
        app.buttons["Choose a folder"].tap()
        pick("Chat backup")
        XCTAssert(text("Your chats are backed up.").waitForExistence(timeout: 20))
        shoot("backed-up")
    }

    private func pick(_ name: String) {
        if !text(name).waitForExistence(timeout: 20) {
            shoot("picker-\(name)")
            app.buttons["Browse"].firstMatch.tap()
            app.cells.containing(NSPredicate(format: "label CONTAINS 'On My iPhone'")).firstMatch
                .tap()
        }
        app.cells.matching(NSPredicate(format: "label BEGINSWITH %@", name)).firstMatch.tap()
        // a tap on a single file can open it right away.
        let open = app.buttons["Open"]
        if open.waitForExistence(timeout: 5) {
            open.tap()
        }
    }

    private func text(_ part: String) -> XCUIElement {
        app.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", part)).firstMatch
    }

    private func shoot(_ name: String) {
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
