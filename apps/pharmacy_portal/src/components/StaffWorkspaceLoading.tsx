import type { Ref } from "react";
import { LocalizedContent } from "../features/localization/LocalizedContent";
import "./staff-workspace-loading.css";

export function StaffWorkspaceHeading(
  { inventory = false, headingRef }: {
    inventory?: boolean;
    headingRef?: Ref<HTMLElement>;
  },
) {
  return (
    <header className="portalHeading" ref={headingRef}>
      <p className="eyebrow">PHARMACY WORKSPACE</p>
      <h1>{inventory ? "약국 재고 관리" : "약국 업무"}</h1>
      <p>
        {inventory
          ? "재고 파일을 확인하고 승인된 소속 약국의 재고 기록을 관리하세요."
          : "도착한 문의에 약품별로 응답해 주세요. 사용자 앱에 응답 상태가 자동 반영됩니다."}
      </p>
    </header>
  );
}

/** Identical structure for lazy import, session checks and first data fetch. */
export function StaffWorkspaceLoading() {
  return (
    <LocalizedContent>
      <main
        className="portalPage contentWidth staffWorkspacePage staffWorkspaceBoot"
        aria-busy="true"
      >
        <StaffWorkspaceHeading />
        <section className="staffWorkspaceSkeleton" aria-label="약국 업무 준비">
          <p role="status">약국 업무를 준비하고 있어요…</p>
          <div aria-hidden="true" className="staffSkeletonContent">
            <div className="staffSkeletonBar staffSkeletonWide" />
            <div className="staffSkeletonBar staffSkeletonLabel" />
            <div className="staffSkeletonField" />
            <div className="staffSkeletonItem">
              <div className="staffSkeletonBar staffSkeletonLabel" />
              <div className="staffSkeletonBar staffSkeletonWide" />
            </div>
          </div>
        </section>
      </main>
    </LocalizedContent>
  );
}
