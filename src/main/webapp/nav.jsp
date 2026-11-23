<%@ page language="java" contentType="text/html; charset=UTF-8"
    pageEncoding="UTF-8"%>
<%@ page import="kr.hs.gsm.test.UserDTO" %>
<%@ page import="kr.hs.gsm.test.api.ApiServlet" %>
<%
	String ctx = request.getContextPath();
	UserDTO navUser = (UserDTO) session.getAttribute(ApiServlet.SESSION_USER);
	String navName = navUser == null ? "" : navUser.getName().replace("&", "&amp;").replace("<", "&lt;").replace(">", "&gt;");
%>
<nav class="wrt-nav">
<% if(navUser == null) { %>
	<a href="<%= ctx %>/login.jsp">로그인</a>
<% } else if(ApiServlet.ROLE_TEACHER.equals(navUser.getRole())) { %>
	<a href="<%= ctx %>/teacher/volunteerInbox.jsp">봉사 승인함</a>
	<a href="<%= ctx %>/teacher/classStatus.jsp">반·학년 현황</a>
	<a href="<%= ctx %>/teacher/settings.jsp">명단 설정</a>
	<span class="wrt-user"><%= navName %> 선생님 · <a href="<%= ctx %>/logout.jsp">로그아웃</a></span>
<% } else { %>
	<a href="<%= ctx %>/student/home.jsp">홈</a>
	<a href="<%= ctx %>/student/volunteerForm.jsp">봉사 등록</a>
	<a href="<%= ctx %>/student/myVolunteers.jsp">내 봉사 내역</a>
	<span class="wrt-user"><%= navName %> · <a href="<%= ctx %>/logout.jsp">로그아웃</a></span>
<% } %>
</nav>
