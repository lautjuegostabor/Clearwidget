import Foundation
import EventKit

// The host requests read authorization. The extension reads EventKit directly,
// avoiding a shared cache, App Groups, a server or new signing entitlements.
actor HelloCalendarSource {
    static let shared = HelloCalendarSource()
    private let store = EKEventStore()
    func read(at now: Date) -> HelloEventReading {
        guard EKEventStore.authorizationStatus(for: .event) == .fullAccess else { return .permission }
        store.reset()
        let calendars = store.calendars(for: .event)
        guard !calendars.isEmpty else { return .unavailable }
        let calendar = Calendar.autoupdatingCurrent
        var from = now
        // Search up to one year, one month at a time; stop at the first match.
        for _ in 0..<12 {
            guard let until = calendar.date(byAdding: .month, value: 1, to: from) else { return .unavailable }
            let predicate = store.predicateForEvents(withStart: from, end: until, calendars: calendars)
            let items = store.events(matching: predicate).compactMap { event -> HelloCalendarEvent? in
                guard event.status != .canceled,
                      let start = event.startDate, start >= now, start < until else { return nil }
                let clean = (event.title ?? "").split(whereSeparator: { $0.isWhitespace }).joined(separator: " ")
                return HelloCalendarEvent(title: clean.isEmpty ? "Evento" : clean, start: start, allDay: event.isAllDay)
            }
            let next = HelloEventPolicy.next(items, at: now)
            if case .event = next { return next }
            from = until
        }
        return .empty
    }
}
