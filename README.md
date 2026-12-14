# 봉사 활동 관리 서비스 (WRT)

응용프로그래밍 개발 2학기 수행평가, 2학년 2반 팀 프로젝트입니다.
학생이 봉사 기록을 등록·제출하면 교사가 승인하거나 반려하고, 승인된 시간만 누적해서 현황과 엑셀로 확인합니다.

기준 문서는 `봉사활동_관리서비스_VSCODE.hwpx`(화면 설계서 및 DB 설계사양서)입니다. 상벌점 기능은 사양에서 빠져서 코드와 DB에서도 모두 지웠습니다.

## 역할 분담

| 담당 | 이름 | 맡은 기능·파일 |
|---|---|---|
| 팀장(통합) | 류수연 | 공통 화면(header/nav/footer), `login.jsp`, `student/home.jsp` (기능 3 학생 대시보드) |
| DB | 홍지민 | 기능 2 봉사 승인함 `teacher/volunteerInbox.jsp`, 기능 4 반·학년 현황/엑셀 백엔드, Servlet 계층 |
| Java·Servlet | 김민아 | 기능 1 봉사 등록·수정·삭제 `student/volunteerForm.jsp`, `student/myVolunteers.jsp`, DAO |
| 화면 | 김지유 | `teacher/classStatus.jsp`, `teacher/settings.jsp`, DTO |

발표 때는 모든 팀원이 담당 화면 하나 이상을 JSP ↔ DAO ↔ SQL 흐름으로 설명해야 합니다.

## 진행 현황

| 기능 | 상태 | 비고 |
|---|---|---|
| DB (`db.sql`) | 완료 | 테이블 3개와 샘플 데이터 |
| DTO / DAO | 완료 | 화면에서 바로 호출할 수 있음 |
| JSON API (`/api/v1/...`) | 완료 | 로그인, 봉사 CRUD, 승인·반려, 명단 업로드, 통계, 엑셀 |
| 기능 2 봉사 승인함 | 완료 | `teacher/volunteerInbox.jsp` |
| 기능 4 반·학년 현황 | 완료 | `/teacher/status`(HomeServlet) → `teacher/classStatus.jsp`, 엑셀 `/export/classStatus.xlsx` |
| 명단 설정 | 완료 | `/teacher/settings`(HomeServlet) → `teacher/settings.jsp`, CSV 업로드 `/user/import`, 학생 한 명 추가·수정 `/user/save`, 삭제 `/user/delete`(UserServlet) |
| `login.jsp` | 완료 | 구글 로그인 버튼 → `/api/v1/auth/google` → 역할별 홈. `logout.jsp` 포함 |
| `nav.jsp` 역할별 메뉴 | 완료 | 학생·교사·비로그인별 메뉴, header/footer 공통 스타일 |
| 기능 1 봉사 등록 화면 | 완료 | `student/volunteerForm.jsp`(등록·상세·수정·삭제, 증빙 3개), `student/myVolunteers.jsp`(상태 탭별 내역) |
| 기능 3 학생 홈 화면 | 완료 | `student/home.jsp` (학기 필터, 달성률 링, 최근 기록 5건) |
| 서버 배포 | 운영 중 | https://vscode.https.gsmsv.site (아래 "배포" 참고) |

## 개발 환경

- Eclipse Dynamic Web Project (프로젝트 이름 `AppPro`)
- Java 21, Tomcat 10.1, Jakarta Servlet 6.0
- Oracle XE 11g: 로컬 `127.0.0.1:1521:xe`, 계정 `system` / `1234`
- 라이브러리(`src/main/webapp/WEB-INF/lib`): `ojdbc6.jar`, `gson-2.11.0.jar`, `servlet-api.jar`(컴파일용, 배포 WAR에서는 뺌)
- 패키지는 전부 `kr.hs.gsm.test`

## 폴더 구조

