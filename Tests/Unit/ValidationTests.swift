import Testing
@testable import vuelo

struct ValidationTests {
    @Test(arguments: ["a@b.co", "first.last+tag@sub.domain.org", "  padded@example.com  "])
    func acceptsEmail(_ email: String) {
        #expect(Validation.emailError(email) == nil)
    }

    @Test(arguments: ["", " ", "plain", "@example.com", "a@", "a@b", "a@b.c", "a b@c.de", "a@@b.com", "a@b .com"])
    func rejectsEmail(_ email: String) {
        #expect(Validation.emailError(email) != nil)
    }

    @Test(arguments: ["", "   ", "\t"])
    func rejectsBlankName(_ name: String) {
        #expect(Validation.nameError(name) != nil)
    }

    @Test func passwordBoundary() {
        #expect(Validation.newPasswordError(String(repeating: "a", count: 7)) != nil)
        #expect(Validation.newPasswordError(String(repeating: "a", count: 8)) == nil)
    }
}
