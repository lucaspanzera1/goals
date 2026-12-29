import Testing
import Engine
@testable import Goals

@Suite("App smoke")
struct AppSmokeTests {
    @Test func engineIsLinked() {
        #expect(Engine.name == "Engine")
    }
}
