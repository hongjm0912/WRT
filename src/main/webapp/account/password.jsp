<%@ page language="java" contentType="text/html; charset=UTF-8"
    pageEncoding="UTF-8"%>
<%@ taglib prefix="ui" tagdir="/WEB-INF/tags/ui" %>
<%@ page import="kr.hs.gsm.test.CredentialDAO" %>
<%@ page import="kr.hs.gsm.test.PasswordUtil" %>
<%@ page import="kr.hs.gsm.test.UserDTO" %>
<%@ page import="kr.hs.gsm.test.api.ApiServlet" %>
<%@ page import="kr.hs.gsm.test.web.Html" %>
<%
	//비밀번호 변경 - 임시 비밀번호로 처음 로그인했을 때, 또는 직접 바꿀 때 - 담당: 류수연
	String ctx = request.getContextPath();
	UserDTO loginUser = (UserDTO) session.getAttribute(ApiServlet.SESSION_USER);
	if(loginUser == null) {
		response.sendRedirect(ctx + "/login.jsp");
		return;
	}
	request.setCharacterEncoding("UTF-8");

	String msg = "";
	if("POST".equals(request.getMethod())) {
		String current = request.getParameter("current");
		String next = request.getParameter("next");
		String again = request.getParameter("again");
		CredentialDAO dao = new CredentialDAO();
		if(current == null || next == null || again == null || current.isEmpty()) {
			msg = "모든 칸을 입력하세요.";
		} else if(!PasswordUtil.isStrong(next)) {
			msg = "새 비밀번호는 8자 이상이고 영문과 숫자를 모두 포함해야 합니다.";
		} else if(!next.equals(again)) {
			msg = "새 비밀번호가 서로 다릅니다.";
		} else if(next.equals(current)) {
			msg = "현재 비밀번호와 다른 비밀번호를 정하세요.";
		} else if(dao.authenticate(loginUser.getEmail(), current) == null) {
			msg = "현재 비밀번호가 맞지 않습니다.";
		} else if(!dao.setPassword(loginUser.getId(), next, false)) {
			msg = "비밀번호를 바꾸지 못했습니다. 잠시 후 다시 시도하세요.";
		} else {
			loginUser.setMustChange(false);
			session.setAttribute(ApiServlet.SESSION_USER, loginUser);
			response.sendRedirect(ctx + (ApiServlet.ROLE_TEACHER.equals(loginUser.getRole()) ? "/teacher/home" : "/student/home.jsp"));
			return;
		}
	}
%>
<!DOCTYPE html>
<html lang="ko">
<head>
<meta charset="UTF-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>비밀번호 변경 - 봉사 활동 관리 서비스</title>
<link rel="stylesheet" href="<%= ctx %>/css/ui.css">
</head>
<body>
<main class="ui login">
	<div class="ui-card">
		<div class="login-mascot"><ui:mascot size="72"/></div>
		<div class="login-logo"><span class="login-name">비밀번호 변경</span></div>
		<p class="lead">
			<% if(loginUser.isMustChange()) { %>첫 로그인입니다. 새 비밀번호를 설정하세요.<% } else { %>새 비밀번호를 설정하세요.<% } %>
		</p>

		<% if(!msg.isEmpty()) { %>
		<div class="ui-alert danger" role="alert"><ui:icon name="alert"/><div><%= Html.esc(msg) %></div></div>
		<% } %>

		<form method="post" action="password.jsp" class="pw-form" autocomplete="off">
			<label class="ui-label" for="current"><%= loginUser.isMustChange() ? "임시 비밀번호" : "현재 비밀번호" %></label>
			<input class="ui-input" type="password" id="current" name="current" required autocomplete="current-password"/>
			<label class="ui-label" for="next">새 비밀번호</label>
			<input class="ui-input" type="password" id="next" name="next" required minlength="8" autocomplete="new-password"/>
			<p class="ui-hint" style="text-align: left">8자 이상, 영문과 숫자를 모두 포함하세요.</p>
			<label class="ui-label" for="again">새 비밀번호 확인</label>
			<input class="ui-input" type="password" id="again" name="again" required minlength="8" autocomplete="new-password"/>
			<button class="ui-btn ui-btn-primary ui-btn-block" type="submit" style="margin-top: 18px">비밀번호 바꾸기</button>
		</form>
		<% if(!loginUser.isMustChange()) { %>
		<p class="ui-hint" style="margin-top: 14px"><a class="ui-link" href="<%= ctx %>/index.jsp">돌아가기</a></p>
		<% } else { %>
		<p class="ui-hint" style="margin-top: 14px"><a class="ui-link" href="<%= ctx %>/logout.jsp">로그아웃</a></p>
		<% } %>
	</div>
</main>
<jsp:include page="../footer.jsp" />
</body>
</html>