```
src/main/java/kr/hs/gsm/test/
  db.sql                    테이블·시퀀스·샘플 데이터 (다시 실행하면 전부 초기화)
  ProjectDAO.java           getConn(), dbClose() 등 DAO 공통 (UserDAO, VolunteerDAO 가 상속)
  UserDAO.java              사용자, 학생 요약, 반·학년 현황
  VolunteerDAO.java         봉사 기록, 승인·반려, 증빙 파일
  *DTO.java                 UserDTO, VolunteerDTO, VolunteerFileDTO, VolunteerSearchDTO, StudentSummaryDTO
  api/                      JSON API 서블릿 (/api/v1/...)
  UserCsvParser.java        명단 CSV 읽기 (명단 설정 화면과 API 공용)
  web/                      화면용 서블릿 (증빙 미리보기, 엑셀 다운로드, HomeServlet, UserServlet)
src/main/webapp/
  index.jsp, header.jsp, nav.jsp, footer.jsp
  teacher/volunteerInbox.jsp, teacher/classStatus.jsp, teacher/settings.jsp
  css/ui.css                 교사 화면 UI 컴포넌트 스타일 (카드, 통계, 테이블, 배지, 드로어, 모달 등)
  WEB-INF/tags/ui/*.tag     JSP 태그 컴포넌트 (<ui:stat>, <ui:badge>, <ui:person>, <ui:progress>, <ui:empty>, <ui:icon>, <ui:pageTitle>)
  WEB-INF/web.xml, WEB-INF/lib/
deploy/                     서버 설정·배포 스크립트
.github/workflows/deploy.yml  main 푸시 시 자동 배포
```

## 코드 작성 방식 (새 화면을 만들 때)

학교 예제 `FinalTest2217`(`memberList.jsp`)과 `04.Car`(`sub2.jsp`) 방식을 따릅니다.

1. JSP 위쪽 스크립틀릿에서 `new XxxDAO()`를 만들고 메서드를 호출합니다.
2. 결과 `ArrayList`를 `for`로 돌면서 `<table>`에 출력합니다.
3. 등록·수정 같은 처리는 같은 JSP로 `method="post"` 폼을 보냅니다. 숨은 필드 `action`으로 무엇을 할지 구분하고, 결과는 `msg` 변수로 화면에 보여 줍니다.
4. 공통 화면은 `<jsp:include page="header.jsp" />`, `nav.jsp`, `footer.jsp`로 넣습니다. 하위 폴더 JSP에서는 `../header.jsp`처럼 씁니다.
5. 파일 다운로드처럼 바이너리 응답만 `web/` 서블릿으로 만듭니다.

`teacher/volunteerInbox.jsp`가 이 방식으로 만든 완성본이니, 새 화면을 만들 때 참고하세요.

### 로그인 확인

로그인하면 세션 `loginUser`(`ApiServlet.SESSION_USER`)에 `UserDTO`가 들어갑니다. 역할은 `getRole()`이 `"STUDENT"` 또는 `"TEACHER"`입니다.

```jsp
<%@ page import="kr.hs.gsm.test.UserDTO" %>
<%@ page import="kr.hs.gsm.test.api.ApiServlet" %>
<%
	UserDTO loginUser = (UserDTO) session.getAttribute(ApiServlet.SESSION_USER);
	if(loginUser == null || !ApiServlet.ROLE_TEACHER.equals(loginUser.getRole())) {
		response.sendRedirect(request.getContextPath() + "/index.jsp");   // login.jsp 가 생기면 그쪽으로
		return;
	}
	request.setCharacterEncoding("UTF-8");
%>
```

### 화면에서 쓸 DAO 메서드

