<%@ page language="java" contentType="text/html; charset=UTF-8"
    pageEncoding="UTF-8"%>
<%@ taglib prefix="ui" tagdir="/WEB-INF/tags/ui" %>
<%@ page import="java.util.ArrayList" %>
<%@ page import="java.util.LinkedHashMap" %>
<%@ page import="java.util.Map" %>
<%@ page import="kr.hs.gsm.test.StudentSummaryDTO" %>
<%@ page import="kr.hs.gsm.test.VolunteerDTO" %>
<%@ page import="kr.hs.gsm.test.web.ExportServlet" %>
<%@ page import="kr.hs.gsm.test.web.Html" %>
<%!
	//화면 4 반·학년 현황 / 엑셀 출력 (C-04, V-05) - 담당: 김지유
	//데이터는 HomeServlet(/teacher/status)이 UserDAO.getClassStatus() 로 조회해서 넘겨 준다.
	//화면 조각은 WEB-INF/tags/ui 컴포넌트, 스타일은 css/ui.css

	//조건 주소 (/teacher/status?...), student 가 있으면 학생 상세 패널이 열림
	static String url(String ctx, Integer grade, Integer classNo, String semester, String sort, Long student) {
		return ctx + "/teacher/status?grade=" + Html.enc(grade) + "&classNo=" + Html.enc(classNo)
				+ "&semester=" + Html.enc(semester) + "&sort=" + Html.enc(sort)
				+ (student == null ? "" : "&student=" + student);
	}

	//기준 학기부터 이전 학기 n개 (2026-2, 2026-1, 2025-2 ...)
	static ArrayList<String> semesters(String current, int n) {
		ArrayList<String> list = new ArrayList<String>();
		int year = Integer.parseInt(current.substring(0, 4));
		int term = Integer.parseInt(current.substring(5));
		for(int i = 0; i < n; i++) {
			list.add(year + "-" + term);
			if(term == 2) term = 1;
			else { term = 2; year--; }
		}
		return list;
	}

	static String studentNo(StudentSummaryDTO s) {
		return s.getGrade() + "학년 " + s.getClassNo() + "반 " + (s.getStudentNo() == null ? "-" : s.getStudentNo()) + "번";
	}

	//반별 요약 한 줄
	static class ClassRow {
		int grade, classNo, count, minutes, achieved;
	}
