<%@ page language="java" contentType="text/html; charset=UTF-8"
    pageEncoding="UTF-8"%>
<%@ taglib prefix="ui" tagdir="/WEB-INF/tags/ui" %>
<%@ page import="java.util.ArrayList" %>
<%@ page import="java.util.List" %>
<%@ page import="kr.hs.gsm.test.UserDTO" %>
<%@ page import="kr.hs.gsm.test.VolunteerDAO" %>
<%@ page import="kr.hs.gsm.test.VolunteerDTO" %>
<%@ page import="kr.hs.gsm.test.VolunteerSearchDTO" %>
<%@ page import="kr.hs.gsm.test.api.ApiServlet" %>
<%@ page import="kr.hs.gsm.test.web.ExportServlet" %>
<%@ page import="kr.hs.gsm.test.web.Html" %>
<%@ page import="kr.hs.gsm.test.web.StudentNews" %>
<%!
	//화면 3 학생 홈 (C-01, V-03) - 담당: 류수연
	static String esc(Object value) {
		if(value == null) return "";
		return value.toString().replace("&", "&amp;").replace("<", "&lt;").replace(">", "&gt;")
				.replace("\"", "&quot;").replace("'", "&#39;");
	}

	//상태 코드 치환
	static String statusName(String status) {
		if("DRAFT".equals(status)) return "임시저장";
		if("SUBMITTED".equals(status)) return "제출됨";
		if("APPROVED".equals(status)) return "승인";
		if("REJECTED".equals(status)) return "반려";
		return status;
	}

	//학기 "2026-2" → 봉사일 시작·끝 (끝은 포함)
	static String semesterFrom(String semester) {
		int year = Integer.parseInt(semester.substring(0, 4));
		return semester.endsWith("-1") ? year + "-03-01" : year + "-09-01";
	}

	static String semesterTo(String semester) {
		int year = Integer.parseInt(semester.substring(0, 4));
		return semester.endsWith("-1") ? year + "-08-31" : java.time.YearMonth.of(year + 1, 2).atEndOfMonth().toString();
	}

	static String semesterLabel(String semester) {
		return semester.substring(0, 4) + "년 " + semester.substring(5) + "학기";
	}
