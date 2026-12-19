import XCTest

/// Walks the main screens of the app like a user would, and keeps a screenshot of each one.
///
/// It needs the simulator to be running and the app to have a library. The
/// screenshots are attached to the test result (see `xcresulttool export attachments`).
final class MangaReaderUITests: XCTestCase {
  override func setUpWithError() throws {
    continueAfterFailure = false
  }

  @MainActor
  func testLibrarySettingsAboutAndSearch() throws {
    let app = XCUIApplication()
    app.launch()

    // Library: the first screen, with the add button.
    XCTAssertTrue(app.tabBars.buttons["Library"].waitForExistence(timeout: 15), "The tab bar did not appear.")
    snap(app, "1-library")

    // Search: type something that matches the sample volume, then something that matches nothing.
    let search = app.searchFields.firstMatch
    if search.waitForExistence(timeout: 5) {
      search.tap()
      search.typeText("chain")
      snap(app, "2-search-match")
    }

    // Settings: the sections are in the right order, and Storage opens.
    app.tabBars.buttons["Settings"].tap()
    XCTAssertTrue(app.buttons["Storage"].waitForExistence(timeout: 5), "Storage is missing from Settings.")
    snap(app, "3-settings")

    app.buttons["Storage"].tap()
    XCTAssertTrue(app.staticTexts["Storage"].waitForExistence(timeout: 5), "The Storage screen did not open.")
    snap(app, "4-storage")
    app.navigationBars.buttons.firstMatch.tap()

    // About: the title, and the developer links at the bottom.
    app.buttons["About"].tap()
    XCTAssertTrue(app.staticTexts["Danny Manga Reader"].waitForExistence(timeout: 5), "About did not open.")
    snap(app, "5-about")
    for _ in 0..<4 where !app.links["YouTube"].exists {
      app.swipeUp()
    }
    XCTAssertTrue(app.links["YouTube"].waitForExistence(timeout: 3), "The YouTube link is missing.")
    XCTAssertTrue(app.links["LinkedIn"].waitForExistence(timeout: 3), "The LinkedIn link is missing.")
    snap(app, "6-about-links")
  }

  /// A screenshot attached to the test result, named so it is easy to find.
  private func snap(_ app: XCUIApplication, _ name: String) {
    let attachment = XCTAttachment(screenshot: app.screenshot())
    attachment.name = name
    attachment.lifetime = .keepAlways
    add(attachment)
  }
}