%>
<%
	// ① 서블릿을 거치지 않고 JSP 로 바로 들어오면 /teacher/status 로 보냄 (로그인·교사 확인과 조회는 서블릿에서)
	@SuppressWarnings("unchecked")
	ArrayList<StudentSummaryDTO> list = (ArrayList<StudentSummaryDTO>) request.getAttribute("list");
	if(list == null) {
		String qs = request.getQueryString();
		response.sendRedirect(request.getContextPath() + "/teacher/status" + (qs == null ? "" : "?" + qs));
		return;
	}
	Integer grade = (Integer) request.getAttribute("grade");
	Integer classNo = (Integer) request.getAttribute("classNo");
	String semester = (String) request.getAttribute("semester");
	String sort = (String) request.getAttribute("sort");
	StudentSummaryDTO detail = (StudentSummaryDTO) request.getAttribute("detail");
	@SuppressWarnings("unchecked")
	ArrayList<VolunteerDTO> detailRecords = (ArrayList<VolunteerDTO>) request.getAttribute("detailRecords");
	int goal = ExportServlet.VOLUNTEER_GOAL_MINUTES;
	String ctx = request.getContextPath();

	ArrayList<String> semesterList = semesters(ExportServlet.currentSemester(), 4);
	if(!semesterList.contains(semester)) semesterList.add(0, semester);

	// ② 요약 + 반별 요약
	int totalMinutes = 0, achieved = 0;
	Map<String, ClassRow> classRows = new LinkedHashMap<String, ClassRow>();
	ArrayList<StudentSummaryDTO> byClass = new ArrayList<StudentSummaryDTO>(list);
	byClass.sort((a, b) -> {
		int c = Integer.compare(a.getGrade() == null ? 0 : a.getGrade(), b.getGrade() == null ? 0 : b.getGrade());
		if(c == 0) c = Integer.compare(a.getClassNo() == null ? 0 : a.getClassNo(), b.getClassNo() == null ? 0 : b.getClassNo());
		return c;
	});
	for(StudentSummaryDTO s : byClass) {
		totalMinutes += s.getVolunteerMinutes();
		boolean ok = s.getVolunteerMinutes() >= goal;
		if(ok) achieved++;
		ClassRow row = classRows.get(s.getGrade() + "-" + s.getClassNo());
		if(row == null) {
			row = new ClassRow();
			row.grade = s.getGrade();
			row.classNo = s.getClassNo();
			classRows.put(s.getGrade() + "-" + s.getClassNo(), row);
		}
		row.count++;
		row.minutes += s.getVolunteerMinutes();
		if(ok) row.achieved++;
	}
	int behind = list.size() - achieved;
	int avgMinutes = list.isEmpty() ? 0 : Math.round((float) totalMinutes / list.size());
	boolean showClasses = classNo == null && classRows.size() > 1;

	// ③ 정렬 머리글: 봉사시간을 누르면 많은 순 ↔ 적은 순
	String timeSort = "volunteer".equals(sort) ? "volunteerAsc" : "volunteer";
	String excelUrl = ctx + "/export/classStatus.xlsx?grade=" + Html.enc(grade) + "&classNo=" + Html.enc(classNo)
			+ "&semester=" + Html.enc(semester) + "&sort=" + Html.enc(sort);
	String scope = (grade == null ? "전체 학년" : grade + "학년") + (classNo == null ? "" : " " + classNo + "반");

	// ④ 컴포넌트에 넘길 값
	request.setAttribute("pageDescription", scope + ", " + Html.semesterName(semester) + "에 승인된 봉사 시간을 학생별로 확인합니다.");
	request.setAttribute("stCount", list.size() + "명");
	request.setAttribute("stTotalHint", "봉사 합계 " + ExportServlet.formatMinutes(totalMinutes));
	request.setAttribute("stAvg", ExportServlet.formatMinutes(avgMinutes));
	request.setAttribute("stAvgHint", "기준 " + ExportServlet.formatMinutes(goal));
	request.setAttribute("stRate", Html.percent(achieved, list.size()) + "%");
	request.setAttribute("stRateHint", achieved + "명 달성");
	request.setAttribute("stBehind", behind + "명");
	request.setAttribute("stBehindHint", "20시간 미만");
	request.setAttribute("numberIcon", "number".equals(sort) ? "down" : "sort");
	request.setAttribute("timeIcon", "volunteer".equals(sort) ? "down" : "volunteerAsc".equals(sort) ? "up" : "sort");
%>
<!DOCTYPE html>
<html>
<head>
<meta charset="UTF-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>반·학년 현황 - 봉사 활동 관리 서비스</title>
<link rel="stylesheet" href="<%= ctx %>/css/ui.css">
</head>
<body>
<jsp:include page="../header.jsp" />
<jsp:include page="../nav.jsp" />

