import ActivityKit
import Foundation

/// No account, pharmacy, medicine or inquiry data is included in the activity.
@available(iOS 16.2, *)
struct StaffLiveActivityAttributes: ActivityAttributes {
  struct ContentState: Codable, Hashable {
    var lastConfirmedAt: Date?
    var isWatching: Bool
    var pendingCount: Int?
  }
}

/// One inquiry: medicineSummary is optional and requires explicit user choice.
@available(iOS 16.2, *)
struct PatientInquiryActivityAttributes: ActivityAttributes {
  struct ContentState: Codable, Hashable {
    var phase: String
    var checkedAt: Date
    var appearance: String?
    var medicineSummary: String?
  }
}
