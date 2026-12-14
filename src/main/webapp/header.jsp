<%@ page language="java" contentType="text/html; charset=UTF-8"
    pageEncoding="UTF-8"%>
<%@ page import="kr.hs.gsm.test.UserDTO" %>
<%@ page import="kr.hs.gsm.test.api.ApiServlet" %>
<%@ page import="kr.hs.gsm.test.web.Html" %>
<%
	//공통 머리 (서비스 이름 + 로그인 사용자). 스타일은 css/ui.css
	String ctx = request.getContextPath();
	UserDTO user = (UserDTO) session.getAttribute(ApiServlet.SESSION_USER);
%>
<header class="wrt-header">
	<div class="wrt-inner">
		<a class="wrt-brand" href="<%= ctx %>/index.jsp">봉사 활동 관리 서비스</a>
		<% if(user != null) { %>
		<div class="wrt-user">
			<span class="wrt-user-name"><%= Html.esc(user.getName()) %><%= ApiServlet.ROLE_TEACHER.equals(user.getRole()) ? " 선생님" : "" %></span>
			<% if(user.isHasPassword()) { %><a href="<%= ctx %>/account/password.jsp">비밀번호 변경</a><% } %>
			<a href="<%= ctx %>/logout.jsp">로그아웃</a>
		</div>
		<% } %>
	</div>
</header>
