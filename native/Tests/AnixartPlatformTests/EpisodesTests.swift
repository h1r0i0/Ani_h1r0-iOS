import XCTest
import Foundation
@testable import AnixartPlatform
final class EpisodesTests:XCTestCase {
    func episode(_ json:String) throws -> AnimeEpisode {
        try JSONDecoder().decode(AnimeEpisode.self,from:Data(json.utf8))
    }
    func testDirectMediaRejectsWebEmbedsAndInsecureURLs() throws {
        XCTAssertNotNil(try episode(#"{"position":1,"name":"1","url":"https://example.com/video.m3u8","iframe":false}"#).directMediaURL)
        XCTAssertNil(try episode(#"{"position":1,"name":"1","url":"https://example.com/video.mp4","iframe":true}"#).directMediaURL)
        XCTAssertNil(try episode(#"{"position":1,"name":"1","url":"http://example.com/video.mp4"}"#).directMediaURL)
        XCTAssertNil(try episode(#"{"position":1,"name":"1","url":"https://example.com/embed"}"#).directMediaURL)
    }
    func testOriginalTargetAndWatchRoutes() throws {
        XCTAssertEqual(try EpisodeRoutes.target(release:42,source:3,position:0).path,"episode/target/42/3/0")
        let r=try EpisodeRoutes.watched(release:42,source:3,position:2,watched:false,token:"fixture")
        XCTAssertEqual(r.path,"episode/unwatch/42/3/2")
        XCTAssertEqual(r.method.rawValue,"POST")
        XCTAssertThrowsError(try EpisodeRoutes.target(release:0,source:3,position:2))
    }
    func testServerRejectionAndEmptyList() throws {
        let d=JSONDecoder()
        XCTAssertThrowsError(try d.decode(EpisodesResponse.self,from:Data(#"{"code":401}"#.utf8)).values())
        XCTAssertEqual(try d.decode(EpisodesResponse.self,from:Data(#"{"code":0,"episodes":[]}"#.utf8)).values(),[])
    }
}