| 메서드 | 용도 |
|---|---|
| `VolunteerDAO.getVolunteerList(VolunteerSearchDTO)` | 봉사 목록. 검색 조건이 `null`이면 그 조건은 빠짐 (학생 본인 목록은 `setStudentId`) |
| `VolunteerDAO.getVolunteer(id)` | 봉사 1건 (학생 이름·학번·증빙 수 포함) |
| `VolunteerDAO.insertVolunteer(dto)` | 등록. status는 `DRAFT`(임시저장) 또는 `SUBMITTED`(제출), 새 id 반환 |
| `VolunteerDAO.updateVolunteer(dto)` | 본인의 `DRAFT` 건만 수정, 수정 건수 반환 |
| `VolunteerDAO.insertFile(dto)`, `getFileList(volunteerId)`, `getFile(fileId)` | 증빙 파일 |
| `VolunteerDAO.bulkApprove(ids, 교사id)`, `bulkReject(ids, 교사id, 사유)` | 일괄 승인·반려. 한 트랜잭션이고 `SUBMITTED` 건만 처리, 처리 건수 반환 |
| `VolunteerDAO.cancelApproval(ids, 교사id, 사유)` | 승인 취소(규칙 1). 한 트랜잭션이고 `APPROVED` 건만 `REJECTED`로 바꾸고 사유를 남김, 처리 건수 반환 |
| `VolunteerDAO.deleteVolunteer(id, 학생id)` | 본인 `DRAFT` 건만 DELETE (증빙 행은 ON DELETE CASCADE), 삭제 건수 반환 |
| `VolunteerDAO.deleteFile(파일id, 봉사id, 학생id)` | 본인 `DRAFT` 건의 증빙 1개 삭제 |
| `VolunteerDAO.getDayMinutes(학생id, "YYYY-MM-DD", 제외할 봉사id)` | 같은 날 봉사 합계(분, 반려 건 제외) — 480분 초과 경고용 |
| `UserDAO.getStudentSummary(학생id)` | 승인 봉사 누적(분) — 학생 홈 |
| `UserDAO.getStudentList(학년, 반, 검색어)` | 학생 목록 |
| `UserDAO.updateStudent(dto)`, `deleteStudent(id)` | 명단 설정의 학생 수정·삭제. 이메일 중복이면 -1, 봉사 기록이 있으면(FK) 삭제 안 됨 |
| `UserDAO.isStudentNoTaken(학년, 반, 번호, 제외id)`, `countVolunteers(학생id)` | 같은 학년·반·번호 중복 확인, 삭제 전 봉사 기록 수 확인 |
| `UserDAO.getClassStatus(학년, 반, "2026-2", 정렬)` | 반·학년 현황. 정렬은 `number`(기본) / `volunteer`(많은 순) / `volunteerAsc`(적은 순) |

기능 1 참고:
- `student/volunteerForm.jsp`는 증빙 파일을 직접 받기 때문에 `web.xml`에 `<multipart-config>`(1개 10MB)와 함께 등록되어 있습니다.
- 같은 날 합계가 480분을 넘는 제출은 바로 제출하지 않고 임시저장한 뒤 경고합니다. 확인 체크 후 다시 제출하면 제출됩니다.
- 반려된 기록은 상세 화면의 [다시 작성](`volunteerForm.jsp?copy=봉사id`)으로 내용을 복사해 새로 등록합니다.

### 표시 규칙 (사양서)

- 시간은 분 단위로 저장하고 `"2시간 30분"`처럼 보여 줍니다. 승인함 JSP의 `formatMinutes()`와 `web.ExportServlet.formatMinutes()`를 참고하세요.
- 봉사 기준 20시간은 상수 `VOLUNTEER_GOAL_MINUTES = 1200`(`web.ExportServlet`)입니다. 달성률은 `ExportServlet.rate(분)`이 소수 첫째 자리까지 계산합니다.
- 학기는 활동일(VOL_DATE)로 나눕니다. 3~8월은 1학기, 9월~다음 해 2월은 2학기이고, 표기는 `2026-2` 형식입니다. 현재 학기는 `ExportServlet.currentSemester()`로 구합니다.
- 상태 코드는 한글로 바꿔 보여 줍니다: `DRAFT` 임시저장, `SUBMITTED` 제출됨, `APPROVED` 승인, `REJECTED` 반려
- 사용자가 입력한 값을 화면에 출력할 때는 HTML escape를 합니다(승인함 JSP의 `esc()`).

## DB

