import ActivityKit
import SwiftUI
import WidgetKit
import UIKit

@available(iOSApplicationExtension 16.2, *)
@main
struct StaffActivityBundle: WidgetBundle {
  var body: some Widget {
    StaffActivityWidget()
    PatientInquiryActivityWidget()
  }
}

@available(iOSApplicationExtension 16.2, *)
struct StaffActivityWidget: Widget {
  private let ink = Color(red: 0.035, green: 0.11, blue: 0.16)
  private let mint = Color(red: 0.37, green: 0.91, blue: 0.77)

  var body: some WidgetConfiguration {
    ActivityConfiguration(for: StaffLiveActivityAttributes.self) { context in
      VStack(alignment: .leading, spacing: 14) {
        HStack(spacing: 7) {
          Image(systemName: "capsule")
            .font(.system(size: 14, weight: .semibold))
            .foregroundStyle(mint).accessibilityHidden(true)
          Text("약리").font(.system(size: 13, weight: .bold))
            .foregroundStyle(.white.opacity(0.9))
          Text("·  약국 업무").font(.system(size: 13, weight: .medium))
            .foregroundStyle(.white.opacity(0.65))
          Spacer(minLength: 4)
          stateBadge(context)
        }
        HStack(alignment: .bottom, spacing: 12) {
          VStack(alignment: .leading, spacing: 6) {
            if fresh(context), let count = context.state.pendingCount {
              Text(count == 0 ? "새 문의가 없어요" : "새 문의 \(count)건")
                .font(.system(size: 19, weight: .bold)).foregroundStyle(.white)
            } else {
              Text("문의 현황을 확인해 주세요")
                .font(.system(size: 18, weight: .bold)).foregroundStyle(.white)
            }
            checkedTime(context)
          }
          Spacer(minLength: 0)
          Image(systemName: "arrow.up.right")
            .font(.system(size: 13, weight: .semibold))
            .foregroundStyle(mint.opacity(0.85)).accessibilityHidden(true)
        }
      }
      .padding(.horizontal, 18).padding(.vertical, 16)
      .activityBackgroundTint(ink)
      .activitySystemActionForegroundColor(.white)
    } dynamicIsland: { context in
      DynamicIsland {
        DynamicIslandExpandedRegion(.leading) {
          Text("YAKRI")
            .font(.system(size: 11, weight: .bold, design: .rounded))
            .tracking(1.0)
            .foregroundStyle(mint)
            .lineLimit(1)
            .padding(.leading, 16)
        }
        DynamicIslandExpandedRegion(.trailing) {
          HStack(spacing: 4) {
            Circle()
              .fill(fresh(context) ? mint : Color.white.opacity(0.45))
              .frame(width: 5, height: 5)
            Text(fresh(context) ? "최근 확인" : "확인 필요")
              .lineLimit(1)
          }
          .font(.system(size: 10, weight: .medium))
          .foregroundStyle(Color.white.opacity(0.7))
          .padding(.trailing, 16)
        }
        DynamicIslandExpandedRegion(.bottom) {
          HStack(alignment: .center, spacing: 12) {
            Image(systemName: fresh(context) ? "checkmark.bubble.fill" : "bubble.left.and.bubble.right.fill")
              .font(.system(size: 16, weight: .medium))
              .foregroundStyle(mint)
              .frame(width: 34, height: 34)
              .background(mint.opacity(0.13), in: RoundedRectangle(cornerRadius: 11, style: .continuous))
              .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 4) {
              if fresh(context), let count = context.state.pendingCount {
                Text(count == 0 ? "새 문의가 없어요" : "새 문의 \(count)건")
                  .font(.system(size: 15, weight: .semibold))
                  .lineLimit(1)
              } else {
                Text("약국 문의 현황 확인하기")
                  .font(.system(size: 15, weight: .semibold))
                  .lineLimit(1)
                  .minimumScaleFactor(0.85)
              }
              checkedTime(context)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
          }
          .padding(.top, 6)
          .padding(.horizontal, 2)
        }
      } compactLeading: {
        Image(systemName: "cross.case.fill").foregroundStyle(mint)
      } compactTrailing: {
        if fresh(context), let count = context.state.pendingCount {
          Text("\(count)").accessibilityLabel("최근 목록 새 문의 \(count)건")
        } else {
          Image(systemName: "clock").accessibilityLabel("최신 상태 확인 필요")
        }
      } minimal: {
        Image(systemName: "cross.case.fill").foregroundStyle(mint)
      }
      .keylineTint(mint)
    }
  }

