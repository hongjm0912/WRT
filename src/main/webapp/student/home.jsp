<%@ page language="java" contentType="text/html; charset=UTF-8"
    pageEncoding="UTF-8"%>
<%@ taglib prefix="ui" tagdir="/WEB-INF/tags/ui" %>
<%@ page import="java.util.ArrayList" %>
<%@ page import="kr.hs.gsm.test.UserDTO" %>
<%@ page import="kr.hs.gsm.test.VolunteerDAO" %>
<%@ page import="kr.hs.gsm.test.VolunteerDTO" %>
<%@ page import="kr.hs.gsm.test.VolunteerSearchDTO" %>
<%@ page import="kr.hs.gsm.test.api.ApiServlet" %>
<%@ page import="kr.hs.gsm.test.web.ExportServlet" %>
<%@ page import="kr.hs.gsm.test.web.Html" %>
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

	// ③ 승인 봉사 누적(해당 학기) = SUM(MINUTES) WHERE STATUS='APPROVED'
	VolunteerDAO dao = new VolunteerDAO();
	VolunteerSearchDTO search = new VolunteerSearchDTO();
	search.setStudentId(loginUser.getId());
	search.setStatus("APPROVED");
	search.setFrom(semesterFrom(semester));
	search.setTo(semesterTo(semester));
	int totalMinutes = 0;
	for(VolunteerDTO v : dao.getVolunteerList(search)) totalMinutes += v.getMinutes();

	double rate = ExportServlet.rate(totalMinutes);
	double ringRate = Math.min(rate, 100.0);

	// ④ 최근 기록 5건 (전체 상태, 봉사일 최신순)
	VolunteerSearchDTO recentSearch = new VolunteerSearchDTO();
	recentSearch.setStudentId(loginUser.getId());
	ArrayList<VolunteerDTO> all = dao.getVolunteerList(recentSearch);
	java.util.List<VolunteerDTO> recent = all.subList(0, Math.min(5, all.size()));
	String ctx = request.getContextPath();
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
			<h1><%= esc(loginUser.getName()) %>님의 봉사 달성률</h1>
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

	<div class="home-grid">
		<!-- 달성률 -->
		<section class="ui-card ring-card">
			<h2><%= esc(semesterLabel(semester)) %></h2>
			<div class="ring<%= rate >= 100 ? " is-done" : "" %>" style="--deg: <%= ringRate * 3.6 %>deg">
				<div class="ring-inner">
					<span class="rate"><%= rate %>%</span>
					<span class="time"><%= ExportServlet.formatMinutes(totalMinutes) %> / <%= ExportServlet.formatMinutes(ExportServlet.VOLUNTEER_GOAL_MINUTES) %></span>
				</div>
			</div>
			<% if(totalMinutes >= ExportServlet.VOLUNTEER_GOAL_MINUTES) { %>
			<ui:badge text="기준 시간 달성" tone="success"/>
			<% } else { %>
			<ui:badge text='<%= ExportServlet.formatMinutes(ExportServlet.VOLUNTEER_GOAL_MINUTES - totalMinutes) + " 남음" %>' tone="brand"/>
			<% } %>
		</section>

		<!-- 최근 기록 -->
		<section class="ui-card">
			<div class="ui-card-header">
				<h2>최근 기록</h2>
				<a class="ui-link" href="<%= ctx %>/student/myVolunteers.jsp">전체 보기</a>
			</div>
<% if(recent.isEmpty()) { %>
			<ui:empty icon="inbox" title="아직 봉사 기록이 없습니다" description="봉사를 다녀왔다면 첫 기록을 등록해 보세요.">
				<a class="ui-btn" href="${pageContext.request.contextPath}/student/volunteerForm.jsp">봉사 등록하기</a>
			</ui:empty>
<% } else { %>
			<div class="ui-table-wrap">
			<table class="ui-table is-stack">
				<thead><tr><th>날짜</th><th>내용</th><th>시간</th><th>구분</th></tr></thead>
				<tbody>
<%	for(VolunteerDTO v : recent) { %>
				<tr>
					<td class="num muted"><%= esc(v.getVolDate()) %></td>
					<td class="main"><a href="<%= ctx %>/student/myVolunteers.jsp" style="text-decoration: none"><b><%= esc(v.getOrg()) %></b></a></td>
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
