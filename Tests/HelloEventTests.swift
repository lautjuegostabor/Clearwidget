import Foundation
@main struct HelloEventTests {
    static func main() {
        let now = Date(timeIntervalSince1970: 1_800_000_000)
        let past = HelloCalendarEvent(title:"Pasado",start:now.addingTimeInterval(-1),allDay:false)
        let first = HelloCalendarEvent(title:"Reunión",start:now.addingTimeInterval(60),allDay:false)
        let second = HelloCalendarEvent(title:"Otro",start:now.addingTimeInterval(120),allDay:false)
        assert(HelloEventPolicy.next([past],at:now) == .empty)
        assert(HelloEventPolicy.next([second,past,first],at:now) == .event(first))
        assert(HelloEventPolicy.next([first,second],at:first.start.addingTimeInterval(1)) == .event(second))
        assert(HelloEventReading.empty.asset == "SmallInfoEventPlus")
        assert(HelloEventReading.event(first).asset == "SmallInfoEventOne")
        assert(HelloEventReading.permission.asset == nil)
        assert(HelloEventReading.unavailable.asset == nil)
        assert(HelloEventReading.event(first).text(at:now).hasSuffix("\nReunión"))
        assert(HelloEventPolicy.refresh(at:now,event:.event(first),weather:now.addingTimeInterval(1800)) == first.start.addingTimeInterval(1))
        assert(HelloEventPolicy.refresh(at:now,event:.empty,weather:now.addingTimeInterval(120)) == now.addingTimeInterval(120))
        assert(HelloEventPolicy.kinds.count == 5)
        print("11 Hello calendar selection, icon and scheduling assertions passed")
    }
}
