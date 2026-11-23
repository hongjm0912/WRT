<%@ page language="java" contentType="text/html; charset=UTF-8"
    pageEncoding="UTF-8"%>
<%@ page import="java.util.ArrayList" %>
<%@ page import="kr.hs.gsm.test.UserDTO" %>
<%@ page import="kr.hs.gsm.test.VolunteerDAO" %>
<%@ page import="kr.hs.gsm.test.VolunteerDTO" %>
<%@ page import="kr.hs.gsm.test.VolunteerSearchDTO" %>
<%@ page import="kr.hs.gsm.test.api.ApiServlet" %>
<%@ page import="kr.hs.gsm.test.web.ExportServlet" %>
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
<html>
<head>
<meta charset="UTF-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>학생 홈</title>
<style>
	.home { max-width: 480px; margin: 0 auto; }
	.ring { width: 200px; height: 200px; margin: 20px auto; border-radius: 50%;
		background: conic-gradient(#2563eb <%= ringRate * 3.6 %>deg, #e5e7eb 0); position: relative; }
	.ring-inner { position: absolute; top: 18px; left: 18px; right: 18px; bottom: 18px; background: #fff;
		border-radius: 50%; display: flex; flex-direction: column; align-items: center; justify-content: center; }
	.ring-inner .rate { font-size: 30px; font-weight: bold; color: #2563eb; }
	.ring-inner .time { font-size: 14px; color: #444; margin-top: 4px; }
	.home table { width: 100%; border-collapse: collapse; }
	.home th, .home td { border-bottom: 1px solid #eee; padding: 8px 6px; text-align: left; font-size: 14px; }
	.st-APPROVED { color: #15803d; } .st-REJECTED { color: #b91c1c; } .st-SUBMITTED { color: #b45309; } .st-DRAFT { color: #6b7280; }
	.empty { text-align: center; color: #888; padding: 20px 0; }
</style>
</head>
<body>
<jsp:include page="../header.jsp" />
<jsp:include page="../nav.jsp" />

<section class="wrt-content">
	<div class="home">
		<form method="get" action="home.jsp" style="text-align:right;">
			<select name="semester" onchange="this.form.submit()">
<% for(String opt : semesters) { %>
				<option value="<%= esc(opt) %>"<%= opt.equals(semester) ? " selected" : "" %>><%= esc(semesterLabel(opt)) %></option>
<% } %>
			</select>
		</form>

		<h3 style="text-align:center;"><%= esc(loginUser.getName()) %>님의 봉사 달성률</h3>
		<div class="ring">
			<div class="ring-inner">
				<span class="rate"><%= rate %>%</span>
				<span class="time"><%= ExportServlet.formatMinutes(totalMinutes) %> / <%= ExportServlet.formatMinutes(ExportServlet.VOLUNTEER_GOAL_MINUTES) %></span>
			</div>
		</div>

		<h3>최근 기록</h3>
		<table>
			<tr><th>날짜</th><th>구분</th><th>내용</th></tr>
<% if(recent.isEmpty()) { %>
			<tr><td colspan="3" class="empty">아직 봉사 기록이 없습니다. <a href="<%= ctx %>/student/volunteerForm.jsp">봉사 등록하기</a></td></tr>
<% } else {
	for(VolunteerDTO v : recent) { %>
			<tr>
				<td><%= esc(v.getVolDate()) %></td>
				<td class="st-<%= esc(v.getStatus()) %>"><%= esc(statusName(v.getStatus())) %></td>
				<td><a href="<%= ctx %>/student/myVolunteers.jsp"><%= esc(v.getOrg()) %></a> (<%= ExportServlet.formatMinutes(v.getMinutes()) %>)</td>
			</tr>
<%	}
} %>
		</table>
	</div>
</section>

<jsp:include page="../footer.jsp" />
</body>
</html>