`db.sql`은 SQL Developer나 sqlplus에서 실행합니다. 실행하면 기존 테이블을 지우고 다시 만들기 때문에 데이터가 초기화됩니다.

| 테이블 | 내용 |
|---|---|
| `users` | 사용자. role은 `STUDENT`/`TEACHER`, 학년·반·번호는 교사면 NULL, email은 UNIQUE |
| `volunteers` | 봉사 기록. status는 `DRAFT`/`SUBMITTED`/`APPROVED`/`REJECTED`, `REJECTED`면 반려 사유 필수(CHECK) |
| `volunteer_files` | 증빙 파일. 봉사 기록을 지우면 ON DELETE CASCADE로 같이 삭제 |

PK는 모두 시퀀스(`seq_users`, `seq_volunteers`, `seq_volunteer_files`)로 발급합니다. 11g라 IDENTITY는 쓰지 않습니다.

샘플 데이터:
- 교사: id 1~2 (`teacher1@gsm.hs.kr` 김선생, `teacher2@gsm.hs.kr` 이선생)
- 학생: id 3~6 (`s25001`~`s25004@gsm.hs.kr` — 김행복 2-2-1, 이축복 2-2-2, 장믿음 2-1-3, 최사랑 1-3-4)
- 봉사 기록 1~4: 순서대로 제출됨, 승인, 반려, 임시저장
- 증빙 파일 2개: 1번, 2번 봉사에 하나씩

업무 규칙:
- 봉사 시간은 승인된 건만 합산합니다.
- 증빙 서류가 1개 이상 있어야 제출할 수 있습니다. 임시저장은 증빙 없이도 됩니다.
- 제출·승인·반려된 기록은 학생이 수정할 수 없고, 반려되면 새로 작성해 다시 제출합니다.
- 임시저장 건만 실제로 DELETE할 수 있습니다.
- 일괄 처리는 한 번에 최대 500건입니다.

## URL

### 화면

| 주소 | 권한 | 내용 |
|---|---|---|
| `/teacher/volunteerInbox.jsp` | 교사 | 봉사 승인함. 필터는 `grade, classNo, status(기본 SUBMITTED, 빈 값이면 전체), fromDate, toDate, org, minMinutes, maxMinutes, hasFile(Y/N)`, 증빙 미리보기는 `preview=봉사id` |
| `/volunteer/file?id=` | 교사, 본인 학생 | 증빙 파일 보기 (사진·PDF를 화면 안에서 바로 보여 줌) |
| `/export/classStatus.xlsx?grade=&classNo=&semester=&sort=` | 교사 | 반·학년 현황 엑셀. `classStatus.jsp`의 [엑셀 출력] 링크로 씀 |

사양서에 적힌 `/teacher/volunteer/inbox`, `/volunteer/bulk-approve` 같은 URL은 JSP 방식을 따르느라 `teacher/volunteerInbox.jsp` 하나로 합쳤습니다.

### JSON API (`/api/v1`)

에러는 `{ "code": "...", "message": "..." }` 형식으로 옵니다.

| 메서드 | 주소 | 권한 | 내용 |
|---|---|---|---|
| POST | `/auth/google` | 전체 | 구글 ID 토큰으로 로그인 `{ "idToken": "..." }` |
| GET | `/me` | 로그인 | 내 정보, 승인 봉사 누적(분) |
| GET | `/volunteers` | 학생(본인)·교사 | 목록 (필터는 승인함과 같음) |
| POST | `/volunteers` | 학생 | 등록(임시저장) `{ org, date, minutes, content }`. 증빙이 없어 `submit: true`는 `FILE_REQUIRED` 에러 |
| PATCH | `/volunteers/{id}` | 학생(본인, 임시저장 건만) | 수정, `submit: true`면 제출(증빙 1개 이상 필요) |
| POST | `/volunteers/{id}/files` | 학생(본인) | 증빙 업로드 (multipart, pdf·jpg·jpeg·png, 10MB) |
| POST | `/volunteers/{id}/approve`, `/{id}/reject` | 교사 | 승인, 반려(`reason` 필수) |
| POST | `/volunteers/bulk-approve` | 교사 | 일괄 승인 (`ids` 배열 또는 `filter`) |
| GET | `/students`, `/students/{id}/summary` | 교사 / 본인·교사 | 학생 목록, 요약 |
| GET | `/stats?grade&class` | 교사 | 통계 |
| GET | `/exports/volunteers.xlsx` | 교사 | 봉사 기록 엑셀 |
| POST | `/users/import` | 교사 | 명단 CSV 업로드 (헤더 `email,name,role,grade,class,number`, UTF-8) |