  private func fresh(_ context: ActivityViewContext<StaffLiveActivityAttributes>) -> Bool {
    !context.isStale && context.state.isWatching && context.state.lastConfirmedAt != nil
  }

  private func stateBadge(_ context: ActivityViewContext<StaffLiveActivityAttributes>) -> some View {
    HStack(spacing: 5) {
      Circle().fill(fresh(context) ? mint : Color.white.opacity(0.45)).frame(width: 5, height: 5)
      Text(fresh(context) ? "최근 확인" : "업데이트 필요")
    }
    .font(.system(size: 11, weight: .semibold))
    .foregroundStyle(fresh(context) ? mint : Color.white.opacity(0.72))
    .padding(.horizontal, 9).padding(.vertical, 5)
    .background(Color.white.opacity(0.07), in: Capsule())
  }

  @ViewBuilder
  private func checkedTime(_ context: ActivityViewContext<StaffLiveActivityAttributes>) -> some View {
    if let date = context.state.lastConfirmedAt {
      HStack(spacing: 4) {
        Text("마지막 확인")
        Text(date, style: .time)
        if fresh(context) { Text("· 최근 목록 기준") }
      }
      .font(.system(size: 11)).foregroundStyle(Color.white.opacity(0.7))
    } else {
      Text("아직 확인된 기록이 없어요")
        .font(.system(size: 11)).foregroundStyle(Color.white.opacity(0.7))
    }
  }
}


@available(iOSApplicationExtension 16.2, *)
struct PatientInquiryActivityWidget: Widget {
  private let mint = Color(red: 0.11, green: 0.82, blue: 0.72)
  // Lock Screen appearance follows the latest appearance observed by the app.
  private func background(_ light: Bool) -> Color {
    light ? Color.white : Color(red: 16 / 255, green: 43 / 255, blue: 59 / 255)
  }
  private func lockText(_ light: Bool) -> Color {
    light ? Color(red: 16 / 255, green: 36 / 255, blue: 58 / 255) : Color(red: 248 / 255, green: 250 / 255, blue: 252 / 255)
  }
  private func lockSecondary(_ light: Bool) -> Color {
    light ? Color(red: 100 / 255, green: 116 / 255, blue: 139 / 255) : Color(red: 168 / 255, green: 186 / 255, blue: 199 / 255)
  }
  private func lockAccent(_ light: Bool) -> Color {
    light ? Color(red: 0, green: 129 / 255, blue: 122 / 255) : Color(red: 45 / 255, green: 224 / 255, blue: 204 / 255)
  }

