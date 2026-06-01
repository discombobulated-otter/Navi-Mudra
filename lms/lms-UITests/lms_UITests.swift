//
//  lms_UITests.swift
//  lms-UITests
//
//  Created by Kartik Kaushik on 01/06/26.
//

import XCTest

final class lms_UITests: XCTestCase {

    override func setUpWithError() throws {
        // In UI tests it is usually best to stop immediately when a failure occurs.
        continueAfterFailure = false
    }

    override func tearDownWithError() throws {
        // Put teardown code here.
    }

    @MainActor
    func testWelcomeScreenElements() throws {
        let app = XCUIApplication()
        app.launch()

        // Verify the welcome screen header exists
        let welcomeTitle = app.staticTexts["Welcome to Navi Mudra"]
        XCTAssertTrue(welcomeTitle.exists)

        // Verify Email Address input field exists (using placeholder text)
        let emailField = app.textFields["someone@example.com"]
        XCTAssertTrue(emailField.exists)

        // Verify Password input field exists (using placeholder text)
        let passwordField = app.secureTextFields["••••••••"]
        XCTAssertTrue(passwordField.exists)

        // Verify Sign In button exists
        let signInButton = app.buttons["Sign In"]
        XCTAssertTrue(signInButton.exists)
        
        // Verify Remember me toggle exists
        let rememberMe = app.staticTexts["Remember me"]
        XCTAssertTrue(rememberMe.exists)
    }

    @MainActor
    func testNavigationToSignUp() throws {
        let app = XCUIApplication()
        app.launch()

        // Locate and tap the "Sign Up" footer button
        let signUpButton = app.buttons["Sign Up"]
        XCTAssertTrue(signUpButton.exists)
        signUpButton.tap()

        // Verify that we navigated to the "Create Account" screen
        let createAccountTitle = app.staticTexts["Create Account"]
        let exists = createAccountTitle.waitForExistence(timeout: 2)
        XCTAssertTrue(exists)
    }
}