## 설정 (`web.xml` context-param)

| 이름 | 기본값 | 설명 |
|---|---|---|
| `GOOGLE_CLIENT_ID` | (빈 값) | Google 로그인 클라이언트 ID. 비어 있으면 로그인할 때 `OAUTH_NOT_CONFIGURED` 에러 |
| `ALLOWED_DOMAIN` | `gsm.hs.kr` | 로그인을 허용할 이메일 도메인 |
| `AUTH_DEV_MODE` | `false` | `true`면 `{ "email": "..." }`만으로 로그인됨. 로컬 테스트 전용이고 **커밋·배포할 때는 반드시 false** |
| `UPLOAD_DIR` | (빈 값) | 증빙 저장 폴더. 비우면 `{사용자 홈}/wrt-upload` |

## 로컬 테스트

`login.jsp`가 생기기 전까지는 이렇게 로그인합니다.

1. `web.xml`의 `AUTH_DEV_MODE`를 잠깐 `true`로 바꾸고 Tomcat을 실행합니다. 커밋하기 전에 꼭 `false`로 되돌리세요.
2. 브라우저 개발자도구 콘솔에서 아래를 실행합니다. 같은 브라우저 세션으로 로그인됩니다.
   ```js
   fetch('/AppPro/api/v1/auth/google', {method: 'POST', headers: {'Content-Type': 'application/json'},
     body: JSON.stringify({email: 'teacher1@gsm.hs.kr'})}).then(r => r.json()).then(console.log)
   ```
3. `http://localhost:8080/AppPro/teacher/volunteerInbox.jsp`로 들어갑니다.

샘플 증빙 파일의 경로는 `/upload/volunteers/1/봉사확인서.pdf` 형식입니다. 업로드 폴더 기준으로 읽기 때문에, 미리보기를 보려면 `{UPLOAD_DIR}/volunteers/1/봉사확인서.pdf`에 실제 파일을 넣어야 합니다.

## 배포

- `main`에 푸시하면 GitHub Actions(`.github/workflows/deploy.yml`)가 WAR를 빌드합니다. 이어서 서버로 보내고(`ROOT.war`), `deploy/deploy.sh`가 Tomcat을 재시작하고 확인합니다. 확인에 실패하면 이전 버전으로 되돌립니다.
- 서버 최초 설정은 `deploy/server-setup.sh` 한 번으로 끝납니다. Java 21, Tomcat, Docker로 띄운 Oracle XE, DB 계정, 배포 스크립트, 80→8080 포워딩을 설치합니다.
- 자동 배포는 `db.sql`을 실행하지 않습니다. 테이블 구조를 바꾸면 서버 DB에 따로 반영해야 합니다.
- **접속 주소**
  - HTTPS: https://vscode.https.gsmsv.site (학교 서버 HTTPS 탭, 내부 포트 8080, 인증서 자동)
  - HTTP: http://service.gsmsv.site:22107 (외부 22107 → 내부 80 → Tomcat 8080)
- **현재 서버**: 2026-11-23에 새 인스턴스로 다시 설정했습니다(SSH 포트 21107, 만료 2026-11-30). 인스턴스가 만료돼 새로 만들어지면 SSH 호스트 키가 바뀌어 배포가 실패합니다. 그때는 `server-setup.sh`를 다시 실행하고, GitHub Secrets의 `DEPLOY_KNOWN_HOSTS`·`DEPLOY_PORT`를 새 값으로 등록해야 합니다.