%>
<%
	// ① 로그인·역할 확인 (학생만)
	UserDTO loginUser = (UserDTO) session.getAttribute(ApiServlet.SESSION_USER);
	if(loginUser == null || !ApiServlet.ROLE_STUDENT.equals(loginUser.getRole())) {
		response.sendRedirect(request.getContextPath() + "/login.jsp");
		return;
	}
	request.setCharacterEncoding("UTF-8");

	// ② 학기 필터 (기본: 현재 학기)
	String current = ExportServlet.currentSemester();
	String semester = request.getParameter("semester");
	if(semester == null || !semester.matches("\\d{4}-[12]")) semester = current;

	//선택지: 현재 학기부터 과거 4개 학기
	ArrayList<String> semesters = new ArrayList<String>();
	int y = Integer.parseInt(current.substring(0, 4));
	int s = Integer.parseInt(current.substring(5));
	for(int i = 0; i < 4; i++) {
		semesters.add(y + "-" + s);
		if(s == 1) { y--; s = 2; } else { s = 1; }
	}
	if(!semesters.contains(semester)) semesters.add(0, semester);

	// ③ 내 봉사 기록 전체 (봉사일 최신순) - 학기 집계·알림·최근 기록에 같이 사용
	VolunteerDAO dao = new VolunteerDAO();
	VolunteerSearchDTO mine = new VolunteerSearchDTO();
	mine.setStudentId(loginUser.getId());
	ArrayList<VolunteerDTO> all = dao.getVolunteerList(mine);

	// ④ 학기 안 승인 시간 합계와 월별 합계 (3~8월 1학기, 9월~다음 해 2월 2학기)
	String from = semesterFrom(semester), to = semesterTo(semester);
	int[] months = semester.endsWith("-1") ? new int[]{3, 4, 5, 6, 7, 8} : new int[]{9, 10, 11, 12, 1, 2};
	int[] monthMinutes = new int[6];
	int totalMinutes = 0, approvedCount = 0;
	for(VolunteerDTO v : all) {
		if(!"APPROVED".equals(v.getStatus()) || v.getVolDate().compareTo(from) < 0 || v.getVolDate().compareTo(to) > 0) continue;
		totalMinutes += v.getMinutes();
		approvedCount++;
		int month = Integer.parseInt(v.getVolDate().substring(5, 7));
		for(int i = 0; i < 6; i++) if(months[i] == month) monthMinutes[i] += v.getMinutes();
	}
	double rate = ExportServlet.rate(totalMinutes);
	boolean done = totalMinutes >= ExportServlet.VOLUNTEER_GOAL_MINUTES;

	// ⑤ 처리가 필요한 기록 (학기와 상관없이): 확인 대기, 반려, 임시저장
	int waitCount = 0, waitMinutes = 0, rejectCount = 0, draftCount = 0;
	VolunteerDTO lastRejected = null, lastDraft = null;
	for(VolunteerDTO v : all) {
		if("SUBMITTED".equals(v.getStatus())) { waitCount++; waitMinutes += v.getMinutes(); }
		else if("REJECTED".equals(v.getStatus())) { rejectCount++; if(lastRejected == null) lastRejected = v; }
		else if("DRAFT".equals(v.getStatus())) { draftCount++; if(lastDraft == null) lastDraft = v; }
	}

	// ⑥ 막대그래프 눈금 (세로 3등분, 최소 3시간)
	int maxMonth = 0;
	for(int m : monthMinutes) maxMonth = Math.max(maxMonth, m);
	int axis = Math.max(3, (int) Math.ceil(maxMonth / 60.0 / 3) * 3);

	// ⑦ 최근 기록 5건
	List<VolunteerDTO> recent = all.subList(0, Math.min(5, all.size()));
	String ctx = request.getContextPath();

	// ⑧ 새 소식: 마지막으로 확인한 뒤 승인·반려된 기록 (확인 시각은 쿠키)
	String cookieName = "newsSeen" + loginUser.getId();
	String cookieSeen = null;
	if(request.getCookies() != null) {
		for(jakarta.servlet.http.Cookie c : request.getCookies()) if(cookieName.equals(c.getName())) cookieSeen = c.getValue();
	}
	List<VolunteerDTO> news = StudentNews.since(all, StudentNews.seenFrom(cookieSeen, java.time.LocalDateTime.now()));
	if("POST".equals(request.getMethod()) && "seen".equals(request.getParameter("action"))) {
		String value = StudentNews.cookieValue(news);
		if(value != null) {
			jakarta.servlet.http.Cookie seen = new jakarta.servlet.http.Cookie(cookieName, value);
			seen.setMaxAge(60 * 60 * 24 * 365);
			seen.setPath(ctx.isEmpty() ? "/" : ctx);
			seen.setHttpOnly(true);
			seen.setAttribute("SameSite", "Lax");
			response.addCookie(seen);
		}
		response.sendRedirect(ctx + "/student/home.jsp");
		return;
	}
%>
<!DOCTYPE html>
<html lang="ko">
<head>
<meta charset="UTF-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>학생 홈 - 봉사 활동 관리 서비스</title>
<link rel="stylesheet" href="<%= ctx %>/css/ui.css">
</head>
<body>
<jsp:include page="../header.jsp" />
<jsp:include page="../nav.jsp" />

<main class="ui">
	<div class="ui-page-header">
		<div>
			<h1><%= esc(loginUser.getName()) %>님의 봉사 현황</h1>
			<p>선생님이 승인한 봉사 시간만 합산합니다.</p>
		</div>
		<div class="ui-page-actions">
			<form method="get" action="home.jsp">
				<label class="sr-only" for="semester">학기</label>
				<select class="ui-select" id="semester" name="semester" onchange="this.form.submit()">
<% for(String opt : semesters) { %>
					<option value="<%= esc(opt) %>"<%= opt.equals(semester) ? " selected" : "" %>><%= esc(semesterLabel(opt)) %></option>
<% } %>
				</select>
			</form>
			<a class="ui-btn ui-btn-primary" href="<%= ctx %>/student/volunteerForm.jsp"><ui:icon name="plus"/>봉사 등록</a>
		</div>
	</div>

