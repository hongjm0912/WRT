<%@ page language="java" contentType="text/html; charset=UTF-8"
    pageEncoding="UTF-8"%>
<%@ page import="kr.hs.gsm.test.UserDTO" %>
<%@ page import="kr.hs.gsm.test.api.ApiServlet" %>
<%
	UserDTO loginUser = (UserDTO) session.getAttribute(ApiServlet.SESSION_USER);
	String ctx = request.getContextPath();
	if(loginUser == null) response.sendRedirect(ctx + "/login.jsp");
	else if(ApiServlet.ROLE_TEACHER.equals(loginUser.getRole())) response.sendRedirect(ctx + "/teacher/volunteerInbox.jsp");
	else response.sendRedirect(ctx + "/student/home.jsp");
%>
