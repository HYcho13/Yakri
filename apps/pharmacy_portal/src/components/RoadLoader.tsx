import { LocalizedContent } from "../features/localization/LocalizedContent";
export function RoadLoader() {
  return (
    <LocalizedContent>
      {
        <div className="roadLoader" aria-hidden="true">
          {/* 이동은 트랙이, 회전은 정제가 맡는다. 그림자는 같이 돌면 안 된다. */}
          <span className="pillTrack">
            <span className="pill" />
          </span>
        </div>
      }
    </LocalizedContent>
  );
}
