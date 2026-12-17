import XCTest
@testable import AnixartPlatform

final class OriginalRoutesTests: XCTestCase {
    func testReleaseRoute() throws {
        let r = try OriginalRoutes.release(42, extended: true, token: "test-token")
        XCTAssertEqual(r.path, "release/42")
        XCTAssertEqual(r.query.map(\.name), ["token", "extended_mode"])
        XCTAssertEqual(r.query.last?.value, "true")
    }
    func testEpisodeRoutes() throws {
        XCTAssertEqual(try OriginalRoutes.episodeTypes(releaseID: 42, token: "test").path, "episode/42")
        XCTAssertEqual(try OriginalRoutes.episodeSources(releaseID: 42, typeID: 3).path, "episode/42/3")
        let r = try OriginalRoutes.episodes(releaseID: 42, typeID: 3, sourceID: 5, sort: 1, token: "test")
        XCTAssertEqual(r.path, "episode/42/3/5")
        XCTAssertEqual(r.query.last?.name, "sort")
    }
    func testMissingTokenAndInvalidID() {
        XCTAssertThrowsError(try OriginalRoutes.profile(token: ""))
        XCTAssertThrowsError(try OriginalRoutes.episodeSources(releaseID: 0, typeID: 1))
        XCTAssertThrowsError(try OriginalRoutes.favorites(page: -1, filterAnnounce: false, sort: 1, token: "test"))
    }
    func testFavoritesRoute() throws {
        let r = try OriginalRoutes.favorites(page: 0, filterAnnounce: false, sort: 2, token: "test")
        XCTAssertEqual(r.path, "favorite/all/0")
        XCTAssertEqual(r.query.map(\.name), ["token","filter_announce","sort"])
    }
}
