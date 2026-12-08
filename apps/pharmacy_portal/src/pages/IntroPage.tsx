import { useWebsiteLanguage } from "../features/localization/websiteLanguage";
import { LocalizedContent } from "../features/localization/LocalizedContent";
const problems = [
  ["01", "여러 번의 전화", "약국마다 처방 내용을 다시 설명해야 합니다."],
  ["02", "방문 후에야 확인", "조제 상담 가능 여부를 모른 채 이동합니다."],
  ["03", "낯선 약품명", "상품명과 성분명 사이에서 찾는 약이 헷갈립니다."],
];

const steps = [
  ["01", "약품 확인", "처방전을 기기에서 읽고 약품명을 직접 확인합니다."],
  [
    "02",
    "주변 약국 문의",
    "선택한 약국에 문의를 보냅니다. 시연 환경에서는 모의 응답이 제공될 수 있습니다.",
  ],
  [
    "03",
    "응답 확인",
    "담당자의 수동 응답과 시연용 자동 응답을 구분해 보여줍니다.",
  ],
  [
    "04",
    "사용자가 선택",
    "응답 시각과 거리를 보고 방문할 약국을 직접 선택합니다.",
  ],
];

const principles = [
  ["처방전 원본", "기기에서 인식하고 기본적으로 서버에 저장하지 않습니다."],
  [
    "위치 정보",
    "문의 반경을 계산할 때 사용하며 정확한 좌표를 약국에 제공하지 않습니다.",
  ],
  [
    "약국 응답",
    "응답 출처와 응답 시각·유효시간을 함께 표시합니다.",
  ],
  ["선택의 기준", "유료 우선 노출 없이 사용자가 직접 방문할 곳을 고릅니다."],
];