  private func title(_ state: PatientInquiryActivityAttributes.ContentState, stale: Bool) -> String {
    if stale { return "업데이트 필요" }
    switch state.phase {
    case "waiting": return "약국 확인 대기"
    case "received": return "약국 확인 중"
    case "answered": return "답변 도착"
    case "answered_demo": return "시연 응답 도착"
    case "cancelled": return "문의가 취소되었어요"
    case "expired": return "응답 기간이 만료되었어요"
    default: return "문의 상태 확인 필요"
    }
  }
  private func compactLabel(_ phase: String, stale: Bool) -> String {
    if stale { return "확인" }
    switch phase {
    case "waiting": return "대기"
    case "received": return "확인 중"
    case "answered": return "답변 도착"
    case "answered_demo": return "시연 응답"
    case "cancelled": return "취소"
    case "expired": return "만료"
    default: return "확인"
    }
  }
  private func explanation(_ phase: String, stale: Bool) -> String? {
    if stale { return "앱에서 최신 상태를 확인해 주세요." }
    switch phase {
    case "cancelled": return "필요할 때 다시 문의할 수 있어요."
    case "expired": return "응답 기간이 지나 다시 문의가 필요해요."
    case "unavailable": return "앱에서 문의 내용을 확인해 주세요."
    case "answered_demo": return "시연용 자동응답이에요."
    default: return nil
    }
  }
  private func isException(_ phase: String, stale: Bool) -> Bool {
    stale || ["cancelled", "expired", "unavailable"].contains(phase)
  }
  private func exceptionIcon(_ phase: String, stale: Bool) -> String {
    if stale { return "arrow.triangle.2.circlepath" }
    switch phase {
    case "cancelled": return "xmark.circle.fill"
    case "expired": return "clock.badge.exclamationmark"
    default: return "questionmark.circle.fill"
    }
  }
  private func exceptionTint(_ phase: String, stale: Bool, light: Bool = false) -> Color {
    if light {
      if stale { return Color(red: 0, green: 0.51, blue: 0.48) }
      switch phase {
      case "cancelled": return Color(red: 0.68, green: 0.20, blue: 0.23)
      case "expired": return Color(red: 0.59, green: 0.34, blue: 0.03)
      default: return Color(red: 0.22, green: 0.39, blue: 0.49)
      }
    }
    if stale { return mint }
    switch phase {
    case "cancelled": return Color(red: 1, green: 0.56, blue: 0.55)
    case "expired": return Color(red: 1, green: 0.75, blue: 0.42)
    default: return Color(red: 0.65, green: 0.80, blue: 0.88)
    }
  }
  private func exceptionBadge(_ phase: String, stale: Bool, size: CGFloat, light: Bool = false) -> some View {
    let tint = exceptionTint(phase, stale: stale, light: light)
    return Image(systemName: exceptionIcon(phase, stale: stale))
      .font(.system(size: size * 0.46, weight: .semibold))
      .foregroundStyle(tint)
      .frame(width: size, height: size)
      .background(tint.opacity(0.13), in: RoundedRectangle(cornerRadius: size * 0.32, style: .continuous))
      .accessibilityHidden(true)
  }
  private func step(_ phase: String) -> Int {
    switch phase { case "waiting": return 1; case "received": return 2; case "answered", "answered_demo": return 3; default: return 0 }
  }
  var body: some WidgetConfiguration {
    ActivityConfiguration(for: PatientInquiryActivityAttributes.self) { context in
      let light = context.state.appearance == "light"
      VStack(alignment: .leading, spacing: 12) {
        HStack(spacing: 8) {
          logo(size: 26)
          Text("약리 YakRi").font(.system(size: 12, weight: .semibold))
          Spacer()
          Text(context.isStale ? "확인 필요" : "문의 진행")
            .font(.system(size: 11, weight: .medium)).foregroundStyle(lockSecondary(light))
        }
        if isException(context.state.phase, stale: context.isStale) {
          HStack(spacing: 12) {
            exceptionBadge(context.state.phase, stale: context.isStale, size: 42, light: light)
            VStack(alignment: .leading, spacing: 5) {
              Text(title(context.state, stale: context.isStale)).font(.system(size: 18, weight: .bold))
              if let message = explanation(context.state.phase, stale: context.isStale) {
                Text(message).font(.system(size: 12)).foregroundStyle(lockSecondary(light)).lineLimit(2)
              }
            }
            Spacer(minLength: 0)
          }
        } else {
          Text(title(context.state, stale: false)).font(.system(size: 19, weight: .bold))
          if step(context.state.phase) > 0 { progress(context.state.phase, lockScreen: true, light: light) }
          if let message = explanation(context.state.phase, stale: false) {
            Text(message).font(.system(size: 12)).foregroundStyle(lockSecondary(light)).lineLimit(2)
          }
        }
        if let summary = context.state.medicineSummary {
          Text(summary).font(.system(size: 12, weight: .medium)).foregroundStyle(lockSecondary(light))
            .lineLimit(1).truncationMode(.tail).privacySensitive()
        }
        HStack(spacing: 4) {
          Image(systemName: "clock")
          Text("마지막 확인")
          Text(context.state.checkedAt, style: .time)
        }.font(.system(size: 11)).foregroundStyle(lockSecondary(light))
      }
      .padding(16).foregroundStyle(lockText(light))
      .activityBackgroundTint(background(light))
      .activitySystemActionForegroundColor(lockText(light))
    } dynamicIsland: { context in
      DynamicIsland {
        DynamicIslandExpandedRegion(.leading) {
          Text("YAKRI").font(.system(size: 11, weight: .bold, design: .rounded))
            .tracking(1).foregroundStyle(mint).padding(.leading, 16)
        }
        DynamicIslandExpandedRegion(.trailing) {
          Text(context.isStale ? "확인 필요" : compactLabel(context.state.phase, stale: false))
            .font(.system(size: 10, weight: .medium)).foregroundStyle(.white.opacity(0.76))
            .lineLimit(1).padding(.trailing, 16)
        }
        DynamicIslandExpandedRegion(.bottom) {
          VStack(alignment: .leading, spacing: 8) {
            if isException(context.state.phase, stale: context.isStale) {
              HStack(spacing: 10) {
                exceptionBadge(context.state.phase, stale: context.isStale, size: 34)
                VStack(alignment: .leading, spacing: 4) {
                  Text(title(context.state, stale: context.isStale)).font(.system(size: 14, weight: .bold)).lineLimit(1).minimumScaleFactor(0.85)
                  if let message = explanation(context.state.phase, stale: context.isStale) {
                    Text(message).font(.system(size: 10)).foregroundStyle(.white.opacity(0.75)).lineLimit(1).minimumScaleFactor(0.85)
                  }
                }
                Spacer(minLength: 0)
              }
            } else {
              Text(title(context.state, stale: false)).font(.system(size: 14, weight: .bold))
              if step(context.state.phase) > 0 { progress(context.state.phase) }
              if let message = explanation(context.state.phase, stale: false) {
                Text(message).font(.system(size: 10)).foregroundStyle(.white.opacity(0.7)).lineLimit(1)
              }
            }
            if let summary = context.state.medicineSummary {
              Text(summary).font(.system(size: 10, weight: .medium)).foregroundStyle(.white.opacity(0.7))
                .lineLimit(1).truncationMode(.tail).privacySensitive()
            }
          }.frame(maxWidth: .infinity, alignment: .leading).padding(.horizontal, 12).padding(.top, 3)
        }
      } compactLeading: {
        logo(size: 20)
      } compactTrailing: {
        Text(compactLabel(context.state.phase, stale: context.isStale))
          .font(.system(size: 10, weight: .bold))
          .lineLimit(1).minimumScaleFactor(0.8)
          .foregroundStyle(context.isStale ? Color.white.opacity(0.85) : Color(red: 0.48, green: 0.98, blue: 0.87))
          .accessibilityLabel(title(context.state, stale: context.isStale))
      } minimal: {
        logo(size: 20)
      }.keylineTint(mint)
    }
  }
  private func logo(size: CGFloat) -> some View {
    let url = Bundle.main.url(forResource: "YakRiLogo", withExtension: "png")
    let image = url.flatMap { try? Data(contentsOf: $0) }.flatMap { UIImage(data: $0, scale: 3) }
    return Group {
      if let image { Image(uiImage: image).resizable().scaledToFit() }
      else { Image(systemName: "capsule.fill").resizable().scaledToFit().foregroundStyle(mint) }
    }.frame(width: size, height: size).clipShape(RoundedRectangle(cornerRadius: size * 0.25))
      .accessibilityLabel("약리")
  }

