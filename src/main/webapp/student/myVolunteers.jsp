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
<html>
<head>
<meta charset="UTF-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>내 봉사 내역</title>
<style>
	.my { max-width: 760px; margin: 0 auto; }
	.my .msg { padding: 10px; background: #eff6ff; color: #1d4ed8; }
	.my .tabs { margin: 12px 0; }
	.my .tabs a { display: inline-block; padding: 6px 12px; margin: 2px; border: 1px solid #ccc; border-radius: 14px; text-decoration: none; color: #333; }
	.my .tabs a.on { background: #333; color: #fff; border-color: #333; }
	.my table { width: 100%; border-collapse: collapse; }
	.my th, .my td { border-bottom: 1px solid #eee; padding: 8px 6px; text-align: center; font-size: 14px; }
	.my td.left { text-align: left; }
	.my .reason { color: #b91c1c; font-size: 12px; }
	.st-APPROVED { color: #15803d; } .st-REJECTED { color: #b91c1c; } .st-SUBMITTED { color: #b45309; } .st-DRAFT { color: #6b7280; }
</style>
</head>
<body>
<jsp:include page="../header.jsp" />
<jsp:include page="../nav.jsp" />

<section class="wrt-content">
<div class="my">
	<h3>[내 봉사 내역] <small>승인 누적 <%= ExportServlet.formatMinutes(approvedMinutes) %></small></h3>
	<% if(!msg.isEmpty()) { %><p class="msg"><%= esc(msg) %></p><% } %>

	<p style="text-align:right"><a href="volunteerForm.jsp">+ 봉사 등록</a></p>

	<!-- 상태 탭 -->
	<div class="tabs">
	<% for(int i = 0; i < TABS.length; i++) { %>
		<a href="myVolunteers.jsp<%= TABS[i].isEmpty() ? "" : "?status=" + TABS[i] %>" class="<%= TABS[i].equals(status) ? "on" : "" %>"><%= statusName(TABS[i]) %> <%= counts[i] %></a>
	<% } %>
	</div>

	<table>
		<tr>
			<th>활동일</th>
			<th>기관명</th>
			<th>시간</th>
			<th>증빙</th>
			<th>상태</th>
			<th>관리</th>
		</tr>
		<% if(list.isEmpty()) { %>
		<tr><td colspan="6">봉사 기록이 없습니다.</td></tr>
		<% } %>
		<% for(VolunteerDTO v : list) { %>
		<tr>
			<td><%= esc(v.getVolDate()) %></td>
			<td class="left">
				<a href="volunteerForm.jsp?id=<%= v.getId() %>"><%= esc(v.getOrg()) %></a>
				<% if("REJECTED".equals(v.getStatus())) { %><div class="reason">반려 사유: <%= esc(v.getRejectReason()) %></div><% } %>
			</td>
			<td><%= ExportServlet.formatMinutes(v.getMinutes()) %></td>
			<td><%= v.getFileCount() %></td>
			<td class="st-<%= esc(v.getStatus()) %>"><%= statusName(v.getStatus()) %></td>
			<td>
				<% if("DRAFT".equals(v.getStatus())) { %>
					<a href="volunteerForm.jsp?id=<%= v.getId() %>">수정</a>
				<% } else if("REJECTED".equals(v.getStatus())) { %>
					<a href="volunteerForm.jsp?copy=<%= v.getId() %>">다시 작성</a>
				<% } else { %>
					<a href="volunteerForm.jsp?id=<%= v.getId() %>">상세</a>
				<% } %>
			</td>
		</tr>
		<% } %>
	</table>
</div>
</section>

<jsp:include page="../footer.jsp" />
</body>
</html>
