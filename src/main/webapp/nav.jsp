<%@ page language="java" contentType="text/html; charset=UTF-8"
    pageEncoding="UTF-8"%>
<%@ page import="kr.hs.gsm.test.UserDTO" %>
<%@ page import="kr.hs.gsm.test.api.ApiServlet" %>
<%!
	//메뉴 한 칸 (지금 보고 있는 화면이면 is-active)
	static String item(String ctx, String path, String current, String label) {
		boolean on = path.equals(current);
		return "<a href=\"" + ctx + path + "\"" + (on ? " class=\"is-active\" aria-current=\"page\"" : "") + ">" + label + "</a>";
	}
%>
<%
	String ctx = request.getContextPath();
	String current = request.getServletPath();
	UserDTO navUser = (UserDTO) session.getAttribute(ApiServlet.SESSION_USER);
%>
<% if(navUser != null) { %>
<nav class="wrt-nav" aria-label="주 메뉴">
	<div class="wrt-inner">
<% if(ApiServlet.ROLE_TEACHER.equals(navUser.getRole())) { %>
		<%= item(ctx, "/teacher/home.jsp", current, "홈") %>
		<%= item(ctx, "/teacher/volunteerInbox.jsp", current, "봉사 승인함") %>
		<%= item(ctx, "/teacher/classStatus.jsp", current, "반·학년 현황") %>
		<%= item(ctx, "/teacher/settings.jsp", current, "명단 설정") %>
<% } else { %>
		<%= item(ctx, "/student/home.jsp", current, "홈") %>
		<%= item(ctx, "/student/volunteerForm.jsp", current, "봉사 등록") %>
		<%= item(ctx, "/student/myVolunteers.jsp", current, "내 봉사 내역") %>
<% } %>
	</div>
</nav>
<% } %>
