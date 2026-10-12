import AppKit
import CoreGraphics
let out = CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "docs/diagrams"
let W: CGFloat = 1600, H: CGFloat = 1120
func color(_ h: String) -> NSColor { let v = UInt32(h,radix:16)!; return NSColor(red:CGFloat((v>>16)&255)/255,green:CGFloat((v>>8)&255)/255,blue:CGFloat(v&255)/255,alpha:1) }
let ink=color("142E37"), muted=color("546B74"), teal=color("087F83"), line=color("CCDCDF")
func rect(_ x:CGFloat,_ y:CGFloat,_ w:CGFloat,_ h:CGFloat,_ fill:NSColor,_ radius:CGFloat=18) {fill.setFill();NSBezierPath(roundedRect:NSRect(x:x,y:y,width:w,height:h),xRadius:radius,yRadius:radius).fill()}
func text(_ s:String,_ x:CGFloat,_ y:CGFloat,_ size:CGFloat=19,_ c:NSColor?=nil,_ bold:Bool=false) { let f=NSFont.systemFont(ofSize:size,weight:bold ? .bold:.regular);(s as NSString).draw(at:NSPoint(x:x,y:y),withAttributes:[.font:f,.foregroundColor:c ?? ink]) }
func arrow(_ pts:[CGPoint],_ c:NSColor=teal) { c.setStroke();let p=NSBezierPath();p.lineWidth=2.4;p.move(to:pts[0]);for pt in pts.dropFirst(){p.line(to:pt)};p.stroke();let a=pts[pts.count-2],b=pts.last!;let t=atan2(b.y-a.y,b.x-a.x);let q=NSBezierPath();q.move(to:b);q.line(to:CGPoint(x:b.x-10*cos(t-0.5),y:b.y-10*sin(t-0.5)));q.move(to:b);q.line(to:CGPoint(x:b.x-10*cos(t+0.5),y:b.y-10*sin(t+0.5)));q.stroke() }
func card(_ x:CGFloat,_ y:CGFloat,_ w:CGFloat,_ h:CGFloat,_ title:String,_ sub:String,_ rows:[String],_ bg:String="FFFFFF") {rect(x,y,w,h,color(bg));text(title,x+22,y+18,24,nil,true);text(sub,x+22,y+55,16,teal,true);for(i,r) in rows.enumerated(){text(r,x+22,y+91+CGFloat(i)*30,18,muted)} }
func draw(){
rect(0,0,W,H,color("F3F7F8"),0)
rect(0,0,W,150,color("0B252E"),0)
text("YakRi  /  약리",48,29,21,color("8CE0C7"),true)
text("SYSTEM ARCHITECTURE",48,65,39,color("FFFFFF"),true)
text("약품 확인부터 약국 문의·응답, 담당자 검토와 운영까지",48,117,18,color("C9DBDF"))
text("01  CLIENT APPLICATIONS",48,179,17,teal,true)
text("02  SUPABASE BACKEND",615,179,17,teal,true)
text("03  EXTERNAL SERVICES",1190,179,17,teal,true)
card(48,218,465,198,"모바일 앱","Flutter / Dart · iOS & Android",["일반 사용자 · 약국 담당자 · 관리자","UI / ViewModel → Domain → Repository","약품 검색 · 지도 · 문의 · 응답 · 검토"])
card(48,438,465,198,"웹 포털","React / TypeScript / Vite PWA",["사용자 검색 · 내 문의 · 약국 업무 · 운영","기능별 UI → Repository → 공통 서비스","Cloudflare Pages · 정적 웹 배포"])
card(48,658,465,151,"기기 내 처방전 OCR","iOS Apple Vision / Android ML Kit",["인식 후보 → 사용자 확인·수정 → 약품 선택"] ,"E2F1ED")
card(615,218,465,135,"인증·접근 권한","Supabase Auth + 서버 역할 검증",["사용자 세션 · 소속/승인 상태 · 관리자 권한"])
card(615,375,465,178,"업무 API","PostgreSQL RPC + Edge Functions",["문의 생성·수신·품목별 응답·취소","가입/면허 검토 · 약국 운영 · 고객지원","legal / place-search / verify-staff-business"])
card(615,575,465,234,"데이터·증빙 저장","PostgreSQL / PostGIS + private Storage",["profiles · pharmacies · medicines","inquiries / items / targets / responses","demo_inquiries: 프로젝트 시연 문의 분리","yakri_private: 승인·증빙 암호화·감사","staff-evidence: 비공개 파일·짧은 서명 URL"])
card(1190,218,362,169,"지도·장소 검색","Kakao Maps / Kakao Local API",["앱: 네이티브 지도 SDK","서버: 주소·장소 후보 조회","OSM 타일: 대체 지도 표시"])
card(1190,409,362,169,"약품·약국 공공정보","식약처 / 건강보험심사평가원",["공식 약품명·코드·낱알 사진","약국 위치·기본 현황","정적 색인·수집 도구로 연결"])
card(1190,600,362,129,"사업자 확인","국세청 사업자등록정보 API",["서버 조회 후 수동 자격 심사"])
rect(1190,747,362,62,color("FFF0D8"),12);text("증상 검색: 소스 보존 / 운영 중단",1208,767,17,color("865B13"),true)
arrow([CGPoint(x:513,y:310),CGPoint(x:563,y:310),CGPoint(x:563,y:282),CGPoint(x:615,y:282)])
arrow([CGPoint(x:513,y:530),CGPoint(x:563,y:530),CGPoint(x:563,y:464),CGPoint(x:615,y:464)])
text("HTTPS",527,365,14,muted,true);text("세션 + RPC",519,386,13,muted)
arrow([CGPoint(x:848,y:353),CGPoint(x:848,y:375)])
arrow([CGPoint(x:848,y:553),CGPoint(x:848,y:575)])
arrow([CGPoint(x:1080,y:455),CGPoint(x:1130,y:455),CGPoint(x:1130,y:300),CGPoint(x:1190,y:300)])
arrow([CGPoint(x:1190,y:495),CGPoint(x:1150,y:495),CGPoint(x:1150,y:678),CGPoint(x:1080,y:678)])
arrow([CGPoint(x:1080,y:495),CGPoint(x:1110,y:495),CGPoint(x:1110,y:661),CGPoint(x:1190,y:661)])
rect(48,845,1504,107,color("0B333D"))
text("CORE SERVICE FLOW",70,862,15,color("8CE0C7"),true)
text("약품 확인   →   약국 선택   →   문의 전송   →   승인 담당자 수신·품목별 응답   →   사용자 상태 갱신",70,894,23,color("FFFFFF"),true)
text("활성 화면에서 5초 주기 조회  ·  시연 응답은 10분 유효  ·  실제 문의와 프로젝트 시연 문의는 별도 저장",70,929,16,color("BDD4D9"))
text("SECURITY & DATA BOUNDARIES",48,982,16,teal,true)
text("RLS·소유권 검사  /  서버 승인 기반 RBAC  /  비공개 증빙·암호화·감사 기록",48,1011,19)
text("처방전 OCR은 온디바이스 우선  ·  정확한 사용자 좌표를 약국에 제공하지 않음  ·  재고 상태는 담당자가 직접 응답",48,1043,17,muted)
text("기준: docs/ARCHITECTURE.md + 앱·웹/함수 소스  |  2026-10-12  |  구현 구조 요약: 배포·실기기 검증을 보증하지 않음",48,1090,13,muted)
}
let dir=URL(fileURLWithPath:out);try FileManager.default.createDirectory(at:dir,withIntermediateDirectories:true)
let pdf=dir.appendingPathComponent("YakRi_SYSTEM_ARCHITECTURE.pdf")
var box=CGRect(x:0,y:0,width:W,height:H)
let ctx=CGContext(pdf as CFURL,mediaBox:&box,nil)!
ctx.beginPDFPage(nil);ctx.translateBy(x:0,y:H);ctx.scaleBy(x:1,y:-1)
NSGraphicsContext.saveGraphicsState();NSGraphicsContext.current=NSGraphicsContext(cgContext:ctx,flipped:true);draw();NSGraphicsContext.restoreGraphicsState();ctx.endPDFPage();ctx.closePDF()
let render = Process()
render.executableURL = URL(fileURLWithPath: "/opt/homebrew/bin/pdftoppm")
render.arguments = ["-scale-to", "3200", "-singlefile", "-png", pdf.path, dir.appendingPathComponent("YakRi_SYSTEM_ARCHITECTURE").path]
try render.run(); render.waitUntilExit()
precondition(render.terminationStatus == 0, "PDF to PNG rendering failed")
print("Created PDF and PNG at \(out)")