<% if(lastRejected != null && !news.contains(lastRejected)) { %>
	<div class="ui-alert danger" role="alert">
		<ui:icon name="alert"/>
		<div>
			<b>반려된 기록이 <%= rejectCount %>건 있습니다</b>
			<%= esc(lastRejected.getOrg()) %>(<%= esc(lastRejected.getVolDate()) %>): <%= esc(lastRejected.getRejectReason()) %>
			<div class="actions"><a class="ui-btn ui-btn-sm" href="<%= ctx %>/student/volunteerForm.jsp?copy=<%= lastRejected.getId() %>">새로 작성해 다시 제출</a></div>
		</div>
	</div>
<% } %>
<% if(lastDraft != null) { %>
	<div class="ui-alert warning">
		<ui:icon name="file"/>
		<div>
			<b>작성 중인 기록이 <%= draftCount %>건 있습니다</b>
			<%= esc(lastDraft.getOrg()) %>(<%= esc(lastDraft.getVolDate()) %>)을 이어서 작성하고 제출하세요.
			<div class="actions"><a class="ui-btn ui-btn-sm" href="<%= ctx %>/student/volunteerForm.jsp?id=<%= lastDraft.getId() %>">이어서 작성</a></div>
		</div>
	</div>
<% } %>

<% if(!news.isEmpty()) { %>
	<section class="ui-card" style="margin-bottom: 20px">
		<div class="ui-card-header">
			<div>
				<h2>새 소식 <span class="ui-badge brand"><%= news.size() %></span></h2>
				<p>마지막으로 확인한 뒤에 처리된 기록입니다.</p>
			</div>
			<form method="post" action="home.jsp">
				<input type="hidden" name="action" value="seen"/>
				<button class="ui-btn ui-btn-sm" type="submit">모두 확인</button>
			</form>
		</div>
		<div class="ui-card-body">
			<ul class="ui-list">
<%	for(VolunteerDTO v : news.subList(0, Math.min(5, news.size()))) { %>
				<li>
					<span class="list-who"><b><%= esc(v.getOrg()) %></b><small><%= "REJECTED".equals(v.getStatus()) ? "반려 사유: " + esc(v.getRejectReason()) : esc(v.getVolDate()) + " · " + ExportServlet.formatMinutes(v.getMinutes()) %></small></span>
					<span class="news-end">
<%		if("REJECTED".equals(v.getStatus())) { %>
						<a class="ui-btn ui-btn-sm" href="<%= ctx %>/student/volunteerForm.jsp?copy=<%= v.getId() %>">다시 제출</a>
<%		} %>
						<ui:badge text='<%= statusName(v.getStatus()) %>' tone='<%= Html.statusTone(v.getStatus()) %>'/>
					</span>
				</li>
<%	} %>
			</ul>
		</div>
	</section>
<% } %>

