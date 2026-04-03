import Foundation

/// Maps university class period numbers to actual clock times.
/// Used when parsing XLS/XLSX course schedule files.
struct XLSTimeSlot: Sendable, Equatable {
    /// Display label for the period range, e.g. "01~02".
    let periodRange: String
    /// Start hour (24-hour clock).
    let startHour: Int
    /// Start minute.
    let startMinute: Int
    /// End hour (24-hour clock).
    let endHour: Int
    /// End minute.
    let endMinute: Int

    /// All known time slots for the university schedule.
    /// Row 3 in the XLS = index 0 = "01~02", Row 4 = index 1 = "03~04", etc.
    static let allSlots: [XLSTimeSlot] = [
        XLSTimeSlot(periodRange: "01~02", startHour: 8, startMinute: 0, endHour: 9, endMinute: 40),
        XLSTimeSlot(periodRange: "03~04", startHour: 10, startMinute: 0, endHour: 11, endMinute: 40),
        XLSTimeSlot(periodRange: "05~06", startHour: 13, startMinute: 0, endHour: 14, endMinute: 40),
        XLSTimeSlot(periodRange: "07~08", startHour: 15, startMinute: 0, endHour: 16, endMinute: 40),
        XLSTimeSlot(periodRange: "09~10", startHour: 18, startMinute: 0, endHour: 19, endMinute: 40),
        XLSTimeSlot(periodRange: "11~12", startHour: 19, startMinute: 50, endHour: 21, endMinute: 30),
    ]

    /// Look up a time slot by its row index in the XLS grid.
    /// Row 3 (first data row) maps to index 0 ("01~02"), row 4 to index 1, etc.
    /// - Parameter row: The 0-based row index (starting from the first course data row).
    /// - Returns: The matching `XLSTimeSlot`, or `nil` if out of range.
    static func slot(forRowIndex index: Int) -> XLSTimeSlot? {
        guard index >= 0, index < allSlots.count else { return nil }
        return allSlots[index]
    }
}