  private func progress(_ phase: String, lockScreen: Bool = false, light: Bool = false) -> some View {
    let active = lockScreen ? lockAccent(light) : mint
    let primary = lockScreen ? lockText(light) : Color.white
    let secondary = lockScreen ? lockSecondary(light) : Color.white.opacity(0.68)
    let inactive = lockScreen ? lockSecondary(light).opacity(0.5) : Color.white.opacity(0.45)
    let current = step(phase)
    let labels = ["문의 전송", "약국 확인", "답변 도착"]
    return VStack(spacing: 7) {
      HStack(spacing: 0) {
        ForEach(1...3, id: \.self) { index in
          if index > 1 {
            Rectangle()
              .fill(index <= current ? active.opacity(0.75) : inactive.opacity(0.65))
              .frame(height: 2)
          }
          Group {
            if index == current && (current == 3 || phase == "waiting") {
              Image(systemName: "checkmark.circle.fill")
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(active)
                .accessibilityLabel("완료")
            } else if index == current {
              Circle().fill(active).frame(width: 9, height: 9)
                .padding(3).overlay(Circle().stroke(active, lineWidth: 1.5))
            } else if index < current {
              Circle().fill(active.opacity(0.85)).frame(width: 8, height: 8)
            } else {
              Circle().stroke(inactive, lineWidth: 1.5).frame(width: 10, height: 10)
            }
          }.frame(width: 16, height: 16)
        }
      }.padding(.horizontal, 22)
      HStack(spacing: 0) {
        ForEach(1...3, id: \.self) { index in
          if index > 1 { Spacer(minLength: 0) }
          Text(labels[index - 1])
            .font(.system(size: 10, weight: index == current ? .semibold : .regular))
            .foregroundStyle(index == current ? primary : secondary)
            .lineLimit(1).frame(width: 60)
        }
      }
    }
  }
}