<% if(done) { %>
	<div class="ui-alert success has-mascot">
		<ui:mascot size="48"/>
		<div>
			<b>목표 달성</b>
			이번 학기 <%= ExportServlet.formatMinutes(ExportServlet.VOLUNTEER_GOAL_MINUTES) %>를 모두 채웠습니다.
		</div>
	</div>
<% } %>

	<div class="ui-stats">
		<ui:stat label="승인된 시간" value='<%= ExportServlet.formatMinutes(totalMinutes) %>' hint='<%= "승인 " + approvedCount + "건" %>' icon="check" tone="success"/>
		<div class="ui-card ui-stat">
			<div class="ui-stat-top">
				<span class="ui-stat-label">달성률</span>
				<span class="ui-stat-icon brand"><svg class="icon" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M5 19V9m7 10V5m7 14v-7"/></svg></span>
			</div>
			<div class="ui-stat-value"><%= rate %>%</div>
			<div class="ui-progress" role="progressbar" aria-valuemin="0" aria-valuemax="100" aria-valuenow="<%= Math.min(rate, 100) %>" style="margin-top: 10px">
				<span class="ui-progress-track"><span class="ui-progress-fill<%= done ? " is-done" : "" %>" style="width: <%= Math.min(rate, 100) %>%"></span></span>
				<span class="ui-progress-label"><%= ExportServlet.formatMinutes(ExportServlet.VOLUNTEER_GOAL_MINUTES) %></span>
			</div>
		</div>
		<ui:stat label="확인 대기" value='<%= waitCount + "건" %>' hint='<%= waitCount == 0 ? "대기 중인 기록 없음" : ExportServlet.formatMinutes(waitMinutes) %>' icon="clock"/>
		<ui:stat label="반려" value='<%= rejectCount + "건" %>' hint='<%= rejectCount == 0 ? "반려된 기록 없음" : "다시 작성 필요" %>' icon="alert" tone="danger"/>
	</div>

	<div class="home-grid">
		<section class="ui-card">
			<div class="ui-card-header">
				<div>
					<h2>월별 봉사 시간</h2>
					<p><%= esc(semesterLabel(semester)) %> · 승인된 시간 기준</p>
				</div>
			</div>
			<div class="ui-card-body">
				<svg class="home-chart" viewBox="0 0 440 170" role="img" aria-label="월별 봉사 시간">
					<g stroke="#e4e7ec" stroke-width="1"><path d="M36 20h400M36 60h400M36 100h400M36 140h400"/></g>
					<g fill="#98a2b3" font-size="11" text-anchor="end">
						<text x="28" y="24"><%= axis %>시간</text><text x="28" y="64"><%= axis * 2 / 3 %>시간</text><text x="28" y="104"><%= axis / 3 %>시간</text><text x="28" y="144">0</text>
					</g>
<% for(int i = 0; i < 6; i++) {
	double hours = monthMinutes[i] / 60.0;
	double h = hours / axis * 120;
	int x = 56 + i * 76; %>
					<text x="<%= x + 18 %>" y="160" fill="#667085" font-size="12" text-anchor="middle"><%= months[i] %>월</text>
<%	if(monthMinutes[i] > 0) { %>
					<rect x="<%= x %>" y="<%= 140 - h %>" width="36" height="<%= h %>" rx="4" fill="#2563eb"/>
					<text x="<%= x + 18 %>" y="<%= 140 - h - 8 %>" fill="#344054" font-size="12" font-weight="700" text-anchor="middle"><%= hours == Math.floor(hours) ? String.valueOf((int) hours) : String.format(java.util.Locale.US, "%.1f", hours) %>시간</text>
<%	}
} %>
				</svg>
			</div>
		</section>

		<section class="ui-card">
			<div class="ui-card-header">
				<h2>최근 기록</h2>
				<a class="ui-link" href="<%= ctx %>/student/myVolunteers.jsp">전체 보기</a>
			</div>
<% if(recent.isEmpty()) { %>
			<ui:empty icon="inbox" mascot="true" title="아직 봉사 기록이 없습니다" description="봉사를 다녀왔다면 첫 기록을 등록해 보세요.">
				<a class="ui-btn" href="${pageContext.request.contextPath}/student/volunteerForm.jsp">봉사 등록하기</a>
			</ui:empty>
<% } else { %>
			<div class="ui-table-wrap">
			<table class="ui-table is-stack">
				<thead><tr><th>날짜</th><th>기관</th><th>시간</th><th>상태</th></tr></thead>
				<tbody>
<%	for(VolunteerDTO v : recent) { %>
				<tr>
					<td class="num muted"><%= esc(v.getVolDate()) %></td>
					<td class="main"><a href="<%= ctx %>/student/volunteerForm.jsp?id=<%= v.getId() %>" style="text-decoration: none"><b><%= esc(v.getOrg()) %></b></a></td>
					<td class="num"><%= ExportServlet.formatMinutes(v.getMinutes()) %></td>
					<td class="state"><ui:badge text='<%= statusName(v.getStatus()) %>' tone='<%= Html.statusTone(v.getStatus()) %>'/></td>
				</tr>
<%	} %>
				</tbody>
			</table>
			</div>
<% } %>
		</section>
	</div>
</main>

<jsp:include page="../footer.jsp" />
</body>
</html>
