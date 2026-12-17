import XCTest
import Foundation
@testable import AnixartPlatform

private func page(_ json:String) throws -> ReleasePage {
    try JSONDecoder().decode(ReleasePage.self,from:Data(json.utf8))
}
final class CatalogTests:XCTestCase {
    func testSearchContract() throws {
        let r=try CatalogRoutes.endpoint(.search("Наруто",.title),page:0,token:"fixture")
        XCTAssertEqual(r.path,"search/releases/0")
        XCTAssertEqual(r.apiVersion,"v2")
        let fields=try XCTUnwrap(JSONSerialization.jsonObject(with:XCTUnwrap(r.body)) as? [String:Any])
        XCTAssertEqual(fields["query"] as? String,"Наруто")
        XCTAssertEqual(fields["searchBy"] as? Int,0)
        XCTAssertThrowsError(try CatalogRoutes.endpoint(.search(" ",.title),page:0,token:"fixture"))
    }
    func testFilterAndFavoritesContract() throws {
        let r=try CatalogRoutes.endpoint(.tab(.ongoing),page:2,token:"fixture")
        let fields=try XCTUnwrap(JSONSerialization.jsonObject(with:XCTUnwrap(r.body)) as? [String:Int])
        XCTAssertEqual(fields["status_id"],2)
        let fav=try CatalogRoutes.endpoint(.favorites(.exclude,1),page:0,token:"fixture")
        XCTAssertEqual(fav.query.first(where:{$0.name=="filter_announce"})?.value,"2")
        XCTAssertThrowsError(try CatalogRoutes.endpoint(.favorites(.include,8),page:0,token:"fixture"))
    }
    func testResponseAndPaging() throws {
        let r=try page(#"{"code":0,"releases":[{"id":1,"title_ru":"Тест","poster":"http://example.com/x"}],"current_page":0,"total_page_count":2}"#)
        XCTAssertEqual(try r.items().first?.title,"Тест")
        XCTAssertNil(try r.items().first?.posterURL)
        XCTAssertTrue(try r.hasMore(requestedPage:0))
        XCTAssertThrowsError(try r.hasMore(requestedPage:1))
        XCTAssertThrowsError(try page(#"{"code":401}"#).items())
        XCTAssertThrowsError(try page(#"{"code":0}"#).items())
    }
    func testPagerDeduplicatesAndEnds() async throws {
        let pager=CatalogPager(query:.tab(.latest)) { _,index in
            if index==0 { return try page(#"{"code":0,"content":[{"id":1},{"id":1}],"current_page":0,"total_page_count":2}"#) }
            return try page(#"{"code":0,"content":[{"id":1},{"id":2}],"current_page":1,"total_page_count":2}"#)
        }
        let first=try await pager.nextPage()
        XCTAssertEqual(first.items.map(\.id),[1])
        XCTAssertFalse(first.loading)
        let second=try await pager.nextPage()
        XCTAssertEqual(second.items.map(\.id),[1,2])
        XCTAssertFalse(second.hasMore)
        await pager.reset(to:.search("x",.title))
        let reset=await pager.snapshot()
        XCTAssertTrue(reset.items.isEmpty)
    }
}