<main class="ui">
	<div class="ui-page-header">
		<ui:pageTitle section="교사" title="반·학년 현황" description="${pageDescription}"/>
		<div class="ui-page-actions">
		<form method="get" action="<%= ctx %>/teacher/status">
			<input type="hidden" name="grade" value="<%= Html.esc(grade) %>"/>
			<input type="hidden" name="classNo" value="<%= Html.esc(classNo) %>"/>
			<input type="hidden" name="sort" value="<%= Html.esc(sort) %>"/>
			<label class="sr-only" for="semester">학기</label>
			<select class="ui-select" id="semester" name="semester" onchange="this.form.submit()">
				<% for(String s : semesterList) { %>
				<option value="<%= Html.esc(s) %>"<%= s.equals(semester) ? " selected" : "" %>><%= Html.semesterName(s) %></option>
				<% } %>
			</select>
		</form>
		<a class="ui-btn ui-btn-primary" href="<%= Html.esc(excelUrl) %>"><ui:icon name="download"/>엑셀 다운로드</a>
		</div>
	</div>

	<!-- 통계 -->
	<div class="ui-stats">
		<ui:stat label="학생" value="${stCount}" hint="${stTotalHint}" icon="users" tone="brand"/>
		<ui:stat label="1인 평균" value="${stAvg}" hint="${stAvgHint}" icon="clock"/>
		<ui:stat label="기준 달성률" value="${stRate}" hint="${stRateHint}" icon="check" tone="success"/>
		<ui:stat label="미달 학생" value="${stBehind}" hint="${stBehindHint}" icon="alert" tone="danger"/>
	</div>

	<div class="<%= showClasses ? "ui-grid" : "" %>">
		<!-- 학생별 현황 -->
		<section class="ui-card" id="students">
			<div class="ui-card-header">
				<div>
					<h2>학생별 현황</h2>
					<p>행을 누르면 학생의 봉사 기록을 볼 수 있습니다.</p>
				</div>
			</div>
			<div class="ui-card-toolbar">
				<div class="ui-tabs" role="tablist" aria-label="달성 여부">
					<button type="button" class="ui-tab is-active" data-filter="all" role="tab" aria-selected="true">전체 <span class="count"><%= list.size() %></span></button>
					<button type="button" class="ui-tab" data-filter="behind" role="tab" aria-selected="false">미달 <span class="count"><%= behind %></span></button>
					<button type="button" class="ui-tab" data-filter="done" role="tab" aria-selected="false">달성 <span class="count"><%= achieved %></span></button>
				</div>
				<form class="group" method="get" action="<%= ctx %>/teacher/status">
					<input type="hidden" name="semester" value="<%= Html.esc(semester) %>"/>
					<input type="hidden" name="sort" value="<%= Html.esc(sort) %>"/>
					<select class="ui-select" name="grade" aria-label="학년" onchange="this.form.submit()">
						<option value="">전체 학년</option>
						<% for(int g = 1; g <= 3; g++) { %>
						<option value="<%= g %>"<%= grade != null && grade == g ? " selected" : "" %>><%= g %>학년</option>
						<% } %>
					</select>
					<select class="ui-select" name="classNo" aria-label="반" onchange="this.form.submit()">
						<option value="">전체 반</option>
						<% for(int c = 1; c <= 4; c++) { %>
						<option value="<%= c %>"<%= classNo != null && classNo == c ? " selected" : "" %>><%= c %>반</option>
						<% } %>
					</select>
					<div class="ui-search">
						<ui:icon name="search"/>
						<input class="ui-input" type="search" id="search" placeholder="이름 검색" aria-label="이름 검색"/>
					</div>
				</form>
			</div>

			<% if(list.isEmpty()) { %>
			<ui:empty icon="users" title="조회된 학생이 없습니다" description="학년·반 조건을 바꾸거나 명단을 먼저 등록하세요.">
				<a class="ui-btn" href="${pageContext.request.contextPath}/teacher/settings">명단 설정으로 이동</a>
			</ui:empty>
			<% } else { %>
			<div class="ui-table-wrap">
				<table class="ui-table">
					<thead>
						<tr>
							<th><a href="<%= Html.esc(url(ctx, grade, classNo, semester, "number", null)) %>">학생 <ui:icon name="${numberIcon}"/></a></th>
							<th><a href="<%= Html.esc(url(ctx, grade, classNo, semester, timeSort, null)) %>">승인 봉사시간 <ui:icon name="${timeIcon}"/></a></th>
							<th>달성률 (기준 20시간)</th>
							<th>상태</th>
							<th><span class="sr-only">상세</span></th>
						</tr>
					</thead>
					<tbody>
					<% for(StudentSummaryDTO s : list) {
						int m = s.getVolunteerMinutes();
						boolean ok = m >= goal;
						String href = url(ctx, grade, classNo, semester, sort, s.getStudentId());
						request.setAttribute("rowName", s.getName());
						request.setAttribute("rowSub", studentNo(s));
						request.setAttribute("rowTone", ok ? "success" : m == 0 ? "danger" : "");
						request.setAttribute("rowRate", ExportServlet.rate(m));
						request.setAttribute("rowBadge", ok ? "달성" : ExportServlet.formatMinutes(goal - m) + " 남음");
						request.setAttribute("rowBadgeTone", ok ? "success" : "danger");
						request.setAttribute("rowFill", ok ? "success" : "");
					%>
						<tr class="is-link<%= detail != null && detail.getStudentId() == s.getStudentId() ? " is-selected" : "" %>"
							data-status="<%= ok ? "done" : "behind" %>" data-name="<%= Html.esc(s.getName()) %>" data-href="<%= Html.esc(href) %>">
							<td><a href="<%= Html.esc(href) %>" style="text-decoration: none"><ui:person name="${rowName}" sub="${rowSub}" tone="${rowTone}"/></a></td>
							<td class="num"><b><%= ExportServlet.formatMinutes(m) %></b></td>
							<td><ui:progress percent="${rowRate}" tone="${rowFill}"/></td>
							<td><ui:badge text="${rowBadge}" tone="${rowBadgeTone}"/></td>
							<td class="chevron"><ui:icon name="chevron"/></td>
						</tr>
					<% } %>
					</tbody>
				</table>
				<div id="noMatch" hidden>
					<ui:empty icon="search" title="검색 결과가 없습니다" description="이름을 다시 확인하거나 탭을 전체로 바꿔 보세요."/>
				</div>
			</div>
			<% } %>
		</section>

		<!-- 반별 달성 (반을 고르지 않았고 2개 반 이상일 때) -->
		<% if(showClasses) { %>
		<aside class="ui-card">
			<div class="ui-card-header">
				<div>
					<h2>반별 달성</h2>
					<p>반을 누르면 그 반만 봅니다.</p>
				</div>
			</div>
			<div class="ui-card-body">
				<ul class="ui-list">
				<% for(ClassRow r : classRows.values()) {
					request.setAttribute("classRate", Html.percent(r.achieved, r.count));
					request.setAttribute("classLabel", r.achieved + "/" + r.count + "명");
				%>
					<li>
						<a href="<%= Html.esc(url(ctx, r.grade, r.classNo, semester, sort, null)) %>" style="text-decoration: none; flex: none; min-width: 84px">
							<b><%= r.grade %>학년 <%= r.classNo %>반</b><br/>
							<small class="muted">평균 <%= ExportServlet.formatMinutes(Math.round((float) r.minutes / r.count)) %></small>
						</a>
						<ui:progress percent="${classRate}" tone="success" label="${classLabel}"/>
					</li>
				<% } %>
				</ul>
			</div>
		</aside>
		<% } %>
	</div>
