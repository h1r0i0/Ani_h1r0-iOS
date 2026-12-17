import XCTest
@testable import AnixartPlatform

final class FormEncodingTests: XCTestCase {
    func testSpecialCharactersAndUnicode() {
        let data = FormEncoding.encode([("login","a+b &я"),("password","p=1%?#")])
        XCTAssertEqual(String(decoding: data, as: UTF8.self), "login=a%2Bb+%26%D1%8F&password=p%3D1%25%3F%23")
    }
    func testSignInUsesBodyNotQuery() throws {
        let e = try OriginalAuthentication.signIn(login: "sample", password: "test value")
        XCTAssertEqual(e.method.rawValue, "POST")
        XCTAssertEqual(e.path, "auth/signIn")
        XCTAssertTrue(e.query.isEmpty)
        XCTAssertEqual(e.contentType, "application/x-www-form-urlencoded")
        XCTAssertEqual(String(decoding: e.body!, as: UTF8.self), "login=sample&password=test+value")
    }
    func testValidationDoesNotTrimPassword() throws {
        XCTAssertThrowsError(try OriginalAuthentication.signIn(login: " ", password: "x"))
        XCTAssertThrowsError(try OriginalAuthentication.signIn(login: "x", password: ""))
        let e = try OriginalAuthentication.signIn(login: "x", password: " x ")
        XCTAssertEqual(String(decoding: e.body!, as: UTF8.self), "login=x&password=+x+")
    }
}
