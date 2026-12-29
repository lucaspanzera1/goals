import Testing
@testable import Engine

@Suite("Engine smoke")
struct EngineSmokeTests {
    @Test func moduleLoads() {
        #expect(Engine.name == "Engine")
    }
}
