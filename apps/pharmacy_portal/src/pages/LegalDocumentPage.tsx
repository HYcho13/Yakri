import { translateUI } from "../features/localization/translateUI";
import { LocalizedContent } from "../features/localization/LocalizedContent";
import { useEffect, useMemo, useState } from "react";
import { RoadLoader } from "../components/RoadLoader";
import {
  createConfiguredLegalDocumentRepository,
  legalDocumentUrl,
  type LegalDocument,
  type LegalDocumentName,
  type LegalDocumentRepository,
} from "../features/patient/legalDocumentRepository";

export function LegalDocumentPage({
  document,
  repository: injectedRepository,
}: {
  document: LegalDocumentName;
  repository?: LegalDocumentRepository | null;
}) {
  const configuredRepository = useMemo(
    () =>
      injectedRepository === undefined
        ? createConfiguredLegalDocumentRepository()
        : null,
    [injectedRepository],
  );
  const repository =
    injectedRepository === undefined
      ? configuredRepository
      : injectedRepository;
  const [content, setContent] = useState<LegalDocument | null>(null);
  const [error, setError] = useState("");
  const [retry, setRetry] = useState(0);

  function goToSection(index: number) {
    const heading = window.document.getElementById(
      `legal-${document}-${index}`,
    );
    heading?.scrollIntoView({
      behavior: window.matchMedia?.("(prefers-reduced-motion: reduce)").matches
        ? "auto"
        : "smooth",
      block: "start",
    });
    heading?.focus({ preventScroll: true });
  }

  useEffect(() => {
    const controller = new AbortController();
    setContent(null);
    setError("");
    if (!repository) {
      setError("문서 연결을 확인하지 못했어요. 잠시 후 다시 시도해 주세요.");
      return;
    }
    repository
      .load(document, controller.signal)
      .then((data) => {
        if (!controller.signal.aborted) {
          setContent(data);
          documentTitle(data.title);
        }
      })
      .catch((failure: unknown) => {
        if (!controller.signal.aborted)
          setError(
            failure instanceof Error
              ? failure.message
              : "문서를 불러오지 못했어요. 다시 시도해 주세요.",
          );
      });
    return () => controller.abort();
  }, [document, repository, retry]);

  return (
    <LocalizedContent>
      {
        <main className="appPage contentWidth legalDocumentPage">
          <nav className="legalDocumentNav" aria-label="문서 선택">
            <a
              href={legalDocumentUrl("terms")}
              aria-current={document === "terms" ? "page" : undefined}
            >
              서비스 이용약관
            </a>
            <a
              href={legalDocumentUrl("privacy")}
              aria-current={document === "privacy" ? "page" : undefined}
            >
              개인정보 처리방침
            </a>
          </nav>
          {error ? (
            <div className="portalAlert errorAlert" role="alert">
              <p>{error}</p>
              <button
                className="smallButton"
                onClick={() => setRetry((value) => value + 1)}
              >
                다시 시도
              </button>
            </div>
          ) : !content ? (
            <div role="status">
              <RoadLoader />
              <p>문서를 불러오는 중이에요…</p>
            </div>
          ) : (
            <>
              <header className="legalDocumentHeader">
                <span className="sectionLabel">
                  YAKRI ·{" "}
                  {document === "terms" ? "TERMS OF SERVICE" : "PRIVACY POLICY"}
                </span>
                <p className="legalLanguageNotice">
                  Legal documents are provided in Korean. The original text
                  below applies.
                </p>
                <h1 translate="no" lang="ko">
                  {content.title}
                </h1>
                <dl className="legalDocumentMeta">
                  <div>
                    <dt>시행일</dt>
                    <dd>{content.effectiveDate}</dd>
                  </div>
                  <div>
                    <dt>문서 버전</dt>
                    <dd>{content.version}</dd>
                  </div>
                </dl>
              </header>
              <div className="legalDocumentLayout">
                <nav className="legalDocumentContents" aria-label="문서 목차">
                  <span className="legalContentsLabel">목차</span>
                  <ol translate="no" lang="ko">
                    {content.sections.map((section, index) => (
                      <li key={index}>
                        <button
                          type="button"
                          onClick={() => goToSection(index)}
                          aria-controls={`legal-${document}-${index}`}
                        >
                          {section.heading}
                        </button>
                      </li>
                    ))}
                  </ol>
                </nav>
                <article
                  translate="no"
                  lang="ko"
                  className="legalDocumentBody"
                  aria-label={content.title}
                >
                  <aside
                    className="legalDocumentNotice"
                    aria-label="먼저 확인해 주세요"
                  >
                    <span className="legalNoticeMark" aria-hidden="true">
                      i
                    </span>
                    <div>
                      <strong>먼저 확인해 주세요</strong>
                      <p>{content.notice}</p>
                    </div>
                  </aside>
                  {content.sections.map((section, index) => (
                    <section className="legalDocumentSection" key={index}>
                      <span className="legalSectionNumber" aria-hidden="true">
                        {String(index + 1).padStart(2, "0")}
                      </span>
                      <div>
                        <h2 id={`legal-${document}-${index}`} tabIndex={-1}>
                          {section.heading.replace(/^\d+\.\s*/, "")}
                        </h2>
                        {section.paragraphs.map((paragraph, paragraphIndex) => (
                          <p key={paragraphIndex}>{paragraph}</p>
                        ))}
                        {section.items.length > 0 && (
                          <ul>
                            {section.items.map((item, itemIndex) => (
                              <li key={itemIndex}>{item}</li>
                            ))}
                          </ul>
                        )}
                      </div>
                    </section>
                  ))}
                </article>
              </div>
            </>
          )}
        </main>
      }
    </LocalizedContent>
  );
}

function documentTitle(title: string) {
  window.document.title = translateUI(
    title,
    window.document.documentElement.lang === "en" ? "en" : "ko",
  );
}