</main>

<!-- 학생 상세 패널 -->
<% if(detail != null) {
	int m = detail.getVolunteerMinutes();
	boolean ok = m >= goal;
	String closeUrl = url(ctx, grade, classNo, semester, sort, null);
	request.setAttribute("dName", detail.getName());
	request.setAttribute("dSub", studentNo(detail));
	request.setAttribute("dTone", ok ? "success" : "");
	request.setAttribute("dRate", ExportServlet.rate(m));
	request.setAttribute("dFill", ok ? "success" : "");
%>
<div class="ui-drawer-root">
	<a class="ui-overlay" href="<%= Html.esc(closeUrl) %>" aria-label="닫기"></a>
	<aside class="ui-drawer" role="dialog" aria-modal="true" aria-labelledby="drawerTitle">
		<div class="ui-drawer-header">
			<div id="drawerTitle"><ui:person name="${dName}" sub="${dSub}" tone="${dTone}" size="lg"/></div>
			<a class="ui-btn ui-btn-ghost ui-btn-icon" href="<%= Html.esc(closeUrl) %>" aria-label="닫기" id="drawerClose"><ui:icon name="x"/></a>
		</div>
		<div class="ui-drawer-body">
			<p class="muted" style="margin: 0 0 6px"><%= Html.semesterName(semester) %> 승인 봉사시간</p>
			<div class="num" style="font-size: 30px; font-weight: 700; letter-spacing: -0.02em"><%= ExportServlet.formatMinutes(m) %> <span class="muted" style="font-size: 16px; font-weight: 500">/ 20시간</span></div>
			<div style="margin: 10px 0 28px"><ui:progress percent="${dRate}" tone="${dFill}"/></div>

			<h3 style="font-size: 15px; margin: 0 0 4px">이번 학기 봉사 기록</h3>
			<% if(detailRecords == null || detailRecords.isEmpty()) { %>
			<ui:empty icon="inbox" title="기록이 없습니다" description="이번 학기에 등록한 봉사가 없습니다."/>
			<% } else { %>
			<ul class="ui-list">
				<% for(VolunteerDTO v : detailRecords) {
					request.setAttribute("vStatus", Html.statusName(v.getStatus()));
					request.setAttribute("vTone", Html.statusTone(v.getStatus()));
				%>
				<li>
					<div style="min-width: 0">
						<b style="display: block; overflow: hidden; text-overflow: ellipsis; white-space: nowrap"><%= Html.esc(v.getOrg()) %></b>
						<small class="muted num"><%= Html.esc(v.getVolDate()) %>, <%= ExportServlet.formatMinutes(v.getMinutes()) %></small>
						<% if("REJECTED".equals(v.getStatus()) && v.getRejectReason() != null) { %>
						<small style="display: block; color: var(--danger-700)">반려 사유: <%= Html.esc(v.getRejectReason()) %></small>
						<% } %>
					</div>
					<ui:badge text="${vStatus}" tone="${vTone}"/>
				</li>
				<% } %>
			</ul>
			<% } %>
		</div>
		<div class="ui-drawer-footer">
			<a class="ui-btn" href="<%= Html.esc(closeUrl) %>">닫기</a>
			<a class="ui-btn ui-btn-primary" href="<%= ctx %>/teacher/volunteerInbox.jsp?status=SUBMITTED">승인함 열기</a>
		</div>
	</aside>
</div>
<% } %>

