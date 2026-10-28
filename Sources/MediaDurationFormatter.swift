import Foundation

final class MediaDurationFormatter: Formatter, @unchecked Sendable {
    static let `default` = MediaDurationFormatter()

    let calendar: Calendar
    let forceLegacyFormatters: Bool

    private let minutesSecondsFormatter: DateComponentsFormatter = {
        let f = DateComponentsFormatter()
        f.allowedUnits = [.minute, .second]
        f.zeroFormattingBehavior = .pad
        return f
    }()

    private let hoursMinutesSecondsFormatter: DateComponentsFormatter = {
        let f = DateComponentsFormatter()
        f.allowedUnits = [.hour, .minute, .second]
        return f
    }()

    init(calendar: Calendar = .autoupdatingCurrent, forceLegacyFormatters: Bool = false) {
        self.calendar = calendar
        minutesSecondsFormatter.calendar = calendar
        hoursMinutesSecondsFormatter.calendar = calendar
        self.forceLegacyFormatters = forceLegacyFormatters
        super.init()
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func string(for obj: Any?) -> String? {
        guard let seconds = obj as? TimeInterval else { return nil }
        return string(from: seconds)
    }

    func string(from seconds: TimeInterval) -> String? {
        guard seconds.isFinite
                && seconds <= TimeInterval(Int.max)
                && seconds >= TimeInterval(Int.min) else {
            return nil
        }
        let moreThanOneHour = seconds >= 3600
        if #available(iOS 16.0, *), !forceLegacyFormatters {
            let d = Duration.seconds(seconds)
            let pattern: Duration.TimeFormatStyle.Pattern = moreThanOneHour
                ? .hourMinuteSecond
                : .minuteSecond
            let locale = calendar.locale ?? .autoupdatingCurrent
            return d.formatted(.time(pattern: pattern).locale(locale))
        } else {
            if moreThanOneHour {
                return hoursMinutesSecondsFormatter.string(from: seconds)
            }
            let (minutes, seconds) = Int(seconds).quotientAndRemainder(dividingBy: 60)
            return String(format: "%d:%02d", minutes, seconds)
        }
    }

    override var description: String {
        debugDescription
    }

    override var debugDescription: String {
        "MediaDurationFormatter(calendar: \(calendar), forceLegacyFormatters: \(forceLegacyFormatters))"
    }
}