export function IntroPage() {
  const { language } = useWebsiteLanguage();
  const heroRef = useRef<HTMLElement>(null);

  useEffect(() => {
    const hero = heroRef.current;
    if (!hero) return;

    let frame = 0;
    const update = () => {
      frame = 0;
      const progress = Math.min(
        1,
        Math.max(
          0,
          -hero.getBoundingClientRect().top / (hero.offsetHeight * 0.8),
        ),
      );
      hero.style.setProperty(
        "--intro-title-shift",
        `${Math.round(progress * -64)}px`,
      );
      hero.style.setProperty(
        "--intro-mark-shift",
        `${Math.round(progress * 90)}px`,
      );
      hero.style.setProperty(
        "--intro-mark-angle",
        `${-38 + Math.round(progress * 92)}deg`,
      );
      hero.style.setProperty(
        "--intro-detail-shift",
        `${Math.round(progress * -32)}px`,
      );
    };
    const schedule = () => {
      if (!frame) frame = window.requestAnimationFrame(update);
    };

    schedule();
    window.addEventListener("scroll", schedule, { passive: true });
    window.addEventListener("resize", schedule);
    return () => {
      window.removeEventListener("scroll", schedule);
      window.removeEventListener("resize", schedule);
      window.cancelAnimationFrame(frame);
    };
  }, []);

  return (
    <LocalizedContent>
      {
        <main className="introExperience">
          <section
            ref={heroRef}
            className="introHero"
            aria-labelledby="intro-title"
          >
            <div className="introHeroTop">
              <span>YAKRI / PHARMACY CONNECTION</span>
              <span>01 — 04</span>
            </div>
            <div className="introHeroStage">
              <div className="introHeroMark" aria-hidden="true">
                <span />
                <span />
              </div>
              <div className="introHeroLabel">
                약을 찾는 길을 잇다
                <br />A clearer way to the pharmacy
              </div>
              <h1 id="intro-title" aria-label="약을 찾는 길, 이제 확인부터.">
                <AnimatedTitleLine text="약을 찾는 길," />
                <span
                  className="introTitleLine introTitleOffset"
                  aria-hidden="true"
                >
                  <AnimatedTitleWord
                    text={language === "en" ? "check" : "이제"}
                    start={8}
                  />{" "}
                  <em>
                    <AnimatedTitleWord
                      text={language === "en" ? "before" : "확인"}
                      start={10}
                    />
                  </em>
                  <AnimatedTitleWord
                    text={language === "en" ? "you go." : "부터."}
                    start={12}
                  />
                </span>
              </h1>
              <p className="introHeroLead">
                처방약 상담 가능 여부를 약국에 묻고,
                <br />
                방문할 곳은 사용자가 직접 선택합니다.
              </p>
              <a className="introHeroCta" href="#/web?view=patient">
                웹에서 체험하기 <span aria-hidden="true">↗</span>
              </a>
            </div>
            <div className="introHeroBottom">
              <div className="introHeroDemo">
                <span className="introStatusDot" />
                현재 주변 약국 목록은 해커톤 시연용입니다. 실제 참여·응답을
                보증하지 않습니다.
              </div>
              <a href="#/products" className="introScrollLink">
                {language === "en" ? "Explore wellness products" : "생활케어 상품 둘러보기"} <span aria-hidden="true">↗</span>
              </a>
              <a href="#intro-problem" className="introScrollLink">
                아래로 살펴보기 <span aria-hidden="true">↓</span>
              </a>
            </div>
          </section>

          <section
            id="intro-problem"
            className="introProblem scrollReveal"
            aria-labelledby="intro-problem-title"
          >
            <div className="introSectionMeta">
              <span>THE PROBLEM</span>
              <span>01 / 03</span>
            </div>
            <div className="introProblemGrid">
              <h2 id="intro-problem-title">
                약을 찾는 일이
                <br />
                <em>
                  헛걸음이 되지 않도록<span className="introStop">.</span>
                </em>
              </h2>
              <div className="introProblemList">
                {problems.map(([number, title, description]) => (
                  <div
                    className="introProblemItem introRevealItem"
                    key={number}
                  >
                    <span>{number}</span>
                    <div>
                      <strong>{title}</strong>
                      <p>{description}</p>
                    </div>
                  </div>
                ))}
              </div>
            </div>
          </section>

          <section
            className="introProcess scrollReveal"
            aria-labelledby="intro-process-title"
          >
            <div className="introSectionMeta">
              <span>HOW IT WORKS</span>
              <span>02 / 03</span>
            </div>
            <div className="introProcessHeading">
              <h2 id="intro-process-title">
                확인은 간단하게<span className="introStop">.</span>
                <br />
                <em>
                  판단은 약사에게<span className="introStop">.</span>
                </em>
              </h2>
              <p>
                YakRi는 의료 판단을 대신하지 않습니다. 환자와 약국 사이에서 방문
                전 확인 과정을 잇습니다.
              </p>
            </div>
            <ol className="introProcessList">
              {steps.map(([number, title, description]) => (
                <li className="introRevealItem" key={number}>
                  <span className="introProcessNumber">{number}</span>
                  <strong>{title}</strong>
                  <p>{description}</p>
                  <span className="introProcessArrow" aria-hidden="true">
                    ↗
                  </span>
                </li>
              ))}
            </ol>
            <div className="introProcessAction">
              <a href="#/web?view=patient">
                웹에서 흐름 체험하기 <span aria-hidden="true">↗</span>
              </a>
            </div>
          </section>

          <section
            className="introPrinciples scrollReveal"
            aria-labelledby="intro-principles-title"
          >
            <div className="introSectionMeta">
              <span>SAFE BY DESIGN</span>
              <span>03 / 03</span>
            </div>
            <div className="introPrinciplesGrid">
              <div>
                <h2 id="intro-principles-title">
                  필요한 정보만<span className="introStop">.</span>
                  <br />
                  <em>
                    분명한 책임으로<span className="introStop">.</span>
                  </em>
                </h2>
                <p>
                  처방전과 위치는 필요한 만큼만 다루고, 최종 조제 판단은 현장
                  약사에게 둡니다.
                </p>
              </div>
              <dl>
                {principles.map(([title, description]) => (
                  <div className="introRevealItem" key={title}>
                    <dt>{title}</dt>
                    <dd>{description}</dd>
                  </div>
                ))}
              </dl>
            </div>
          </section>

          <section
            className="introFinal scrollReveal"
            aria-labelledby="intro-final-title"
          >
            <div className="introSectionMeta">
              <span>EXPLORE YAKRI</span>
              <span>2026 / PROTOTYPE</span>
            </div>
            <h2 id="intro-final-title">
              방문 전 확인을
              <br />
              <em>
                시작해 보세요<span className="introStop">.</span>
              </em>
            </h2>
            <div className="introFinalLinks">
              <a className="introRevealItem" href="#/web?view=patient">
                환자용 웹 <span aria-hidden="true">↗</span>
              </a>
              <a className="introRevealItem" href="#/pharmacy">
                약국포털 <span aria-hidden="true">↗</span>
              </a>
            </div>
            <p>
              웹의 약국 목록은 시연용입니다. 약국에 방문하기 전 영업 여부와 조제
              상담 가능 여부를 직접 확인해 주세요.
            </p>
          </section>
        </main>
      }
    </LocalizedContent>
  );
}

function AnimatedTitleLine({ text }: { text: string }) {
  let index = 0;
  return (
    <LocalizedContent>
      {
        <span className="introTitleLine" aria-hidden="true">
          {text.split(" ").map((word, wordIndex) => {
            const start = index;
            index += word.length;
            return (
              <span className="introTitleWord" key={wordIndex}>
                {wordIndex > 0 && " "}
                <AnimatedTitleWord text={word} start={start} />
              </span>
            );
          })}
        </span>
      }
    </LocalizedContent>
  );
}

function AnimatedTitleWord({ text, start }: { text: string; start: number }) {
  return (
    <LocalizedContent>
      {
        <>
          {Array.from(text).map((character, index) => (
            <span
              className={`introTitleChar${
                character === "." ? " introTitlePunctuation" : ""
              }`}
              key={index}
              style={{
                "--char-delay": `${120 + (start + index) * 44}ms`,
              } as CSSProperties}
            >
              {character}
            </span>
          ))}
        </>
      }
    </LocalizedContent>
  );
}
import { type CSSProperties, useEffect, useRef } from "react";