<jsp:include page="../footer.jsp" />

<script>
	(function() {
		var rows = document.querySelectorAll("#students tbody tr");
		var tabs = document.querySelectorAll("#students .ui-tab");
		var search = document.getElementById("search");
		var filter = "all";

		//탭 + 이름 검색 (화면 안에서 바로 거름)
		function apply() {
			var key = search ? search.value.trim() : "", shown = 0;
			rows.forEach(function(r) {
				var hit = (filter === "all" || r.getAttribute("data-status") === filter)
						&& (key === "" || r.getAttribute("data-name").indexOf(key) >= 0);
				r.hidden = !hit;
				if(hit) shown++;
			});
			var none = document.getElementById("noMatch");
			if(none) none.hidden = shown > 0;
		}
		tabs.forEach(function(t) {
			t.addEventListener("click", function() {
				tabs.forEach(function(x) { x.classList.remove("is-active"); x.setAttribute("aria-selected", "false"); });
				t.classList.add("is-active");
				t.setAttribute("aria-selected", "true");
				filter = t.getAttribute("data-filter");
				apply();
			});
		});
		if(search) {
			search.addEventListener("input", apply);
			search.addEventListener("keydown", function(e) { if(e.key === "Enter") e.preventDefault(); });
		}

		//행 아무 곳이나 누르면 학생 상세
		rows.forEach(function(r) {
			r.addEventListener("click", function(e) { if(!e.target.closest("a")) location.href = r.getAttribute("data-href"); });
		});

		//Esc 로 상세 닫기
		var close = document.getElementById("drawerClose");
		if(close) {
			close.focus();
			document.addEventListener("keydown", function(e) { if(e.key === "Escape") location.href = close.getAttribute("href"); });
		}
	})();
</script>
</body>
</html>
