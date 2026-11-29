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
	//화면 1-2 내 봉사 내역 (V-01 목록) - 담당: 김민아
	static final String[] TABS = {"", "DRAFT", "SUBMITTED", "APPROVED", "REJECTED"};	//"" = 전체

	static String esc(Object value) {
		if(value == null) return "";
		return value.toString().replace("&", "&amp;").replace("<", "&lt;").replace(">", "&gt;")
				.replace("\"", "&quot;").replace("'", "&#39;");
	}

	//상태 코드 치환
	static String statusName(String status) {
		if(status == null || status.isEmpty()) return "전체";
		if("DRAFT".equals(status)) return "임시저장";
		if("SUBMITTED".equals(status)) return "제출됨";
		if("APPROVED".equals(status)) return "승인";
		if("REJECTED".equals(status)) return "반려";
		return status;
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

	// ② 내 봉사 기록 전체 조회 (SELECT ... WHERE v.student_id = ?) → 탭별 건수와 목록을 나눔
	VolunteerSearchDTO search = new VolunteerSearchDTO();
	search.setStudentId(loginUser.getId());
	ArrayList<VolunteerDTO> all = new VolunteerDAO().getVolunteerList(search);

	String status = request.getParameter("status");
	if(status == null || !status.matches("DRAFT|SUBMITTED|APPROVED|REJECTED")) status = "";

	int[] counts = new int[TABS.length];
	int approvedMinutes = 0;	//승인 건만 누적 (규칙 1)
	ArrayList<VolunteerDTO> list = new ArrayList<VolunteerDTO>();
	for(VolunteerDTO v : all) {
		counts[0]++;
		for(int i = 1; i < TABS.length; i++) if(TABS[i].equals(v.getStatus())) counts[i]++;
		if("APPROVED".equals(v.getStatus())) approvedMinutes += v.getMinutes();
		if(status.isEmpty() || status.equals(v.getStatus())) list.add(v);
	}

	// ③ 처리 결과 메시지 (volunteerForm.jsp 에서 redirect)
	String done = request.getParameter("done");
	String msg = "";
	if("submitted".equals(done)) msg = "제출되었습니다. 선생님이 승인하면 누적 시간에 반영됩니다.";
	if("deleted".equals(done)) msg = "임시저장한 기록을 삭제했습니다.";
%>
<!DOCTYPE html>
<html lang="ko">
<head>
<meta charset="UTF-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>내 봉사 내역 - 봉사 활동 관리 서비스</title>
<link rel="stylesheet" href="<%= request.getContextPath() %>/css/ui.css">
</head>
<body>
<jsp:include page="../header.jsp" />
<jsp:include page="../nav.jsp" />

<main class="ui">
	<div class="ui-page-header">
		<div>
			<h1>내 봉사 내역</h1>
			<p>승인 누적 <b><%= ExportServlet.formatMinutes(approvedMinutes) %></b></p>
		</div>
		<div class="ui-page-actions">
			<a class="ui-btn ui-btn-primary" href="volunteerForm.jsp"><ui:icon name="plus"/>봉사 등록</a>
		</div>
	</div>
	<% if(!msg.isEmpty()) { %><div class="ui-alert success" role="status"><ui:icon name="check"/><div><%= esc(msg) %></div></div><% } %>

	<section class="ui-card">
		<!-- 상태 탭 -->
		<div class="ui-card-toolbar" style="border-top: none">
			<div class="ui-tabs">
			<% for(int i = 0; i < TABS.length; i++) { %>
				<a href="myVolunteers.jsp<%= TABS[i].isEmpty() ? "" : "?status=" + TABS[i] %>" class="ui-tab<%= TABS[i].equals(status) ? " is-active" : "" %>"><%= statusName(TABS[i]) %> <span class="count"><%= counts[i] %></span></a>
			<% } %>
			</div>
		</div>

		<% if(list.isEmpty()) { %>
		<ui:empty icon="inbox" title="봉사 기록이 없습니다" description="봉사를 등록하면 여기에서 승인 상태를 확인할 수 있습니다."/>
		<% } else { %>
		<div class="ui-table-wrap">
		<table class="ui-table is-stack">
			<thead>
			<tr>
				<th>활동일</th>
				<th>기관명</th>
				<th>시간</th>
				<th>증빙</th>
				<th>상태</th>
				<th><span class="sr-only">관리</span></th>
			</tr>
			</thead>
			<tbody>
			<% for(VolunteerDTO v : list) { %>
			<tr>
				<td class="num muted"><%= esc(v.getVolDate()) %></td>
				<td class="main">
					<a href="volunteerForm.jsp?id=<%= v.getId() %>" style="text-decoration: none"><b><%= esc(v.getOrg()) %></b></a>
					<% if("REJECTED".equals(v.getStatus())) { %><span class="ui-reason">반려 사유: <%= esc(v.getRejectReason()) %></span><% } %>
				</td>
				<td class="num"><%= ExportServlet.formatMinutes(v.getMinutes()) %></td>
				<td class="num muted"><span class="only-mobile">증빙 </span><%= v.getFileCount() %>개</td>
				<td class="state"><ui:badge text='<%= statusName(v.getStatus()) %>' tone='<%= Html.statusTone(v.getStatus()) %>'/></td>
				<td class="right action">
					<% if("DRAFT".equals(v.getStatus())) { %>
						<a class="ui-btn ui-btn-sm" href="volunteerForm.jsp?id=<%= v.getId() %>">수정</a>
					<% } else if("REJECTED".equals(v.getStatus())) { %>
						<a class="ui-btn ui-btn-sm" href="volunteerForm.jsp?copy=<%= v.getId() %>">다시 작성</a>
					<% } else { %>
						<a class="ui-btn ui-btn-sm" href="volunteerForm.jsp?id=<%= v.getId() %>">상세</a>
					<% } %>
				</td>
			</tr>
			<% } %>
			</tbody>
		</table>
		</div>
		<% } %>
	</section>
</main>

<jsp:include page="../footer.jsp" />
</body>
</html>
