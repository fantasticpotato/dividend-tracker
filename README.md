# 은퇴시계 — 배당트래커 (PWA)

배당·부스터 행동을 기록하면 은퇴일이 실제로 당겨지는 게이미피케이션 트래커.
`dividend_tracker_v10_before.html` 프로토타입을 실사용 가능한 PWA로 발전시킨 버전.

## 파일 구성
| 파일 | 역할 |
|---|---|
| `index.html` | 앱 전체 (화면 + 로직 + 저장/동기화 모듈) |
| `manifest.json` | PWA 설치 정보 (홈화면 추가) |
| `sw.js` | 서비스워커 — 오프라인 캐시 |
| `icon-192.png` / `icon-512.png` | 앱 아이콘 |
| `schema.sql` | Supabase DB 스키마 (SQL Editor에 붙여넣기) |

## v10 프로토타입에서 추가된 것
- **미구현이던 기능 전체 구현**: 부스터 타이머·기록(벌기/굴리기/줄이기 11종), 시뮬레이터 차트·저장, 4단계 설정 마법사, 알림 pill, MY 미니 로드맵
- **로컬 저장**: 모든 기록이 localStorage에 저장, 새로고침해도 유지
- **단축 표시 단위 개선**: 1일 미만은 "1.2시간", "30분"으로 표시 (소액 행동도 체감되게)
- **클라우드 계정** (MY → ☁️ 로그인): Supabase 이메일 가입/로그인, 기기 간 동기화
- **PWA**: 홈화면 설치, 오프라인 동작

## Supabase 구성 (2026-07-04 설정 완료)
프로젝트: `fantasticpotato_Div_Proj` (ref: mxwsqdqszbsmbwgtkgkr, 서울 리전, 무료플랜 — 미사용 시 일시정지되면 대시보드에서 Resume)

- **테이블**: profiles / app_states / public_stats / tickers(추적 종목) / quotes(시세 캐시), 전부 RLS 적용
- **Edge Functions**:
  - `quotes-refresh` — 야후 v8로 국내(.KS)·미국 시세 + 1년 배당합·배당률·배당성장률 수집 → quotes 업서트. body `{symbols:[...]}` 로 온디맨드 갱신 + 신규 심볼 자동 등록
  - `ocr-proxy` — Anthropic 메시지 프록시. 로그인 유저만 허용, 모델 화이트리스트. **시크릿 `ANTHROPIC_API_KEY` 등록 필요** (Edge Functions → Secrets)
- **크론**: pg_cron `quotes-refresh-20m` — 20분마다 전체 시세 갱신
- Confirm email 꺼둠 (가입 즉시 사용)

## 시세 연동 사용법
- MY → 보유 종목 → **📈 시세**: 종목명으로 심볼 자동 매칭 후 평가액·월배당·배당률 자동 계산 (USD는 KRW=X 환율 반영)
- 종목 추가 시 티커/이름/6자리 코드 모두 인식, 새 심볼은 tickers에 자동 등록되어 이후 크론이 추적

## 로컬 실행
서버 없이 `index.html` 더블클릭으로도 열림 (PWA 설치·서비스워커는 https 배포 후 동작).

## 배포 (예정)
Vercel/Netlify 무료 티어에 폴더째 배포 → 멤버들에게 URL 공유.
