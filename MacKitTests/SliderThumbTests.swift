import MacKitCore
import Testing

@Suite struct SliderThumbTests {
    private let input = NumberInput(0...10, step: 1)

    @Test func `a drag is one change, made when the thumb is let go`() {
        var thumb = SliderThumb()
        thumb.grab()
        for position in stride(from: 2.0, through: 7.4, by: 0.3) {
            #expect(thumb.move(to: position, from: 2, input) == nil)
            #expect(thumb.position == position, "The thumb stays under the pointer")
        }
        let end = thumb.letGo(from: 2, input)
        #expect(end.map(input.snapped) == 7)
        #expect(thumb.position == nil)
    }

    @Test func `a drag that ends where it began changes nothing`() {
        var thumb = SliderThumb()
        thumb.grab()
        _ = thumb.move(to: 6, from: 2, input)
        _ = thumb.move(to: 2.2, from: 2, input)
        #expect(thumb.letGo(from: 2, input) == nil)
    }

    @Test func `a value that changes during a drag doesn't pull the thumb away`() {
        var thumb = SliderThumb()
        thumb.grab()
        _ = thumb.move(to: 6, from: 2, input)
        thumb.settle()
        #expect(thumb.position == 6)
    }

    @Test func `each step of the arrow keys counts right away`() {
        var thumb = SliderThumb()
        #expect(thumb.move(to: 3, from: 2, input) == 3)
        thumb.settle()
        #expect(thumb.position == nil)
        #expect(thumb.move(to: 3.1, from: 3, input) == nil, "Not a whole step yet")
        #expect(thumb.move(to: 4, from: 3, input) == 4)
    }
}
