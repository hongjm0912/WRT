<%@ page language="java" contentType="text/html; charset=UTF-8"
    pageEncoding="UTF-8"%>
<%@ taglib prefix="ui" tagdir="/WEB-INF/tags/ui" %>
<%@ page import="kr.hs.gsm.test.StudentSummaryDTO" %>
<%@ page import="kr.hs.gsm.test.VolunteerDTO" %>
<%@ page import="kr.hs.gsm.test.web.ExportServlet" %>
<%@ page import="kr.hs.gsm.test.web.Html" %>
<%@ page import="kr.hs.gsm.test.web.TeacherDashboard" %>
<%
	//교사 홈 - 데이터는 HomeServlet(/teacher/home)이 조회해서 넘겨 준다. - 담당: 류수연
	TeacherDashboard d = (TeacherDashboard) request.getAttribute("dashboard");
	if(d == null) {
		response.sendRedirect(request.getContextPath() + "/teacher/home");
		return;
	}
	String semester = (String) request.getAttribute("semester");
	String ctx = request.getContextPath();
%>
<!DOCTYPE html>
<html lang="ko">
<head>
<meta charset="UTF-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>교사 홈 - 봉사 활동 관리 서비스</title>
<link rel="stylesheet" href="<%= ctx %>/css/ui.css">
</head>
<body>
<jsp:include page="../header.jsp" />
<jsp:include page="../nav.jsp" />

<main class="ui">
	<div class="ui-page-header">
		<div>
			<h1>오늘 확인할 일</h1>
			<p><%= Html.esc(Html.semesterName(semester)) %> · 달성률은 승인된 시간 기준입니다.</p>
		</div>
		<div class="ui-page-actions">
			<a class="ui-btn ui-btn-primary" href="<%= ctx %>/teacher/volunteerInbox.jsp">승인함 열기</a>
		</div>
	</div>

	<div class="ui-stats">
		<ui:stat label="승인 대기" value='<%= d.getPendingCount() + "건" %>' hint='<%= d.getOldestPendingDays() < 0 ? "밀린 건 없음" : d.getOldestPendingDays() == 0 ? "오늘 들어온 건" : "가장 오래된 건 " + d.getOldestPendingDays() + "일 전" %>' icon="clock" tone="brand"/>
		<ui:stat label="이번 주 등록" value='<%= d.getWeekCount() + "건" %>' hint="임시저장은 제외" icon="inbox"/>
		<ui:stat label="목표 달성" value='<%= d.getAchievedCount() + "명" %>' hint='<%= "전체 " + d.getStudentCount() + "명 중" %>' icon="check" tone="success"/>
		<ui:stat label="10시간 미만" value='<%= d.getLowCount() + "명" %>' hint="챙겨 볼 학생" icon="alert" tone="danger"/>
	</div>

	<div class="home-grid">
		<section class="ui-card">
			<div class="ui-card-header"><h2>반별 평균 달성률</h2><a class="ui-link" href="<%= ctx %>/teacher/status">반 현황</a></div>
			<div class="ui-card-body">
<% if(d.getClasses().isEmpty()) { %>
				<ui:empty icon="users" title="등록된 학생이 없습니다" description="명단 설정에서 학생을 등록하면 여기에 반별 현황이 나옵니다."/>
<% } else { %>
				<ul class="ui-list">
<%	for(TeacherDashboard.ClassRow c : d.getClasses()) { %>
					<li>
						<span class="list-who"><b><%= Html.esc(c.getLabel()) %></b><small>학생 <%= c.getStudents() %>명</small></span>
						<div class="ui-progress"><span class="ui-progress-track"><span class="ui-progress-fill" style="width: <%= c.getRate() %>%"></span></span><span class="ui-progress-label"><%= c.getRate() %>%</span></div>
					</li>
<%	} %>
				</ul>
<% } %>
			</div>
		</section>

		<section class="ui-card">
			<div class="ui-card-header"><h2>시간이 부족한 학생</h2><a class="ui-link" href="<%= ctx %>/teacher/status?sort=volunteerAsc">전체 보기</a></div>
			<div class="ui-card-body">
<% if(d.getLowest().isEmpty()) { %>
				<ui:empty icon="check" title="모든 학생이 목표를 달성했습니다"/>
<% } else { %>
				<ul class="ui-list">
<%	for(StudentSummaryDTO s : d.getLowest()) { %>
					<li>
						<span class="list-who"><b><%= Html.esc(s.getName()) %></b><small><%= s.getGrade() == null || s.getClassNo() == null ? "반 정보 없음" : s.getGrade() + "학년 " + s.getClassNo() + "반" + (s.getStudentNo() == null ? "" : " " + s.getStudentNo() + "번") %></small></span>
						<span class="ui-badge"><%= ExportServlet.formatMinutes(s.getVolunteerMinutes()) %></span>
					</li>
<%	} %>
				</ul>
<% } %>
			</div>
		</section>
	</div>

	<section class="ui-card" style="margin-top: 20px">
		<div class="ui-card-header"><h2>최근 제출 (승인 대기)</h2><a class="ui-link" href="<%= ctx %>/teacher/volunteerInbox.jsp">승인함</a></div>
<% if(d.getRecent().isEmpty()) { %>
		<ui:empty icon="inbox" title="대기 중인 제출이 없습니다"/>
<% } else { %>
		<div class="ui-table-wrap">
			<table class="ui-table">
				<thead><tr><th>등록일</th><th>학생</th><th>기관</th><th>시간</th></tr></thead>
				<tbody>
<%	for(VolunteerDTO v : d.getRecent()) { %>
				<tr>
					<td class="num muted"><%= Html.esc(v.getCreatedAt() == null ? "" : v.getCreatedAt().substring(0, Math.min(10, v.getCreatedAt().length()))) %></td>
					<td><b><%= Html.esc(v.getStudentName()) %></b></td>
					<td><%= Html.esc(v.getOrg()) %></td>
					<td class="num"><%= ExportServlet.formatMinutes(v.getMinutes()) %></td>
				</tr>
<%	} %>
				</tbody>
			</table>
		</div>
<% } %>
	</section>
</main>

<jsp:include page="../footer.jsp" />
</body>
</html>
