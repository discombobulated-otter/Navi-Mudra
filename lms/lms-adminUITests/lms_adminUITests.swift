//
//  lms_adminUITests.swift
//  lms-adminUITests
//
//  Created by Kartik Kaushik on 01/06/26.
//

import XCTest

final class lms_adminUITests: XCTestCase {

    override func setUpWithError() throws {
        // In UI tests it is usually best to stop immediately when a failure occurs.
        continueAfterFailure = false
    }

    override func tearDownWithError() throws {
        // Put teardown code here.
    }

    @MainActor
    func testAdminPortalWelcomeScreenElements() throws {
        let app = XCUIApplication()
        app.launch()

        // Verify the LMS Admin Portal welcome title exists
        let welcomeTitle = app.staticTexts["LMS Admin Portal"]
        XCTAssertTrue(welcomeTitle.exists)

        // Verify Email Address input field exists (using placeholder text)
        let emailField = app.textFields["you@bank.com"]
        XCTAssertTrue(emailField.exists)

        // Verify Password input field exists (using placeholder text)
        let passwordField = app.secureTextFields["••••••••"]
        XCTAssertTrue(passwordField.exists)

        // Verify Sign In button is present
        let signInButton = app.buttons["Sign In"]
        XCTAssertTrue(signInButton.exists)
        
        // Verify Remember device toggle exists
        let rememberDevice = app.staticTexts["Remember device"]
        XCTAssertTrue(rememberDevice.exists)
    }

    @MainActor
    func testForgotPasswordNavigation() throws {
        let app = XCUIApplication()
        app.launch()

        // Locate and tap the "Forgot Password?" button
        let forgotPasswordButton = app.buttons["Forgot Password?"]
        XCTAssertTrue(forgotPasswordButton.exists)
        forgotPasswordButton.tap()

        // Verify that we navigated to the "Forgot Password?" screen
        let resetTitle = app.staticTexts["Forgot Password?"]
        XCTAssertTrue(resetTitle.waitForExistence(timeout: 2))

        // Verify that the "Send Code" button exists on the forgot password screen
        let sendCodeButton = app.buttons["Send Code"]
        XCTAssertTrue(sendCodeButton.exists)
    }
}
